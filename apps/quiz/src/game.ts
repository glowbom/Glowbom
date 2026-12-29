import { z } from 'zod'
import type { Config, Topic } from './config'

const index = z.int().nonnegative()
const roundSchema = z.strictObject({
  order: z.array(z.strictObject({ q: index, choices: z.array(index) })),
  answers: z.array(index),
  position: index,
})
const sessionSchema = z.strictObject({
  rounds: z.array(roundSchema.nullable()),
  active: index.nullable(),
  review: z.boolean(),
})

export type Round = z.infer<typeof roundSchema>
export type Session = z.infer<typeof sessionSchema>

export function freshSession(config: Config): Session {
  return { active: null, rounds: config.topics.map(() => null), review: false }
}

function indices(size: number, shuffle: boolean) {
  const values = Array.from({ length: size }, (_, i) => i)
  if (shuffle) {
    for (let i = size - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1))
      const temp = values[i]
      values[i] = values[j]
      values[j] = temp
    }
  }
  return values
}

export function start(topic: Topic, rules: Config['rules']): Round {
  const order = indices(topic.questions.length, rules.shuffleQuestions).map(q => ({
    q,
    choices: indices(topic.questions[q].choices.length, rules.shuffleChoices),
  }))
  return { order, position: 0, answers: [] }
}

export function select(round: Round, choice: number, feedback: Config['rules']['feedback']): Round {
  const { answers, order, position } = round
  if (!order[position]?.choices.includes(choice)) return round
  if (position < answers.length && feedback === 'instant') return round
  return { ...round, answers: [...answers.slice(0, position), choice] }
}

export function advance(round: Round): Round {
  if (round.answers.length <= round.position) return round
  return { ...round, position: round.position + 1 }
}

export function score(topic: Topic, round: Round) {
  return round.answers.filter((choice, i) => choice === topic.questions[round.order[i].q].answer).length
}

export function goal(topic: Topic, rules: Config['rules']) {
  return Math.ceil(topic.questions.length * rules.goalPercent / 100)
}

// Never use an old save to address missing or duplicated questions or choices.
function permutation(order: number[], count: number) {
  return order.length === count && new Set(order).size === count && order.every(i => i < count)
}

function compatible(topic: Topic, { order, position, answers }: Round) {
  return permutation(order.map(entry => entry.q), topic.questions.length) &&
    answers.length <= order.length && answers.length >= position && answers.length <= position + 1 &&
    order.every(({ q, choices }, i) =>
      permutation(choices, topic.questions[q].choices.length) &&
      (i >= answers.length || choices.includes(answers[i])))
}

export function restore(config: Config, data: unknown): Session | null {
  const result = sessionSchema.safeParse(data)
  if (!result.success) return null
  const { rounds, active, review } = result.data
  if (rounds.length !== config.topics.length ||
      rounds.some((round, i) => round && !compatible(config.topics[i], round))) return null
  if (active !== null && !rounds[active]) return null
  if (review && (active === null || rounds[active]?.position !== config.topics[active].questions.length)) return null
  return result.data
}

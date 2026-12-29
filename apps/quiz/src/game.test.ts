import { describe, expect, it } from 'vitest'
import { example, schema, starter } from './config'
import { advance, freshSession, goal, restore, score, select, start } from './game'

const [trivia, ocean] = starter.topics

describe('quiz packs', () => {
  it('validates both complete packs', () => {
    expect(schema.parse(starter)).toEqual(starter)
    expect(schema.parse(example)).toEqual(example)
  })

  it('rejects empty topics, duplicate choices, incorrect answer indexes and extra fields', () => {
    const question = trivia.questions[0]
    for (const change of [{ choices: ['Mars', ' mars '] }, { answer: 4 }, { prompt: '   ' }, { url: 'bad' }]) {
      const topics = [{ ...trivia, questions: [{ ...question, ...change }] }]
      expect(schema.safeParse({ ...starter, topics }).success).toBe(false)
    }
    for (const topics of [[], [trivia, trivia], [{ ...ocean, questions: [] }]]) {
      expect(schema.safeParse({ ...starter, topics }).success).toBe(false)
    }
  })
})

describe('playing', () => {
  it('locks an instant answer, awards one point and cannot skip ahead', () => {
    const round = start(trivia, starter.rules)
    expect(advance(round)).toBe(round)
    expect(select(round, 40, 'instant')).toBe(round)
    const right = select(round, 1, 'instant')
    expect(select(right, 0, 'instant')).toBe(right)
    expect(score(trivia, right)).toBe(1)
    const next = advance(right)
    expect(next.position).toBe(1)
    expect(score(trivia, select(next, 0, 'instant'))).toBe(1)
    expect(goal(trivia, starter.rules)).toBe(4)
    expect(goal(trivia, { ...starter.rules, goalPercent: 81 })).toBe(5)
  })

  it('scores shuffled answers by their original position and allows changes until advancing in review mode', () => {
    const topic = example.topics[0]
    let round = start(topic, example.rules)
    expect(new Set(round.order.map(({ q }) => q))).toEqual(new Set([0, 1, 2]))
    for (const { q, choices } of round.order) {
      const correct = topic.questions[q].answer
      round = select(round, choices.find(i => i !== correct)!, 'review')
      round = advance(select(round, correct, 'review'))
    }
    expect(score(topic, round)).toBe(3)
    expect(advance(round)).toBe(round)
    expect(select(round, 0, 'review')).toBe(round)
  })

  it('resumes distinct topics with checked answers and rejects incomplete or mismatched saves', () => {
    const first = select(start(trivia, starter.rules), 1, 'instant')
    const other = advance(select(start(ocean, starter.rules), 0, 'instant'))
    const session = { active: 1, review: false, rounds: [first, other] }
    expect(restore(starter, JSON.parse(JSON.stringify(session)))).toEqual(session)
    expect(restore(starter, freshSession(starter))).toEqual(freshSession(starter))
    expect(restore(example, session)).toBeNull()
    expect(restore(starter, { ...session, review: true })).toBeNull()
    expect(restore(starter, { ...session, active: 3 })).toBeNull()
    expect(restore(starter, { ...session, rounds: [first] })).toBeNull()
    for (const invalid of [{ position: 2 }, { answers: [99] }, { order: first.order.map(() => first.order[0]) }]) {
      expect(restore(starter, { ...session, rounds: [{ ...first, ...invalid }, other] })).toBeNull()
    }
  })
})

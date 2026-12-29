import { useLayoutEffect, useRef, useState, type ReactNode } from 'react'
import {
  ArrowLeft, ArrowRight, BookOpen, Brain, Check, CircleCheck, CircleX,
  ListChecks, Orbit, RotateCcw, Sparkles, Target, Trophy,
} from 'lucide-react'
import type { Config, Topic } from './config'
import { advance, freshSession, goal, restore, score, select, start, type Round, type Session } from './game'
import Poster from './Poster'
import './styles.css'

type Props = { config: Config; customize: ReactNode; versionId: string; preview: boolean }
type Game = { topic: Topic; rules: Config['rules']; round: Round }

function Topics({ config, rounds, open }: {
  config: Config; rounds: Session['rounds']; open: (index: number) => void
}) {
  return <>
    <h1 tabIndex={-1}>{config.headline}</h1>
    <p className="quiz-intro">{config.description}</p>
    <div className="quiz-topics">
      {config.topics.map((topic, index) => {
        const round = rounds[index]
        const count = topic.questions.length
        const finished = round?.position === count
        return <button className="quiz-topic" data-topic={index} key={topic.name} onClick={() => open(index)}>
          <Poster art={topic.art}/>
          <span className="quiz-summary">
            <strong>{topic.name}</strong>
            <span>{topic.note}</span>
            <span className="quiz-launch">
              {finished ? `Results · ${score(topic, round)} / ${count}` : round ?
                `Resume · ${round.position + 1} of ${count}` : `${count} question${count === 1 ? '' : 's'}`}
              <ArrowRight aria-hidden size={20}/>
            </span>
          </span>
        </button>
      })}
    </div>
  </>
}

function Play({ topic, rules, round, update }: Game & { update: (round: Round) => void }) {
  const { position, order, answers } = round
  const { q, choices } = order[position]
  const question = topic.questions[q]
  const answer = answers[position]
  const selected = answer !== undefined
  const checked = selected && rules.feedback === 'instant'
  const correct = answer === question.answer
  const action = useRef<HTMLButtonElement>(null)

  function choose(choice: number) {
    if (checked) return
    update(select(round, choice, rules.feedback))
    if (rules.feedback === 'instant') {
      requestAnimationFrame(() => action.current?.focus())
    }
  }

  return <div className="quiz-play">
    <div className="quiz-count">
      <span>Question {position + 1} of {order.length}</span>
      <span>{rules.feedback === 'instant' ? `${score(topic, round)} correct` : 'Review at end'}</span>
    </div>
    <progress aria-label="Questions answered" value={answers.length} max={order.length}/>
    <h1 tabIndex={-1} id="quiz-prompt">{question.prompt}</h1>
    <div role="group" aria-labelledby="quiz-prompt" data-answers="">
      {choices.map((choice, i) => {
        const chosen = choice === answer
        const right = checked && choice === question.answer
        const wrong = checked && chosen && !right
        return <button key={choice} aria-pressed={chosen} aria-disabled={checked}
          data-result={right ? 'right' : wrong ? 'wrong' : undefined}
          onClick={() => choose(choice)}>
          <span className="quiz-letter" aria-hidden>{'ABCDEF'[i]}</span>
          <span>{question.choices[choice]}</span>
          {right ? <CircleCheck aria-label="Correct"/> : wrong ? <CircleX aria-label="Incorrect"/> :
            chosen && <Check aria-hidden/>}
        </button>
      })}
    </div>
    <div role="status" id="quiz-feedback" aria-atomic="true">
      {checked && <p className="quiz-feedback"><strong>{correct ? 'Correct!' :
        `Correct answer: ${question.choices[question.answer]}.`}</strong> {question.explanation}</p>}
    </div>
    {(selected || rules.feedback === 'review') &&
      <button className="quiz-primary" ref={action} aria-describedby={checked ? "quiz-feedback" : undefined}
        disabled={!selected} onClick={() => update(advance(round))}>
        {position + 1 === order.length ? 'See results' : 'Next question'} <ArrowRight aria-hidden size={19}/>
      </button>}
  </div>
}

function Results({ topic, rules, round, retry, review }: Game & { retry: () => void; review: () => void }) {
  const correct = score(topic, round)
  const target = goal(topic, rules)
  const Icon = correct >= target ? Trophy : Target
  return <div className="quiz-results">
    <Icon size={60} aria-hidden/>
    <h1 tabIndex={-1}>{correct === round.order.length ? 'Perfect score!' :
      correct >= target ? 'Goal reached!' : 'Round complete'}</h1>
    <p className="quiz-score">{correct} / {round.order.length} correct</p>
    <p>{correct >= target ? `You reached your goal of ${target}.` : `Aim for ${target} correct on your next try.`}</p>
    <div className="quiz-actions">
      <button className="quiz-primary" onClick={review}><ListChecks aria-hidden/> Review answers</button>
      <button className="quiz-secondary" onClick={retry}><RotateCcw aria-hidden size={18}/> Try again</button>
    </div>
  </div>
}

function Review({ topic, round, back }: Pick<Game, 'topic' | 'round'> & { back: () => void }) {
  return <div className="quiz-review">
    <h1 tabIndex={-1}>Review answers</h1>
    {round.order.map(({ q }, i) => {
      const question = topic.questions[q]
      const choice = round.answers[i]
      return <section key={q}>
        <h2>{i + 1}. {question.prompt}</h2>
        {choice !== question.answer &&
          <p className="quiz-miss">Your answer: {question.choices[choice]}</p>}
        <p className="quiz-hit">{choice === question.answer ? 'You got it' : 'Correct answer'}: {question.choices[question.answer]}</p>
        <p>{question.explanation}</p>
      </section>
    })}
    <button className="quiz-primary" onClick={back}>Back to results</button>
  </div>
}

function load(config: Config, key: string, preview: boolean) {
  const empty = freshSession(config)
  if (preview) return { session: empty, warning: '' }
  try {
    const raw = localStorage.getItem(key)
    if (!raw) return { session: empty, warning: '' }
    const session = restore(config, JSON.parse(raw))
    if (session) return { session, warning: '' }
    return { session: empty, warning: 'The old round no longer fits this quiz. Pick a topic to start again.' }
  } catch {
    return { session: empty, warning: 'Could not load your last round. Check browser storage or play a new round.' }
  }
}

export default function App({ config, customize, versionId, preview }: Props) {
  const { theme, rules, topics } = config
  const storageKey = 'glowbom.quiz.progress.v1.' + versionId
  const [{ session, warning }, setState] = useState(() => load(config, storageKey, preview))
  const { active, rounds, review } = session
  const main = useRef<HTMLElement>(null)
  const focusOnNavigation = useRef(false)
  const topic = active === null ? null : topics[active]
  const round = active === null ? null : rounds[active]
  const Mark = { spark: Sparkles, orbit: Orbit, book: BookOpen, brain: Brain }[theme.mark]

  useLayoutEffect(() => {
    if (focusOnNavigation.current) {
      main.current?.querySelector('h1')?.focus({ preventScroll: true })
      window.scrollTo({ top: 0, behavior: 'instant' })
    }
  }, [active, review, round?.position])

  function save(next: Session) {
    focusOnNavigation.current = true
    let warning = ''
    if (!preview) {
      try { localStorage.setItem(storageKey, JSON.stringify(next)) }
      catch { warning = 'Progress is only in this tab. Allow browser storage and answer again to save.' }
    }
    setState({ session: next, warning })
  }

  function open(index: number, retry = false) {
    const next = [...rounds]
    if (retry || !next[index]) next[index] = start(topics[index], rules)
    save({ rounds: next, active: index, review: false })
  }

  function update(next: Round) {
    save({ ...session, rounds: rounds.map((previous, i) => active === i ? next : previous) })
  }

  function back() {
    save({ ...session, active: review ? active : null, review: false })
  }

  return <div className="quiz" data-palette={theme.palette} data-font={theme.font}
    data-layout={theme.layout} data-shape={theme.shape}>
    <header className="quiz-bar">
      {topic ? <button className="quiz-back" onClick={back}>
        <ArrowLeft aria-hidden size={19}/> {review ? 'Results' : 'All topics'}
      </button> : <span className="quiz-brand">
        {config.logo ? <img className="remix-logo" src={config.logo} alt=""/> : <span><Mark aria-hidden size={22}/></span>}{config.title}
      </span>}
      {customize}
    </header>
    <main ref={main} className={topic ? 'quiz-round' : 'quiz-home'}>
      {warning && <p role="alert">{warning}</p>}
      {topic && round && active !== null ? <>
        <div className="quiz-name">{topic.name}</div>
        {review ? <Review topic={topic} round={round} back={back}/> :
          round.position === round.order.length ?
            <Results topic={topic} rules={rules} round={round}
              retry={() => open(active, true)} review={() => save({ ...session, review: true })}/> :
            <Play topic={topic} round={round} rules={rules} update={update}/>}
      </> : <Topics config={config} rounds={rounds} open={open}/>}
    </main>
  </div>
}

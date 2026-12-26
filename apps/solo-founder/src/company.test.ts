import { describe, expect, it } from 'vitest'
import {
  choose, decide, dilemma, GOAL, isCompany, newCompany, offers, valuation, weeklyNet,
  type Action, type Company,
} from './company'

const start = () => newCompany('  Ayo  ', '  Early Bird  ')
const offer = (c: Company, id: Action) => offers(c).find(o => o.id === id)!

describe('weekly choices', () => {
  it('starts with eight weeks of runway and puts all costs in each preview', () => {
    const c = start()
    expect(c).toMatchObject({ founder: 'Ayo', name: 'Early Bird', cash: 2_000, week: 1 })
    expect(weeklyNet(c)).toBe(-250)
    expect(valuation(c)).toBe(0)
    expect(offers(c).map(o => o.id)).toEqual(['build', 'pitch', 'scale', 'work'])
    for (const o of offers(c)) {
      const next = choose(c, o.id)
      expect(next.cash).toBe(c.cash + o.net)
      expect(next.week).toBe(2)
      expect(next.history).toHaveLength(1)
    }
    expect(c).toEqual(start())
  })

  it('lands one bakery, pauses for a decision and applies the reward only once', () => {
    const pilot = choose(start(), 'pitch')
    expect(pilot).toMatchObject({ customers: 1, cash: 1_760 })
    expect(valuation(pilot)).toBe(5_000)
    expect(dilemma(pilot)?.options).toHaveLength(2)
    expect(choose(pilot, 'pitch')).toBe(pilot)
    expect(decide(pilot, 2)).toBe(pilot)
    const paid = decide(pilot, 0)
    const codes = decide(pilot, 1)
    expect(paid).toMatchObject({ cash: 2_360, product: 1, week: 2 })
    expect(codes).toMatchObject({ cash: 1_760, product: 2, week: 2 })
    expect(paid.history).toHaveLength(2)
    expect(dilemma(paid)).toBeNull()
    expect(decide(paid, 0)).toBe(paid)
    expect(choose(paid, 'pitch').customers).toBe(2)
    expect(choose(codes, 'pitch').customers).toBe(3)
  })

  it('rewards building and planning around market week, within capacity', () => {
    const signed = decide(choose(start(), 'pitch'), 0)
    const improved = choose(signed, 'build')
    expect(choose(improved, 'pitch').customers).toBe(3)
    const expanded = choose(improved, 'scale')
    expect(expanded).toMatchObject({ week: 4, capacity: 20 })
    expect(choose(expanded, 'pitch').customers).toBe(4)
    const full = choose(choose(improved, 'pitch'), 'pitch')
    expect(full.customers).toBe(full.capacity)
    expect(offer(full, 'pitch').disabled).toBeTruthy()
    expect(choose(full, 'pitch')).toBe(full)
    expect(choose(full, 'scale').capacity).toBe(20)
  })

  it('lets freelance work avert a loss and closes the business at zero cash', () => {
    const c = choose(choose(choose(start(), 'build'), 'build'), 'build')
    expect(c.cash).toBeGreaterThan(0)
    expect(choose(c, 'work').cash).toBeGreaterThan(c.cash)
    const closed = choose(c, 'build')
    expect(closed).toMatchObject({ cash: 0, status: 'lost' })
    expect(isCompany(closed)).toBe(true)
    expect(offers(closed)).toEqual([])
    expect(choose(closed, 'work')).toBe(closed)
  })
})

describe('campaigns', () => {
  it.each([
    { route: 'cash', answers: [0, 1, 0, 1], level: 2 },
    { route: 'technology', answers: [1, 0, 1, 0], level: 3 },
  ])('can reach a billion with the $route choices', ({ answers, level }) => {
    let c = start()
    const seen: string[] = []
    while (c.week <= 28 && c.status === 'playing') {
      // Round-trip at every step, including the pause before a milestone choice.
      const saved: unknown = JSON.parse(JSON.stringify(c))
      if (!isCompany(saved)) throw new Error('Failed to restore the campaign')
      const event = dilemma(saved)
      if (event) {
        const decision = decide(saved, answers[seen.length])
        expect(decision.week).toBe(c.week)
        expect(decision.milestones).toBe(seen.length + 1)
        expect(seen).not.toContain(event.title)
        seen.push(event.title)
        c = decision
        continue
      }
      if (c.capacity === 200_000) {
        expect(offer(c, 'scale').disabled).toBeTruthy()
        expect(choose(c, 'scale')).toBe(c)
      }
      const id = !c.customers ? 'pitch' : c.customers === c.capacity ? 'scale' :
        c.product < level ? 'build' : 'pitch'
      const action = offer(c, id).net + c.cash > 0 ? id : 'work'
      const next = choose(saved, action)
      expect(next.week).toBe(c.week + 1)
      expect(next.cash).toBe(c.cash + offer(c, action).net)
      expect(next.customers).toBeLessThanOrEqual(next.capacity)
      c = next
    }
    expect(seen).toHaveLength(4)
    expect(c.week - 1).toBeGreaterThanOrEqual(18)
    expect(c.status).toBe('won')
    expect(valuation(c)).toBe(GOAL)
    expect(isCompany(c)).toBe(true)
    expect(dilemma(c)).toBeNull()
    expect(choose(c, 'build')).toBe(c)
  })

  it('keeps the latest results without imposing a deadline', () => {
    let c = start()
    for (let i = 0; i < 100; i++) c = choose(c, 'work')
    const next = choose(c, 'pitch')
    expect(next.history[0]).toContain('bakery')
    expect(next.history).toHaveLength(50)
    expect(next.week).toBe(102)
    expect(isCompany(next)).toBe(true)
  })
})

it('rejects malformed saves and inconsistent terminal states', () => {
  expect(isCompany(null)).toBe(false)
  expect(isCompany({})).toBe(false)
  for (const invalid of [
    { version: 0 }, { name: '   ' }, { founder: 0 }, { week: 0 }, { cash: NaN },
    { cash: 0 }, { product: -1 }, { customers: 5 }, { capacity: 4.5 }, { milestones: 1 },
    { status: 'won' }, { history: [false] }, { history: null },
  ]) expect(isCompany({ ...start(), ...invalid })).toBe(false)
})

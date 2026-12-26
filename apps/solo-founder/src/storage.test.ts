import { afterEach, beforeEach, expect, it, vi } from 'vitest'
import { choose, newCompany } from './company'
import { newId, readSaves, writeSave } from './storage'

const first = { id: '1', company: newCompany('Liv', 'Lemon') }
const other = { id: '2', company: newCompany('Sol', 'Lemon') }
let contents: string | null

beforeEach(() => {
  contents = null
  vi.stubGlobal('localStorage', {
    getItem: () => contents,
    setItem: (_: string, value: string) => { contents = value },
  })
})

afterEach(() => { vi.unstubAllGlobals() })

it('keeps runs separate even with duplicate names and reopens a pending decision', () => {
  writeSave(first)
  writeSave(other)
  const pilot = { ...first, company: choose(first.company, 'pitch') }
  writeSave(pilot)
  expect(readSaves()).toEqual([pilot, other])
})

it('ignores corrupt entries while keeping intact companies', () => {
  contents = JSON.stringify([null, first, { ...other, company: {} }])
  expect(readSaves()).toEqual([first])
  contents = 'invalid json'
  expect(readSaves()).toEqual([])
})

it('reports unavailable storage without throwing', () => {
  vi.stubGlobal('localStorage', undefined)
  expect(writeSave(first)).toBe(false)
  expect(readSaves()).toEqual([])
})

it('can create a company on an HTTP network preview', () => {
  vi.stubGlobal('crypto', { getRandomValues: (v: Uint32Array) => v.fill(4) })
  expect(newId()).toBe('4-4-4-4')
})

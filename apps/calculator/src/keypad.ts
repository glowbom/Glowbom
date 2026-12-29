import { z } from 'zod'
import { calculate, tidy } from './math'

const numberText = z.string().regex(/^-?\d+\.?\d*(?:e[+-]?\d+)?$/).max(32)
export const workSchema = z.strictObject({
  past: z.string().max(256),
  entry: z.union([numberText, z.literal('')]),
  finished: z.string().max(256),
  history: z.array(z.strictObject({ expression: z.string().max(256), value: numberText })).max(20),
  error: z.string().max(80),
})
export type Work = z.infer<typeof workSchema>
export const empty: Work = { past: '', entry: '0', finished: '', history: [], error: '' }
export const symbols: Record<string, string> = { '*': '×', '/': '÷', '-': '−' }
export const display = (text: string) => text.replace(/[*/-]/g, char => symbols[char])

export function press(work: Work, key: string): Work {
  const { history, finished } = work
  let { past, entry } = work
  if (key === 'AC') return { ...empty, history }
  if (/^[0-9.]$/.test(key)) {
    if (finished || work.error) entry = ''
    if (entry.includes('e') || entry.replace(/[-.]/g, '').length >= 12) return work
    if (key === '.') {
      if (entry.includes('.')) return work
      entry = (entry || '0') + '.'
    } else entry = entry.replace(/^(-?)0$/, '$1') + key
  } else if (key === 'Backspace') {
    if (!entry && past) {
      const terms = past.trim().split(' ')
      terms.pop()
      entry = terms.pop()!
      past = terms.length ? terms.join(' ') + ' ' : ''
    } else {
      entry = finished || entry.includes('e') ? '0' : entry.slice(0, -1)
      if (!entry || entry === '-') entry = '0'
    }
  } else if (key === '±') {
    entry = entry.startsWith('-') ? entry.slice(1) : '-' + (entry || '0')
  } else {
    try {
      if (key === '%') {
        if (!entry) return work
        const base = /[+-] $/.test(past) ? calculate(past.slice(0, -3)) : 1
        entry = tidy(base * Number(entry) / 100)
      } else if (key === '=') {
        if (!entry || (!past && finished)) return work
        const expression = past + entry
        const value = tidy(calculate(expression))
        return { past: '', entry: value, finished: expression, history: [{ expression, value }, ...history].slice(0, 20), error: '' }
      } else if (['+', '-', '*', '/'].includes(key)) {
        if (entry) past += entry + ' ' + key + ' '
        else past = past.slice(0, -2) + key + ' '
        if (past.length > 224) return { ...work, error: 'Press = before adding more.' }
        entry = ''
      } else return work
    } catch (error) {
      return { ...work, error: error instanceof Error ? error.message : 'Check the numbers.' }
    }
  }
  return { past, entry, history, finished: '', error: '' }
}

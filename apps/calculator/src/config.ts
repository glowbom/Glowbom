import { logo } from "./logo";
import { z } from 'zod'
import { calculate } from './math'

const label = (length: number) => z.string().max(length).regex(/\S/)
const id = z.string().regex(/^[a-z][a-z0-9_]{0,23}$/)
const unit = z.string().max(16)
const quantity = z.number().min(-1e9).max(1e9)
const input = z.strictObject({
  id, label: label(40), unit,
  initial: quantity, min: quantity, max: quantity, step: z.number().min(0.000001).max(1e9),
})
const result = z.strictObject({
  id, label: label(40), unit,
  formula: label(160), decimals: z.int().min(0).max(6),
})

export const schema = z.strictObject({
  logo,
  title: label(48),
  theme: z.strictObject({
    accent: z.string().regex(/^#[0-9a-fA-F]{6}$/),
    palette: z.enum(['jade', 'cobalt', 'berry', 'bakery']),
    appearance: z.enum(['system', 'light', 'dark']),
    font: z.enum(['sans', 'serif', 'mono']),
    shape: z.enum(['rounded', 'square', 'pill']),
    layout: z.enum(['columns', 'stack']),
  }),
  mode: z.enum(['standard', 'formula']),
  description: z.string().max(240),
  illustration: z.enum(['none', 'cookies']),
  resultsTitle: label(48),
  inputs: z.array(input).max(8),
  results: z.array(result).max(12),
}).superRefine((config, ctx) => {
  function issue(path: (string | number)[], message: string) {
    ctx.addIssue({ code: 'custom', path, message })
  }
  if (config.mode === 'standard') {
    if (config.inputs.length || config.results.length) issue(['mode'], 'Choose formula mode to use inputs or results.')
    return
  }
  if (!config.inputs.length || !config.results.length) issue(['mode'], 'Include at least one input and one result.')
  const values = new Map<string, number>()
  const names = new Set<string>()
  config.inputs.forEach((field, i) => {
    if (names.has(field.id)) issue(['inputs', i, 'id'], 'Use distinct IDs.')
    names.add(field.id)
    if (field.min >= field.max || field.initial < field.min || field.initial > field.max) {
      issue(['inputs', i], 'Use a minimum below the maximum and an initial value in range.')
    }
    values.set(field.id, field.initial)
  })
  config.results.forEach((field, i) => {
    if (names.has(field.id)) issue(['results', i, 'id'], 'Use distinct IDs.')
    names.add(field.id)
    try {
      calculate(field.formula, values)
    } catch (error) {
      issue(['results', i, 'formula'], error instanceof Error ? error.message : 'Check this formula.')
    }
  })
})

export type Config = z.infer<typeof schema>

export const starter: Config = {
  title: 'Calculator',
  theme: { accent: '#08765e', palette: 'jade', appearance: 'system', font: 'sans', shape: 'rounded', layout: 'columns' },
  mode: 'standard',
  description: '',
  illustration: 'none',
  resultsTitle: 'History',
  inputs: [],
  results: [],
}

export const example: Config = {
  title: 'Cookie Kitchen',
  theme: { accent: '#9d3f24', palette: 'bakery', appearance: 'system', font: 'serif', shape: 'pill', layout: 'columns' },
  mode: 'formula',
  description: 'Sample shortbread recipe for 24 cookies. Start with 300 g flour, 100 g sugar and 200 g butter.',
  illustration: 'cookies',
  resultsTitle: 'Ingredients',
  inputs: [{ id: 'cookies', label: 'Cookies', unit: '', initial: 24, min: 1, max: 1000, step: 1 }],
  results: [
    { id: 'flour', label: 'Flour', unit: 'g', formula: 'cookies * 300 / 24', decimals: 1 },
    { id: 'sugar', label: 'Sugar', unit: 'g', formula: 'cookies * 100 / 24', decimals: 1 },
    { id: 'butter', label: 'Butter', unit: 'g', formula: 'cookies * 200 / 24', decimals: 1 },
  ],
}

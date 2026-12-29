import { describe, expect, it } from 'vitest'
import { example, schema, starter } from './config'
import { calculate } from './math'
import { empty, press, workSchema, type Work } from './keypad'

function type(keys: string, work: Work = empty) {
  return [...keys].reduce(press, work)
}

describe('Keypad', () => {
  it.each([
    ['0.1+0.2=', '0.3'], ['2+3*4=', '14'], ['6*/2=', '3'],
    ['1..25*2=', '2.5'], ['5±*4=', '-20'], ['8*±2=', '-16'],
    ['200+15%=', '230'], ['100-30%=', '70'], ['200*15%=', '30'],
    ['7-2=*4=', '20'], ['5+3=6=', '6'],
  ])('computes %s', (keys, expected) => {
    expect(type(keys).entry).toBe(expected)
  })

  it('corrects entries and operators and recovers from errors', () => {
    const work = press(type('8+23'), 'Backspace')
    expect(type('=', work).entry).toBe('10')
    expect(press(type('3+2/'), 'Backspace').entry).toBe('2')
    const error = type('9/0=')
    expect(error.error).toContain('zero')
    expect(type('3=', error).entry).toBe('3')
  })

  it('keeps the latest twenty results, including when AC starts a new calculation', () => {
    const work = press(type('1='.repeat(21) + '8='), 'AC')
    expect(work.entry).toBe('0')
    expect(work.history).toHaveLength(20)
    expect(work.history[0].value).toBe('8')
    expect(workSchema.parse(work)).toEqual(work)
  })
})

describe('Formula copies', () => {
  it('scales the sample recipe to 12 cookies', () => {
    const values = new Map([['cookies', 12]])
    expect(example.results.map(result => calculate(result.formula, values))).toEqual([150, 50, 100])
  })

  it('groups named inputs with decimal constants', () => {
    const values = new Map([['width', 6], ['height', 4]])
    expect(calculate('(width * height - .5) / 2', values)).toBe(11.75)
    expect(() => calculate('1 / (height - 4)', values)).toThrow('zero')
  })

  it.each(['', 'unknown', 'cookies +', '(3', '4)', '4 5', '1 / 0', '1e999', '3 ** 2',
    'constructor', 'cookies.value', 'alert(1)', 'cookies; 1', 'cookies = 2', '0xdead', '1'.repeat(161),
  ])('rejects invalid or unsafe expressions such as %s', formula => {
    const results = [{ ...example.results[0], formula }]
    expect(schema.safeParse({ ...example, results }).success).toBe(false)
  })

  it('requires defined, distinct fields and valid defaults', () => {
    const field = example.inputs[0]
    for (const config of [
      { ...example, inputs: [] }, { ...example, results: [] },
      { ...example, inputs: [field, field] },
      { ...example, results: [{ ...example.results[0], id: field.id }] },
      { ...example, inputs: [{ ...field, min: 25 }] },
      { ...example, inputs: [{ ...field, step: 0 }] },
      { ...example, theme: { ...example.theme, accent: 'red' } },
      { ...starter, inputs: [field] },
    ]) expect(schema.safeParse(config).success).toBe(false)
  })
})

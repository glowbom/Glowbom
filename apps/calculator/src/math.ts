// The only names in a formula are keys in the supplied map.
export function calculate(formula: string, inputs: ReadonlyMap<string, number> = new Map()) {
  if (formula.length > 256) throw new Error('Use a shorter calculation.')
  const tokens = formula.match(/(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?|[a-z][a-z0-9_]*|\S/g) ?? []
  let at = 0
  function take(symbol: string) {
    if (tokens[at] !== symbol) return false
    at++
    return true
  }
  function atom(): number {
    if (take('-')) return -atom()
    if (take('(')) {
      const group = sum()
      if (!take(')')) throw new Error('Missing closing parenthesis.')
      return group
    }
    const token = tokens[at++]
    if (inputs.has(token)) return inputs.get(token)!
    if (token && /^(?:\d|\.\d)/.test(token)) return finite(Number(token))
    throw new Error('Use a number or a defined input.')
  }
  function product() {
    let value = atom()
    while (true) {
      if (take('*')) value = finite(value * atom())
      else if (take('/')) {
        const divisor = atom()
        if (divisor === 0) throw new Error('Cannot divide by zero.')
        value = finite(value / divisor)
      } else return value
    }
  }
  function sum() {
    let value = product()
    while (true) {
      if (take('+')) value = finite(value + product())
      else if (take('-')) value = finite(value - product())
      else return value
    }
  }
  const result = sum()
  if (at !== tokens.length) throw new Error('Check the operators and parentheses.')
  return finite(result)
}

function finite(value: number) {
  if (!Number.isFinite(value)) throw new Error('Try smaller numbers.')
  return value
}

export const tidy = (value: number) => String(Number(finite(value).toPrecision(12)))

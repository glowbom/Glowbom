import { z } from 'zod'
import { Minus, Plus } from 'lucide-react'
import { useWork, type Session } from './useWork'
import { calculate, tidy } from './math'
import type { Config } from './config'

const savedInputs = z.array(z.string().max(100)).max(8)

export function Formula({ config, ...session }: Session & { config: Config }) {
  const { inputs, results } = config
  const [entries, set, unsaved] = useWork(session, savedInputs, inputs.map(field => String(field.initial)))
  const values = new Map<string, number>()
  const errors = inputs.map(({ id, initial, min, max }, index) => {
    const raw = entries[index] ?? String(initial)
    const value = Number(raw)
    if (!raw || !Number.isFinite(value) || value < min || value > max) return `Enter a number from ${min} to ${max}.`
    values.set(id, value)
  })
  const valid = values.size === inputs.length
  const update = (index: number, next: string) => set(previous =>
    inputs.map((field, i) => i === index ? next : previous[i] ?? String(field.initial)))
  return <>
    <div className="calc-columns">
      <div className="calc-form">
        {config.illustration === 'cookies' && <Shortbread />}
        {inputs.map(({ id, label, unit, initial, min, max, step }, index) => {
          const value = values.get(id)
          const adjust = (by: number) => update(index, tidy(Math.min(max, Math.max(min, (value ?? initial) + by))))
          return <div className="calc-field" key={id}>
            <label htmlFor={'input-' + id}>{label}{unit && <span> ({unit})</span>}</label>
            <div className="calc-step">
              <button type="button" aria-label={'Decrease ' + label} disabled={value === min}
                onClick={() => adjust(-step)}><Minus aria-hidden="true" /></button>
              <input id={'input-' + id} type="number" inputMode="decimal" min={min} max={max} step="any"
                value={entries[index] ?? initial} onChange={event => update(index, event.target.value)}
                aria-invalid={!!errors[index]} aria-describedby={errors[index] ? 'error-' + id : undefined} />
              <button type="button" aria-label={'Increase ' + label} disabled={value === max}
                onClick={() => adjust(step)}><Plus aria-hidden="true" /></button>
            </div>
            {errors[index] && <p role="alert" id={'error-' + id}>{errors[index]}</p>}
          </div>
        })}
      </div>
      <section className="calc-results" aria-label={config.resultsTitle}>
        <h2>{config.resultsTitle}</h2>
        <dl aria-live="polite" aria-atomic="true">
          {results.map(({ id, label, unit, formula, decimals }) => {
            let amount = '…'
            if (valid) {
              try {
                amount = String(Number(calculate(formula, values).toFixed(decimals)))
              } catch (error) {
                amount = error instanceof Error ? error.message : 'Check the numbers.'
              }
            }
            return <div key={id}>
              <dt>{label}</dt>
              <dd data-result={id}>{amount}{valid && Number.isFinite(Number(amount)) && unit && <small> {unit}</small>}</dd>
            </div>
          })}
        </dl>
        {config.description && <p className="calc-description">{config.description}</p>}
      </section>
    </div>
    {unsaved && <p role="status">This version can’t save changes. Copy your numbers before leaving.</p>}
  </>
}

function Shortbread() {
  return <svg className="calc-art" aria-hidden="true" viewBox="0 0 260 148">
    <ellipse cx="129" cy="120" rx="104" ry="17" fill="#a74721" opacity=".15" />
    <ellipse cx="127" cy="110" rx="113" ry="25" fill="#b24e33" />
    <ellipse cx="127" cy="105" rx="115" ry="24" fill="#fffaf0" stroke="#b24e33" strokeWidth="3" />
    <ellipse cx="127" cy="106" rx="96" ry="16" fill="#f7c4a1" />
    {['translate(91 81) rotate(-14)', 'translate(156 72) rotate(17)', 'translate(139 85) rotate(7)'].map(transform =>
      <g key={transform} transform={transform}>
        <rect x="-48" y="-23" width="96" height="55" rx="12" fill="#d67c37" stroke="#893518" strokeWidth="2" />
        <rect x="-48" y="-34" width="96" height="53" rx="12" fill="#ffc56f" stroke="#893518" strokeWidth="2" />
        <rect x="-41" y="-28" width="82" height="41" rx="8" fill="#ffda92" stroke="#db8737" strokeWidth="2" strokeDasharray="4 3" />
        {[-30,-15,0,15,30].map(x => <path key={x} d={`M${x} -16v2m0 14v2`} stroke="#a1511a" strokeWidth="5" strokeLinecap="round" />)}
      </g>)}
    <path d="M110 31q-7-6 0-12t0-12m12 21q-5-4 0-8t0-8" stroke="currentColor" strokeWidth="3" fill="none" strokeLinecap="round" />
    <path d="m29 38 4-13 4 13 12 4-12 4-4 13-4-13-12-4zm187-10 3-9 3 9 8 3-8 3-3 9-3-9-8-3z" fill="#ea8732" />
    <path d="m203 104 6 4-9 1zm-5 11 3 2-5 1zm-134-9 6 6-10 1z" fill="#cc6e26" />
  </svg>
}

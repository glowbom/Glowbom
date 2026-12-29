import { useEffect, useRef, type CSSProperties, type ReactNode } from 'react'
import { Calculator, Cookie, Delete, History } from 'lucide-react'
import { display, empty, press, symbols, workSchema } from './keypad'
import { useWork, type Session } from './useWork'
import { Formula } from './Formula'
import type { Config } from './config'
import './styles.css'

type Props = Session & { config: Config, customize: ReactNode }

function foreground(color: string) {
  const [r, g, b] = [1, 3, 5].map(index => {
    const channel = parseInt(color.slice(index, index + 2), 16) / 255
    return channel <= .04045 ? channel / 12.92 : ((channel + .055) / 1.055) ** 2.4
  })
  return .2126 * r + .7152 * g + .0722 * b > .179 ? '#000' : '#fff'
}

export default function App({ config, customize, ...session }: Props) {
  const { theme } = config
  const Icon = config.illustration === 'cookies' ? Cookie : Calculator
  return <div className="calculator" data-mode={config.mode} data-palette={theme.palette}
    data-appearance={theme.appearance} data-font={theme.font} data-shape={theme.shape}
    data-layout={theme.layout} data-art={config.illustration}
    style={{ '--key': theme.accent, '--key-ink': foreground(theme.accent) } as CSSProperties}>
    <section className="calc-body">
      <div className="calc-bar">
        <div className="calc-name">
          {config.logo ? <img className="remix-logo" src={config.logo} alt=""/> : <span className="calc-icon"><Icon aria-hidden="true" size={23} /></span>}
          <h1>{config.title}</h1>
        </div>
        {customize}
      </div>
      {config.mode === 'standard'
        ? <Standard config={config} {...session} />
        : <Formula config={config} {...session} />}
    </section>
  </div>
}

const keys = ['AC', '±', '%', '/', '7', '8', '9', '*', '4', '5', '6', '-', '1', '2', '3', '+', '0', '.', 'Backspace', '=']
const names: Record<string, string> = {
  AC: 'AC, clear calculation', '±': 'Change sign', '%': 'Percent', '/': 'Divide', '*': 'Multiply',
  '-': 'Subtract', '+': 'Add', '.': 'Decimal point', Backspace: 'Backspace', '=': 'Equals',
}

function Standard({ config, ...session }: Omit<Props, 'customize'>) {
  const [work, set, unsaved] = useWork(session, workSchema, empty)
  const { entry, past, finished, error, history } = work
  const pad = useRef<HTMLDivElement>(null)
  useEffect(() => {
    function handle(event: KeyboardEvent) {
      if (event.ctrlKey || event.metaKey || event.altKey || event.defaultPrevented || event.isComposing) return
      const target = event.target as HTMLElement
      if (target !== document.body && !pad.current?.contains(target)) return
      if (document.querySelector('dialog[open]')) return
      if (event.key === 'Enter' && target.closest('button')) return
      const key = event.key === 'Enter' ? '=' : ['Escape', 'Delete'].includes(event.key) ? 'AC' : event.key
      if (!keys.includes(key)) return
      event.preventDefault()
      if (target.closest('button')) pad.current?.focus({ preventScroll: true })
      set(previous => press(previous, key))
    }
    document.addEventListener('keydown', handle)
    return () => document.removeEventListener('keydown', handle)
  }, [set])

  const current = entry || past.trim().split(' ').at(-2) || '0'
  return <>
    {config.description && <p className="calc-description">{config.description}</p>}
    <div className="calc-columns">
      <div className="calc-pad" ref={pad} tabIndex={-1}>
        <div className="calc-screen">
          <div className="calc-expression">{display(finished ? finished + ' =' : past)}</div>
          <output aria-label="Display" data-display data-size={current.length > 12 ? 'small' : current.length > 8 ? 'medium' : 'large'}>
            {display(current)}
          </output>
          {error && <p role="alert">{error}</p>}
        </div>
        <div className="calc-keys">
          {keys.map((key, i) => <button type="button" key={key} data-key={key}
            aria-label={names[key] ?? key} className={i % 4 === 3 ? 'operator' : i < 3 ? 'control' : ''}
            onClick={() => set(previous => press(previous, key))}>
            {key === 'Backspace' ? <Delete aria-hidden="true" /> : symbols[key] ?? key}
          </button>)}
        </div>
      </div>
      <section className="calc-log" aria-label={config.resultsTitle}>
        <h2><History size={21} aria-hidden="true" />{config.resultsTitle}</h2>
        {history.length === 0
          ? <p>Press = to save a result here.</p>
          : <>
            <p>Choose a result to use it again.</p>
            <ol>{history.map(({ expression, value }, i) => <li key={i}>
              <button type="button" onClick={() => {
                set({ ...empty, entry: value, finished: expression, history })
                pad.current?.focus()
              }}>
                <span>{display(expression)} =</span><strong>{display(value)}</strong>
              </button>
            </li>)}</ol>
          </>}
      </section>
    </div>
    {unsaved && <p role="status">This version can’t save changes. Copy your results before leaving.</p>}
  </>
}

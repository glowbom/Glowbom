import { useEffect, useLayoutEffect, useRef, useState, type FormEvent, type ReactNode } from 'react'
import {
  ArrowLeft, ArrowRight, BookOpen, BriefcaseBusiness, CalendarDays, Camera, Check, ChevronRight,
  ChevronsUp, CircleAlert, CodeXml, Coins, History, Layers, Maximize, Menu, Minimize, Mouse,
  Pause, PhoneCall, Play, RotateCcw, Settings, Server, Sparkles, Store, TrendingUp,
  Trophy, Volume2, VolumeX, X, type LucideIcon,
} from 'lucide-react'
import { choose, decide, dilemma, newCompany, offers, valuation, weeklyNet, type Action, type Company, type Offer } from './company'
import { Logo } from './Logo'
import { newId, readSaves, writeSave, type Save } from './storage'
import { clickKeys } from './sound'
import { createStage, type Shot, type View } from './world/stage'

type Panel = 'setup' | 'help' | 'load' | 'settings' | 'log' | 'pause'
const icons: Record<Action, LucideIcon> = { build: CodeXml, pitch: PhoneCall, scale: Server, work: BriefcaseBusiness }
const cameras = ['office', 'desk', 'side'] as const
const cameraNames = ['Office', 'Desk', 'Profile']
const displayWeek = (c: Company) => c.status === 'playing' ? c.week : c.week - 1
const count = (n: number) => n.toLocaleString('en-US')
const compact = new Intl.NumberFormat('en-US', { notation: 'compact', maximumFractionDigits: 2 })
const money = (n: number) => '$' + (n >= 100000 ? compact.format(n) : count(n))
const signed = (n: number) => (n < 0 ? '−' : '+') + '$' + count(Math.abs(n))

function IconButton({ label, icon: Icon, onClick }: { label: string, icon: LucideIcon, onClick: () => void }) {
  return <button className="icon" aria-label={label} title={label} onClick={onClick}><Icon aria-hidden size={22} /></button>
}

function Modal({ title, icon: Icon, children, close, scene }: {
  title: string, icon: LucideIcon, children: ReactNode, close?: () => void, scene?: string
}) {
  const ref = useRef<HTMLDialogElement>(null)
  useLayoutEffect(() => {
    const dialog = ref.current!
    dialog.showModal()
    return () => dialog.close()
  }, [])
  return <dialog className={scene} ref={ref} aria-labelledby="dialog-title" onCancel={e => { e.preventDefault(); close?.() }}>
    <header><span className="medal"><Icon aria-hidden /></span><h2 id="dialog-title">{title}</h2>
      {close && <IconButton icon={X} label="Close" onClick={close}/>}
    </header>
    {children}
  </dialog>
}

function Setup({ start }: {start: (company: Company) => void}) {
  function submit(e: FormEvent<HTMLFormElement>) {
    e.preventDefault()
    const data = new FormData(e.currentTarget)
    start(newCompany(String(data.get('founder')), String(data.get('name'))))
  }
  return <form onSubmit={submit}>
    <p>One desk in San Francisco, $2,000 in savings and a prototype for a pickup app. A local bakery wants a demo.</p>
    <label>Founder name<input name="founder" defaultValue="Alex" autoComplete="off" required pattern=".*\S.*" maxLength={22} onFocus={e => e.target.select()}/></label>
    <label>Company name<input name="name" defaultValue="PickUp" autoComplete="off" required pattern=".*\S.*" maxLength={25} onFocus={e => e.target.select()}/></label>
    <button className="primary wide">Create company <ArrowRight /></button>
  </form>
}

function Guide() {
  return <div className="help">
    <p>Grow your pickup app to <strong>200,000 paying shops</strong>. Each shop adds $5,000 to your valuation. At $1 billion, you win.</p>
    <ul>
      <li><PhoneCall/> <span><b>Pitch shops</b> to get your first bakery and bring in more customers. After the bakery, every fourth week brings 50% more leads.</span></li>
      <li><CodeXml/> <span><b>Build product</b> to attract more shops with each pitch.</span></li>
      <li><Server/> <span><b>Add servers</b> when you run out of space.</span></li>
      <li><BriefcaseBusiness/> <span><b>Freelance</b> for cash while you grow.</span></li>
    </ul>
    <p>Each action takes one week. You earn $10 per shop and pay $250 in bills each week. At $0 cash, the company closes.</p>
    <p className="muted">Click a desk item or press 1–4 to preview an action. Drag to orbit, scroll to zoom, or press C to switch cameras. Esc opens the menu.</p>
  </div>
}

function Ledger({ company: c }: {company: Company}) {
  const rows = [
    ['Founder', c.founder], ['Cash', '$' + count(c.cash)], ['Weekly subscriptions', '$' + count(c.customers * 10)],
    ['Weekly bills', '−$250'], ['Weekly net', signed(weeklyNet(c))],
    ['Shops hosted', count(c.customers) + ' / ' + count(c.capacity)],
    ['Product level', c.product], ['Valuation', '$' + count(valuation(c))],
  ]
  return <>
    <h3>{c.name} · Week {displayWeek(c)}</h3>
    <dl>{rows.map(([name, value]) => <div key={name}><dt>{name}</dt><dd>{value}</dd></div>)}</dl>
    <h3>Activity</h3>
    <ol className="events">{c.history.length ? c.history.map((line, i) => <li key={i}>{line}</li>) :
      <li>{c.founder} started {c.name} with $2,000.</li>}</ol>
  </>
}

function Stats({ c, open }: { c: Company, open: () => void }) {
  return <button className="stats glass" onClick={open} title="Open company log">
    <span className="company"><CalendarDays/><span><small>{c.name}</small>Week {c.week}</span></span>
    <span><Coins/><span><small>Cash</small>{money(c.cash)}</span></span>
    <span><Store/><span><small>Shops</small>{compact.format(c.customers)}<em> / {compact.format(c.capacity)}</em></span></span>
    <span><Layers/><span><small>Product</small>Lv. {c.product}</span></span>
    <span><TrendingUp/><span><small>Valuation</small>{money(valuation(c))}<em> / $1B</em></span></span>
    <History className="stats-arrow"/>
  </button>
}

function ActionButton({ offer, index, select }: {offer: Offer, index: number, select: () => void}) {
  const Icon = icons[offer.id]
  return <button className={'action glass ' + offer.id} onClick={select}>
    <span className="medal"><Icon/></span>
    <span><b>{offer.title}</b><small>{offer.disabled ? (offer.id === 'pitch' ? 'Servers full' : 'At capacity') : offer.effect}</small></span>
    <kbd>{index + 1}</kbd>
  </button>
}

function Preview({ offer, c, back, execute }: {offer: Offer, c: Company, back: () => void, execute: () => void}) {
  const Icon = icons[offer.id]
  const fatal = c.cash + offer.net <= 0
  return <section className={'preview glass ' + offer.id} aria-live="polite">
    <header><span className="medal"><Icon/></span><h2>{offer.title}</h2><IconButton label="Close preview" icon={X} onClick={back}/></header>
    <p>{offer.disabled || offer.detail}</p>
    {!offer.disabled && <>
      <div className="numbers"><b>{offer.effect}</b><span>{signed(offer.net)} after bills</span></div>
      {fatal && <p className="danger"><CircleAlert size={19}/> This will close your company.</p>}
    </>}
    <div className="buttons">
      <button onClick={back} className="secondary"><ArrowLeft size={18}/> Back</button>
      {!offer.disabled && <button onClick={execute} className="primary" autoFocus>{fatal ? 'Close company' : 'Spend week'} <ArrowRight size={20}/></button>}
    </div>
  </section>
}

export default function App() {
  const canvas = useRef<HTMLCanvasElement>(null)
  const stage = useRef<ReturnType<typeof createStage> | null>(null)
  const [noGraphics, setNoGraphics] = useState(false)
  const [saves, setSaves] = useState<Save[]>(readSaves)
  const temporary = useRef(new Map<string, Save>())
  const [session, setSession] = useState<Save>()
  const [saved, setSaved] = useState(true)
  const [panel, setPanel] = useState<Panel>()
  const [action, setAction] = useState<Action>()
  const [camera, setCamera] = useState(0)
  const [motion, setMotion] = useState(() => !matchMedia('(prefers-reduced-motion: reduce)').matches)
  const [sound, setSound] = useState(true)
  const [full, setFull] = useState(false)
  const [working, setWorking] = useState(false)
  const c = session?.company
  const event = c && dilemma(c)
  const choices = c ? offers(c) : []
  const current = choices.find(o => o.id === action)
  const playing = c?.status === 'playing' && !working && !event && !panel

  function save(company: Company, id = session?.id ?? newId()) {
    const game = { id, company }
    setSession(game)
    setSaves(prev => [game, ...prev.filter(s => s.id !== id)])
    const persisted = writeSave(game)
    if (persisted) temporary.current.delete(id)
    else temporary.current.set(id, game)
    setSaved(persisted)
  }
  useEffect(() => {
    function refreshList() {
      const pending = temporary.current
      setSaves([...pending.values(), ...readSaves().filter(s => !pending.has(s.id))])
    }
    window.addEventListener('storage', refreshList)
    return () => window.removeEventListener('storage', refreshList)
  }, [])
  function start(company: Company) {
    save(company, newId())
    setCamera(0)
    setPanel(undefined)
  }
  function home() {
    setPanel(undefined)
    setSession(undefined)
    setAction(undefined)
    setCamera(0)
  }
  function execute() {
    if (!action || !c || !playing || current?.disabled) return
    if (sound) clickKeys(true)
    save(choose(c, action))
    if (motion) setWorking(true)
    else setAction(undefined)
  }
  useEffect(() => {
    if (!working) return
    const timer = setTimeout(() => {setAction(undefined); setWorking(false)}, 840)
    return () => clearTimeout(timer)
  }, [working])

  function closePanel() {
    setPanel(c && (panel === 'settings' || panel === 'help') ? 'pause' : undefined)
  }
  function nextCamera() { setCamera(i => (i + 1) % cameras.length) }
  const shot: Shot = !c ? 'title' : action || (event ? 'story' : c.status !== 'playing' ? c.status : cameras[camera])
  const view = useRef<View>({ shot, reduced: !motion, interactive: false, onPick: setAction })
  useLayoutEffect(() => {
    view.current = { shot, reduced: !motion, company: c, interactive: !!playing && !action, onPick: setAction }
  })
  useEffect(() => {
    try {
      stage.current = createStage(canvas.current!, () => view.current)
    } catch (error) {
      console.error(error)
      setNoGraphics(true)
    }
    const resized = () => setFull(!!document.fullscreenElement)
    document.addEventListener('fullscreenchange', resized)
    return () => {
      stage.current?.dispose()
      document.removeEventListener('fullscreenchange', resized)
    }
  }, [])
  useEffect(() => {
    function keys(e: KeyboardEvent) {
      if (panel || event || working || e.repeat || e.metaKey || e.altKey || e.ctrlKey) return
      if (e.key === 'Escape' && playing) {
        if (action) setAction(undefined)
        else setPanel('pause')
      } else if (playing && choices[Number(e.key) - 1]) {
        setAction(choices[Number(e.key) - 1].id)
      } else if (playing && !action && e.key.toLowerCase() === 'c') nextCamera()
    }
    window.addEventListener('keydown', keys)
    return () => window.removeEventListener('keydown', keys)
  })

  const soundButton = <IconButton icon={sound ? Volume2 : VolumeX} label={sound ? 'Mute sound' : 'Enable sound'} onClick={() => setSound(!sound)}/>
  const fullButton = document.fullscreenEnabled && <IconButton icon={full ? Minimize : Maximize} label={full ? 'Exit fullscreen' : 'Fullscreen'}
    onClick={() => { void (full ? document.exitFullscreen() : document.documentElement.requestFullscreen()).catch(() => {}) }}/>
  const newGame = <button className={saves.length ? 'secondary' : 'primary'} onClick={() => setPanel('setup')}>
    {saves.length ? <Sparkles/> : <Play fill="currentColor"/>} New Game</button>

  return <main className={(c ? 'game' : 'landing') + (motion ? '' : ' still')} onClickCapture={e => {
    if (sound && (e.target as Element).closest('button')) clickKeys()
  }}>
    <canvas ref={canvas} role="img" aria-label="Solo founder working at a desk overlooking San Francisco Bay. Drag to orbit the 3D office."/>
    <div className="shade" />
    {!c ? <>
      <nav className="tools">{soundButton}<IconButton label="Settings" icon={Settings} onClick={() => setPanel('settings')}/>{fullButton}</nav>
      <div className="title-menu">
        <Logo />
        <p className="tagline">One founder. One billion-dollar dream.</p>
        <div className="menu-options">
          {saves.length > 0 && <button className="primary" onClick={() => setPanel('load')}><Play fill="currentColor"/> Continue</button>}
          {newGame}
          <button className="secondary" onClick={() => setPanel('help')}><BookOpen/>How to Play</button>
        </div>
      </div>
      {!noGraphics && <div className="orbit-hint"><Mouse size={19}/> Drag to look around</div>}
    </> : (working || (!event && c.status === 'playing')) && <>
      <div className="hud">
        <Stats c={c} open={() => setPanel('log')}/>
        <nav className="tools">{soundButton}{fullButton}<IconButton label="Game menu" icon={Menu} onClick={() => setPanel('pause')}/></nav>
      </div>
      {!action && !noGraphics && <div className="camera">
        <IconButton label={'Switch camera · ' + cameraNames[camera]} icon={Camera} onClick={nextCamera}/>
        <IconButton label="Reset view" icon={RotateCcw} onClick={() => stage.current?.reset()}/>
      </div>}
      <div className="bottom">
        {!saved && <div role="alert" className="danger">Storage unavailable. This run will only last until you reload.</div>}
        {working ? <span className="working glass">Week {c.week - 1} <ChevronsUp /></span> :
          current ? <Preview key={action} c={c} offer={current} execute={execute} back={() => setAction(undefined)}/> :
          c.status === 'playing' && !event && <>
            <div className="message" role="status" key={c.history[0]}>
              {c.customers > 0 && c.week % 4 === 0 && <strong>Market week · </strong>}
              {c.history[0] || 'Pitch the bakery to land your first paying shop.'}
            </div>
            <div className="actions">{choices.map((o, i) =>
              <ActionButton key={o.id} offer={o} index={i} select={() => setAction(o.id)}/>)}</div>
          </>}
      </div>
    </>}
    {noGraphics && <span className="fallback">3D unavailable. Enable WebGL 2 to see the office.</span>}
    {panel === 'setup' && <Modal title="Start a company" icon={Sparkles} close={closePanel}><Setup start={start}/></Modal>}
    {panel === 'help' && <Modal title="How to Play" icon={BookOpen} close={closePanel}><Guide/></Modal>}
    {panel === 'load' && <Modal title="Your companies" icon={BriefcaseBusiness} close={closePanel}>
      <div className="options">{saves.map(s => <button className="entry" key={s.id}
        onClick={() => { setSession(s); setPanel(undefined); setSaved(!temporary.current.has(s.id)) }}>
        <span><b>{s.company.name}</b><small>{s.company.founder} · Week {displayWeek(s.company)} · {money(valuation(s.company))}
          {s.company.status === 'lost' ? ' · Closed' : s.company.status === 'won' ? ' · Unicorn' : ''}</small></span><ChevronRight/>
      </button>)}</div>
    </Modal>}
    {panel === 'settings' && <Modal title="Settings" icon={Settings} close={closePanel}>
      <div className="options">
        <button className="entry" aria-pressed={sound} onClick={() => setSound(!sound)}>Sound effects <span>{sound ? 'On' : 'Off'}</span></button>
        <button className="entry" aria-pressed={motion} onClick={() => setMotion(!motion)}>Motion <span>{motion ? 'On' : 'Off'}</span></button>
        <button className="entry" onClick={() => {stage.current?.reset(); closePanel()}}>Reset camera <RotateCcw/></button>
      </div>
    </Modal>}
    {panel === 'pause' && <Modal title="Game menu" icon={Pause} close={closePanel}>
      <div className="options">
        <button className="primary" onClick={closePanel}><Play size={18} fill="currentColor"/> Resume</button>
        <button className="secondary" onClick={() => setPanel('help')}><BookOpen/>How to Play</button>
        <button className="secondary" onClick={() => setPanel('settings')}><Settings/>Settings</button>
        <button className="secondary" onClick={home}><ArrowLeft/>Main menu</button>
      </div>
      <p className="save-note">{saved ? <><Check size={16}/> Saved on this device</> : 'This run is in memory only.'}</p>
    </Modal>}
    {panel === 'log' && c && <Modal title="Company log" icon={History} close={closePanel}><Ledger company={c}/></Modal>}
    {!panel && !working && c && event && <Modal scene="scene right" title={event.title} icon={Sparkles}>
      <p>{event.text}</p>
      <div className="options">{event.options.map((o, i) => <button className="entry" key={o.title} onClick={() => save(decide(c, i))}>
        <span><b>{o.title}</b><small>{o.effect}</small></span><ChevronRight/>
      </button>)}</div>
      <p className="save-note">This decision takes no extra time.</p>
    </Modal>}
    {!panel && !working && c && c.status !== 'playing' && <Modal scene="scene left" title={c.status === 'won' ? 'Unicorn!' : 'Out of cash'} icon={c.status === 'won' ? Trophy : Coins}>
      <p>{c.status === 'won' ? `${c.founder} built ${c.name} into a $1 billion company in ${c.week - 1} weeks. All 200,000 shops still have the founder’s direct number.`
        : `${c.name} closed after ${c.week - 1} weeks. Next time, take a freelance job before the bills use up your cash.`}</p>
      <div className="options"><button className="primary" onClick={home}><ArrowLeft/> Main menu</button>
        <button className="secondary" onClick={() => setPanel('log')}><History/>Company log</button></div>
    </Modal>}
  </main>
}

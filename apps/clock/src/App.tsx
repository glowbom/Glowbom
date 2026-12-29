import { useEffect, useMemo, useRef, useState, type CSSProperties, type ReactNode } from "react";
import { Bell, BellOff, Check, Clock3, Coffee, Focus, Globe2, Pause, Pencil, Play, RotateCcw, Timer as TimerIcon } from "lucide-react";
import type { Config } from "./config";
import { asFields, asSeconds, buttonColor, cityFormatter, cityTime, countdown, phase, ready, shortDuration, timeLeft, toggle, wallTime, type Duration, type Timer } from "./clock";
import { useTimer } from "./storage";
import "./styles.css";

type Props = {config:Config; versionId:string; preview:boolean; customize:ReactNode; editCities:()=>void};
const labels = {hours:"Hours",minutes:"Minutes",seconds:"Seconds"};

function DurationDialog({draft,edit,close,apply}:{
  draft:Duration;edit:(value:Duration)=>void;close:()=>void;apply:(value:number)=>void;
}) {
  const dialog = useRef<HTMLDialogElement>(null);
  useEffect(() => { dialog.current?.showModal(); },[]);
  const value = asSeconds(draft);
  return <dialog ref={dialog} className="sheet" aria-labelledby="duration-title" onCancel={close}>
    <form onSubmit={e => {e.preventDefault(); if (value) apply(value);}}>
      <h2 id="duration-title">Custom duration</h2>
      <div className="duration">{(Object.keys(labels) as (keyof Duration)[]).map(key =>
        <label key={key}>{labels[key]}
          <input inputMode="numeric" maxLength={2} autoComplete="off" value={draft[key]}
            onFocus={e => e.target.select()} onChange={e => {
              if (/^\d{0,2}$/.test(e.target.value)) edit({...draft,[key]:e.target.value});
            }}/>
        </label>)}</div>
      <p>{value ? shortDuration(value) : "Use 0 to 23 hours and 0 to 59 minutes or seconds. Set at least one second."}</p>
      <footer><button type="button" onClick={close}>Cancel</button>
        <button className="primary" disabled={!value}>Set timer</button></footer>
    </form>
  </dialog>;
}

function useChime(timer: Timer, done: boolean) {
  const audio = useRef<AudioContext | null>(null);
  const [failed,setFailed] = useState(false);
  function enable() {
    try {
      audio.current ??= new AudioContext();
      void audio.current.resume().then(() => setFailed(false),() => setFailed(true));
    } catch { setFailed(true); }
  }
  useEffect(() => () => { void audio.current?.close(); },[]);
  useEffect(() => {
    const ctx = audio.current;
    if (!done || !ctx || !timer.sound) return;
    if (ctx.state !== "running") { setFailed(true); return; }
    // A single, short bell tone. Only enable audio after a user gesture.
    const tone = ctx.createOscillator();
    const volume = ctx.createGain();
    const t = ctx.currentTime;
    tone.frequency.value = 760;
    volume.gain.setValueAtTime(0,t);
    volume.gain.linearRampToValueAtTime(.13,t+.015);
    volume.gain.exponentialRampToValueAtTime(.0001,t+1);
    tone.connect(volume).connect(ctx.destination);
    tone.start(t);
    tone.stop(t+1.03);
  },[done]);
  return {enable,failed};
}

function Dial({timer,now}:{timer:Timer;now:number}) {
  const left = timeLeft(timer,now);
  const status = phase(timer,now);
  const fill = left / (timer.seconds*1000);
  const angle = fill*2*Math.PI;
  return <div className="dial">
    <svg viewBox="0 0 240 240" aria-hidden="true">
      <circle cx="120" cy="120" r="108" fill="none" stroke="var(--rule)" strokeWidth="8"/>
      <circle cx="120" cy="120" r="108" fill="none" stroke="var(--ring)" strokeWidth="8"
        strokeDasharray={fill*678.59+" 679"} strokeLinecap="round" transform="rotate(-90 120 120)"/>
      <circle cx={120+108*Math.sin(angle)} cy={120-108*Math.cos(angle)} r="5" fill="var(--paper)" stroke="var(--ring)" strokeWidth="3"/>
      {Array.from({length:60},(_,i) => <line key={i} x1="120" y1="24" x2="120" y2={i%5===0 ? 32 : 27}
        stroke="var(--muted)" opacity={i%5===0 ? .78 : .45} strokeWidth={i%5===0 ? 2 : 1.5} transform={"rotate("+i*6+" 120 120)"}/>)}
    </svg>
    <div role="timer" aria-label="Time remaining" data-timer="" data-long={left>3599000}>{countdown(left)}</div>
    <span className="status" role="status">{status}</span>
  </div>;
}

function SmallClock({hour,minute}:{hour:number;minute:number}) {
  return <svg className="analog" viewBox="0 0 48 48" aria-hidden="true" data-day={hour>=6 && hour<18}>
    <circle cx="24" cy="24" r="22" fill="var(--face)"/>
    <path d="M24 6v2m0 32v2M6 24h2m32 0h2" stroke="currentColor" strokeWidth="1.8" opacity=".75"/>
    <path d="M24 24V14" stroke="currentColor" strokeWidth="3" strokeLinecap="round" transform={"rotate("+(hour*30+minute/2)+" 24 24)"}/>
    <path d="M24 24V10" stroke="currentColor" strokeWidth="2.3" strokeLinecap="round" transform={"rotate("+minute*6+" 24 24)"}/>
    <circle cx="24" cy="24" r="2.4" fill="var(--pin)"/>
  </svg>;
}

function Horizon({day}:{day:boolean}) {
  return <svg className="horizon" viewBox="0 0 450 158" aria-hidden="true" preserveAspectRatio="xMaxYMax slice">
    {!day && <path d="M302 15h1m-40 27h1m69 21h1m71-24h1m-83-15h1m42 0h1m59 30h1m-136 7h1m26-10h1" stroke="white" strokeWidth="2.3" strokeLinecap="round"/>}
    <circle cx="360" cy="52" r="48" fill="#fff" opacity=".09"/>
    <circle cx="360" cy="52" r="36" fill="#fff" opacity=".15"/>
    <circle cx="360" cy="52" r="26" fill={day ? "#ffe4aa" : "#f5f1db"}/>
    <path d="M0 110Q90 71 200 90C264 104 281 48 322 72Q346 89 360 82L441 46L450 47V158H0Z" fill="var(--far)"/>
    <path d="M0 141C111 100 156 162 238 111C326 55 322 111 388 87L450 69V158H0Z" fill="var(--near)"/>
    <path d="M195 120h45v-11h12V92h16v29h16V88h7V73h5V55h2v18h5v15h5v38h12v-18h17v-9h10v29h24V87h11V72h18v39h7V78h11V61h15v52h17v45H160Z" fill="#081a30" opacity=".72"/>
    <path d="M252 108h7m31-13h10m-10 6h10m-10 7h10m84-28h7m-7 8h7m31-18h6m-6 7h6m-6 7h6m-6 15h6m-20-13h5m-5 7h5m-81 24h4" stroke="#ffdf9b" strokeWidth="2" opacity=".87"/>
    <path d="M160 142L244 129L304 140L402 115L450 118V158H140Z" fill="#0b1b32" opacity=".91"/>
  </svg>;
}

function TimeText({time,period}:{time:string;period:string}) {
  return <span className="digits">{time}{period && <small> {period}</small>}</span>;
}

function World({config,date,editCities}:{config:Config;date:Date;editCities:()=>void}) {
  const formatters = useMemo(() => config.cities.map(c => cityFormatter(c.zone)),[config.cities]);
  const hour = date.getHours();
  return <section aria-label="World clock" className="world panel">
    <div className="local" data-day={hour>=6 && hour<18}>
      <Horizon day={hour>=6 && hour<18}/>
      <div>Local time</div>
      <TimeText {...wallTime(hour,date.getMinutes(),date.getSeconds(),config)}/>
      <div>{date.toLocaleDateString("en-US",{weekday:"long",month:"short",day:"numeric"})}</div>
    </div>
    <div className="panel-head">
      <h2>World clock</h2>
      <button onClick={editCities}><Pencil/>Edit cities</button>
    </div>
    <ul className="cities">
      {config.cities.map((city,index) => {
        const stamp = cityTime(date,formatters[index],config);
        return <li key={city.name}>
          <SmallClock hour={stamp.hour} minute={stamp.minute}/>
          <div className="city"><strong>{city.name}</strong><small>{stamp.relative} · {stamp.offset}</small></div>
          <TimeText {...stamp}/>
        </li>;
      })}
    </ul>
  </section>;
}

export default function App({config,versionId,preview,customize,editCities}:Props) {
  const {timer,update,warning,invalid,canRetry} = useTimer(config,versionId,preview);
  const [now,setNow] = useState(Date.now);
  const status = phase(timer,now);
  const running = status === "Running";
  const paused = status === "Paused";
  const locked = running || paused;
  const sound = useChime(timer,status === "Time is up");
  const {theme} = config;
  const Icon = {clock:Clock3,globe:Globe2,focus:Focus,coffee:Coffee}[theme.icon];
  const style = {"--action":buttonColor(theme.accent),colorScheme:theme.appearance==="system" ? "light dark" : theme.appearance} as CSSProperties;

  useEffect(() => {
    let id: number;
    function refresh() {
      const time = Date.now();
      setNow(time);
      // Tick at both the next whole second and the timer's next display change.
      const left = timeLeft(timer,time);
      const delay = timer.deadline && left ? Math.min(1000-time%1000,left%1000 || 1000) : 1000-time%1000;
      clearTimeout(id);
      id = window.setTimeout(refresh,delay+5);
    }
    refresh();
    document.addEventListener("visibilitychange",refresh);
    window.addEventListener("pageshow",refresh);
    return () => {
      clearTimeout(id);
      document.removeEventListener("visibilitychange",refresh);
      window.removeEventListener("pageshow",refresh);
    };
  },[timer.deadline]);

  function startOrPause() {
    const time = Date.now();
    setNow(time);
    if (running && !timeLeft(timer,time)) return;
    if (!running && timer.sound) sound.enable();
    update(toggle(timer,time));
  }

  function setSound() {
    if (!timer.sound) sound.enable();
    update({...timer,sound:!timer.sound});
  }

  return <div className="clock" data-layout={theme.layout} data-font={theme.font} data-palette={theme.palette}
    style={style} data-unsaved={warning && !invalid ? "true" : undefined}>
    <div className="wrap">
      <header>
        <h1>{config.logo ? <img className="remix-logo" src={config.logo} alt=""/> : <span><Icon/></span>}{config.title}</h1>
        {customize}
      </header>
      {warning && <div className="notice">
        <p role="alert">{warning}</p>
        {canRetry && <button onClick={() => update(timer)}>Retry save</button>}
      </div>}
      <main>
        {!invalid && <section className="panel timer" aria-label="Countdown timer">
          <div className="panel-head">
            <h2><TimerIcon/>Timer</h2>
            <button aria-label="Timer sound" aria-pressed={timer.sound} onClick={setSound}>
              {timer.sound ? <Bell/> : <BellOff/>}{timer.sound ? "Sound on" : "Sound off"}
            </button>
          </div>
          <Dial timer={timer} now={now}/>
          <div className="timer-actions">
            <button className="primary" onClick={startOrPause}>
              {running ? <Pause/> : <Play/>}
              {running ? "Pause" : paused ? "Resume" : status === "Time is up" ? "Start again" : "Start"}
            </button>
            <button className="reset" onClick={() => update(ready(timer.seconds,timer.preset,timer.sound))}>
              <RotateCcw/>Reset
            </button>
          </div>
          <div className="presets">
            {config.presets.map(({name,seconds},i) => <button key={name} aria-pressed={timer.preset === i}
              disabled={locked} onClick={() => update(ready(seconds,i,timer.sound))}>
              <span>{timer.preset === i && <Check/>}{name}</span><small>{shortDuration(seconds)}</small>
            </button>)}
            <button aria-pressed={timer.preset === null} disabled={locked}
              onClick={() => update({...timer,draft:asFields(timer.seconds)})}>
              <span>{timer.preset === null && <Check/>}Custom</span>
              {timer.preset === null ? <small>{shortDuration(timer.seconds)}</small> : <Pencil/>}
            </button>
          </div>
          {locked && <p className="hint">Reset to change the duration.</p>}
          {timer.sound && <p className="hint">{sound.failed ? "Sound is unavailable. Watch the timer for the finish." : "Keep this tab open and active to hear the bell."}</p>}
        </section>}
        <World date={new Date(now)} config={config} editCities={editCities}/>
      </main>
      {timer.draft && <DurationDialog draft={timer.draft}
        edit={draft => update({...timer,draft})} close={() => update({...timer,draft:null})}
        apply={value => update(ready(value,null,timer.sound))}/>}
    </div>
  </div>;
}

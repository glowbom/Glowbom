import { useEffect, useState, type CSSProperties, type ReactNode } from "react";
import {
  BookOpen, Check, ChevronLeft, ChevronRight, Coffee, Droplet, Dumbbell, Footprints,
  Heart, Leaf, Moon, NotebookPen, Pencil, Plus, RotateCcw, Sun
} from "lucide-react";
import type { Config } from "./config";
import Editor, { Modal } from "./Editor";
import { archive, buttonColor, check, edit, firstDay, itemLimit, localDay, shift, streak, week, type RecordItem } from "./habits";
import { useTracker } from "./storage";
import "./styles.css";

const symbols = {
  walk:Footprints,water:Droplet,book:BookOpen,sun:Sun,heart:Heart,exercise:Dumbbell,
  leaf:Leaf,journal:NotebookPen,moon:Moon,coffee:Coffee,
};
type Props = {config:Config; versionId:string; preview:boolean; customize:ReactNode};
const formatDay = (day:string, format:Intl.DateTimeFormatOptions = {weekday:"short",month:"short",day:"numeric"}) =>
  new Date(day+"T00:00:00Z").toLocaleDateString("en-US",{...format,timeZone:"UTC"});
const count = (n:number) => n+(n === 1 ? " check-in" : " check-ins");
const onDay = (list:RecordItem[],day:string) => list.filter(h => h.checks.includes(day)).length;

function useToday() {
  const [today,setToday] = useState(() => localDay());
  useEffect(() => {
    let timer:number;
    function refresh() {
      const now = new Date();
      setToday(localDay(now));
      const midnight = new Date(now.getFullYear(),now.getMonth(),now.getDate()+1);
      clearTimeout(timer);
      timer = window.setTimeout(refresh,midnight.getTime()-now.getTime()+100);
    }
    refresh();
    document.addEventListener("visibilitychange",refresh);
    window.addEventListener("focus",refresh);
    return () => {
      clearTimeout(timer);
      document.removeEventListener("visibilitychange",refresh);
      window.removeEventListener("focus",refresh);
    };
  },[]);
  return today;
}

function Progress({done,total,message}:{done:number;total:number;message:string}) {
  const all = total > 0 && done === total;
  return <section className="progress" aria-label="Daily progress">
    <svg className="garden" viewBox="0 0 460 194" preserveAspectRatio="xMaxYMax slice" aria-hidden="true">
      <circle cx="380" cy="63" r="31" fill="#ffdf9b"/>
      <path d="M268 149Q378 48 460 34V194H120Z" fill="#f8efbb" opacity=".48"/>
      <path d="M0 104Q90 55 231 131T460 86V194H0Z" fill="#9ccab4" opacity=".83"/>
      <path d="M0 169Q113 194 260 131T460 160V194H0Z" fill="#20443d" opacity=".51"/>
      <path d="M0 162Q95 111 235 174T460 145V194H0Z" fill="#0e322a" opacity=".72"/>
      <g stroke="#112c2c" fill="none" strokeWidth="2" strokeLinecap="round">
        <path d="M322 49q6-3 10 3q1-7 9-8M300 59q5-3 8 1q3-6 8-6"/>
      </g>
      <g fill="#0c3431">
        <path d="M385 196Q437 155 448 92Q414 115 395 170Q405 120 381 103Q372 136 385 196Z"/>
        <path d="M395 196Q445 132 466 140L460 196ZM396 196Q361 150 339 157Q348 189 396 196Z"/>
      </g>
    </svg>
    <div className="ring" aria-hidden="true">
      <svg viewBox="0 0 100 100">
        <circle cx="50" cy="50" r="44" stroke="#ffffff54"/>
        {!!done && <circle cx="50" cy="50" r="44" pathLength="100" stroke="#ccf9be"
          strokeDasharray={100*done/total+" 100"} transform="rotate(-90 50 50)"/>}
      </svg>
      {all ? <Check size={42}/> : <b>{done}/{total}</b>}
    </div>
    <div className="copy">
      <h2 aria-live="polite">{all ? "All done!" : total ? done+" of "+total+" done" : "A fresh start"}</h2>
      <p>{message}</p>
    </div>
  </section>;
}

type WeekProps = {
  today:string; day:string; go:(next:string) => void; list:RecordItem[]; start:Config["weekStart"];
};
function History({today,day,go,list,start}:WeekProps) {
  const days = week(day,start);
  const dates = days.map(date => ({date,value:onDay(list,date)}));
  const label = (date:string) => formatDay(date,{month:"short",day:"numeric"});
  const end = days[6];
  return <section className="history panel" aria-label="Weekly history">
    <div className="row">
      <button aria-label="Previous week" disabled={days[0] <= firstDay} onClick={() => {
        const prev = shift(day,-7);
        go(prev < firstDay ? firstDay : prev);
      }}><ChevronLeft/></button>
      <div className="range">
        <h2>{label(days[0])} – {label(end)}</h2>
        <p>{count(dates.reduce((n,d) => n+d.value,0))}</p>
      </div>
      <button aria-label="Next week" disabled={end >= today} onClick={() => {
        const next = shift(day,7);
        go(next > today ? today : next);
      }}><ChevronRight/></button>
    </div>
    <div className="bars">
      {dates.map(({date,value}) => {
        const future = date > today;
        return <button key={date} aria-label={formatDay(date)+", "+(future ? "upcoming" : count(value))}
          disabled={future || date < firstDay} aria-pressed={day===date} onClick={() => go(date)}>
          <b>{future ? "–" : value}</b>
          <span className="meter" aria-hidden="true"><i style={{height:(value/Math.max(1,list.length))*100+"%"}}/></span>
          <span>{formatDay(date,{weekday:"short"})}</span>
        </button>;
      })}
    </div>
    <p>Choose a day to see or update your check-ins.</p>
  </section>;
}

export default function App({config,versionId,preview,customize}:Props) {
  const {tracker,update,warning,backup,invalid} = useTracker(config,versionId,preview);
  const today = useToday();
  const [view,setView] = useState<string | null>(null);
  const [undo,setUndo] = useState<{item:RecordItem; day:string} | null>(null);
  const day = view && view < today ? view : today;
  const go = (next:string) => setView(next===today ? null : next);
  const list = tracker.habits.filter(item => !item.archived);
  const archived = tracker.habits.filter(item => item.archived);
  const {theme} = config;
  const Icon = symbols[theme.icon];
  const style = {"--action":buttonColor(theme.accent),colorScheme:theme.appearance === "system" ? "light dark" : theme.appearance} as CSSProperties;
  return <div className="habits" data-density={theme.density} data-layout={theme.layout} data-font={theme.font}
    data-palette={theme.palette} style={style} data-unsaved={warning && !invalid ? "true" : undefined}>
    <div className="wrap">
      <header className="row">
        <h1>{config.logo ? <img className="remix-logo" src={config.logo} alt=""/> : <span><Icon/></span>}{config.title}</h1>
        {customize}
      </header>
      {warning && <div className="notice">
        <p role="alert">{warning}</p>
        {!invalid && <button onClick={() => update(tracker)}>Retry save</button>}
        <button onClick={backup}>Download private backup</button>
      </div>}
      {!invalid && <>
        <div className="row controls">
          <div className="nav">
            <button aria-label="Previous day" disabled={day <= firstDay} onClick={() => go(shift(day,-1))}><ChevronLeft/></button>
            <h2 aria-live="polite">{day === today ? "Today" : formatDay(day,{weekday:"long"})}
              <small>{formatDay(day,{month:"short",day:"numeric",year:"numeric"})}</small>
            </h2>
            <button aria-label="Next day" disabled={day >= today} onClick={() => go(shift(day,1))}><ChevronRight/></button>
          </div>
          {day !== today && <button onClick={() => go(today)}>Today</button>}
          <button className="main" disabled={tracker.habits.length >= itemLimit}
            onClick={() => update({...tracker,draft:edit()})}><Plus size={19}/>Add habit</button>
        </div>
        {tracker.habits.length >= itemLimit && <p>This tracker is full. Use Customize to start another copy.</p>}
        <main>
          <Progress done={onDay(list,day)} total={list.length} message={config.message}/>
          <section className="panel checklist">
            <div className="row">
              <h2>{day === today ? "Daily habits" : formatDay(day)}</h2>
              <p>{preview ? "Sample data" : "This browser"}</p>
            </div>
            <ul>{list.map(item => {
              const checked = item.checks.includes(day);
              const HabitIcon = symbols[item.icon];
              const run = streak(item.checks,day);
              return <li key={item.id} style={{"--tag":item.color} as CSSProperties}>
                <button className="line" aria-label={"Edit "+item.name} onClick={() => update({...tracker,draft:edit(item)})}>
                  <span className="tag"><HabitIcon size={22}/></span>
                  <span className="details"><b>{item.name}</b><small>
                    {run ? run+"-day streak · " : ""}{count(item.checks.length)}
                  </small></span>
                  <Pencil className="edit" size={16}/>
                </button>
                <button className="toggle" aria-label={"Check in "+item.name} aria-pressed={checked} onClick={() => {
                  if (checked) setUndo({item,day});
                  else update(check(tracker,item.id,day));
                }}>
                  <span>{checked && <Check size={22} strokeWidth={3}/>}</span>
                </button>
              </li>;
            })}</ul>
            {!list.length && <p className="empty">Add a habit or restore one below to start checking in.</p>}
            {archived.length > 0 && <details>
              <summary>Archived habits ({archived.length})</summary>
              <p>Restore a habit to include its check-ins in your daily list and weekly history.</p>
              <ul>{archived.map(item => <li key={item.id}>
                <span className="details"><b>{item.name}</b><small>{count(item.checks.length)}</small></span>
                <button aria-label={"Restore "+item.name} onClick={() => update(archive(tracker,item.id,false))}>
                  <RotateCcw size={16}/>Restore
                </button>
              </li>)}</ul>
            </details>}
          </section>
          <History today={today} day={day} go={go} list={list} start={config.weekStart}/>
        </main>
        {tracker.draft && <Editor tracker={tracker} update={update} warning={warning}/>}
        {undo && <Modal cancel={() => setUndo(null)}>
          <h2 id="dialog-title">Undo check-in?</h2>
          <p>This removes the check-in for “{undo.item.name}” on {formatDay(undo.day,{dateStyle:"long"})}. All other dates stay saved.</p>
          <footer>
            <button onClick={() => setUndo(null)}>Cancel</button>
            <button className="main" onClick={() => {
              update(check(tracker,undo.item.id,undo.day,true));
              setUndo(null);
            }}>Undo check-in</button>
          </footer>
        </Modal>}
      </>}
    </div>
  </div>;
}

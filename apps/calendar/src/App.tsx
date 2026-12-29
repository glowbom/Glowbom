import { useEffect, useRef, useState, type CSSProperties, type ReactNode } from "react";
import {
  BriefcaseBusiness, CalendarDays, Check, ChevronLeft, ChevronRight, Download, Leaf, Pencil, Plus, Repeat2, Sun,
} from "lucide-react";
import type { Config } from "./config";
import { accent, create, forDay, format, grid, ical, localDay, maxEvents, month, shift, time, valid, type Entry } from "./calendar";
import Editor from "./Editor";
import { useSchedule } from "./storage";
import "./styles.css";

type Props = {config:Config; versionId:string; preview:boolean; customize:ReactNode};
const icons = {calendar:CalendarDays,briefcase:BriefcaseBusiness,sun:Sun,leaf:Leaf};
const tint = (color:string) => ({"--tint":color} as CSSProperties);
const count = (n:number) => n+(n===1 ? " event" : " events");

function useToday() {
  const [today,setToday] = useState(()=>localDay());
  useEffect(()=>{
    const refresh = ()=>setToday(localDay());
    const timer = setInterval(refresh,30000);
    document.addEventListener("visibilitychange",refresh);
    return ()=>{
      clearInterval(timer);
      document.removeEventListener("visibilitychange",refresh);
    };
  },[]);
  return today;
}

function DayTitle({day}:{day:string}) {
  return <div className="day-title">
    <svg viewBox="0 0 340 132" preserveAspectRatio="xMaxYMax meet" aria-hidden="true">
      <circle cx="259" cy="58" r="30" fill="#fff3cc"/>
      <path d="M96 130Q189 123 233 80T340 49V132H96Z" fill="#ffffff" opacity=".36"/>
      <path d="M104 132Q162 68 260 101T340 75V132" fill="#fff1cc" opacity=".46"/>
      <path d="M140 132Q199 82 245 98T340 54V132Z" fill="currentColor" opacity=".18"/>
      <path d="M142 132Q188 95 232 113T340 80V132Z" fill="currentColor" opacity=".38"/>
      <path d="M295 40q6 -2 8 3q4 -6 10 -5M275 25q4 -1 6 2q2 -4 6 -4"
        fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round"/>
    </svg>
    <h2 aria-live="polite"><span>{format(day,"weekday")}</span>{format(day,"month")} {Number(day.slice(8))}</h2>
  </div>;
}

function EventCard({event,config,edit}:{event:Entry; config:Config; edit:()=>void}) {
  const cal = config.calendars[event.calendar];
  return <button className="event" style={tint(cal.color)} onClick={edit} aria-label={"Edit "+event.title}>
    <strong>{event.title}</strong>
    <Pencil size={16}/>
    <span>{event.allDay ? "All day" : time(event.start,config.format)+" – "+time(event.end,config.format)}</span>
    <small>{event.weekly && <><Repeat2 size={15}/>Weekly · </>}{cal.name}</small>
    {event.notes && <span className="notes">{event.notes}</span>}
  </button>;
}

export default function App({config,versionId,preview,customize}:Props) {
  const {schedule,update,warning,invalid,backup} = useSchedule(config,versionId,preview);
  const {theme,calendars} = config;
  const Icon = icons[theme.icon];
  const today = useToday();
  const [day,setDay] = useState(today);
  const [hidden,setHidden] = useState<number[]>([]);
  const selected = useRef<HTMLButtonElement>(null);
  const events = schedule.events.filter(e=>!hidden.includes(e.calendar));
  const days = grid(day,config.weekStart);
  const agenda = forDay(events,day);
  const upcoming = Array.from({length:7},(_,i)=>shift(day,i+1))
    .filter(valid).map(d=>({day:d,events:forDay(events,d)})).filter(d=>d.events.length);
  const full = schedule.events.length>=maxEvents;
  function select(next:string) {
    if (valid(next)) setDay(next);
  }
  function toggle(i:number) {
    setHidden(hidden.includes(i) ? hidden.filter(n=>n!==i) : [...hidden,i]);
  }
  function exportEvents() {
    const file = new Blob([ical(schedule.events,config)],{type:"text/calendar;charset=utf-8"});
    const link = document.createElement("a");
    link.download = "calendar-private.ics";
    link.href = URL.createObjectURL(file);
    link.click();
    setTimeout(()=>URL.revokeObjectURL(link.href),5000);
  }
  function jump(key:string) {
    switch (key) {
      case "ArrowLeft": return shift(day,-1);
      case "ArrowRight": return shift(day,1);
      case "ArrowUp": return shift(day,-7);
      case "ArrowDown": return shift(day,7);
      case "PageUp": return month(day,-1);
      case "PageDown": return month(day,1);
    }
  }
  const style = {"--accent":accent(theme.accent),colorScheme:theme.appearance==="system" ? "light dark" : theme.appearance} as CSSProperties;
  return <main className="calendar" style={style} data-font={theme.font} data-palette={theme.palette} data-layout={theme.layout}>
    <div className="workspace">
      <header>
        <h1>{config.logo ? <img className="remix-logo" alt="" src={config.logo}/> : <i><Icon size={23}/></i>}{config.title}</h1>
        <button className="primary" disabled={invalid || full} onClick={()=>update({...schedule,draft:create(day,config.duration)})}>
          <Plus size={18}/>New event
        </button>
        {customize}
      </header>
      {warning && <div className="warning" role="alert" data-unsaved={invalid ? undefined : true}>
        <span>{warning}</span>
        {!invalid && <button onClick={()=>update(schedule)}>Retry save</button>}
        <button onClick={backup}>Private backup</button>
      </div>}
      {full && <p role="status">This calendar is full. Remove an event to add another.</p>}
      <div className="columns">
        <section className="month" aria-label="Month">
          <div className="bar">
            <h2 aria-live="polite">{format(day,"month")} <span>{day.slice(0,4)}</span></h2>
            <div className="controls">
              <button aria-label="Previous month" disabled={!valid(month(day,-1))} onClick={()=>select(month(day,-1))}><ChevronLeft/></button>
              <button onClick={()=>select(today)}>Today</button>
              <button aria-label="Next month" disabled={!valid(month(day,1))} onClick={()=>select(month(day,1))}><ChevronRight/></button>
            </div>
          </div>
          <div className="grid" aria-label="Calendar dates" role="group">
            {days.slice(0,7).map(d=><span className="weekday" key={"label"+d} aria-hidden="true">
              {format(d,"label").slice(0,1)}<span>{format(d,"label").slice(1)}</span>
            </span>)}
            {days.map(d=>{
              const items = forDay(events,d);
              return <button key={d} className="day" data-outside={d.slice(0,7)!==day.slice(0,7)}
                disabled={!valid(d)} aria-label={format(d,"full")+", "+count(items.length)}
                aria-current={d===today ? "date" : undefined} aria-pressed={d===day} onClick={()=>select(d)}
                ref={d===day ? selected : undefined} tabIndex={d===day ? 0 : -1}
                onKeyDown={e=>{
                  const target = jump(e.key);
                  if (!target) return;
                  e.preventDefault();
                  select(target);
                  requestAnimationFrame(()=>selected.current?.focus());
                }}>
                <span className="number">{Number(d.slice(8))}</span>
                {!!items.length && <span className="marks">
                  {items.slice(0,2).map(item=><span key={item.id} className="mark" style={tint(calendars[item.calendar].color)}>{item.title}</span>)}
                  {items.length>2 && <small>+{items.length-2}</small>}
                </span>}
              </button>;
            })}
          </div>
          <div className="filters" role="group" aria-label="Show calendars">
            {calendars.map((cal,i)=><button key={i} style={tint(accent(cal.color))} aria-pressed={!hidden.includes(i)} onClick={()=>toggle(i)}>
              <i>{!hidden.includes(i) && <Check size={14}/>}</i>{cal.name}
            </button>)}
          </div>
        </section>
        <aside aria-label="Agenda">
          <DayTitle day={day}/>
          <div className="schedule">
            {hidden.length>0 && <button onClick={()=>setHidden([])}>Show all calendars</button>}
            {agenda.length ? agenda.map(event=><EventCard key={event.id} event={event} config={config}
              edit={()=>update({...schedule,draft:event})}/>) :
              <div className="empty">
                <CalendarDays size={26}/>
                <strong>{hidden.length ? "No visible events" : "No events planned"}</strong>
                <span>Choose New event to add one.</span>
              </div>}
            <h3>Next 7 days</h3>
            {!upcoming.length && <p>{hidden.length ? "No visible events." : "Your week ahead is clear."}</p>}
            {upcoming.map(item=><button key={item.day} className="upcoming" onClick={()=>select(item.day)}>
              <span><strong>{format(item.day,"short")}</strong>{item.events[0].title}{item.events.length>1 && " +"+(item.events.length-1)}</span>
              <ChevronRight size={18}/>
            </button>)}
          </div>
        </aside>
      </div>
      {!preview && !invalid && <div className="export">
        <span>{schedule.events.length ? "Private download includes all calendars and event notes." : "Events stay in this browser."}</span>
        {schedule.events.length>0 && <button onClick={exportEvents}><Download size={17}/>Export events (.ics)</button>}
      </div>}
      {schedule.draft && <Editor config={config} schedule={schedule} warning={warning} preview={preview}
        update={update} select={d=>{select(d);setHidden([]);}}/>}
    </div>
  </main>;
}

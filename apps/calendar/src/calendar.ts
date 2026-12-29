import { z } from "zod";
import type { Config } from "./config";

export const first = "1900-01-01";
export const last = "2099-12-31";
const pad = (n:number) => String(n).padStart(2,"0");
export const localDay = (d=new Date()) => [d.getFullYear(),pad(d.getMonth()+1),pad(d.getDate())].join("-");

// Calendar calculations use whole civil days. Never move the selected date
// when the browser changes timezone or observes daylight saving time.
const date = (day:string) => new Date(day+"T00:00:00Z");
const iso = (d:Date) => d.toISOString().slice(0,10);
export const valid = (day:string) => /^\d{4}-\d{2}-\d{2}$/.test(day) &&
  day>=first && day<=last && !isNaN(+date(day)) && iso(date(day))===day;
export function shift(day:string, days:number) {
  const d = date(day);
  d.setUTCDate(d.getUTCDate()+days);
  return iso(d);
}
export function month(day:string, amount:number) {
  const d = date(day);
  const limit = new Date(Date.UTC(d.getUTCFullYear(),d.getUTCMonth()+amount+1,0));
  limit.setUTCDate(Math.min(limit.getUTCDate(),d.getUTCDate()));
  return iso(limit);
}
export function grid(day:string, start:Config["weekStart"]) {
  const beginning = day.slice(0,8)+"01";
  const offset = (date(beginning).getUTCDay() + (start==="monday" ? 6 : 0)) % 7;
  const count = date(shift(month(beginning,1),-1)).getUTCDate();
  const rows = Math.max(5,Math.ceil((offset+count)/7));
  return Array.from({length:rows*7},(_,i)=>shift(beginning,i-offset));
}
const formats = {
  date:{month:"long",day:"numeric",year:"numeric"},
  full:{weekday:"long",month:"long",day:"numeric",year:"numeric"},
  short:{weekday:"short",month:"short",day:"numeric"},
  month:{month:"long"},weekday:{weekday:"long"},label:{weekday:"short"},
} as const;
const formatters = new Map<string,Intl.DateTimeFormat>();
export function format(day:string, type:keyof typeof formats) {
  if (!formatters.has(type)) formatters.set(type,new Intl.DateTimeFormat("en-US",{...formats[type],timeZone:"UTC"}));
  return formatters.get(type)!.format(date(day));
}
export function time(clock:string, mode:Config["format"]) {
  const hours = Number(clock.slice(0,2));
  return mode==="24h" ? clock : (hours % 12 || 12)+clock.slice(2)+(hours>=12 ? " PM" : " AM");
}
export function endTime(start:string, length:number) {
  if (!start) return "";
  const [h,m] = start.split(":").map(Number);
  const end = Math.min(23*60+59,h*60+m+length);
  return pad(Math.floor(end/60))+":"+pad(end%60);
}

const hhmm = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/);
const draft = z.strictObject({
  id:z.string().min(1).max(64),
  title:z.string().max(120),
  day:z.string().max(16),
  allDay:z.boolean(),
  start:z.union([hhmm,z.literal("")]),
  end:z.union([hhmm,z.literal("")]),
  calendar:z.number().int().min(0).max(7),
  weekly:z.boolean(),
  until:z.string().max(16),
  notes:z.string().max(1500),
});
export type Entry = z.infer<typeof draft>;
export const maxEvents = 2000;
export function problem(entry:Entry) {
  if (!entry.title.trim()) return "Enter an event title.";
  if (!valid(entry.day)) return "Choose a date between 1900 and 2099.";
  if (!entry.allDay && (!entry.start || !entry.end || entry.start>=entry.end))
    return "Set an end time later than the start on the same day.";
  if (entry.weekly && entry.until && (!valid(entry.until) || entry.until<entry.day))
    return "Choose an end date on or after the first event.";
  return "";
}
const schedule = z.strictObject({
  events:z.array(draft.refine(e=>!problem(e))).max(maxEvents),
  draft:draft.nullable(),
});
export type Schedule = z.infer<typeof schedule>;
export function readSchedule(raw:string, config:Config) {
  const data = schedule.parse(JSON.parse(raw));
  if (data.events.some(item=>item.calendar>=config.calendars.length) ||
      (data.draft && data.draft.calendar>=config.calendars.length) ||
      new Set(data.events.map(e=>e.id)).size!==data.events.length) throw new Error("Invalid saved calendar.");
  return data;
}

export function create(day:string, duration:number, id=String(crypto.randomUUID())):Entry {
  return {id,day,title:"",allDay:false,start:"09:00",end:endTime("09:00",duration),calendar:0,weekly:false,until:"",notes:""};
}
export function save(state:Schedule) {
  if (!state.draft || problem(state.draft)) throw new Error("Check your event.");
  const event = {...state.draft,title:state.draft.title.trim()};
  const others = state.events.filter(e=>e.id!==event.id);
  if (others.length>=maxEvents) throw new Error("This calendar is full.");
  return {events:[...others,event],draft:null};
}

export function initial(config:Config,preview:boolean,today=localDay()):Schedule {
  if (!preview) return {events:[],draft:null};
  const demo = [
    ["Planning session",0,"09:00"],["Photo shoot",0,"13:00"],["Team review",2,"10:00"],
    ["Design sprint",4,"14:00"],["Launch day",7,""],["Field trip",-2,""],["Workshop",-5,"11:00"],
  ] as const;
  return {draft:null,events:demo.map(([title,offset,start],i)=>({
    ...create(shift(today,offset),config.duration,"sample-"+i),
    title,allDay:!start,start,end:endTime(start,config.duration),calendar:i % config.calendars.length,
  }))};
}
export function forDay(events:Entry[],day:string) {
  return events.filter(e=>e.day===day || (e.weekly && day>e.day && (!e.until || day<=e.until)
    && date(e.day).getUTCDay()===date(day).getUTCDay()))
    .sort((a,b)=>Number(b.allDay)-Number(a.allDay) ||
      (a.allDay ? 0 : a.start.localeCompare(b.start)) || a.title.localeCompare(b.title));
}

export function accent(color:string) {
  // Keep white labels readable on custom button colors.
  const rgb = [1,3,5].map(i=>parseInt(color.slice(i,i+2),16));
  while (rgb.some(c=>c>0)) {
    const [r,g,b] = rgb.map(c=>c<=10 ? c/3294.6 : ((c/255+.055)/1.055)**2.4);
    if (.2126*r+.7152*g+.0722*b <= .18) return "#"+rgb.map(c=>c.toString(16).padStart(2,"0")).join("");
    for (let i=0;i<3;i++) rgb[i]=Math.floor(rgb[i]*.92);
  }
  return "#000000";
}

// A private iCalendar download uses local wall times and exclusive day ends.
// Fold by byte count, preserving each Unicode character and the continuation space.
function fold(line:string) {
  const encoder = new TextEncoder();
  let row = "", length = 0;
  for (const char of line) {
    const bytes = encoder.encode(char).length;
    if (length+bytes>75) { row+="\r\n "; length=1; }
    row+=char;
    length+=bytes;
  }
  return row;
}
const escape = (value:string) => value.replace(/[\\,;]/g,"\\$&").replace(/\r\n?|\n/g,"\\n");
export function ical(events:Entry[],config:Config,now=new Date()) {
  const stamp = now.toISOString().replace(/[-:]/g,"").split(".")[0]+"Z";
  const compact = (day:string)=>day.replace(/-/g,"");
  const lines = ["BEGIN:VCALENDAR","VERSION:2.0","PRODID:-//Glowbom//Calendar//EN"];
  for (const e of events) {
    const start = compact(e.day);
    const dateTime = (day:string,t:string)=>compact(day)+"T"+t.replace(":","")+"00";
    lines.push("BEGIN:VEVENT","UID:"+escape(e.id)+"@calendar.glowbom","DTSTAMP:"+stamp,"SUMMARY:"+escape(e.title),
      "CATEGORIES:"+escape(config.calendars[e.calendar].name));
    if (e.notes) lines.push("DESCRIPTION:"+escape(e.notes));
    if (e.allDay) lines.push("DTSTART;VALUE=DATE:"+start,"DTEND;VALUE=DATE:"+compact(shift(e.day,1)));
    else lines.push("DTSTART:"+dateTime(e.day,e.start),"DTEND:"+dateTime(e.day,e.end));
    if (e.weekly) lines.push("RRULE:FREQ=WEEKLY"+(e.until ? ";UNTIL="+(e.allDay ? compact(e.until) : dateTime(e.until,e.start)) : ""));
    lines.push("END:VEVENT");
  }
  lines.push("END:VCALENDAR","");
  return lines.map(fold).join("\r\n");
}

import { z } from "zod";
import { habit, normalized, type Config, type Habit } from "./config";

export const itemLimit = 100;
export const firstDay = "1000-01-01";
const id = z.string().min(1).max(80);
const draft = habit.extend({id:id.nullable(),name:z.string().max(40)});
const record = habit.extend({
  id, archived:z.boolean(),
  checks:z.array(z.iso.date().min(10)).refine(list => list.every((day,i) =>
    day >= firstDay && (!i || day > list[i-1]))),
});
const tracker = z.strictObject({
  habits:z.array(record).min(1).max(itemLimit),
  draft:draft.nullable(),
}).refine(({habits,draft}) =>
  new Set(habits.map(h => h.id)).size === habits.length &&
  new Set(habits.map(h => normalized(h.name))).size === habits.length &&
  (!draft?.id || habits.some(h => h.id === draft.id && !h.archived)));
export type Draft = z.infer<typeof draft>;
export type RecordItem = z.infer<typeof record>;
export type Tracker = z.infer<typeof tracker>;

export function readTracker(raw:string):Tracker {
  return tracker.parse(JSON.parse(raw));
}

export function localDay(date = new Date()) {
  const pad = (n:number) => String(n).padStart(2, "0");
  return date.getFullYear()+"-"+pad(date.getMonth()+1)+"-"+pad(date.getDate());
}

// Shift calendar days independently of the local time zone and daylight saving.
export function shift(day:string, steps:number) {
  const date = new Date(day+"T00:00:00Z");
  date.setUTCDate(date.getUTCDate()+steps);
  return date.toISOString().slice(0,10);
}

export function week(day:string, start:Config["weekStart"]) {
  const index = (new Date(day+"T00:00:00Z").getUTCDay()+(start === "sunday" ? 0 : 6))%7;
  return Array.from({length:7},(_,i) => shift(day,i-index));
}

export function initial(config:Config, preview:boolean, today = localDay()):Tracker {
  const habits = config.habits.map((h,i) => {
    const checks = preview ? Array.from({length:14},(_,n) => n)
      .filter(n => n === 13 ? i % 2 === 0 : (n+i*3)%5 !== 0)
      .map(n => shift(today,n-13)) : [];
    return {...h,id:"starter-"+i,archived:false,checks};
  });
  return {habits,draft:null};
}

export function edit(h?:RecordItem):Draft {
  return h ? {id:h.id,name:h.name,color:h.color,icon:h.icon} :
    {id:null,name:"",color:"#13795d",icon:"leaf"};
}

export function problem({habits,draft}:Tracker) {
  if (!draft) return "Choose a habit.";
  if (!draft.id && habits.length >= itemLimit) return "This copy is full. Use Customize to start another copy.";
  if (!habit.shape.name.safeParse(draft.name.trim()).success) return "Enter a habit name.";
  const existing = habits.find(h => h.id !== draft.id && normalized(h.name) === normalized(draft.name));
  if (existing) return existing.archived ? "That habit is archived. Restore it below your list." : "Choose a different name.";
  return "";
}

export function save(data:Tracker, newId?:string):Tracker {
  const {habits,draft} = data;
  if (!draft || problem(data)) throw new Error("Check the habit.");
  const details:Habit = habit.parse({name:draft.name.trim(),color:draft.color,icon:draft.icon});
  if (draft.id) {
    return {...data,draft:null,habits:habits.map(h => h.id === draft.id ? {...h,...details} : h)};
  }
  const id = newId ?? crypto.randomUUID();
  if (habits.some(h => h.id === id)) throw new Error("Duplicate habit ID.");
  return {habits:[...habits,{...details,id,checks:[],archived:false}],draft:null};
}

export function archive(data:Tracker, id:string, archived:boolean):Tracker {
  return {habits:data.habits.map(h => h.id === id ? {...h,archived} : h),draft:null};
}

export function check(data:Tracker, id:string, day:string, undo=false, now=localDay()):Tracker {
  if (!z.iso.date().safeParse(day).success || day < firstDay || day > now) throw new Error("Choose today or a past date.");
  return {...data,habits:data.habits.map(h => {
    if (h.id !== id || h.archived || h.checks.includes(day) !== undo) return h;
    const checks = undo ? h.checks.filter(d => d !== day) : [...h.checks,day].sort();
    return {...h,checks};
  })};
}

// An unfinished day still counts the streak ending the previous day.
export function streak(checks:string[], day:string) {
  const dates = new Set(checks);
  let cursor = dates.has(day) ? day : shift(day,-1);
  let count = 0;
  while (dates.has(cursor)) {
    count++;
    cursor = shift(cursor,-1);
  }
  return count;
}

// Keep white button text readable even with a very light custom accent.
export function buttonColor(accent: string) {
  const channels = [1,3,5].map(i => parseInt(accent.slice(i,i+2),16));
  function luminance() {
    const [r,g,b] = channels.map(channel => {
      const c = channel / 255;
      return c <= .04045 ? c / 12.92 : ((c + .055) / 1.055) ** 2.4;
    });
    return .2126*r + .7152*g + .0722*b;
  }
  while (luminance() > .18) {
    channels.forEach((value,i) => { channels[i] = Math.floor(value * .9); });
  }
  return "rgb(" + channels.join(",") + ")";
}

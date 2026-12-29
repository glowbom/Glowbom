import { z } from "zod";
import type { Config } from "./config";

const pad = (n: number) => String(n).padStart(2,"0");

export function countdown(remainingMs: number) {
  const seconds = Math.ceil(remainingMs / 1000);
  const hours = Math.floor(seconds / 3600);
  return (hours ? pad(hours) + ":" : "") + pad(Math.floor(seconds / 60) % 60) + ":" + pad(seconds % 60);
}

export function shortDuration(seconds: number) {
  return [Math.floor(seconds / 3600), Math.floor(seconds / 60) % 60, seconds % 60]
    .map((value,i) => value ? value + ["h","m","s"][i] : "").filter(Boolean).join(" ");
}

const field = z.string().regex(/^\d{0,2}$/);
const duration = z.strictObject({hours:field,minutes:field,seconds:field});
export type Duration = z.infer<typeof duration>;
export function asFields(seconds: number): Duration {
  return {hours:pad(Math.floor(seconds/3600)),minutes:pad(Math.floor(seconds/60)%60),seconds:pad(seconds%60)};
}
export function asSeconds(draft: Duration) {
  const {hours, minutes, seconds} = draft;
  if (!duration.safeParse(draft).success || +hours > 23 || +minutes > 59 || +seconds > 59) return 0;
  return +hours*3600 + +minutes*60 + +seconds;
}

// A running timer has a deadline. A ready or paused timer holds its exact remaining time.
const timerSchema = z.strictObject({
  preset:z.number().int().min(0).max(7).nullable(),
  seconds:z.number().int().min(1).max(86399),
  deadline:z.number().int().min(1).max(8_640_000_000_000_000).nullable(),
  heldMs:z.number().int().min(0),
  sound:z.boolean(),
  draft:duration.nullable(),
});
export type Timer = z.infer<typeof timerSchema>;
export function ready(seconds: number, preset: number | null, sound: boolean): Timer {
  return {seconds,preset,sound,heldMs:seconds*1000,deadline:null,draft:null};
}

export function readTimer(raw: string, config: Config) {
  const timer = timerSchema.parse(JSON.parse(raw));
  if ((timer.preset !== null && config.presets[timer.preset]?.seconds !== timer.seconds) ||
      timer.heldMs > timer.seconds * 1000 || (timer.deadline !== null && timer.heldMs !== 0)) {
    throw new Error("Invalid timer");
  }
  return timer;
}

export function timeLeft(timer: Timer, now: number) {
  if (timer.deadline === null) return timer.heldMs;
  return Math.max(0, Math.min(timer.deadline - now, timer.seconds*1000));
}

export function phase(timer: Timer, now: number) {
  if (!timeLeft(timer,now)) return "Time is up";
  if (timer.deadline !== null) return "Running";
  return timer.heldMs < timer.seconds*1000 ? "Paused" : "Ready";
}

export function toggle(timer: Timer, now: number): Timer {
  const left = timeLeft(timer, now);
  if (timer.deadline !== null && left) return {...timer,heldMs:left,deadline:null};
  return {...timer,heldMs:0,deadline:now+(left || timer.seconds*1000),draft:null};
}

export function cityFormatter(zone: string) {
  return new Intl.DateTimeFormat("en-US", {
    timeZone:zone,year:"numeric",month:"numeric",day:"numeric",
    hour:"2-digit",minute:"2-digit",second:"2-digit",hourCycle:"h23",
  });
}

export function wallTime(hour: number, minute: number, second: number, config: Pick<Config,"format"|"showSeconds">) {
  const h = config.format === "12h" ? String(hour % 12 || 12) : pad(hour);
  const time = h + ":" + pad(minute) + (config.showSeconds ? ":" + pad(second) : "");
  return {time,period:config.format === "24h" ? "" : hour < 12 ? "AM" : "PM"};
}

// Compare calendar days using a common UTC scale. This also handles DST and fractional offsets.
export function cityTime(date: Date, formatter: Intl.DateTimeFormat, config: Pick<Config,"format"|"showSeconds">) {
  const parts = Object.fromEntries(formatter.formatToParts(date).map(p => [p.type,+p.value]));
  const {year,month,day,hour,minute,second} = parts;
  const days = (Date.UTC(year,month-1,day)-Date.UTC(date.getFullYear(),date.getMonth(),date.getDate()))/86400000;
  const diff = days*1440 + (hour-date.getHours())*60 + minute-date.getMinutes();
  const offset = diff ? (diff>0 ? "+" : "−") + shortDuration(Math.abs(diff)*60) : "Same time";
  const relative = days === 0 ? "Today" : days === 1 ? "Tomorrow" : days === -1 ? "Yesterday" :
    new Date(Date.UTC(year,month-1,day)).toLocaleDateString("en-US",{weekday:"long",timeZone:"UTC"});
  return {...wallTime(hour,minute,second,config), hour,minute,offset,relative};
}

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

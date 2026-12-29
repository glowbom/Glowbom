import { z } from "zod";
import { cents, type Config } from "./config";

const month = z.string().regex(/^[1-9]\d{3}-(0[1-9]|1[0-2])$/);
const date = z.iso.date().regex(/^[1-9]/);
const fields = {
  kind:z.enum(["expense","income"]),
  category:z.number().int().min(0),
  label:z.string().max(100),
};
const entry = z.strictObject({...fields, id:z.string().min(1), date, cents:cents.min(1)});
const draft = z.strictObject({...fields, id:z.string().min(1).nullable(), date:z.string().max(16), amount:z.string().max(24)});
export const entryLimit = 20000;
const ledger = z.strictObject({
  month, entries:z.array(entry).max(entryLimit), draft:draft.nullable(),
  budgets:z.record(month,cents), budgetDraft:z.string().max(24).nullable(),
});
export type Ledger = z.infer<typeof ledger>;
export type Entry = z.infer<typeof entry>;
export type Draft = z.infer<typeof draft>;

export function readLedger(raw:string, config:Config) {
  const data = ledger.parse(JSON.parse(raw));
  const ids = new Set(data.entries.map(item => item.id));
  if (ids.size !== data.entries.length ||
      data.entries.some(e => !e.label.trim() || e.category >= config.categories.length) ||
      (data.draft && (data.budgetDraft !== null || data.draft.category >= config.categories.length ||
        (data.draft.id !== null && !ids.has(data.draft.id))))) throw new Error("Incompatible ledger");
  return data;
}

// Parse the decimal digits separately. Never multiply a floating point amount by 100.
export function parseCents(text:string): number | null {
  const match = /^(\d{1,9})(?:[.,](\d{1,2}))?$/.exec(text.trim().replace(/^([.,])/, "0$1"));
  return match ? Number(match[1])*100 + Number((match[2] || "").padEnd(2,"0")) : null;
}

export function decimal(value:number) {
  return Math.floor(value/100) + "." + String(value%100).padStart(2,"0");
}

export function localDay(now = new Date()) {
  return [now.getFullYear(), String(now.getMonth()+1).padStart(2,"0"), String(now.getDate()).padStart(2,"0")].join("-");
}

export function moveMonth(key:string, step:number) {
  const [y,m] = key.split("-").map(Number);
  const at = new Date(y,m-1+step,1);
  return at.getFullYear() < 1000 || at.getFullYear() > 9999 ? key : localDay(at).slice(0,7);
}

export function initial(config:Config, preview:boolean):Ledger {
  const today = localDay();
  const month = today.slice(0,7);
  const bakery = config.theme.icon === "bakery";
  const labels = bakery ? ["Weekend orders","Butter and eggs","Ribbon and boxes","Mixing bowls","Flour","Bike courier"] :
    ["Payday","Farmers market","Electric bill","Train pass","Fruit and vegetables","Dinner"];
  const amounts = bakery ? [178000,24750,12800,9100,18585,4800] : [308000,7620,11843,5500,3810,2499];
  const entries:Entry[] = preview ? labels.map((label,i) => ({
    label,id:"example-"+i,kind:i ? "expense":"income",cents:amounts[i],
    category:([bakery ? 4 : 6,0,1,2,0,3][i]) % config.categories.length,
    date:month+"-"+String(Math.max(1,Number(today.slice(-2))-i)).padStart(2,"0"),
  })) : [];
  return {entries,month,draft:null,budgets:{},budgetDraft:null};
}

export function edit(month:string, item?:Entry):Draft {
  if (item) {
    const {cents,...old} = item;
    return {...old,amount:decimal(cents)};
  }
  const today = localDay();
  return {id:null, date:today.startsWith(month) ? today : month+"-01",amount:"",kind:"expense",category:0,label:""};
}

export function valid(d:Draft) {
  return !!d.label.trim() && !!parseCents(d.amount) && date.safeParse(d.date).success;
}

export function save(data:Ledger, id:string = crypto.randomUUID()):Ledger {
  const d = data.draft;
  if (!d || !valid(d)) throw new Error("Check the entry.");
  if (d.id === null && data.entries.length >= entryLimit) throw new Error("This ledger is full.");
  if (d.id === null && data.entries.some(e => e.id === id)) throw new Error("Duplicate entry ID.");
  const {amount,...fields} = d;
  const value = entry.parse({...fields,label:d.label.trim(),id:d.id ?? id,cents:parseCents(amount)});
  const entries = d.id === null ? [value,...data.entries] : data.entries.map(e => e.id === d.id ? value : e);
  return {...data,entries,month:d.date.slice(0,7),draft:null};
}

export function summary(data:Ledger, config:Config) {
  const entries = data.entries.filter(e => e.date.startsWith(data.month)).sort((a,b) => b.date.localeCompare(a.date));
  const categories = config.categories.map(c => ({...c,total:0}));
  let income = 0, expenses = 0;
  for (const item of entries) {
    if (item.kind === "income") income += item.cents;
    else {
      expenses += item.cents;
      categories[item.category].total += item.cents;
    }
  }
  return {income,expenses,net:income-expenses,entries,budget:data.budgets[data.month] ?? config.monthlyBudgetCents,
    spending:categories.filter(c => c.total).sort((a,b) => b.total-a.total)};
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

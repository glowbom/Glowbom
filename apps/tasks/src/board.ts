import { z } from "zod";
import type { Config } from "./config";

const card = z.strictObject({
  id: z.string().min(1),
  title: z.string().max(160),
  column: z.number().int().min(0),
  label: z.number().int().min(-1),
  due: z.union([z.literal(""), z.iso.date()]),
  notes: z.string().max(5000),
  items: z.array(z.strictObject({text: z.string().max(180), checked: z.boolean()})).max(40),
  values: z.array(z.string().max(160)).max(6),
  sample: z.boolean(),
});
const state = z.strictObject({
  layout: z.enum(["board", "list"]),
  cards: z.array(card),
  draft: card.nullable(),
});
export type Card = z.infer<typeof card>;
export type Board = z.infer<typeof state>;

export function readBoard(raw: string, setup: Config): Board {
  const parsed = state.parse(JSON.parse(raw));
  const { cards, draft } = parsed;
  const fits = (item: Card) => item.column < setup.columns.length && item.label < setup.labels.length &&
    item.values.length === setup.fields.length;
  if (new Set(cards.map(c => c.id)).size !== cards.length ||
      cards.some(c => !fits(c) || !c.title.trim()) || (draft && !fits(draft))) {
    throw new Error("Incompatible saved board.");
  }
  return parsed;
}

export function newCard(config: Config, column: number, id: string = crypto.randomUUID()): Card {
  return {id, column, title:"", label:-1, notes:"", items:[], due:"", sample:false, values:config.fields.map(() => "")};
}

export function dateString(date: Date) {
  const pad = (n: number) => String(n).padStart(2, "0");
  return [date.getFullYear(), pad(date.getMonth()+1), pad(date.getDate())].join("-");
}

export function when(iso: string, today = new Date()) {
  if (!iso) return "";
  if (iso === dateString(today)) return "Today";
  const tomorrow = new Date(today);
  tomorrow.setDate(today.getDate()+1);
  if (iso === dateString(tomorrow)) return "Tomorrow";
  const date = new Date(iso + "T12:00:00");
  const display = date.toLocaleDateString(undefined, { month:"short", day:"numeric",
    year: date.getFullYear() !== today.getFullYear() ? "numeric" : undefined });
  return iso < dateString(today) ? "Overdue · " + display : display;
}

// Sample data belongs only to the current browser. The setup never includes it.
export function initial(config: Config, samples: boolean): Board {
  const cards: Card[] = [];
  const layout = config.theme.layout;
  if (!samples) return {layout, cards, draft:null};
  const last = config.columns.length - 1;
  const baking = config.theme.icon === "bakery";
  const tasks = baking ? [
    ["Brown butter cookies", "Maya", "24", "16:00"],
    ["Lemon shortbread", "Kai", "12", "17:30"],
    ["Chocolate chip", "Sam", "48", "15:00"],
    ["Vanilla hearts", "Alex", "18", "14:30"],
    ["Oatmeal raisin", "Jo", "36", "12:00"],
  ] : [
    ["Plan a weekend hike"], ["Pick up fresh flowers"], ["Design the new postcards"],
    ["Organize the bookshelf"], ["Book a train ticket"],
  ];
  tasks.forEach(([title, customer, count, time], i) => {
    const column = (baking ? [0,0,1,2,last] : [0,0,1,1,last])[i];
    const c = newCard(config, Math.min(column,last), "sample-" + i);
    const day = new Date();
    day.setDate(day.getDate() + [1,0,2,0,0][i]);
    c.title = title;
    c.sample = true;
    c.label = config.labels.length ? (baking ? i : [0,3,1,2,0][i]) % config.labels.length : -1;
    if (baking) {
      c.values = config.fields.map(f => f.type === "number" ? count : f.type === "time" ? time :
        f.type === "text" && f.name === "Customer" ? customer : "");
    } else {
      if (i < 3) c.due = dateString(day);
      if (i === 0) c.notes = "Find a trail with a good view.";
      if (i === 2) c.notes = "Try a few different color palettes.";
    }
    if (i === 2 || (!baking && i === 0)) {
      const steps = baking ? ["Mix dough", "Bake", "Pack"] : i === 0 ?
        ["Choose a trail", "Pack lunch", "Check the weather"] : ["Sketch", "Pick colors", "Print a proof"];
      c.items = steps.map((text,index) => ({text,checked:index <= (i === 2 ? 1 : 0)}));
    }
    cards.push(c);
  });
  return {layout, cards, draft:null};
}

export function saveCard(cards: Card[], item: Card) {
  const edited = {...item, title:item.title.trim(), sample:false,
    items:item.items.map(step => ({...step,text:step.text.trim()})).filter(step => step.text)};
  if (!edited.title) throw new Error("Enter a task title.");
  const previous = cards.find(c => c.id === item.id);
  if (!previous || previous.column !== edited.column) return [...cards.filter(c => c !== previous), edited];
  return cards.map(c => c === previous ? edited : c);
}

// Moving relative to a card ID keeps hidden cards in place during a search.
export function move(cards: Card[], id: string, column: number, before?: string): Card[] {
  const card = cards.find(c => c.id === id);
  if (!card || before === id) return cards;
  const rest = cards.filter(c => c !== card);
  const index = before ? rest.findIndex(c => c.id === before && c.column === column) : rest.length;
  if (index < 0) return cards;
  rest.splice(index, 0, {...card,column,sample:false});
  return rest;
}

export function matches(c: Card, query: string, label: string, config: Config) {
  if (label && String(c.label) !== label) return false;
  const words = [c.title,c.notes,c.due,config.labels[c.label]?.name,...c.values,...c.items.map(step => step.text)];
  return words.join(" ").toLowerCase().includes(query.trim().toLowerCase());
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

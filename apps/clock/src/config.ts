import { z } from "zod";
import { logo } from "./logo";

const name = (max: number) => z.string().min(1).max(max).regex(/^\S[^\r\n\t]*$/, "Enter a name without leading spaces.");

export function zoneSupported(zone: string) {
  try {
    new Intl.DateTimeFormat("en", { timeZone: zone });
    return true;
  } catch { return false; }
}

const city = z.strictObject({
  name: name(32),
  zone: z.string().min(1).max(64).regex(/^[A-Za-z][A-Za-z0-9_.+/-]*$/)
    .refine(zoneSupported, "Choose a time zone available in this browser."),
});
const preset = z.strictObject({ name: name(24), seconds: z.number().int().min(1).max(86399) });
const unique = (items: {name:string}[]) => new Set(items.map(item => item.name.trim().toLowerCase())).size === items.length;
export const schema = z.strictObject({
  title: name(40),
  logo,
  cities: z.array(city).min(1).max(12).refine(unique, "Give each city a different name."),
  presets: z.array(preset).min(1).max(8).refine(unique, "Give each preset a different name."),
  format: z.enum(["12h","24h"]),
  showSeconds: z.boolean(),
  chime: z.boolean(),
  theme: z.strictObject({
    accent: z.string().regex(/^#[0-9a-fA-F]{6}$/),
    palette: z.enum(["ocean","dune","forest","midnight"]),
    font: z.enum(["sans","serif","mono"]),
    icon: z.enum(["clock","globe","focus","coffee"]),
    layout: z.enum(["split","stack"]),
    appearance: z.enum(["system","light","dark"]),
  }),
});
export type Config = z.infer<typeof schema>;

export const starter: Config = {
  title:"Timer & World Clock",
  cities:[
    {name:"New York",zone:"America/New_York"}, {name:"London",zone:"Europe/London"},
    {name:"Tokyo",zone:"Asia/Tokyo"}, {name:"Sydney",zone:"Australia/Sydney"},
  ],
  presets:[{name:"Focus",seconds:1500},{name:"Tea",seconds:180},{name:"Read",seconds:900}],
  format:"12h", showSeconds:false, chime:true,
  theme:{accent:"#126680",palette:"ocean",font:"sans",icon:"clock",layout:"split",appearance:"system"},
};

export const example: Config = {
  title:"Team Focus",
  cities:[
    {name:"San Francisco",zone:"America/Los_Angeles"}, {name:"London",zone:"Europe/London"},
    {name:"Bengaluru",zone:"Asia/Kolkata"}, {name:"Tokyo",zone:"Asia/Tokyo"},
  ],
  presets:[{name:"Focus",seconds:1500},{name:"Short break",seconds:300},{name:"Long break",seconds:900}],
  format:"24h", showSeconds:true, chime:false,
  theme:{accent:"#5b50c9",palette:"midnight",font:"sans",icon:"focus",layout:"split",appearance:"dark"},
};

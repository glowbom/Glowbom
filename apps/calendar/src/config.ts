import { z } from "zod";
import { logo } from "./logo";

const text = (length:number) => z.string().min(1).max(length)
  .regex(/^\S[^\r\n\t]*$/, "Use a name without leading spaces or line breaks.");
const color = z.string().regex(/^#[\da-fA-F]{6}$/);
export const schema = z.strictObject({
  title:text(40),
  logo,
  weekStart:z.enum(["sunday","monday"]),
  format:z.enum(["12h","24h"]),
  duration:z.number().int().min(5).max(480),
  calendars:z.array(z.strictObject({name:text(24),color})).min(1).max(8)
    .refine(items => new Set(items.map(c => c.name.trim().toLowerCase())).size === items.length,
      "Give each calendar a different name."),
  theme:z.strictObject({
    accent:color,
    palette:z.enum(["coral","lilac","lagoon","meadow"]),
    font:z.enum(["sans","serif","mono"]),
    icon:z.enum(["calendar","sun","briefcase","leaf"]),
    layout:z.enum(["split","stack"]),
    appearance:z.enum(["system","light","dark"]),
  }),
});
export type Config = z.infer<typeof schema>;

export const starter:Config = {
  title:"Calendar",weekStart:"sunday",format:"12h",duration:60,
  calendars:[{name:"Personal",color:"#137b73"},{name:"Work",color:"#4567c0"},{name:"Family",color:"#b75b15"}],
  theme:{accent:"#bd4231",palette:"coral",font:"sans",icon:"calendar",layout:"split",appearance:"system"},
};

export const example:Config = {
  title:"Studio Week",weekStart:"monday",format:"24h",duration:30,
  calendars:[{name:"Design",color:"#7654b3"},{name:"Production",color:"#087d7d"},{name:"Review",color:"#c74f50"}],
  theme:{accent:"#6743ac",palette:"lilac",font:"sans",icon:"briefcase",layout:"split",appearance:"system"},
};

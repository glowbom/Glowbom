import { z } from "zod";
import { logo } from "./logo";

const text = (max:number) => z.string().min(1).max(max)
  .regex(/^\S[^\r\n\t]*$/, "Enter text without leading spaces or line breaks.");
const color = z.string().regex(/^#[0-9a-fA-F]{6}$/);
export const symbols = ["walk","water","book","sun","heart","exercise","leaf","journal","moon","coffee"] as const;
export const habit = z.strictObject({ name:text(40), color, icon:z.enum(symbols) });
export type Habit = z.infer<typeof habit>;
export const normalized = (name:string) => name.trim().toLowerCase();
export const schema = z.strictObject({
  logo,
  title:text(40),
  message:text(100),
  weekStart:z.enum(["monday","sunday"]),
  habits:z.array(habit).min(1).max(16).refine(list =>
    new Set(list.map(item => normalized(item.name))).size === list.length, "Use different habit names."),
  theme:z.strictObject({
    accent:color,
    palette:z.enum(["mint","sand","sky","lilac"]),
    font:z.enum(["sans","serif","mono"]),
    icon:z.enum(["leaf","heart","sun","exercise"]),
    layout:z.enum(["split","stack"]),
    density:z.enum(["roomy","compact"]),
    appearance:z.enum(["system","light","dark"]),
  }),
});
export type Config = z.infer<typeof schema>;
export const starter:Config = {
  title:"Habits", message:"One small step at a time.", weekStart:"monday",
  habits:[
    {name:"Drink water",icon:"water",color:"#3179cc"},
    {name:"Exercise",icon:"exercise",color:"#db762d"},
    {name:"Read a book",icon:"book",color:"#8966d6"},
    {name:"Get outside",icon:"sun",color:"#218462"},
  ],
  theme:{accent:"#006a50",palette:"mint",font:"sans",icon:"leaf",layout:"split",density:"roomy",appearance:"system"},
};

export const example:Config = {
  title:"Fresh Start",message:"Every day is a new beginning.",weekStart:"sunday",
  habits:[
    {name:"Stay alcohol-free",icon:"heart",color:"#b34450"},
    {name:"Take a walk",icon:"walk",color:"#2d7968"},
    {name:"Write a reflection",icon:"journal",color:"#b05d25"},
  ],
  theme:{accent:"#964825",palette:"sand",font:"serif",icon:"sun",layout:"split",density:"roomy",appearance:"system"},
};

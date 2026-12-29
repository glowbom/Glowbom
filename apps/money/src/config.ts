import { z } from "zod";
import { logo } from "./logo";

const name = (n: number) => z.string().min(1).max(n)
  .regex(/^\S[^\r\n\t]*$/, "Enter a name without leading spaces.");
const color = z.string().regex(/^#[0-9a-fA-F]{6}$/);
export const currencies = ["USD","EUR","GBP","CAD","AUD","NZD","BRL","MXN","INR","CHF","CNY","HKD","SGD","ZAR","SEK","NOK","DKK","PLN"] as const;
export const cents = z.number().int().min(0).max(99_999_999_999);
export const schema = z.strictObject({
  logo,
  title: name(40),
  currency: z.enum(currencies),
  monthlyBudgetCents: cents,
  categories: z.array(z.strictObject({ name: name(32), color })).min(1).max(16)
    .refine(items => new Set(items.map(item => item.name.trim().toLowerCase())).size === items.length,
      "Use different category names."),
  theme: z.strictObject({
    accent: color,
    palette: z.enum(["mint","bakery","sky","plum"]),
    font: z.enum(["sans","serif","mono"]),
    icon: z.enum(["wallet","bakery","work","home"]),
    layout: z.enum(["split","stack"]),
    density: z.enum(["roomy","compact"]),
    appearance: z.enum(["system","light","dark"]),
  }),
});
export type Config = z.infer<typeof schema>;
export const starter: Config = {
  title:"Money", currency:"USD", monthlyBudgetCents:0,
  theme:{accent:"#00694e",palette:"mint",font:"sans",icon:"wallet",layout:"split",density:"roomy",appearance:"system"},
  categories:[
    {name:"Groceries",color:"#00a97c"}, {name:"Home",color:"#8664dc"}, {name:"Transport",color:"#ee9826"},
    {name:"Dining",color:"#eb6653"}, {name:"Shopping",color:"#4386ee"}, {name:"Health",color:"#449498"},
    {name:"Pay",color:"#058349"}, {name:"Other",color:"#71839b"},
  ],
};
export const example: Config = {
  title:"Bakery Budget", currency:"USD", monthlyBudgetCents:120000,
  theme:{accent:"#a64126",palette:"bakery",font:"serif",icon:"bakery",layout:"split",density:"roomy",appearance:"system"},
  categories:[
    {name:"Ingredients",color:"#dc7347"}, {name:"Packaging",color:"#519580"}, {name:"Equipment",color:"#8876bf"},
    {name:"Delivery",color:"#e7ad35"}, {name:"Sales",color:"#398a55"},
  ],
};

import { z } from "zod";
import { logo } from "./logo";

const name = (max: number) => z.string().min(1).max(max).regex(/^\S[^\r\n\t]*$/, "Enter a name without leading spaces.");
const color = z.string().regex(/^#[0-9a-fA-F]{6}$/);
const tag = z.strictObject({ name: name(32), color });
export const kinds = ["text", "number", "date", "time"] as const;
const field = z.strictObject({ name: name(32), type: z.enum(kinds) });
const unique = (items: {name: string}[]) =>
  new Set(items.map(item => item.name.trim().toLowerCase())).size === items.length;

export const schema = z.strictObject({
  logo,
  title: name(40),
  theme: z.strictObject({
    accent: color,
    palette: z.enum(["sky", "bakery", "sage", "plum"]),
    font: z.enum(["sans", "serif", "mono"]),
    icon: z.enum(["board", "bakery", "work", "home"]),
    layout: z.enum(["board", "list"]),
    density: z.enum(["roomy", "compact"]),
    appearance: z.enum(["system", "light", "dark"]),
  }),
  columns: z.array(tag).min(2).max(8).refine(unique, "Use different column names."),
  labels: z.array(tag).max(12).refine(unique, "Use different label names."),
  fields: z.array(field).max(6).refine(unique, "Use different field names."),
});
export type Config = z.infer<typeof schema>;
export type Tag = z.infer<typeof tag>;

export const starter: Config = {
  title: "Tasks",
  theme: { accent: "#4155c6", palette: "sky", font: "sans", icon: "board", layout: "board", density: "roomy", appearance: "system" },
  columns: [
    { name: "To do", color: "#64748b" },
    { name: "Doing", color: "#e48d20" },
    { name: "Done", color: "#119875" },
  ],
  labels: [
    { name: "Personal", color: "#8545c9" },
    { name: "Work", color: "#2863db" },
    { name: "Home", color: "#1a896a" },
    { name: "Errands", color: "#d45a31" },
  ],
  fields: [],
};
export const example: Config = {
  title: "Bakery Orders",
  theme: { accent: "#a74427", palette: "bakery", font: "serif", icon: "bakery", layout: "board", density: "roomy", appearance: "system" },
  columns: [
    { name: "New orders", color: "#ae5b44" },
    { name: "Baking", color: "#d48313" },
    { name: "Ready", color: "#6e6732" },
    { name: "Picked up", color: "#1c8668" },
  ],
  labels: [
    { name: "Classic", color: "#a54528" },
    { name: "Gift box", color: "#8d4673" },
    { name: "Party", color: "#1e7773" },
  ],
  fields: [
    { name: "Customer", type: "text" },
    { name: "Cookie count", type: "number" },
    { name: "Pickup time", type: "time" },
  ],
};

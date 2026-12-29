import { logo } from "./logo";
import { z } from "zod";

const label = (max: number) => z.string().min(1).max(max).regex(/^\S[^\r\n\t]*$/);
const distinct = (values: string[]) =>
  new Set(values.map(value => value.trim().toLowerCase())).size === values.length;

export const schema = z.strictObject({
  logo,
  title: label(36),
  theme: z.strictObject({
    accent: z.string().regex(/^#[0-9a-fA-F]{6}$/),
    typeface: z.enum(["sans", "serif", "mono"]),
    paper: z.enum(["plain", "ruled"]),
    width: z.enum(["narrow", "wide"]),
    icon: z.enum(["notebook", "kitchen", "journal"]),
  }),
  folders: z.array(label(32)).min(1).max(12).refine(distinct, "Use different folder names."),
  templates: z.array(z.strictObject({
    name: label(36),
    icon: z.enum(["list", "calendar", "sun", "book", "chef", "leaf"]),
    body: z.string().max(4000),
    items: z.array(label(200)).max(30),
  })).min(1).max(6).refine(values => distinct(values.map(v => v.name)), "Use different template names."),
  sort: z.enum(["recent", "alphabetical"]),
  showWordCount: z.boolean(),
});

export type Config = z.infer<typeof schema>;
export type Template = Config["templates"][number];

export const starter: Config = {
  title: "Notes",
  theme: { accent: "#5141bb", typeface: "sans", paper: "plain", width: "wide", icon: "notebook" },
  folders: ["Personal", "Work", "Ideas"],
  templates: [
    { name: "Shopping list", icon: "list", body: "", items: ["Bread", "Milk", "Apples"] },
    { name: "Meeting notes", icon: "calendar", body: "Agenda\n\n\nDecisions\n\n\nNext steps\n", items: [] },
    { name: "Daily journal", icon: "sun", body: "What happened today?\n\n\nOne thing I learned\n\n\nTomorrow I want to\n", items: [] },
  ],
  sort: "recent",
  showWordCount: true,
};

export const example: Config = {
  title: "Recipe Book",
  theme: { accent: "#286349", typeface: "serif", paper: "ruled", width: "narrow", icon: "kitchen" },
  folders: ["Breakfast", "Lunch", "Dinner", "Desserts"],
  templates: [
    { name: "Family recipe", icon: "book", body: "Servings\n\nIngredients\n\n\nMethod\n\n\nFamily story\n", items: [] },
    { name: "Baking sheet", icon: "chef", body: "Oven temperature\n\nBake time\n\nIngredients by weight\n\n\nMethod\n", items: [] },
    { name: "Farmers market", icon: "leaf", body: "Seasonal finds\n", items: ["Fruit", "Vegetables", "Fresh herbs"] },
  ],
  sort: "alphabetical",
  showWordCount: false,
};

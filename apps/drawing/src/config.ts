import { z } from "zod";
import { logo } from "./logo";

export const color = z.string().regex(/^#[0-9a-fA-F]{6}$/);
export const schema = z.strictObject({
  title: z.string().min(1).max(40).regex(/^\S[^\r\n\t]*$/, "Enter an app name without leading spaces."),
  logo,
  theme: z.strictObject({
    accent: color,
    palette: z.enum(["lagoon", "sand", "lilac", "slate"]),
    font: z.enum(["sans", "serif", "mono"]),
    icon: z.enum(["brush", "pencil", "pixels", "flower"]),
    appearance: z.enum(["system", "light", "dark"]),
  }),
  mode: z.enum(["pen", "pixel"]),
  background: color,
  colors: z.array(color).min(2).max(12).refine(
    items => new Set(items.map(c => c.toLowerCase())).size === items.length, "Choose different swatch colors."),
  width: z.number().int().min(1).max(64),
  guides: z.boolean(),
});
export type Config = z.infer<typeof schema>;

export const starter: Config = {
  title: "Drawing",
  theme: { accent: "#007662", palette: "lagoon", font: "sans", icon: "brush", appearance: "system" },
  mode: "pen", background: "#fffdf7", width: 12, guides: false,
  colors: ["#173b44", "#17786a", "#60b995", "#486dd4", "#9262cc", "#e55778", "#f78243", "#ffc64b"],
};

export const example: Config = {
  title: "Pixel Studio",
  theme: { accent: "#6145c2", palette: "lilac", font: "mono", icon: "pixels", appearance: "system" },
  mode: "pixel", background: "#fff8e9", width: 1, guides: true,
  colors: ["#342b61", "#238761", "#ffc447", "#f35a7b", "#9060cd", "#4779cb", "#73d5bb", "#ff924a"],
};

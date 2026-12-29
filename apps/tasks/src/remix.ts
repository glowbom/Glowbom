import { setupZip } from "./pack.js";
import { z } from "zod";
import { schema, starter, example, type Config } from "./config";
import { name } from "../package.json";

export const app = name.replace(/^glowbom-/, "");
export const limit = 256 * 1024;
export const pack = z.strictObject({ app: z.literal(app), version: z.literal(1), config: schema });
export const encode = (config: Config) => JSON.stringify({ app, version: 1, config }, null, 2);
export const key = "glowbom." + app + ".versions.v1";

export function decode(text: string): Config {
  if (new Blob([text]).size > limit) throw new Error("Choose one JSON file up to 256 KiB.");
  let json: unknown;
  try {
    json = JSON.parse(text);
  } catch {
    throw new Error("This file is not valid JSON. Download a fresh starter and try again.");
  }
  const parsed = pack.safeParse(json);
  if (!parsed.success) {
    const issue = parsed.error.issues[0];
    if (issue.path[0] === "config") {
      throw new Error("Check " + issue.path.join(".") + ". " + issue.message.slice(0, 140));
    }
    throw new Error("Choose a version 1 " + starter.title + " file with only app, version and config.");
  }
  return parsed.data.config;
}

export const versionsSchema = z.strictObject({
  active: z.string(),
  copies: z.array(z.strictObject({ id: z.string(), config: schema })),
});
export type Versions = z.infer<typeof versionsSchema>;
export const original = { id: "original", config: starter };
export const empty: Versions = { active: original.id, copies: [] };

export function load(): Versions {
  const raw = localStorage.getItem(key);
  if (raw === null) return empty;
  return versionsSchema.parse(JSON.parse(raw));
}

export function saveFile(config: Config) {
  const link = document.createElement("a");
  link.href = URL.createObjectURL(new Blob([encode(config)], { type: "application/json" }));
  link.download = app + ".json";
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 5000);
}

export function filesForBuild() {
  return {
    "starter.zip": setupZip(encode(schema.parse(starter)), app),
    "example.zip": setupZip(encode(schema.parse(example)), app),
    "starter.json": encode(schema.parse(starter)),
    "example.json": encode(schema.parse(example)),
    "schema.json": JSON.stringify(z.toJSONSchema(pack), null, 2),
  };
}

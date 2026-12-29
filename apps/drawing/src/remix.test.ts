import { describe, expect, it } from "vitest";
import { example, starter } from "./config";
import { app, decode, encode, filesForBuild, limit } from "./remix";

describe("Portable copies", () => {
  it("publishes both valid templates and their schema", () => {
    const files = filesForBuild();
    expect(decode(files["starter.json"])).toEqual(starter);
    expect(decode(files["example.json"])).toEqual(example);
    expect(JSON.parse(files["schema.json"]).additionalProperties).toBe(false);
    expect(JSON.parse(encode(starter))).toEqual({ app, version: 1, config: starter });
  });

  it("rejects malformed, oversized and unrelated files", () => {
    const base = JSON.parse(encode(example));
    for (const patch of [{ app: "other" }, { version: 2 }, { records: [] },
      { config: { ...example, extra: "unknown" } }, { config: { ...example, theme: {} } }]) {
      expect(() => decode(JSON.stringify({ ...base, ...patch }))).toThrow();
    }
    expect(() => decode("{")).toThrow();
    expect(() => decode(" ".repeat(limit) + encode(example))).toThrow();
  });
});

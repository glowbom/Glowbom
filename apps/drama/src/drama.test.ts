import { BlobWriter, TextReader, ZipWriter } from "@zip.js/zip.js/lib/zip-core-native.js";
import { describe, expect, it } from "vitest";
import { attachment, exportZip, importZip, referenced } from "./archive";
import { starter, example, schema } from "./config";
import { encode } from "./remix";

const jpg = new File([new Uint8Array([255,216,255,224,1])], "still.jpg", { type: "image/jpeg" });
const short = structuredClone(starter);
short.episodes[0].scenes[0].media = "images/still.jpg";

async function archive(entries: Record<string, string>, level = 0) {
  const writer = new ZipWriter(new BlobWriter(), { useWebWorkers: false, level });
  for (const [path, contents] of Object.entries(entries)) await writer.add(path, new TextReader(contents));
  return writer.close();
}

describe("Drama series", () => {
  it("round-trips the starter, strips detached media and keeps script-only copies small", async () => {
    const blob = await exportZip(short, new Map([["images/still.jpg", jpg], ["unused.jpg", jpg]]));
    const opened = await importZip(blob);
    expect(opened.config).toEqual(short);
    expect(opened.media.size).toBe(1);
    expect(opened.media.get("images/still.jpg")?.type).toBe("image/jpeg");
    expect(await opened.media.get("images/still.jpg")?.text()).toBe(await jpg.text());
    const plain = await importZip(await exportZip(example, new Map()));
    expect(plain.config).toEqual(example);
    expect(plain.media.size).toBe(0);
  });

  it("supports a deflated JSON manifest", async () => {
    const blob = await archive({"drama.json":encode(starter)}, 6);
    expect((await importZip(blob)).config).toEqual(starter);
  });

  it("refuses malformed archives and invalid manifests", async () => {
    await expect(importZip(new Blob(["bad"]))).rejects.toThrow(/ZIP/);
    await expect(importZip(await archive({"drama.json": "bad"}))).rejects.toThrow(/JSON/);
    await expect(importZip(await archive({"show/drama.json": encode(starter)}))).rejects.toThrow(/drama.json/);
    await expect(importZip(await archive({"drama.json": "x".repeat(262145)}))).rejects.toThrow(/256 KiB/);
    await expect(importZip({size: 1024**3 + 1} as Blob)).rejects.toThrow(/1 GiB/);
  });

  it("rejects non-local paths, scripts and absent media", async () => {
    for (const path of ["https://x/one.jpg","../hidden.jpg","./a.jpg","b//a.mp4","movie.svg","file:one.jpg","a/../../b.png","folder\\bad.mp4"]) {
      const wrong = structuredClone(short);
      wrong.episodes[0].scenes[0].media = path;
      expect(schema.safeParse(wrong).success).toBe(false);
    }
    expect(() => referenced(short,new Map())).toThrow(/Missing/);
    await expect(importZip(await archive({"drama.json":encode(short)}))).rejects.toThrow(/Missing/);
    await expect(importZip(await archive({"drama.json":encode(short),"images/still.jpg":"<html></html>"}))).rejects.toThrow(/media/);
    await expect(importZip(await archive({"drama.json":encode(starter),"index.js":"alert(1)"}))).rejects.toThrow(/only/);
    await expect(importZip(await archive({"drama.json":encode(starter),"extra.jpg":"untouched"}))).rejects.toThrow(/unused/);
  });

  it("local attachments use independent names and check content", async () => {
    const file = await attachment(jpg);
    expect(file.path).toMatch(/^media\/[a-f0-9-]+\.jpg$/);
    expect((await attachment(jpg)).path).not.toBe(file.path);
    await expect(attachment(new File(["not a clip"], "clip.webm"))).rejects.toThrow(/media/);
    await expect(attachment(new File(["<svg/>"], "a.svg"))).rejects.toThrow(/JPG/);
  });

  it("enforces episode and scene limits and supports cancellation", async () => {
    const sample = starter.episodes[0];
    expect(schema.safeParse({...starter, episodes:[]}).success).toBe(false);
    expect(schema.safeParse({...starter, episodes:Array(25).fill(sample)}).success).toBe(false);
    for (const seconds of [0,.5,121]) {
      const bad = structuredClone(sample);
      bad.scenes[0].seconds = seconds;
      expect(schema.safeParse({...starter,episodes:[bad]}).success).toBe(false);
    }
    const abort = new AbortController();
    abort.abort();
    await expect(importZip(await archive({"drama.json": encode(starter)}), abort.signal)).rejects.toThrow();
  });
});


import { BlobReader, BlobWriter, TextReader, ZipReader, ZipWriter } from "@zip.js/zip.js/lib/zip-core-native.js";
import { describe, expect, it } from "vitest";
import { attachment, exportZip, importFile, importZip, referenced } from "./archive";
import { schema, starter, type Config, type Item } from "./config";
import { decode, encode, filesForBuild } from "./remix";
import { initial } from "./storage";

const png = new File([Uint8Array.from(atob("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jR70AAAAASUVORK5CYII="), c=>c.charCodeAt(0))],"sample.png",{ type:"image/png" });
const image:Item = {id:"hello",x:0,y:30,w:100,h:200,color:"#fafafa",kind:"image",media:"images/card.png"};
const board:Config = {...starter,items:[image]};
const files = new Map([["images/card.png", png]]);
async function archive(entries:Record<string,string>, level = 0) {
  const writer = new ZipWriter(new BlobWriter(), {useWebWorkers:false, level});
  for (const [path,contents] of Object.entries(entries)) await writer.add(path,new TextReader(contents));
  return writer.close();
}

describe("Canvas ZIP",()=>{
  it("round-trips just referenced media and supports image reuse",async () => {
    const more = {...board,items:[image,{...image,id:"2"}]};
    const exported = await exportZip(more,new Map([...files,["images/deleted.png",png]]));
    const active = await importZip(exported);
    expect(active.config).toEqual(more);
    expect(active.media.size).toBe(1);
    expect(await active.media.get("images/card.png")?.arrayBuffer()).toEqual(await png.arrayBuffer());
  });
  it("exports the exact public manifest at the root", async () => {
    const bytes = filesForBuild()["starter.json"];
    const reader = new ZipReader(new BlobReader(await exportZip(decode(bytes),new Map())),{useWebWorkers:false});
    const entries = await reader.getEntries();
    expect(entries.map(e=>e.filename)).toEqual(["canvas.json"]);
    const manifest = entries[0];
    if (manifest.directory) throw Error();
    expect(await (await manifest.getData(new BlobWriter())).text()).toEqual(bytes);
    await reader.close();
  });
  it("accepts Deflate and image-free JSON",async () => {
    const zip = await archive({"canvas.json":encode(starter)},6);
    expect((await importZip(zip)).config).toEqual(starter);
    expect((await importFile(new File([encode(starter)], "legacy.json"))).config).toEqual(starter);
    await expect(importFile(new File([encode(board)],"board.json"))).rejects.toThrow("Missing");
  });
  it("rejects invalid or damaged boards, extras and missing files",async () => {
    for (const media of ["images/file.svg","../file.png","https://site.test/pic.png","./image.jpg","/photo.jpg"]) {
      expect(schema.safeParse({...starter,items:[{...image,media}]}).success).toBe(false);
    }
    expect(() => referenced(board,new Map())).toThrow("Missing");
    await expect(importZip(new Blob(["bad"]))).rejects.toThrow(/ZIP/);
    await expect(importZip({size:64*1024*1024+1} as Blob)).rejects.toThrow(/64 MiB/);
    await expect(importZip(await archive({"canvas.json":encode(board)}))).rejects.toThrow(/Missing/);
    await expect(importZip(await archive({"data/canvas.json":"bad"}))).rejects.toThrow(/canvas.json/);
    await expect(importZip(await archive({"canvas.json":encode(starter),"photo.jpg":"extra"}))).rejects.toThrow(/unused/);
    await expect(importZip(await archive({"canvas.json":encode(board),"images/card.png":"fake"}))).rejects.toThrow(/valid/);
    await expect(importZip(await archive({"canvas.json":encode(starter),"script.js":"no"}))).rejects.toThrow(/only/);
    await expect(importZip(await archive({"canvas.json":"x".repeat(262145)},6))).rejects.toThrow(/256 KiB/);
    const cancel = new AbortController();
    cancel.abort();
    await expect(importZip(await archive({"canvas.json":"bad"}),cancel.signal)).rejects.toThrow();
  });
  it("gives each attachment a private name and rejects fake images",async () => {
    const image = await attachment(png);
    expect(image.path).toMatch(/^images\/[0-9a-f-]+\.png$/);
    expect((await attachment(png)).path).not.toBe(image.path);
    await expect(attachment(new File(["hello"], "fake.png"))).rejects.toThrow("Choose a valid");
  });
  it("keeps valid object relationships",() => {
    expect(schema.safeParse({...board,items:[image,image]}).success).toBe(false);
    for (const patch of [{kind:"note"},{media:undefined},{w:-1},{from:"bogus"},{kind:"arrow",media:undefined,to:"hello"}])
      expect(schema.safeParse({...board,items:[{...image,...patch}]}).success).toBe(false);
    expect(initial().saved.media).not.toBe(initial().saved.media);
  });
});

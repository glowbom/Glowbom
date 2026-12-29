import { BlobWriter, TextReader, ZipWriter } from "@zip.js/zip.js/lib/zip-core-native.js";
import { describe, it, expect } from "vitest";
import type { KaraokeProject } from "../types";
import { readArchive, writeArchive, reviewProject } from "./archive";

const silent = "data:audio/wav;base64,UklGRigAAABXQVZFZm10IBAAAAABAAEAQB8AAEAfAAABAAgAZGF0YQQAAACAgICA";
const sample: KaraokeProject = {
  format:"karaoke-project",version:1,title:"Timing practice",artist:"",lyrics:"Ready",
  cues:[{id:"one",text:"Ready",startMs:0,endMs:300}],
  vocalAudio:{name:"silent.wav",mimeType:"audio/wav",dataUrl:silent},backgroundMode:"stage",
  createdAt:"2026-01-01T00:00:00Z",updatedAt:"2026-01-01T00:00:00Z",
};
async function zip(...names: string[]) {
  const writer = new ZipWriter(new BlobWriter(),{level:0,useWebWorkers:false});
  for (const name of names) await writer.add(name,new TextReader(JSON.stringify(sample)));
  return writer.close();
}

describe("Karaoke ZIP projects", () => {
  it("round trips a local project and retains v1 JSON",async () => {
    expect(reviewProject(JSON.stringify(sample))).toEqual(sample);
    const result = await readArchive(await writeArchive(sample));
    expect(result).toEqual({...sample,updatedAt:result.updatedAt});
  });
  it("requires one root manifest and nothing else",async () => {
    for (const names of [[],["other.json"],["a/karaoke.json"],["karaoke.json","extra.txt"]]) {
      await expect(readArchive(await zip(...names))).rejects.toThrow();
    }
    await expect(readArchive(new Blob(["invalid"]))).rejects.toThrow(/ZIP/);
  });
  it("rejects references, incorrect media, bad cue data and unrelated settings",() => {
    for (const patch of [
      {vocalAudio:{...sample.vocalAudio,dataUrl:"https://example.com/audio.mp3"}},
      {backgroundImage:{...sample.vocalAudio,dataUrl:silent.replace("audio/wav","image/png")}},
      {instrumentalAudio:{...sample.vocalAudio,dataUrl:silent+"@@@@@"}},
      {cues:[null]}, {cues:[...sample.cues,...sample.cues]}, {artist:[]}, {version:2},
      {cues:[{...sample.cues[0],startMs:-1}]},
    ]) expect(() => reviewProject(JSON.stringify({...sample,...patch}))).toThrow();
  });
  it("stops oversized or canceled imports",async () => {
    await expect(readArchive({size:64*1024*1024+1} as Blob)).rejects.toThrow(/64 MiB/);
    const controller = new AbortController();
    controller.abort();
    await expect(readArchive(await zip("karaoke.json"),controller.signal)).rejects.toThrow();
  });
});

import { BlobReader, BlobWriter, TextReader, ZipReader, ZipWriter, type FileEntry } from "@zip.js/zip.js/lib/zip-core-native.js";
import { mediaPath, type Config } from "./config";
import { decode, encode, limit } from "./remix";

export type Media = Map<string, Blob>;
export type Board = {config:Config; media:Media};
const MiB = 1024 * 1024;
const maxArchive = 64 * MiB;
const oversized = "Use a ZIP up to 64 MiB. Keep each image within 10 MiB.";
const mime: Record<string, string> = {
  jpg:"image/jpeg", jpeg:"image/jpeg", webp:"image/webp", png:"image/png",
};
const typeFor = (path: string) => mime[path.split(".").pop() ?? ""];
class Invalid extends Error {}

// Limit the ZIP directory size before the library allocates it.
class LocalReader extends BlobReader {
  override async readUint8Array(offset:number, length:number) {
    if (length > 4 * MiB) throw new Invalid("Try a ZIP with a smaller index.");
    return super.readUint8Array(offset,length);
  }
}

export function paths(config:Config) {
  return new Set(config.items.flatMap(i => i.media ? [i.media] : []));
}

function checkSize(size:number) {
  if (size <= 0 || size > 10 * MiB) throw new Invalid(oversized);
}

// The editor also holds removed images in memory so Undo can bring them back.
export function referenced(config:Config, media:Media) {
  const result:Media = new Map();
  let total = 0;
  for (const path of paths(config)) {
    const file = media.get(path);
    if (!file) throw new Invalid("Missing " + path + ". Import the ZIP with its matching images.");
    checkSize(file.size);
    total += file.size;
    result.set(path,file);
  }
  if (result.size > 100 || total > 60 * MiB)
    throw new Invalid("Keep up to 100 images with a combined size of 60 MiB.");
  return result;
}

async function verify(file:Blob, type:string) {
  const head = new Uint8Array(await file.slice(0,12).arrayBuffer());
  const ascii = String.fromCharCode(...head);
  const valid = {
    "image/png":ascii.startsWith("\x89PNG\r\n\x1a\n"),
    "image/jpeg":ascii.startsWith("\xff\xd8\xff"),
    "image/webp":ascii.startsWith("RIFF") && ascii.slice(8) === "WEBP",
  }[type];
  if (!valid) throw new Invalid("Choose a valid JPG, PNG or WebP image.");
}

export async function attachment(file:File) {
  const suffix = file.name.split(".").pop()?.toLowerCase() ?? "";
  const path = "images/" + crypto.randomUUID() + "." + suffix;
  if (!mediaPath.safeParse(path).success) throw new Invalid("Choose a JPG, PNG or WebP image.");
  checkSize(file.size);
  const type = typeFor(path);
  await verify(file,type);
  return {path, blob:file.slice(0,file.size,type)};
}

async function readDocument(file:Blob) {
  const text = new TextDecoder("utf-8",{fatal:true}).decode(await file.arrayBuffer());
  return decode(text);
}

export async function importFile(file:File, signal?:AbortSignal):Promise<Board> {
  if (/\.zip$/i.test(file.name)) return importZip(file, signal);
  if (!/\.json$/i.test(file.name) || file.size > limit)
    throw new Invalid("Choose a board ZIP or a JSON file up to 256 KiB.");
  const config = await readDocument(file);
  return {config, media:referenced(config,new Map())};
}

export async function importZip(zip:Blob, signal?:AbortSignal):Promise<Board> {
  if (!zip.size || zip.size > maxArchive) throw new Invalid(oversized);
  const reader = new ZipReader(new LocalReader(zip), {useWebWorkers:false, strictness:"strict"});
  const files = new Map<string,FileEntry>();
  let entries = 0, unpacked = 0;
  const read = (entry: FileEntry, type:string) =>
    entry.getData(new BlobWriter(type), {checkCrc32:true, checkOverlappingEntry:true, signal});
  try {
    for await (const entry of reader.getEntriesGenerator()) {
      signal?.throwIfAborted();
      if (++entries > 128) throw new Invalid("Keep the ZIP within 128 entries, including folders.");
      if (entry.encrypted || entry.symlink) throw new Invalid("Remove passwords and symbolic links.");
      if (entry.directory) continue;
      const path = entry.filename;
      if (files.has(path)) throw new Invalid("Remove duplicate filenames from your ZIP.");
      if (![0,8].includes(entry.compressionMethod)) throw new Invalid("Choose Store or Deflate compression.");
      if (path === "canvas.json") {
        if (entry.uncompressedSize > limit) throw new Invalid("Keep canvas.json within 256 KiB.");
      } else {
        if (!mediaPath.safeParse(path).success) throw new Invalid("Include only canvas.json and its local JPG, PNG or WebP images.");
        checkSize(entry.uncompressedSize);
        unpacked += entry.uncompressedSize;
        if (unpacked > 60 * MiB) throw new Invalid("Keep the total image size within 60 MiB.");
      }
      files.set(path,entry);
    }
    const manifest = files.get("canvas.json");
    if (!manifest) throw new Invalid("Place canvas.json at the top level of the ZIP.");
    let config:Config;
    const json = await read(manifest,"application/json");
    try { config = await readDocument(json); }
    catch (e) { throw new Invalid(e instanceof Error ? e.message : "Check canvas.json."); }
    const media:Media = new Map();
    for (const path of paths(config)) {
      signal?.throwIfAborted();
      const entry = files.get(path);
      if (!entry) throw new Invalid("Missing " + path + ". Add it to the ZIP and try again.");
      const type = typeFor(path);
      const file = await read(entry,type);
      await verify(file,type);
      media.set(path,file);
    }
    if (media.size + 1 !== files.size) throw new Invalid("Remove unused images from the ZIP.");
    return {config, media:referenced(config,media)};
  } catch (e) {
    if (e instanceof Invalid || signal?.aborted) throw e;
    throw new Invalid("Cannot read this ZIP. Try exporting it again using Store.");
  } finally {
    await reader.close();
  }
}

export async function exportZip(config:Config, media:Media, signal?:AbortSignal) {
  const text = encode(config);
  decode(text);
  const files = referenced(config,media);
  const writer = new ZipWriter(new BlobWriter("application/zip"), {level:0, useWebWorkers:false});
  await writer.add("canvas.json",new TextReader(text),{signal});
  for (const [path,file] of files) await writer.add(path,new BlobReader(file),{signal});
  return writer.close();
}

import {
  BlobReader, BlobWriter, TextReader, ZipReader, ZipWriter, type FileEntry,
} from "@zip.js/zip.js/lib/zip-core-native.js";
import { mediaPath, type Config } from "./config";
import { decode, encode, limit } from "./remix";

export type Media = Map<string, Blob>;
const MiB = 1024 * 1024;
const maxArchive = 1024 * MiB;
const oversized = "Use a ZIP up to 1 GiB, videos up to 512 MiB and images up to 20 MiB. Try one episode at a time or ask a coding agent in Glowbom Desktop to split your series.";
const mime: Record<string, string> = {
  jpg: "image/jpeg", jpeg: "image/jpeg", webp: "image/webp", png: "image/png",
  mp4: "video/mp4", webm: "video/webm",
};
const typeFor = (path: string) => mime[path.split(".").pop() ?? ""];
class Invalid extends Error {}

// Bound single reads too, including the reader's central directory allocation.
class LocalReader extends BlobReader {
  override async readUint8Array(offset: number, length: number) {
    if (length > 4 * MiB) throw new Invalid("The ZIP index is too large. Try a smaller series.");
    return super.readUint8Array(offset, length);
  }
}

export function paths(config: Config) {
  return new Set(config.episodes.flatMap(e => e.scenes.flatMap(s => s.media ? [s.media] : [])));
}

export function referenced(config: Config, media: Media) {
  const result: Media = new Map();
  let total = 0;
  for (const path of paths(config)) {
    const file = media.get(path);
    if (!file) throw new Invalid("Missing " + path + ". Import the ZIP with the matching media or remove the attachment.");
    result.set(path, file);
    total += file.size;
  }
  if (result.size > 200 || total > maxArchive - MiB) throw new Invalid("Use at most 200 media files. " + oversized);
  return result;
}

async function verify(file: Blob, type: string) {
  const head = new Uint8Array(await file.slice(0, 12).arrayBuffer());
  const ascii = String.fromCharCode(...head);
  const valid = {
    "image/png": ascii.startsWith("\x89PNG\r\n\x1a\n"),
    "image/jpeg": ascii.startsWith("\xff\xd8\xff"),
    "image/webp": ascii.startsWith("RIFF") && ascii.slice(8) === "WEBP",
    "video/webm": ascii.startsWith("\x1aE\xdf\xa3"),
    "video/mp4": ascii.slice(4, 8) === "ftyp",
  }[type];
  if (!valid) throw new Invalid("Check your media. Choose a valid JPG, PNG, WebP, MP4 or WebM file.");
}

function checkSize(type: string, size: number) {
  if (size <= 0 || size > (type.startsWith("video/") ? 512 : 20) * MiB) throw new Invalid(oversized);
}

export async function attachment(file: File) {
  const suffix = file.name.split(".").pop()?.toLowerCase() ?? "";
  const path = "media/" + crypto.randomUUID() + "." + suffix;
  const type = typeFor(path);
  if (!mediaPath.safeParse(path).success) throw new Invalid("Choose a JPG, PNG, WebP, MP4 or WebM file.");
  checkSize(type, file.size);
  await verify(file, type);
  return { path, blob: file.slice(0, file.size, type) };
}

async function readAsset(zip: Blob, entry: FileEntry, type: string, signal?: AbortSignal) {
  if (entry.compressionMethod === 0 && type !== "application/json") {
    // MP4s and JPEGs are already compressed. Let the browser read only the ranges it needs.
    await entry.getData(new BlobWriter(), { checkOverlappingEntryOnly: true, signal });
    const start = entry.localDirectory?.dataOffset;
    if (start === undefined || entry.compressedSize !== entry.uncompressedSize ||
        start + entry.uncompressedSize > zip.size) throw new Invalid("Check the media sizes in this ZIP.");
    return zip.slice(start, start + entry.uncompressedSize, type);
  }
  // Native deflate streams verify uncompressed length and CRC as they read.
  return entry.getData(new BlobWriter(type), { checkCrc32: true, checkOverlappingEntry: true, signal });
}

export async function importZip(zip: Blob, signal?: AbortSignal) {
  if (!zip.size || zip.size > maxArchive) throw new Invalid(oversized);
  const reader = new ZipReader(new LocalReader(zip), { useWebWorkers: false, strictness: "strict" });
  const files = new Map<string, FileEntry>();
  let entries = 0, unpacked = 0, compressedMedia = 0;
  try {
    for await (const entry of reader.getEntriesGenerator()) {
      signal?.throwIfAborted();
      if (++entries > 256) throw new Invalid("Too many files. Use at most 256 ZIP entries.");
      if (entry.encrypted || entry.symlink) throw new Invalid("Create a ZIP without passwords or symbolic links.");
      if (entry.directory) continue;
      const path = entry.filename;
      if (files.has(path)) throw new Invalid("Remove duplicate filenames from the ZIP.");
      if (entry.compressionMethod !== 0 && entry.compressionMethod !== 8) {
        throw new Invalid("Use Store or Deflate when creating your ZIP.");
      }
      if (path === "drama.json") {
        if (entry.uncompressedSize > limit) throw new Invalid("Keep drama.json under 256 KiB.");
      } else {
        if (!mediaPath.safeParse(path).success) throw new Invalid("Include only drama.json and local JPG, PNG, WebP, MP4 or WebM files with simple names.");
        checkSize(typeFor(path), entry.uncompressedSize);
        if (entry.compressionMethod === 8) compressedMedia += entry.uncompressedSize;
      }
      unpacked += entry.uncompressedSize;
      if (unpacked > maxArchive) throw new Invalid(oversized);
      if (compressedMedia > 128 * MiB) throw new Invalid("Over 128 MiB of deflated media. Zip the media with Store (no compression) or use shorter clips.");
      files.set(path, entry);
    }
    const manifest = files.get("drama.json");
    if (!manifest) throw new Invalid("Place drama.json at the top level of the ZIP.");
    const json = await readAsset(zip, manifest, "application/json", signal);
    let config: Config;
    try { config = decode(await json.text()); }
    catch (e) { throw new Invalid(e instanceof Error ? e.message : "Check drama.json."); }
    const media: Media = new Map();
    for (const path of paths(config)) {
      signal?.throwIfAborted();
      const entry = files.get(path);
      if (!entry) throw new Invalid("Missing " + path + ". Add it to the ZIP and try again.");
      const type = typeFor(path);
      const file = await readAsset(zip, entry, type, signal);
      await verify(file, type);
      media.set(path, file);
    }
    if (media.size + 1 !== files.size) throw new Invalid("Remove unused media files from the ZIP.");
    return { config, media: referenced(config, media) };
  } catch (e) {
    if (e instanceof Invalid || signal?.aborted) throw e;
    throw new Invalid("Cannot read this ZIP. Try exporting it again with Store (no compression).");
  } finally {
    await reader.close();
  }
}

export async function exportZip(config: Config, media: Media, signal?: AbortSignal) {
  const text = encode(config);
  decode(text);
  const files = referenced(config, media);
  const writer = new ZipWriter(new BlobWriter("application/zip"), { level: 0, useWebWorkers: false });
  await writer.add("drama.json", new TextReader(text), { signal });
  for (const [path, file] of files) await writer.add(path, new BlobReader(file), { signal });
  return writer.close();
}

// A version is linked only after the media transaction has committed.
export function mediaStore(id: string, files?: Media | null): Promise<Media> {
  return new Promise((resolve, reject) => {
    const open = indexedDB.open("glowbom.drama.media.v1", 1);
    open.onupgradeneeded = () => open.result.createObjectStore("versions");
    open.onerror = open.onblocked = () => reject(new Error("Local media storage is unavailable."));
    open.onsuccess = () => {
      const db = open.result;
      try {
        const tx = db.transaction("versions", files === undefined ? "readonly" : "readwrite");
        const store = tx.objectStore("versions");
        const request = files === undefined ? store.get(id) : files ? store.add(files, id) : store.delete(id);
        tx.oncomplete = () => resolve(files ?? (request.result instanceof Map ? request.result : new Map()));
        tx.onabort = () => reject(tx.error);
      } catch (e) { reject(e); }
      finally { db.close(); }
    };
  });
}


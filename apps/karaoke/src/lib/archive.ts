import { BlobReader, BlobWriter, TextReader, ZipReader, ZipWriter, type FileEntry } from "@zip.js/zip.js/lib/zip-core-native.js";
import type { KaraokeProject, ProjectAsset } from "../types";
import { parseProject, serializeProject } from "./project";

const limit = 64 * 1024 * 1024;
const tooLarge = "Use a project ZIP up to 64 MiB with karaoke.json up to 64 MiB. Try shorter audio or use a .karaoke file.";
const layout = "Choose a ZIP containing only karaoke.json at the top level. Use Store or Deflate and no password.";
class ProjectError extends Error {}

// A single project should have only a small ZIP directory.
class LocalReader extends BlobReader {
  override async readUint8Array(offset: number, length: number) {
    if (length > 4 * 1024 * 1024) throw new ProjectError(layout);
    return super.readUint8Array(offset,length);
  }
}

function checkMedia(asset: ProjectAsset, kind: "audio" | "image") {
  const invalid = new ProjectError(kind === "audio"
    ? "Use an embedded MP3, WAV, M4A, AAC, OGG, WebM or FLAC recording."
    : "Use an embedded PNG, JPEG or WebP background.");
  if (!asset || typeof asset.name !== "string" || typeof asset.mimeType !== "string" ||
      typeof asset.dataUrl !== "string" || asset.name.length > 1024) throw invalid;
  const { dataUrl } = asset;
  const comma = dataUrl.indexOf(",");
  if (comma < 0 || comma > 90) throw invalid;
  const header = dataUrl.slice(0,comma);
  const mime = kind === "audio"
    ? /^data:(?:audio\/[a-z0-9.+-]+|video\/(?:mp4|webm)|application\/(?:ogg|octet-stream));base64$/i
    : /^data:image\/(?:png|jpe?g|webp);base64$/i;
  if (!mime.test(header)) throw invalid;
  const payload = dataUrl.slice(comma+1);
  if (payload.length < 16 || payload.length % 4 || /[^a-zA-Z0-9+/]/.test(payload.slice(0,-2)) ||
      !/^(?:[a-zA-Z0-9+/][a-zA-Z0-9+/=]|==)$/.test(payload.slice(-2))) throw invalid;
  const head = atob(payload.slice(0,16));
  const riff = head.startsWith("RIFF");
  const valid = kind === "audio"
    ? (riff && head.endsWith("WAVE")) || head.startsWith("ID3") || head.startsWith("OggS") ||
      head.startsWith("fLaC") || head.startsWith("\x1aE\xdf\xa3") || head.slice(4,8) === "ftyp" ||
      (head.charCodeAt(0) === 255 && (head.charCodeAt(1) & 224) === 224)
    : head.startsWith("\x89PNG\r\n\x1a\n") || head.startsWith("\xff\xd8\xff") || (riff && head.endsWith("WEBP"));
  if (!valid) throw invalid;
}

export function checkProject(project: KaraokeProject) {
  const invalid = new ProjectError("Check the song details and timing in this Karaoke version 1 project.");
  const { title, artist, lyrics, cues, backgroundMode, createdAt, updatedAt } = project;
  const optional = (value: unknown) => value === undefined || typeof value === "string";
  if (typeof title !== "string" || !title.trim() || title.length > 1024 || typeof artist !== "string" ||
      artist.length > 1024 || typeof lyrics !== "string" || typeof createdAt !== "string" || typeof updatedAt !== "string" ||
      ![project.latinPronunciations,project.cyrillicPronunciations,project.translations].every(optional) ||
      !["photo","stage","gray"].includes(backgroundMode ?? "stage") || cues.length > 20000) throw invalid;
  const ids = new Set<string>();
  for (const cue of cues) {
    if (!cue || typeof cue.id !== "string" || ids.has(cue.id) || typeof cue.text !== "string" ||
        !Number.isFinite(cue.startMs) || !Number.isFinite(cue.endMs) || cue.startMs < 0 || cue.endMs < cue.startMs ||
        ![cue.latinPronunciation,cue.cyrillicPronunciation,cue.translation].every(optional)) throw invalid;
    ids.add(cue.id);
  }
  checkMedia(project.vocalAudio,"audio");
  if (project.instrumentalAudio !== undefined) checkMedia(project.instrumentalAudio,"audio");
  if (project.backgroundImage !== undefined) checkMedia(project.backgroundImage,"image");
  return project;
}

export function reviewProject(text: string) {
  try { return checkProject(parseProject(text)); }
  catch (e) {
    if (e instanceof ProjectError) throw e;
    throw new ProjectError("Choose a version 1 Karaoke project with embedded audio and lyrics.");
  }
}

export async function readArchive(file: Blob, signal?: AbortSignal) {
  if (file.size > limit) throw new ProjectError(tooLarge);
  const reader = new ZipReader(new LocalReader(file),{ useWebWorkers:false, strictness:"strict" });
  try {
    let manifest: FileEntry | undefined;
    for await (const entry of reader.getEntriesGenerator()) {
      signal?.throwIfAborted();
      if (manifest || entry.directory || entry.filename !== "karaoke.json" || entry.encrypted || entry.symlink ||
          ![0,8].includes(entry.compressionMethod)) throw new ProjectError(layout);
      if (entry.uncompressedSize > limit) throw new ProjectError(tooLarge);
      manifest = entry;
    }
    if (!manifest) throw new ProjectError(layout);
    const json = await manifest.getData(new BlobWriter("application/json"),{checkCrc32:true,checkOverlappingEntry:true,signal});
    if (json.size > limit) throw new ProjectError(tooLarge);
    const text = await json.text();
    signal?.throwIfAborted();
    return reviewProject(text);
  } catch (e) {
    if (e instanceof ProjectError || signal?.aborted) throw e;
    throw new ProjectError("Cannot read this ZIP. Export a fresh copy or try Store without compression.");
  } finally { await reader.close(); }
}

export async function writeArchive(project: KaraokeProject, signal?: AbortSignal) {
  const text = serializeProject(checkProject(project));
  if (new Blob([text]).size > limit) throw new ProjectError(tooLarge);
  const writer = new ZipWriter(new BlobWriter("application/zip"),{level:0,useWebWorkers:false});
  await writer.add("karaoke.json",new TextReader(text),{signal});
  const zip = await writer.close();
  if (zip.size > limit) throw new ProjectError(tooLarge);
  return zip;
}

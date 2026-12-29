// A portable setup is one bounded UTF-8 document. Never extract paths to disk.
const limit = 256 * 1024;
const decoder = new TextDecoder("utf-8", { fatal: true });
const crcTable = Uint32Array.from({ length: 256 }, (_, value) => {
  for (let i = 0; i < 8; i++) value = (value >>> 1) ^ ((value & 1) ? 0xedb88320 : 0);
  return value;
});

function crc32(bytes) {
  let crc = 0xffffffff;
  for (const b of bytes) crc = (crc >>> 8) ^ crcTable[(crc ^ b) & 255];
  return (~crc) >>> 0;
}

// Store the small document without compression. Import also accepts Deflate.
export function setupZip(text, app) {
  const encoder = new TextEncoder();
  const name = encoder.encode(app + ".json");
  const data = encoder.encode(text);
  if (!data.length || data.length > limit) throw new Error("Use a setup up to 256 KiB.");
  const crc = crc32(data);
  const directory = 30 + name.length + data.length;
  const end = directory + 46 + name.length;
  const bytes = new Uint8Array(end + 22);
  const view = new DataView(bytes.buffer);
  const u16 = (offset, value) => view.setUint16(offset, value, true);
  const u32 = (offset, value) => view.setUint32(offset, value, true);
  u32(0, 0x04034b50);
  u16(4, 20);
  u16(12, 33);
  u32(14, crc);
  u32(18, data.length);
  u32(22, data.length);
  u16(26, name.length);
  bytes.set(name, 30);
  bytes.set(data, 30 + name.length);
  u32(directory, 0x02014b50);
  u16(directory + 4, 20);
  bytes.set(bytes.subarray(4, 30), directory + 6);
  bytes.set(name, directory + 46);
  u32(end, 0x06054b50);
  u16(end + 8, 1);
  u16(end + 10, 1);
  u32(end + 12, end - directory);
  u32(end + 16, directory);
  return bytes;
}

export function downloadSetup(text, app) {
  const link = document.createElement("a");
  link.href = URL.createObjectURL(new Blob([setupZip(text, app)], { type: "application/zip" }));
  link.download = app + ".zip";
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 5000);
}

export async function readSetup(file, app) {
  if (/\.json$/i.test(file.name) && file.size && file.size <= limit) {
    try { return decoder.decode(await file.arrayBuffer()); }
    catch { throw new Error("Choose a readable UTF-8 JSON file."); }
  }
  if (!/\.zip$/i.test(file.name) || file.size > 512 * 1024 || file.size < 98)
    throw new Error("Choose a ZIP up to 512 KiB or a JSON file up to 256 KiB.");
  try {
    const bytes = new Uint8Array(await file.arrayBuffer());
    const view = new DataView(bytes.buffer);
    const u16 = offset => view.getUint16(offset, true);
    const u32 = offset => view.getUint32(offset, true);
    const matches = (offset, length) => decoder.decode(bytes.subarray(offset, offset + length)) === app + ".json";
    const end = bytes.length - 22;
    const dir = u32(end + 16);
    if (u32(end) !== 0x06054b50 || u16(end + 20) || u32(end + 4) || u16(end + 8) !== 1 ||
        u16(end + 10) !== 1 || dir + u32(end + 12) !== end || u32(dir) !== 0x02014b50 ||
        dir + 46 + u16(dir + 28) + u16(dir + 30) + u16(dir + 32) !== end ||
        u32(dir + 42) || u16(dir + 34) || u32(0) !== 0x04034b50 || (u16(6) & ~0x80e) ||
        u16(6) !== u16(dir + 8) || !matches(30, u16(26)) || !matches(dir + 46, u16(dir + 28)))
      throw new Error();
    const method = u16(8);
    const start = 30 + u16(26) + u16(28);
    const stop = start + u32(dir + 20);
    const size = u32(dir + 24);
    const descriptor = dir - stop;
    if (method !== u16(dir + 10) || ![0, 8].includes(method) || !size || size > limit ||
        (u16(6) & 8 ? ![12, 16].includes(descriptor) : descriptor !== 0)) throw new Error();
    const body = file.slice(start, stop).stream();
    const reader = (method === 8 ? body.pipeThrough(new DecompressionStream("deflate-raw")) : body).getReader();
    const output = new Uint8Array(size);
    let offset = 0;
    try {
      for (;;) {
        const { value, done } = await reader.read();
        if (done) break;
        if (offset + value.length > size) throw new Error();
        output.set(value, offset);
        offset += value.length;
      }
    } finally { await reader.cancel(); }
    if (offset !== size || crc32(output) !== u32(dir + 16)) throw new Error();
    return decoder.decode(output);
  } catch {
    throw new Error("Choose a valid ZIP containing only " + app + ".json at the top level (up to 256 KiB).");
  }
}

import { z } from "zod";

// Accept only a small, embedded PNG. External URLs and full-size photos stay out.
const prefix = "data:image/png;base64,";
export const logo = z.string().max(56000)
  .regex(/^data:image\/png;base64,iVBORw0KGgoAAAANSUhEUgAAAGAAAABg[A-Za-z0-9+/]+={0,2}$/)
  .refine(value => {
    try {
      return atob(value.slice(prefix.length)).endsWith("IEND\xaeB\x60\x82");
    } catch { return false; }
  }, "Choose an icon in Customize to make a 96 by 96 PNG.").optional();

export async function thumbnail(file: File) {
  if (!["image/jpeg", "image/png", "image/webp"].includes(file.type) || file.size > 5 * 1024 * 1024) {
    throw new Error("Choose a PNG, JPEG or WebP image up to 5 MiB.");
  }
  const bitmap = await createImageBitmap(file);
  try {
    const canvas = document.createElement("canvas");
    canvas.width = canvas.height = 96;
    const side = Math.min(bitmap.width, bitmap.height);
    canvas.getContext("2d")!.drawImage(bitmap, (bitmap.width-side)/2, (bitmap.height-side)/2, side, side, 0, 0, 96, 96);
    return logo.parse(canvas.toDataURL("image/png"));
  } finally {
    bitmap.close();
  }
}

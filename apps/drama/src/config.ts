import { z } from "zod";
import { logo } from "./logo";

const name = (max: number) => z.string().min(1).max(max).regex(/^\S[^\r\n\t]*$/, "Enter a name without leading spaces.");
export const mediaPath = z.string().max(160).regex(
  /^([A-Za-z0-9_-][A-Za-z0-9_. -]*\/)*[A-Za-z0-9_-][A-Za-z0-9_. -]*\.(jpg|jpeg|png|webp|mp4|webm)$/,
  "Use a relative path like scenes/night.jpg or clips/intro.mp4.",
);
export const schema = z.strictObject({
  title: name(40),
  logo,
  theme: z.strictObject({
    accent: z.string().regex(/^#[0-9a-fA-F]{6}$/),
    palette: z.enum(["lagoon", "sand", "lilac", "slate"]),
    font: z.enum(["sans", "serif", "mono"]),
    icon: z.enum(["film", "play", "clapper", "tv"]),
    appearance: z.enum(["system", "light", "dark"]),
  }),
  series: name(72),
  genre: name(40),
  synopsis: name(360),
  episodes: z.array(z.strictObject({
    title: name(72),
    scenes: z.array(z.strictObject({
      speaker: z.string().max(40),
      text: z.string().min(1).max(500).regex(/\S/, "Add a line or caption."),
      seconds: z.number().int().min(1).max(120),
      media: mediaPath.optional(),
    })).min(1).max(40),
  })).min(1).max(24),
});
export type Config = z.infer<typeof schema>;
export type Scene = Config["episodes"][number]["scenes"][number];

const line = (speaker: string, text: string, seconds = 6) => ({ speaker, text, seconds });

export function storyStill(episode: number, scene: number) {
  if (episode === 0) return scene === 0 ? "coast" : "table";
  return episode === 1 ? "chair" : "pier";
}

export const starter: Config = {
  title: "Drama",
  theme: { accent: "#ae4037", palette: "slate", font: "serif", icon: "clapper", appearance: "dark" },
  series: "The Last Call",
  genre: "Family mystery",
  synopsis: "Three heirs meet at a cliffside house to hear their father's will. Then every phone at the table rings. His name is on all three screens.",
  episodes: [
    { title: "The reading", scenes: [
      line("", "Six days after the funeral, the Vale children return to their father's house."),
      line("Mara", "The estate, the ships, the lighthouse. We split everything three ways."),
      line("Eli", "Then why did the lawyer set four places?"),
      line("", "Three phones ring in perfect unison. The same face lights up every screen."),
      line("Dad", "If you're hearing this, one of you has lied about the night I died."),
    ] },
    { title: "A fourth chair", scenes: [
      line("Eli", "It's a recording. He used to dictate letters on his boat."),
      line("Nora", "Dad, what color is my coat?"),
      line("", "A gull cries through the open window and, a second later, through the phone."),
      line("Dad", "You left your coat on the fourth chair, Nora. Look in the pocket."),
      line("", "She unfolds a ticket for tomorrow's ferry. It's in her mother's name."),
    ] },
    { title: "The crossing", scenes: [
      line("", "At dawn the three siblings wait at the pier. Their mother vanished twenty years ago."),
      line("Mara", "I sold the estate last Tuesday. I thought it was mine."),
      line("Eli", "Last Tuesday? He was still alive."),
      line("", "A woman steps off the ferry, carrying a phone. Their father's voice comes from her bag."),
      line("Mother", "You sold my house, Mara. Now give me one good reason to let you stay."),
    ] },
  ],
};

export const example: Config = {
  title: "Signal House",
  theme: { accent: "#00665c", palette: "lagoon", font: "mono", icon: "tv", appearance: "dark" },
  series: "Signal House",
  genre: "Science fiction",
  synopsis: "On her first night at the lighthouse, June catches a distress call from tomorrow. The voice is hers.",
  episodes: [
    { title: "Channel 16", scenes: [
      line("", "02:13. The last supply boat has gone. June tests the radio."),
      line("June", "Signal House calling harbor control. Do you read me?"),
      line("Radio", "June, it's me. Don't let the light go out at 02:15."),
      line("", "She recognizes the static hiss of her own chipped front tooth."),
    ] },
    { title: "Two minutes", scenes: [
      line("June", "If you're really me, tell me what I'm holding."),
      line("Radio", "A match. You have one left."),
      line("", "She strikes it. Out at sea, a hundred lighthouses switch on."),
      line("Harbor control", "Welcome back, June. We've been calling you for thirty years."),
    ] },
  ],
};


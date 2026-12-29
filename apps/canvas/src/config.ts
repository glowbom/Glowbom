import { z } from "zod";
import { logo } from "./logo";

const id = z.string().regex(/^[A-Za-z0-9_-]{1,80}$/);
const hex = z.string().regex(/^#[0-9a-fA-F]{6}$/);
const unit = z.number().min(0).max(1);
const coord = z.number().min(-1e8).max(1e8);
const length = z.number().min(-1e6).max(1e6);
export const mediaPath = z.string().max(160).regex(
  /^([A-Za-z0-9_-][A-Za-z0-9_. -]*\/)*[A-Za-z0-9_-][A-Za-z0-9_. -]*\.(png|jpe?g|webp)$/,
  "Use a relative image path like images/sky.webp.",
);

export const item = z.strictObject({
  id, kind: z.enum(["note", "text", "rect", "ellipse", "arrow", "pen", "image"]),
  x: coord, y: coord, w: length, h: length, color: hex,
  text: z.string().max(4000).optional(),
  points: z.array(z.tuple([unit, unit])).min(1).max(2000).optional(),
  media: mediaPath.optional(), from: id.optional(), to: id.optional(),
}).superRefine((v, ctx) => {
  function issue(message: string) { ctx.addIssue({code: "custom", message}); }
  if (v.kind !== "arrow" && (v.w < 0 || v.h < 0 || v.from || v.to))
    issue("Only arrows can have signed lengths or connect objects.");
  if ((v.kind === "pen") !== !!v.points) issue("Provide points for pen strokes only.");
  if ((v.kind === "image") !== !!v.media) issue("Provide a local file path for images only.");
});
export type Item = z.infer<typeof item>;

export const schema = z.strictObject({
  title: z.string().min(1).max(40).regex(/^\S[^\r\n\t]*$/), logo,
  colors: z.array(hex).length(6),
  theme: z.strictObject({
    accent: hex,
    appearance: z.enum(["system", "light", "dark"]),
    grid: z.enum(["dots", "lines", "none"]),
    font: z.enum(["sans", "serif", "mono"]),
    icon: z.enum(["board", "layers", "ideas", "flow"]),
    palette: z.enum(["slate", "sand", "sky", "mint"]),
  }),
  items: z.array(item).max(2000).refine(items =>
    new Set(items.map(i => i.id)).size === items.length, "Give each item a different ID.")
    .refine(items => {
      const targets = new Set(items.filter(i => i.kind !== "arrow").map(i => i.id));
      return items.every(i => (!i.from || targets.has(i.from)) && (!i.to || targets.has(i.to)));
    }, "Connect arrows to existing objects."),
});
export type Config = z.infer<typeof schema>;

const arrow = (id:string, x:number, y:number, w:number, h:number, from:string, to:string): Item =>
  ({id, kind:"arrow", x, y, w, h, color:"#667185", from, to});
const note = (id:string, x:number, y:number, color:string, text:string): Item =>
  ({id, kind:"note", x, y, w:208, h:138, color, text});

export const starter:Config = {
  title:"Canvas", colors:["#ffdb86","#8fe7c5","#a5c6ff","#efabc7","#c9b7f7","#354159"],
  theme:{appearance:"system", accent:"#066955", grid:"dots", icon:"board", palette:"slate", font:"sans"},
  items:[
    arrow("a1", -145, -103, 55, 68, "brand", "cafe"),
    arrow("a2", -145, 103, 55, -68, "food", "cafe"),
    arrow("a3", 90, -35, 55, -68, "cafe", "place"),
    arrow("a4", 90, 35, 55, 68, "cafe", "people"),
    {id:"cafe", kind:"ellipse", x:-104, y:-63, w:208, h:126, text:"Sunday café", color:"#8fe7c5"},
    note("brand",-366,-196,"#ffdb86","The idea\nA pop-up café, one Sunday a month."),
    note("food",-366,58,"#efabc7","On the menu\nLemon cake, pour-over coffee, iced tea."),
    note("place",158,-196,"#a5c6ff","Find a space\nAsk the bookshop about their patio."),
    note("people",158,58,"#c9b7f7","Spread the word\nHand-painted signs and postcard invites."),
  ],
};

export const example:Config = {
  title:"Story Map", colors:["#f7c480","#aedacc","#aebdf7","#eea5a0","#ecc5ee","#394052"],
  theme:{appearance:"dark", accent:"#7551cf", grid:"lines", icon:"flow", palette:"sky", font:"serif"},
  items:[
    {id:"title",kind:"text",text:"The midnight train",x:-365,y:-152,w:670,h:52,color:"#425579"},
    arrow("a1",-157,-15,53,0,"station","key"),
    arrow("a2",104,-15,53,0,"key","room"),
    note("station",-365,-83,"#f7c480","01  ·  The station\nMia boards the last train with no ticket."),
    note("key",-104,-83,"#aedacc","02  ·  The key\nA guard hands her a key marked 13."),
    note("room",157,-83,"#aebdf7","03  ·  The twist\nThere are only twelve cars. Where is 13?"),
    {id:"prompt",kind:"rect",text:"Next scene  ·  What does the key open?",x:-212,y:98,w:424,h:70,color:"#ecc5ee"},
  ],
};

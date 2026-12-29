import { z } from "zod";
import { color, type Config } from "./config";

export const width = 1200;
export const height = 800;
export const cell = 40;
const point = z.tuple([z.number().int().min(0).max(width-1),z.number().int().min(0).max(height-1)]);
const stroke = z.strictObject({
  color: color.nullable(),
  width: z.number().int().min(1).max(64),
  points: z.array(point).min(1),
});
const sketch = z.strictObject({
  sample: z.boolean(),
  actions: z.array(z.union([stroke,z.literal("clear")])),
  cursor: z.number().int().min(0),
  ink: color,
  size: z.number().int().min(1).max(64),
  guides: z.boolean(),
}).refine(v => v.cursor <= v.actions.length);
export type Point = z.infer<typeof point>;
export type Stroke = z.infer<typeof stroke>;
export type Sketch = z.infer<typeof sketch>;
export const readSketch = (raw: string) => sketch.parse(JSON.parse(raw));
export function initial(config:Config, sample:boolean):Sketch {
  return {sample,actions:[],cursor:0,ink:config.colors[0],size:config.width,guides:config.guides};
}
export function record(current:Sketch, action:Stroke|"clear"):Sketch {
  return {...current,actions:[...current.actions.slice(0,current.cursor),action],cursor:current.cursor+1};
}
export function step(current:Sketch, amount:1|-1):Sketch {
  return {...current,cursor:Math.min(current.actions.length,Math.max(0,current.cursor+amount))};
}

export function locate(x:number,y:number,pixel:boolean):Point {
  const at = (n:number,max:number) => {
    const bounded = Math.max(0,Math.min(max-1,Math.floor(n)));
    return pixel ? Math.floor(bounded/cell)*cell+cell/2 : bounded;
  };
  return [at(x,width),at(y,height)];
}

export function inkText(hex:string) {
  const [r,g,b] = [1,3,5].map(i => parseInt(hex.slice(i,i+2),16)/255)
    .map(x => x<=.04045 ? x/12.92 : ((x+.055)/1.055)**2.4);
  return .2126*r+.7152*g+.0722*b > .179 ? "#000000" : "#ffffff";
}

// The same segments are used for live input and replay. Fill cells between fast pointer events.
export function segment(ctx:CanvasRenderingContext2D, mark:Stroke, pixel:boolean, start:Point, end:Point) {
  ctx.fillStyle = ctx.strokeStyle = mark.color || "#000";
  ctx.globalCompositeOperation = mark.color ? "source-over" : "destination-out";
  const [x,y] = start;
  const [u,v] = end;
  if (pixel) {
    const steps = Math.max(1,Math.ceil(Math.max(Math.abs(u-x),Math.abs(v-y))/cell));
    for (let i=0;i<=steps;i++) {
      const [a,b] = locate(x+(u-x)*i/steps,y+(v-y)*i/steps,true);
      ctx.fillRect(a-cell/2,b-cell/2,cell,cell);
    }
  } else {
    ctx.beginPath();
    if (x===u && y===v) {
      ctx.arc(x,y,mark.width/2,0,2*Math.PI);
      ctx.fill();
    } else {
      ctx.lineWidth=mark.width;
      ctx.lineCap="round";
      ctx.moveTo(x,y);
      ctx.lineTo(u,v);
      ctx.stroke();
    }
  }
  ctx.globalCompositeOperation = "source-over";
}

// A postcard drawn with simple ink shapes. These are sample marks, never user content.
function mountains(ctx:CanvasRenderingContext2D, config:Config) {
  const colors = config.colors;
  const tone = (i:number) => colors[i % colors.length];
  const line = (d:string,c:string,w=8) => {
    ctx.strokeStyle=c;
    ctx.lineWidth=w;
    ctx.lineJoin=ctx.lineCap="round";
    ctx.stroke(new Path2D(d));
  };
  const fill = (d:string,c:string) => { ctx.fillStyle=c; ctx.fill(new Path2D(d)); };
  ctx.fillStyle=tone(7);
  ctx.beginPath();ctx.arc(655,292,138,0,2*Math.PI);ctx.fill();
  for (let i=0;i<9;i++) {
    const a = (i*17+202)*Math.PI/180;
    line(`M${655+166*Math.cos(a)} ${292+166*Math.sin(a)} l${32*Math.cos(a)} ${32*Math.sin(a)}`,tone(6),10);
  }
  line("M265 205q22 -7 42 16q10 -25 37 -28M355 132q16 -4 30 12q6 -18 24 -21M918 170q22 -4 39 14q8 -20 32 -24",tone(0),7);
  const far="M161 520L345 333l48 28 67 -79 183 162 87 -77 37 15 69 -111 220 249";
  fill(far,tone(2));
  fill("M346 333l47 28 67 -79 88 78 -78 -28 -38 57ZM769 382l67 -111 87 99 -77 -38 -21 27 -16 -11Z",config.background);
  line(far,tone(0),9);
  fill("M173 519 390 403l50 34 86 -66 145 97 121 -65 70 31 81 -41 105 126Z",tone(1));
  line("M145 520h917",tone(0),10);
  for (let i=0;i<6;i++) {
    const x=418+i*20;
    line(`M${x+(i%2)*64} ${550+i*24}h${342-i*45}`,tone(7),13);
  }
  line("M145 554h197m-99 31h150m-100 34h66m45 0h70m-32 41h105m387-105h176m-206 30h82m-141 30h84m-178 45h100M530 703h178",tone(2),9);
  for (const [x,y,s] of [[213,540,1],[301,547,.66],[960,541,.8],[1020,538,1.24]]) {
    ctx.save();ctx.translate(x,y);ctx.scale(s,s);
    line("M0 0V-177",tone(0),12);
    for (let j=0;j<5;j++) {
      const y=-180+j*26, r=24+j*9;
      line(`M${-r} ${y+42}L0 ${y}l${r} 42`,tone(0),16);
    }
    ctx.restore();
  }
}

function flowers(ctx:CanvasRenderingContext2D,config:Config) {
  const tile = (x:number,y:number,i:number) => {
    ctx.fillStyle=config.colors[i%config.colors.length];
    ctx.fillRect(x*cell,y*cell,cell,cell);
  };
  const petals=["...333...","..33333..",".3332333.","333222333","333222333",".3332333.","..33333..","...333..."];
  for (const [x,y] of [[2,6],[11,2],[20,5]]) {
    for (let j=y+7;j<=17;j++) tile(x+4,j,1);
    for (let i=0;i<3;i++) {
      tile(x+i+1,y+9+i,1);tile(x+i+2,y+9+i,1);
      tile(x+7-i,y+8+i,1);tile(x+6-i,y+8+i,1);
    }
    petals.forEach((row,j) => [...row].forEach((n,i) => {
      if(n!==".") tile(x+i,y+j,+n);
    }));
    tile(x+3,y+3,0);tile(x+5,y+3,0);
  }
}

export function replay(ctx:CanvasRenderingContext2D, data:Sketch, config:Config) {
  const pixel=config.mode==="pixel";
  ctx.clearRect(0,0,width,height);
  const start=data.actions.lastIndexOf("clear",data.cursor-1);
  const offset=data.cursor===0 ? 0 : start+1;
  if (offset===0 && data.sample) (pixel ? flowers : mountains)(ctx,config);
  for (let j=offset;j<data.cursor;j++) {
    const action=data.actions[j];
    if (action==="clear") continue;
    action.points.forEach((p,i) => segment(ctx,action,pixel,action.points[i-1]??p,p));
  }
}

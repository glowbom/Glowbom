import type { Item } from "./config";

export type Point = { x:number; y:number };
export type View = Point & { zoom:number };
export type Size = { w:number; h:number };
export const clamp = (value:number, min:number, max:number) => Math.min(max,Math.max(min,value));
export const position = (n:number) => clamp(Math.round(n), -1e8, 1e8);
export const delta = (a:Point,b:Point) => ({x:a.x-b.x,y:a.y-b.y});
export const center = (item:Point & Size) => ({x:item.x+item.w/2,y:item.y+item.h/2});
export const distance = (a:Point,b:Point) => Math.hypot(a.x-b.x,a.y-b.y);
export const project = (v:View,p:Point) => ({x:p.x*v.zoom+v.x,y:p.y*v.zoom+v.y});
export const world = (v:View,p:Point) => ({x:(p.x-v.x)/v.zoom,y:(p.y-v.y)/v.zoom});

export function zoomAt(view:View, p:Point, level:number):View {
  const zoom = clamp(level,.02,5);
  const focus = world(view,p);
  return {x:p.x-focus.x*zoom,y:p.y-focus.y*zoom,zoom};
}

export function fit(items:Item[],size:Size):View {
  if (!items.length) return { zoom:1,x:size.w/2,y:size.h/2 };
  let left=Infinity, top=Infinity, right=-Infinity, bottom=-Infinity;
  for (const item of items) {
    left = Math.min(left,item.x,item.x+item.w);
    top = Math.min(top,item.y,item.y+item.h);
    right = Math.max(right,item.x,item.x+item.w);
    bottom = Math.max(bottom,item.y,item.y+item.h);
  }
  const zoom = clamp(Math.min((size.w-64)/Math.max(1,right-left),
    Math.max(100,size.h-216)/Math.max(1,bottom-top)),.02,1);
  return {zoom,x:(size.w-(left+right)*zoom)/2,y:(size.h-(top+bottom)*zoom)/2};
}

export function box(a:Point, b:Point, minimum=1) {
  return { x:position(Math.min(a.x,b.x)),y:position(Math.min(a.y,b.y)),
    w:clamp(Math.round(Math.abs(b.x-a.x)),minimum,1e6),h:clamp(Math.round(Math.abs(b.y-a.y)),minimum,1e6) };
}

export function pen(points:Point[]) {
  const xs=points.map(p=>p.x), ys=points.map(p=>p.y);
  const frame=box({x:Math.min(...xs),y:Math.min(...ys)},{x:Math.max(...xs),y:Math.max(...ys)});
  const unit=(n:number)=>Math.round(clamp(n,0,1)*10000)/10000;
  const local=points.map(p=> [
    unit((p.x-frame.x)/frame.w),unit((p.y-frame.y)/frame.h),
  ] as [number,number]);
  if (local.length===1) local.push(local[0]);
  return {...frame,points:local};
}

// Clip attached arrows at a shape's edge, including diagonal ellipse connections.
function edge(item:Item, target:Point):Point {
  const c = center(item);
  const {x,y} = delta(target,c);
  const u = 2*x/Math.max(item.w,1), v = 2*y/Math.max(item.h,1);
  const d = item.kind==="ellipse" ? Math.hypot(u,v) : Math.max(Math.abs(u),Math.abs(v));
  const scale = d > 1 ? (1/d + 5/Math.hypot(x,y)) : 0;
  return {x:c.x+x*scale,y:c.y+y*scale};
}

export function connect(arrow:Item, index:Map<string,Item>) {
  const from = arrow.from && index.get(arrow.from);
  const to = arrow.to && index.get(arrow.to);
  const a = from ? center(from) : arrow;
  const b = to ? center(to) : {x:arrow.x+arrow.w,y:arrow.y+arrow.h};
  const start = from ? edge(from,b) : a;
  const end = to ? edge(to,a) : b;
  return {...arrow,x:position(start.x),y:position(start.y),
    w:clamp(Math.round(end.x-start.x),-1e6,1e6),h:clamp(Math.round(end.y-start.y),-1e6,1e6)};
}

export function update(items:Item[], changes:Item):Item[] {
  const index = new Map(items.map(item => [item.id,item]));
  index.set(changes.id,changes);
  return [...index.values()].map(item => item.kind==="arrow" &&
    (item.from===changes.id || item.to===changes.id || (item.id===changes.id && (item.from||item.to))) ?
    connect(item,index) : item);
}

export function remove(items:Item[], id:string):Item[] {
  return items.filter(item => item.id!==id && item.from!==id && item.to!==id);
}

export function textColor(background:string) {
  const [r,g,b]=[1,3,5].map(i=>{
    const c=parseInt(background.slice(i,i+2),16)/255;
    return c<=.04045 ? c/12.92 : Math.pow((c+.055)/1.055,2.4);
  });
  return .2126*r+.7152*g+.0722*b > .179 ? "#000000" : "#ffffff";
}

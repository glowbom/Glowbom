import { describe, expect, it } from "vitest";
import { schema, starter, example } from "./config";
import { initial, locate, readSketch, record, replay, segment, step, type Stroke } from "./drawing";
import { sketchKey, writeSketch } from "./storage";
import { encode } from "./remix";

const mark: Stroke = { points:[[1,1],[4,4]], width:3, color:"#774433" };
const first = initial(starter,false);
describe("Drawing settings", () => {
  it("keeps private marks out of setup exports", () => {
    const sketch=record(first,mark);
    expect(encode(starter)).not.toContain(mark.color);
    expect(readSketch(JSON.stringify(sketch))).toEqual(sketch);
    for (const config of [{...starter,sketch},{...starter,colors:["#123456","#123456"]},
      {...starter,width:0},{...starter,background:"url(foo)"},{...starter,mode:"script"}]) {
      expect(schema.safeParse(config).success).toBe(false);
    }
  });
  it("checks private data before reading", () => {
    expect(()=>readSketch(JSON.stringify({...first,cursor:1}))).toThrow();
    expect(()=>readSketch(JSON.stringify({...first,actions:[{...mark,points:[[-1,0]]}]}))).toThrow();
    expect(()=>readSketch("bad")).toThrow();
  });
});

describe("Canvas", () => {
  it("snaps to grid centers and stays within bounds", () => {
    expect(locate(1200,800,false)).toEqual([1199,799]);
    expect(locate(-4,899,true)).toEqual([20,780]);
    expect(locate(40,40,true)).toEqual([60,60]);
  });
  it("fills intermediate squares when drawing fast", () => {
    const squares:number[]=[];
    const ctx={fillRect(x:number){squares.push(x);}} as unknown as CanvasRenderingContext2D;
    segment(ctx,mark,true,[20,20],[180,20]);
    expect(squares).toEqual([0,40,80,120,160]);
  });
  it("can undo clearing, redo and branch after undo", () => {
    const drawn=record(first,mark);
    const clear=record(drawn,"clear");
    expect(step(step(clear,-1),1)).toEqual(clear);
    const changed=record(step(clear,-1),{...mark,color:null});
    expect(changed.actions[1]).toEqual({...mark,color:null});
    expect(step(changed,1)).toEqual(changed);
    expect(step(first,-1)).toEqual(first);
  });
  it("keeps the sample visible when a clear is undone", () => {
    let cells=0;
    const ctx={clearRect(){cells=0;},fillRect(){cells++;}} as unknown as CanvasRenderingContext2D;
    const cleared=record(initial(example,true),"clear");
    replay(ctx,cleared,example);
    expect(cells).toBe(0);
    replay(ctx,step(cleared,-1),example);
    expect(cells).toBeGreaterThan(50);
  });
  it("does not overwrite another tab or copy", () => {
    const storage=new Map<string,string>();
    const api={getItem:(k:string)=>storage.get(k)??null,setItem:(k:string,v:string)=>{storage.set(k,v);}};
    const original=sketchKey("original");
    expect(writeSketch(api,original,null,first)).toBe(JSON.stringify(first));
    expect(writeSketch(api,original,null,record(first,mark))).toBeNull();
    expect(api.getItem(original)).toBe(JSON.stringify(first));
    expect(api.getItem(sketchKey("new"))).toBeNull();
  });
});

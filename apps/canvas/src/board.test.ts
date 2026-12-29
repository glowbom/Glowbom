import { describe,it,expect } from "vitest";
import type { Item } from "./config";
import { box, connect, fit, pen, project, remove, textColor, update, world, zoomAt } from "./board";

const note:Item={id:"a",kind:"note",x:-200,y:20,w:100,h:80,color:"#E0C691",text:"Plan"};
const second:Item={...note,id:"b",kind:"ellipse",x:100};
const arrow:Item={...note,id:"link",kind:"arrow",from:"a",to:"b",w:0,h:0};
const items=[note,second,arrow];

describe("Board geometry",()=>{
  it("zooms around a pointer and supports negative positions",()=>{
    const p={x:123,y:371}, v={x:400,y:50,zoom:2};
    const next=zoomAt(v,p,.5);
    expect(world(v,p)).toEqual(world(next,p));
    expect(project(v,world(v,p))).toEqual(p);
    expect(zoomAt(v,p,0).zoom).toBeGreaterThan(0);
  });
  it("fits the whole board including reversed arrows",()=>{
    const v=fit([{...arrow,x:600,y:600,w:-800,h:-800}],{w:400,h:640});
    expect(project(v,{x:200,y:200})).toEqual({x:200,y:320});
    expect(project(v,{x:-200,y:-200}).x).toBeGreaterThan(0);
    expect(fit([],{w:400,h:600})).toEqual({x:200,y:300,zoom:1});
  });
  it("supports drawing from right to left and normalizing pen paths",()=>{
    expect(box({x:20,y:30},{x:5,y:-10})).toEqual({x:5,y:-10,w:15,h:40});
    const data=pen([{x:10,y:5},{x:10,y:25},{x:5,y:15}]);
    expect(data.points).toEqual([[1,0],[1,1],[0,.5]]);
    expect(pen([{x:10,y:10}]).points).toEqual([[0,0],[0,0]]);
  });
  it("keeps arrows attached and preserves immutable history",()=>{
    expect(connect(arrow,new Map(items.map(item=>[item.id,item])))).toMatchObject({x:-95,y:60,w:190,h:0});
    const moved=update(items,{...note,x:-300});
    expect(moved[2].w).toBe(290);
    expect(items[0].x).toBe(-200);
    expect(items[2].w).toBe(0);
    expect(remove(moved,note.id)).toEqual([second]);
  });
  it("picks legible label colors for light and dark swatches",()=>{
    expect(textColor("#ffe082")).toBe("#000000");
    expect(textColor("#213444")).toBe("#ffffff");
  });
});

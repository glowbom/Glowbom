import { memo, useEffect, useLayoutEffect, useRef, useState, type CSSProperties,
  type KeyboardEvent, type PointerEvent, type ReactNode } from "react";
import { ArrowUpRight, Circle, Copy, Expand, Hand, ImagePlus, Layers, LayoutDashboard,
  Lightbulb, Minus, MousePointer2, MoveDiagonal2, PenLine, Pencil, Plus, Redo2, Square,
  StickyNote, Trash2, Type, Undo2, Workflow, X } from "lucide-react";
import type { Config, Item } from "./config";
import { box, center, clamp, connect, delta, distance, fit, pen, position, project,
  remove, textColor, update, world, zoomAt, type Point, type Size, type View } from "./board";
import "./styles.css";

type Props = {
  config:Config; items:Item[]; change:(next:Item[])=>void; media:Map<string,Blob>;
  addImage:(file:File)=>Promise<string>; customize:ReactNode; tools:ReactNode;
  versionId:string; preview:boolean; suspended:boolean;
};
const buttons = [
  ["select","Select",MousePointer2],["hand","Pan",Hand],["pen","Pen",PenLine],
  ["note","Sticky note",StickyNote],["text","Text",Type],["rect","Rectangle",Square],
  ["ellipse","Ellipse",Circle],["arrow","Arrow",ArrowUpRight],
] as const;
type Tool = typeof buttons[number][0];
type Drag = { start:Point; pointer:number; tool:Tool|"resize"; original?:Item;
  view:View; points:Point[]; id:string; from?:string; draft?:Item };
type Popup = { kind:"edit"; item:Item } | { kind:"remove"; item:Item } | { kind:"clear" };
const names = {note:"Sticky note",text:"Text",rect:"Rectangle",ellipse:"Ellipse",arrow:"Arrow",pen:"Pen stroke",image:"Image"};
const canWrite = (item:Item) => ["rect","text","note","ellipse"].includes(item.kind);
const uuid = () => crypto.randomUUID();
const pointOf = (e:{clientX:number;clientY:number}, el:HTMLElement) => {
  const r = el.getBoundingClientRect();
  return {x:e.clientX-r.left,y:e.clientY-r.top};
};
const midpoint = (a:Point,b:Point) => ({x:(a.x+b.x)/2,y:(a.y+b.y)/2});

function ImageTile({blob}:{blob?:Blob}) {
  const [url,setURL] = useState("");
  const [failed,setFailed] = useState(false);
  useEffect(()=>{
    if(!blob) return;
    const next=URL.createObjectURL(blob);
    setURL(next); setFailed(false);
    return ()=>URL.revokeObjectURL(next);
  },[blob]);
  return url && !failed ? <img src={url} alt="" draggable={false} onError={()=>setFailed(true)}/>
    : <span>{failed ? "Image unavailable" : "Loading image…"}</span>;
}

function Line({item}:{item:Item}) {
  const {w,h} = item;
  const d=item.kind==="arrow" ? "M0 0 L"+w+" "+h :
    item.points?.map(([x,y],i)=>(i?"L":"M")+x*w+" "+y*h).join(" ");
  return <svg width={1} height={1} aria-hidden="true" overflow="visible">
    <path d={d} stroke="transparent" strokeWidth={24} fill="none" vectorEffect="non-scaling-stroke"/>
    <path d={d} stroke="currentColor" strokeWidth={item.kind==="pen"?4:2.5}
      fill="none" strokeLinecap="round" strokeLinejoin="round"/>
    {item.kind==="arrow" && <path d="M-11 -6 L0 0 L-11 6" fill="none" stroke="currentColor"
      strokeWidth={2.5} strokeLinecap="round" strokeLinejoin="round"
      transform={"translate("+w+" "+h+") rotate("+Math.atan2(h,w)*180/Math.PI+")"}/>}
  </svg>;
}

const Tile = memo(function Tile({item,blob,selected}:{item:Item;blob?:Blob;selected:boolean}) {
  const {x,y,w,h,kind,color,text=""} = item;
  const [title,...lines] = text.split("\n");
  const isLine = kind==="pen" || kind==="arrow";
  const style = {left:x,top:y,width:isLine?1:w,height:isLine?1:h,
    "--paint":color,"--label":textColor(color),
    "--light":textColor(color)==="#ffffff" ? color : "color-mix(in srgb,"+color+" 50%,#151921)",
    "--dark":textColor(color)==="#000000" ? color : "color-mix(in srgb,"+color+" 40%,#ffffff)",
  } as CSSProperties;
  return <div data-item={item.id} className={"cv-item cv-"+kind} style={style}
    role="button" tabIndex={0} aria-label={names[kind]+(text?" "+text:"")} aria-pressed={selected}>
    {isLine ? <Line item={item}/> : kind==="image" ? <ImageTile blob={blob}/> :
      kind==="note" ? <div><strong>{title}</strong>{lines.length>0 && <div>{lines.join("\n")}</div>}</div> : text}
  </div>;
});

function BoardDialog({popup,close,save,clear}:{popup:Popup;close:()=>void;save:(item:Item)=>void;clear:(item?:Item)=>void}) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [text,setText]=useState(popup.kind==="edit"?popup.item.text||"":"");
  useEffect(()=>{
    dialog.current?.showModal();
    dialog.current?.querySelector("textarea")?.select();
  },[]);
  return <dialog className="cv-dialog" ref={dialog} aria-labelledby="cv-heading"
    onCancel={event=>{event.preventDefault(); close();}}>
    {popup.kind==="edit" ? <form onSubmit={event=>{
      event.preventDefault();
      if (!text.trim() && ["text","note"].includes(popup.item.kind)) return;
      save({...popup.item,text:text.trim()});
    }}>
      <label id="cv-heading" htmlFor="cv-label">{names[popup.item.kind]}</label>
      <textarea id="cv-label" rows={4} value={text} autoFocus maxLength={4000} placeholder="Write here…"
        onChange={e=>setText(e.target.value)}
        onKeyDown={e=>{if(e.key==="Enter"&&(e.metaKey||e.ctrlKey)) e.currentTarget.form?.requestSubmit();}}/>
      <footer><button type="button" onClick={close}>Cancel</button>
        <button type="submit" className="cv-primary" disabled={!text.trim()&&["text","note"].includes(popup.item.kind)}>Save text</button>
      </footer>
    </form> : <>
      <h2 id="cv-heading">{popup.kind==="clear"?"Clear this board?":"Delete this item?"}</h2>
      <p>{popup.kind==="clear"?"This removes all items on the current board.":
        "This removes the selected item and any arrows connected to it."} You can undo this until you leave the board.</p>
      <footer><button autoFocus onClick={close}>Cancel</button>
        <button className="cv-danger" onClick={()=>clear(popup.kind==="remove"?popup.item:undefined)}>
          {popup.kind==="clear"?"Clear board":"Delete"}</button></footer>
    </>}
  </dialog>;
}

export default function App({config,items,change,media,addImage,customize,tools,suspended}:Props) {
  const {theme,colors} = config;
  const Icon = {board:LayoutDashboard,layers:Layers,ideas:Lightbulb,flow:Workflow}[theme.icon];
  const surface = useRef<HTMLDivElement>(null);
  const fileInput = useRef<HTMLInputElement>(null);
  const active = useRef(true);
  const drag = useRef<Drag | null>(null);
  const fingers = useRef(new Map<number,Point>());
  const pinch = useRef<{mid:Point; span:number; view:View} | null>(null);
  const space=useRef(false);
  const [size,setSize]=useState<Size>({w:0,h:0});
  const [view,setView]=useState<View>({x:0,y:0,zoom:1});
  const [selected,setSelected]=useState("");
  const [mode,setMode]=useState<Tool>("select");
  const [draft,setDraft]=useState<Item>();
  const [popup,setPopup]=useState<Popup>();
  const [swatch,setSwatch]=useState("");
  const [picker,setPicker]=useState(false);
  const [error,setError]=useState("");
  const [loading,setLoading]=useState(false);
  const [past,setPast]=useState<Item[][]>([]);
  const [future,setFuture]=useState<Item[][]>([]);
  const {zoom}=view;
  const visible = draft ? update(items,draft) : items;
  const selection = visible.find(item=>item.id===selected);
  const ink = (kind:Tool) => swatch || (["note","rect","ellipse"].includes(kind) ? colors[0] : colors[5]);
  const chosen = selection?.color || ink(mode);
  const middle={x:size.w/2,y:size.h/2};
  const busy=suspended || loading || !!popup;

  useLayoutEffect(()=>{
    active.current=true;
    const el=surface.current!;
    let previous:Size|undefined;
    function resize(){
      const next={w:el.clientWidth,h:el.clientHeight};
      if (!next.w || !next.h) return;
      const prev=previous;
      previous=next;
      setSize(next);
      setView(v=>prev ? {...v,x:v.x+(next.w-prev.w)/2,y:v.y+(next.h-prev.h)/2} : fit(items,next));
    }
    resize();
    const observer=new ResizeObserver(resize);
    observer.observe(el);
    const wheel=(event:WheelEvent)=>{
      event.preventDefault();
      if (drag.current) return;
      const p=pointOf(event,el);
      setView(v=>event.ctrlKey||event.metaKey
        ? zoomAt(v,p,v.zoom*Math.exp(-event.deltaY*.01))
        : {...v,x:v.x-event.deltaX,y:v.y-event.deltaY});
    };
    el.addEventListener("wheel",wheel,{passive:false});
    const release=()=>{space.current=false;};
    window.addEventListener("keyup",release);
    window.addEventListener("blur",release);
    return ()=>{
      active.current=false;
      observer.disconnect();
      el.removeEventListener("wheel",wheel);
      window.removeEventListener("keyup",release);
      window.removeEventListener("blur",release);
    };
  },[]);

  function resetDrag(){
    setDraft(undefined); drag.current=null; pinch.current=null; fingers.current.clear();
  }

  function commit(next:Item[],id=""){
    if(next.length>2000){setError("Up to 2,000 items fit on a board. Export this board before starting another.");return;}
    setPast(old=>[...old.slice(-49),items]);
    setFuture([]); setError(""); setSelected(id); setPicker(false);
    change(next);
  }

  function history(undo:boolean){
    const stack=undo?past:future;
    if(!stack.length || busy) return;
    resetDrag(); setSelected("");setPicker(false);
    (undo?setPast:setFuture)(stack.slice(0,-1));
    (undo?setFuture:setPast)(old=>[...old,items]);
    change(stack[stack.length-1]);
  }

  const put=(item:Item)=>commit(update(items,item),item.id);
  function duplicate(item:Item){
    const next={...item,id:uuid(),x:position(item.x+24),y:position(item.y+24)};
    if (item.kind==="arrow") {delete next.from; delete next.to;}
    put(next);
  }
  function pickColor(value:string){
    setSwatch(value);setPicker(false);
    if(selection && selection.kind!=="image") put({...selection,color:value});
  }

  function zoomBy(multiplier:number){
    setView(v=>zoomAt(v,middle,v.zoom*multiplier));
  }

  function choose(tool:Tool,keyboard=false){
    resetDrag(); setError("");setSelected(""); setPicker(false);
    setMode(tool);
    surface.current?.focus({preventScroll:true});
    if(keyboard && tool!=="select" && tool!=="hand"){
      const p=world(view,middle);
      place({tool,start:p,id:uuid(),pointer:-1,points:[p],view});
    }
  }

  async function image(file?:File){
    if(!file || busy) return;
    const at=world(view,middle);
    setError(""); setLoading(true);
    try{
      const key=await addImage(file);
      if(active.current) {
        put({id:uuid(),kind:"image",media:key,x:position(at.x-150),y:position(at.y-100),w:300,h:200,color:colors[5]});
        setMode("select");
      }
    } catch(e){if(active.current) setError(e instanceof Error ? e.message : "Choose a local image and try again.");}
    finally {if(active.current)setLoading(false);}
  }

  function target(el:EventTarget|null){
    const id=el instanceof Element ? el.closest<HTMLElement>("[data-item]")?.dataset.item : undefined;
    return id ? items.find(item=>item.id===id) : undefined;
  }
  const anchor=(p:Point)=>[...items].reverse().find(item=>item.kind!=="arrow" && item.kind!=="pen" &&
    p.x>=item.x && p.x<=item.x+item.w && p.y>=item.y && p.y<=item.y+item.h)?.id;

  function begin(e:PointerEvent<HTMLDivElement>){
    if(busy || e.button>1) return;
    const p=pointOf(e,e.currentTarget);
    e.currentTarget.setPointerCapture(e.pointerId);
    fingers.current.set(e.pointerId,p);
    if(fingers.current.size>=2){
      const [a,b]=fingers.current.values();
      pinch.current={mid:midpoint(a,b),span:Math.max(1,distance(a,b)),view};
      drag.current=null; setDraft(undefined);
      return;
    }
    const at=world(view,p);
    const resizing=(e.target as Element).closest(".cv-handle");
    let tool:Drag["tool"]=e.button===1 || space.current ? "hand" : resizing?"resize":mode;
    const original=resizing ? selection : tool==="select" ? target(e.target) : undefined;
    if(tool==="select" && !original) tool="hand";
    setSelected(original?.id||"");
    setPicker(false); setError("");
    drag.current={tool,original,view,pointer:e.pointerId,start:at,id:original?.id || uuid(),
      points:[at],from:tool==="arrow"?anchor(at):undefined};
    e.currentTarget.focus({preventScroll:true});
  }

  function move(e:PointerEvent<HTMLDivElement>){
    if(!fingers.current.has(e.pointerId)) return;
    const p=pointOf(e,e.currentTarget);
    fingers.current.set(e.pointerId,p);
    const touch=pinch.current;
    if(touch && fingers.current.size>=2){
      const [a,b]=fingers.current.values();
      const next=zoomAt(touch.view,touch.mid,touch.view.zoom*distance(a,b)/touch.span);
      const d=delta(midpoint(a,b),touch.mid);
      setView({...next,x:next.x+d.x,y:next.y+d.y});
      return;
    }
    const state=drag.current;
    if(!state || state.pointer!==e.pointerId || busy) return;
    const {tool,start,original,id}=state;
    const at=world(state.view,p);
    const d=delta(at,start);
    if(!state.draft && distance(start,at)*state.view.zoom<3) return;
    if(tool==="hand"){
      const v=state.view;
      setView({...v,x:v.x+d.x*v.zoom,y:v.y+d.y*v.zoom});
      return;
    }
    if(original){
      if(tool==="resize"){
        const arrow=original.kind==="arrow";
        state.draft={...original,w:clamp(Math.round(original.w+d.x),arrow?-1e6:36,1e6),
          h:clamp(Math.round(original.h+d.y),arrow?-1e6:36,1e6),
          ...(arrow?{to:anchor(at)}:{})};
      } else {
        state.draft={...original,x:position(original.x+d.x),y:position(original.y+d.y)};
        if(original.kind==="arrow") {delete state.draft.from;delete state.draft.to;}
      }
    } else if(tool!=="resize" && tool!=="select"){
      const base={id,kind:tool,color:ink(tool)};
      if(tool==="pen"){
        if(state.points.length<2000) state.points.push(at);
        else state.points[1999]=at;
        state.draft={...base,...pen(state.points)};
      } else if(tool==="arrow"){
        const to=anchor(at);
        state.draft=connect({...base,x:position(start.x),y:position(start.y),w:position(d.x),h:position(d.y),
          from:state.from,to:to===state.from?undefined:to},new Map(items.map(i=>[i.id,i])));
      } else state.draft={...base,...box(start,at,36)};
    }
    setDraft(state.draft);
  }

  function place(state:Drag){
    const {tool,original,start,id}=state;
    if(tool==="hand") return;
    if(original){
      if(state.draft) put(state.draft);
      return;
    }
    if(tool==="select" || tool==="resize") return;
    const [w,h]=tool==="arrow"?[132,0]:tool==="text"?[260,78]:tool==="note"?[208,138]:[176,112];
    const item:Item=state.draft || {id,kind:tool,color:ink(tool),
      x:position(start.x-w/2),y:position(start.y-h/2),w,h};
    if(tool==="pen" && !state.draft) Object.assign(item,pen([start]));
    if(tool==="note" || tool==="text") setPopup({kind:"edit",item});
    else put(item);
    if(tool!=="pen") setMode("select");
  }

  function end(e:PointerEvent<HTMLDivElement>){
    const state=drag.current;
    if(state && state.pointer===e.pointerId && !busy) place(state);
    if(state?.pointer===e.pointerId){drag.current=null;setDraft(undefined);}
    fingers.current.delete(e.pointerId);
    if(fingers.current.size<2) pinch.current=null;
  }

  function keys(e:KeyboardEvent<HTMLElement>){
    if(busy || (e.target as Element).closest("input,textarea")) return;
    const key=e.key.toLowerCase();
    const command=e.ctrlKey||e.metaKey;
    const item=target(e.target)||selection;
    if(command && key==="z") history(!e.shiftKey);
    else if(key==="escape") choose("select");
    else if((e.target as Element).closest("button")) return;
    else if(key===" ") space.current=true;
    else if(command && key==="d" && item) duplicate(item);
    else if(key==="+" || key==="=") zoomBy(1.25);
    else if(key==="-") zoomBy(.8);
    else if(key==="0") setView(fit(items,size));
    else if(item && (key==="backspace"||key==="delete")) setPopup({kind:"remove",item});
    else if(item && key==="enter"){
      setSelected(item.id);
      if(canWrite(item)) setPopup({kind:"edit",item});
    } else if(key.startsWith("arrow")){
      const step=e.shiftKey?10:1;
      const x=(key==="arrowleft"?-step:key==="arrowright"?step:0);
      const y=(key==="arrowup"?-step:key==="arrowdown"?step:0);
      if(item) put({...item,x:position(item.x+x),y:position(item.y+y)});
      else setView({...view,x:view.x-x*30,y:view.y-y*30});
    } else return;
    e.preventDefault();
  }

  const focus=selection && project(view,selection);
  const corner=selection && project(view,{x:selection.x+selection.w,y:selection.y+selection.h});
  const spacing=24*zoom*Math.pow(2,-Math.floor(Math.log2(zoom)));
  const hint={
    hand:"Drag to pan",select:"Drag to move · Double-click to edit",
    pen:"Drag to draw",arrow:"Drag from one item to another",
    note:"Click to add a note",text:"Click to add text",
    rect:"Drag to draw a rectangle",ellipse:"Drag to draw an ellipse",
  }[mode];

  return <main className="canvas" data-palette={theme.palette} data-font={theme.font}
    data-appearance={theme.appearance} onKeyDown={keys}
    style={{"--accent":theme.accent,"--on-accent":textColor(theme.accent)} as CSSProperties}>
    <div ref={surface} className="cv-surface" data-grid={theme.grid} data-mode={mode}
      role="region" aria-label="Board" aria-describedby="cv-help" tabIndex={0}
      style={{backgroundSize:spacing+"px "+spacing+"px",backgroundPosition:view.x+"px "+view.y+"px"}}
      onPointerDown={begin} onPointerMove={move} onPointerUp={end}
      onPointerCancel={resetDrag} onLostPointerCapture={e=>{
        if (fingers.current.has(e.pointerId)) resetDrag();
      }}
      onDoubleClick={event=>{
        if (busy || mode!=="select") return;
        const at=world(view,pointOf(event,event.currentTarget));
        const item=items.find(i=>i.id===anchor(at));
        if(item && canWrite(item)) setPopup({kind:"edit",item});
      }}>
      <div className="cv-world" style={{transform:"translate("+view.x+"px,"+view.y+"px) scale("+zoom+")"}}>
        {visible.map(item=><Tile key={item.id} item={item} selected={selected===item.id}
          blob={item.media?media.get(item.media):undefined}/>)}
      </div>
      {focus && corner && <>
        <div className="cv-outline" style={{left:Math.min(focus.x,corner.x)-4,top:Math.min(focus.y,corner.y)-4,
          width:Math.abs(corner.x-focus.x)+8,height:Math.abs(corner.y-focus.y)+8}}/>
        <div className="cv-handle" role="button" tabIndex={0} aria-label="Resize selection" title="Drag or use the arrow keys to resize"
          style={{left:corner.x,top:corner.y}} onKeyDown={e=>{
            if(!selection || !e.key.startsWith("Arrow")) return;
            e.stopPropagation();e.preventDefault();
            const w=e.key==="ArrowRight"?10:e.key==="ArrowLeft"?-10:0;
            const h=e.key==="ArrowDown"?10:e.key==="ArrowUp"?-10:0;
            put({...selection,w:clamp(selection.w+w,20,1e6),h:clamp(selection.h+h,20,1e6),to:undefined});
          }}><MoveDiagonal2 size={15}/></div>
      </>}
    </div>

    <div className="cv-header">
      <div className="cv-pill cv-brand">
        {config.logo?<img alt="" src={config.logo}/>:<span><Icon size={19}/></span>}
        <h1 title={config.title}>{config.title}</h1>
      </div>
      <div className="cv-pill cv-history">
        <button aria-label="Undo" title="Undo" disabled={!past.length || busy} onClick={()=>history(true)}><Undo2/></button>
        <button aria-label="Redo" title="Redo" disabled={!future.length || busy} onClick={()=>history(false)}><Redo2/></button>
      </div>
      <div className="cv-pill cv-files">{tools}{customize}</div>
    </div>

    {!items.length && !draft && <div className="cv-empty">
      <StickyNote size={36}/><strong>Start with a note</strong>
      <span>Choose a tool below, then tap anywhere on the board.</span>
    </div>}
    <div className="cv-pill cv-zoom">
      <button aria-label="Zoom out" title="Zoom out" disabled={zoom<=.02} onClick={()=>zoomBy(.8)}><Minus/></button>
      <button title="Reset to 100%" aria-label="Reset zoom" onClick={()=>setView(zoomAt(view,middle,1))}>{Math.round(zoom*100)}%</button>
      <button aria-label="Zoom in" title="Zoom in" disabled={zoom>=5} onClick={()=>zoomBy(1.25)}><Plus/></button>
      <button title="Fit board" aria-label="Fit board" onClick={()=>setView(fit(items,size))}><Expand/></button>
    </div>
    <button className="cv-pill cv-clear" title="Clear board" aria-label="Clear board" disabled={!items.length || busy}
      onClick={()=>setPopup({kind:"clear"})}><Trash2/></button>

    <div className="cv-dock">
      {(error || loading) && <div className="cv-pill cv-message" role={error?"alert":"status"}>
        <span>{error || "Adding image…"}</span>{error && <button aria-label="Dismiss message" onClick={()=>setError("")}><X/></button>}
      </div>}
      {picker ? <div className="cv-pill cv-swatches" role="group" aria-label="Board colors">
        {colors.map((color,i)=><button key={i} aria-label={"Use "+color} title={color} aria-pressed={color===chosen}
          onClick={()=>pickColor(color)}><i style={{backgroundColor:color}}/></button>)}
        <label title="Custom color"><input type="color" aria-label="Custom color" value={chosen}
          onChange={e=>pickColor(e.target.value)}/></label>
      </div> : selection && !draft && <div className="cv-pill cv-edit">
        {canWrite(selection) && <button title="Edit text" aria-label="Edit text" onClick={()=>setPopup({kind:"edit",item:selection})}><Pencil/></button>}
        <button title="Duplicate" aria-label="Duplicate" onClick={()=>duplicate(selection)}><Copy/></button>
        <button title="Delete" aria-label="Delete item" onClick={()=>setPopup({kind:"remove",item:selection})}><Trash2/></button>
        <button title="Deselect" aria-label="Deselect" onClick={()=>setSelected("")}><X/></button>
      </div>}
      <div className="cv-pill cv-bar" role="group" aria-label="Canvas tools">
        {buttons.map(([tool,name,Symbol])=><button key={tool} title={name} aria-label={name}
          aria-pressed={tool===mode} onClick={e=>choose(tool,e.detail===0)}><Symbol/></button>)}
        <button aria-label="Add image" title="Add image" disabled={busy} onClick={()=>fileInput.current?.click()}><ImagePlus/></button>
        <input hidden ref={fileInput} type="file" accept=".png,.webp,.jpg,.jpeg" onChange={e=>{
          const file=e.target.files?.[0];e.target.value="";void image(file);
        }}/>
        <button aria-label="Color" title="Color" aria-expanded={picker} disabled={selection?.kind==="image"}
          onClick={()=>setPicker(!picker)}><i style={{backgroundColor:chosen}}/></button>
      </div>
    </div>
    <span id="cv-help" className="cv-help" aria-live="polite">{hint}</span>
    {popup && <BoardDialog popup={popup} close={()=>setPopup(undefined)}
      save={item=>{put(item);setPopup(undefined);}}
      clear={item=>{commit(item?remove(items,item.id):[]);setPopup(undefined);}}/>}
  </main>;
}

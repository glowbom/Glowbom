import { useLayoutEffect, useRef, useState, type CSSProperties, type KeyboardEvent, type PointerEvent, type ReactNode } from "react";
import { Brush, Check, Download, Eraser, Flower2, Grid3X3, Pencil, Pipette, Redo2, Trash2, Undo2 } from "lucide-react";
import type { Config } from "./config";
import { cell, height, inkText, locate, record, replay, segment, step, width, type Point, type Stroke } from "./drawing";
import { useSketch } from "./storage";
import "./styles.css";

type Props = {config:Config; versionId:string; preview:boolean; customize:ReactNode};
type Pointer = PointerEvent<HTMLCanvasElement>;

export default function App({config,versionId,preview,customize}:Props) {
  const {sketch,update,warning,backup,invalid}=useSketch(config,versionId,preview);
  const [eraser,setEraser]=useState(false);
  const [cursor,setCursor]=useState<Point|null>(null);
  const [error,setError]=useState("");
  const canvas=useRef<HTMLCanvasElement>(null);
  const confirm=useRef<HTMLDialogElement>(null);
  const current=useRef<{id:number; mark:Stroke}|null>(null);
  const {theme,colors}=config;
  const Icon={brush:Brush,pencil:Pencil,pixels:Grid3X3,flower:Flower2}[theme.icon];
  const pixel=config.mode==="pixel";
  const untouched=sketch.sample && sketch.cursor===0;
  const blank=!sketch.cursor ? !sketch.sample : sketch.actions[sketch.cursor-1]==="clear";
  const styles={"--accent":theme.accent,"--contrast":inkText(theme.accent),"--bg":config.background,
    "--grid":inkText(config.background)+"22"} as CSSProperties;

  useLayoutEffect(() => {
    const ctx=canvas.current?.getContext("2d");
    if(ctx && !current.current) replay(ctx,sketch,config);
  },[sketch.actions,sketch.cursor,config]);

  function locatePointer(e:Pointer) {
    const box=e.currentTarget.getBoundingClientRect();
    return locate((e.clientX-box.left)*width/box.width,(e.clientY-box.top)*height/box.height,pixel);
  }
  function newStroke(points:Point[]):Stroke {
    return {points,width:sketch.size,color:eraser ? null : sketch.ink};
  }
  function begin(e:Pointer) {
    if(current.current || !e.isPrimary || e.button!==0 || !e.currentTarget.getContext("2d")) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    setCursor(null);
    const p=locatePointer(e);
    const mark=newStroke([p]);
    current.current={id:e.pointerId,mark};
    segment(e.currentTarget.getContext("2d")!,mark,pixel,p,p);
  }
  function draw(e:Pointer) {
    if(current.current?.id!==e.pointerId) return;
    const {mark}=current.current;
    const last=mark.points.at(-1)!;
    const p=locatePointer(e);
    if(last[0]===p[0] && last[1]===p[1]) return;
    mark.points.push(p);
    segment(e.currentTarget.getContext("2d")!,mark,pixel,last,p);
  }
  function finish(e:Pointer) {
    if(current.current?.id!==e.pointerId) return;
    if(e.type==="pointerup") draw(e);
    const {mark}=current.current;
    current.current=null;
    update(record(sketch,mark));
  }
  function keys(e:KeyboardEvent<HTMLCanvasElement>) {
    if(e.metaKey || e.ctrlKey || e.altKey || current.current) return;
    const p=cursor ?? locate(width/2,height/2,pixel);
    const d=pixel ? cell : Math.min(sketch.size,10);
    const move:Record<string,Point>={ArrowLeft:[-d,0],ArrowRight:[d,0],ArrowUp:[0,-d],ArrowDown:[0,d]};
    if(e.key===" " || e.key==="Enter") {
      e.preventDefault();
      setCursor(p);
      update(record(sketch,newStroke([p])));
    } else if(move[e.key]) {
      e.preventDefault();
      const [dx,dy]=move[e.key];
      const next=locate(p[0]+dx,p[1]+dy,pixel);
      if(e.shiftKey) update(record(sketch,newStroke([p,next])));
      setCursor(next);
    }
  }
  function download() {
    setError("");
    try {
      const image=document.createElement("canvas");
      image.width=width;image.height=height;
      const ctx=image.getContext("2d")!;
      ctx.fillStyle=config.background;
      ctx.fillRect(0,0,width,height);
      ctx.drawImage(canvas.current!,0,0);
      const a=document.createElement("a");
      a.href=image.toDataURL("image/png");
      a.download="drawing.png";
      a.click();
    } catch {setError("Could not make the PNG. Download a private backup and try again.");}
  }
  return <main className="drawing" data-mode={config.mode} data-font={theme.font} data-palette={theme.palette}
    data-appearance={theme.appearance} data-unsaved={warning && !invalid ? "" : undefined} style={styles}
    onKeyDown={e=>{
      if(!invalid && !current.current && !confirm.current?.open && (e.ctrlKey || e.metaKey) && e.key.toLowerCase()==="z") {
        e.preventDefault();
        update(step(sketch,e.shiftKey ? 1 : -1));
      }
    }}>
    <header className="top">
      <h1>{config.logo ? <img className="remix-logo" alt="" src={config.logo}/> : <span><Icon/></span>}{config.title}</h1>
      {customize}
      {!invalid && <button onClick={download} className="primary" aria-label="Download PNG" title="Download PNG">
        <Download/><span>Download PNG</span></button>}
    </header>
    {(warning || error) && <div role="alert" className="notice">
      <p>{warning || error}</p>
      {warning && !invalid && <button onClick={()=>update(sketch)}>Retry save</button>}
      <button onClick={backup}>Download private backup</button>
    </div>}
    {!invalid && <div className="work">
      <div className="workspace">
        <div className="sheet">
          <canvas ref={canvas} width={width} height={height} aria-label="Drawing canvas" tabIndex={0}
            aria-describedby="key-help" onKeyDown={keys} onBlur={()=>setCursor(null)}
            onPointerDown={begin} onPointerMove={draw} onPointerUp={finish}
            onPointerCancel={finish} onLostPointerCapture={finish}>Use a browser with canvas support.</canvas>
          {sketch.guides && <div className="grid" aria-hidden="true"/>}
          {cursor && <i className="cursor" style={{left:cursor[0]/width*100+"%",top:cursor[1]/height*100+"%"}}/>}
        </div>
        <div className="actions">
          <button title="Undo" aria-label="Undo" disabled={!sketch.cursor} onClick={()=>update(step(sketch,-1))}><Undo2/></button>
          <button title="Redo" aria-label="Redo" disabled={sketch.cursor===sketch.actions.length} onClick={()=>update(step(sketch,1))}><Redo2/></button>
          <button title="Show guides" aria-label="Show guides" aria-pressed={sketch.guides}
            onClick={()=>update({...sketch,guides:!sketch.guides})}><Grid3X3/></button>
          <button className="clear" title="Clear canvas" aria-label="Clear" disabled={blank} onClick={()=>confirm.current?.showModal()}>
            <Trash2/><span>{untouched ? "Clear sample" : "Clear"}</span>
          </button>
        </div>
        <p id="key-help">Move with the arrow keys. Hold Shift to draw or press Space for one mark.</p>
      </div>
      <section aria-label="Drawing tools" className="tools">
        <div className="choices">
          <button onClick={()=>setEraser(false)} aria-pressed={!eraser}>
            {pixel ? <Grid3X3/> : <Pencil/>}{pixel ? "Pixel" : "Pen"}</button>
          <button aria-pressed={eraser} onClick={()=>setEraser(true)}><Eraser/> Eraser</button>
        </div>
        {!pixel && <label className="width">
          <span>Width <output>{sketch.size} px</output></span>
          <input aria-label="Width" type="range" min="1" max="64" value={sketch.size} onChange={e=>update({...sketch,size:+e.target.value})}/>
        </label>}
        <div className="paint">
          <div className="paint-label">Color
            <label title="Custom color" className="picker"><Pipette/>{sketch.ink}
              <input type="color" aria-label="Custom color" value={sketch.ink}
                onChange={e=>{setEraser(false);update({...sketch,ink:e.target.value});}}/>
            </label>
          </div>
          <div className="swatches">{colors.map(c=>
            <button key={c} title={c} aria-label={"Use "+c} aria-pressed={!eraser && sketch.ink===c}
              onClick={()=>{setEraser(false);update({...sketch,ink:c});}}>
              <span style={{background:c,color:inkText(c)}}>{!eraser && sketch.ink===c && <Check/>}</span>
            </button>)}
          </div>
        </div>
        <p className="status">{preview ? "Temporary preview" : warning ? "Only in this tab" :
          sketch.actions.length ? "Saved in this browser" : "Saves in this browser"}</p>
      </section>
    </div>}
    <dialog className="remix-panel" aria-labelledby="clear-title" ref={confirm}>
      <h2 id="clear-title">Clear the canvas?</h2>
      <p>This removes all marks from this canvas. You can undo the change.</p>
      <footer>
        <button onClick={()=>confirm.current?.close()}>Cancel</button>
        <button className="r-main" onClick={()=>{confirm.current?.close();update(record(sketch,"clear"));canvas.current?.focus();}}>Clear canvas</button>
      </footer>
    </dialog>
  </main>;
}

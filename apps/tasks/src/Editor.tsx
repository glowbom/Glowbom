import { useLayoutEffect, useRef, useState, type ReactNode } from "react";
import { ArrowDown, ArrowUp, Plus, Trash2, X } from "lucide-react";
import type { Card } from "./board";
import type { Config } from "./config";

export function Sheet({title,close,children}:{title:string;close:()=>void;children:ReactNode}) {
  const ref = useRef<HTMLDialogElement>(null);
  useLayoutEffect(() => {
    const node = ref.current!;
    node.showModal();
    node.querySelector<HTMLInputElement>("[data-focus]")?.focus();
    return () => node.close();
  },[]);
  return <dialog className="sheet" ref={ref} aria-labelledby="sheet-title" onCancel={e => {
    e.preventDefault();
    close();
  }}>
    <header><h2 id="sheet-title">{title}</h2>
      <button type="button" className="icon-btn" aria-label="Close" onClick={close}><X/></button>
    </header>
    {children}
  </dialog>;
}

export function Confirm({title,detail,close,accept}:{title:string;detail:string;close:()=>void;accept:()=>void}) {
  return <Sheet title={title} close={close}>
    <p>{detail}</p>
    <footer>
      <button type="button" className="subtle" onClick={close}>Cancel</button>
      <button type="button" className="danger" onClick={accept}>{title.replace(/\?$/,"")}</button>
    </footer>
  </Sheet>;
}

export function Move({card,columns,siblings,move,close}:{
  card:Card; columns:Config["columns"]; siblings:Card[]; close:()=>void; move:(column:number,before?:string)=>void;
}) {
  const pos = siblings.findIndex(c => c.id === card.id);
  return <Sheet title="Move task" close={close}>
    <p>{card.title}</p>
    <div className="destinations">
      {columns.map((column,i) => <button type="button" key={i} disabled={card.column === i}
        onClick={() => move(i)}>
        <span className="dot" style={{background:column.color}}/>{column.name}
        {i === card.column && <small>Current</small>}
      </button>)}
    </div>
    <footer>
      {pos > 0 && <button type="button" className="subtle" onClick={() => move(card.column,siblings[pos-1].id)}><ArrowUp/>Move up</button>}
      {pos < siblings.length-1 && <button type="button" className="subtle" onClick={() => move(card.column,siblings[pos+2]?.id)}><ArrowDown/>Move down</button>}
      <button type="button" className="subtle" onClick={close}>Cancel</button>
    </footer>
  </Sheet>;
}

type EditorProps = {
  config:Config; draft:Card; editing:boolean; change:(next:Card)=>void;
  close:()=>void; submit:()=>void; remove:()=>void; warning:string;
};

export default function Editor({config,draft,editing,change,close,submit,remove,warning}:EditorProps) {
  const [deleting,setDeleting] = useState(false);
  const items = draft.items;
  const end = useRef<HTMLInputElement>(null);
  const set = (edits:Partial<Card>) => change({...draft,...edits});
  const updateItem = (index:number, edits:Partial<Card["items"][number]>) =>
    set({items:items.map((item,i) => i === index ? {...item,...edits} : item)});
  function add() {
    if (items.length >= 40) return;
    set({items:[...items,{text:"",checked:false}]});
    requestAnimationFrame(() => end.current?.focus());
  }
  if (deleting) return <Confirm title="Delete task?" detail={'“' + draft.title + '” and its checklist will be deleted. This cannot be undone.'}
    close={() => setDeleting(false)} accept={remove}/>;
  return <Sheet title={editing ? "Edit task" : "New task"} close={close}>
    <form onSubmit={e => {e.preventDefault(); if (draft.title.trim()) submit();}}>
      <label>Task title<input data-focus required placeholder="What needs doing?" value={draft.title}
        maxLength={160} onChange={e => set({title:e.target.value})}/></label>
      <div className="pairs">
        <label>Column<select value={draft.column} onChange={e => set({column:Number(e.target.value)})}>
          {config.columns.map((col,i) => <option key={i} value={i}>{col.name}</option>)}
        </select></label>
        <label>Due date<input type="date" min="0001-01-01" max="9999-12-31" value={draft.due}
          onChange={e => {if (!e.target.validity.rangeOverflow) set({due:e.target.value});}}/></label>
        {config.labels.length > 0 && <label>Label<select value={draft.label} onChange={e => set({label:Number(e.target.value)})}>
          <option value={-1}>No label</option>
          {config.labels.map((tag,i) => <option key={i} value={i}>{tag.name}</option>)}
        </select></label>}
        {config.fields.map((field,i) => <label key={i}>{field.name}
          <input type={field.type} step={field.type === "number" ? "any" : undefined}
            value={draft.values[i]} maxLength={160}
            onChange={e => set({values:draft.values.map((value,j) => i === j ? e.target.value.slice(0,160) : value)})}/>
        </label>)}
      </div>
      <label>Notes<textarea value={draft.notes} rows={2} maxLength={5000}
        placeholder="Add details" onChange={e => set({notes:e.target.value})}/></label>
      <div className="checklist">
        {items.map((item,i) => <div className="step" key={i}>
          <label><input type="checkbox" aria-label={"Complete item " + (i+1)}
            checked={item.checked} onChange={e => updateItem(i,{checked:e.target.checked})}/></label>
          <input aria-label={"Checklist item " + (i+1)} ref={i === items.length-1 ? end : undefined}
            value={item.text} maxLength={180} placeholder="Checklist item"
            onChange={e => updateItem(i,{text:e.target.value})}
            onKeyDown={e => {if (e.key === "Enter") {e.preventDefault(); add();}}}/>
          <button type="button" className="icon-btn" aria-label={"Remove item " + (i+1)}
            onClick={() => set({items:items.filter((_,j) => j !== i)})}><X/></button>
        </div>)}
        {items.length < 40 && <button type="button" onClick={add}><Plus/> Add checklist item</button>}
      </div>
      {warning && <p role="alert">{warning}</p>}
      <footer>
        {editing && <button type="button" className="trash icon-btn" title="Delete task" aria-label="Delete task"
          onClick={() => setDeleting(true)}><Trash2/></button>}
        <button type="button" className="subtle" onClick={close}>Cancel</button>
        <button className="main" type="submit" disabled={!draft.title.trim()}>{editing ? "Save changes" : "Add task"}</button>
      </footer>
    </form>
  </Sheet>;
}

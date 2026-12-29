import { useId, useLayoutEffect, useRef, useState, type CSSProperties, type DragEvent, type ReactNode } from "react";
import {
  ArrowRightLeft, BriefcaseBusiness, CalendarDays, Check, ChefHat, Circle, CircleCheck,
  CircleDashed, CircleDot, Columns3, House, List, ListChecks, Plus, Search, Tags, X,
} from "lucide-react";
import { buttonColor, matches, move, newCard, saveCard, when, type Card } from "./board";
import type { Config, Tag } from "./config";
import Editor, { Confirm, Move } from "./Editor";
import { useBoard } from "./storage";
import "./styles.css";

type Props = {config:Config; versionId:string; preview:boolean; customize:ReactNode};
type Drop = {column:number; before?:string};

function TagName({tag}:{tag:Tag}) {
  return <span className="tag" style={{"--tone":tag.color} as CSSProperties}>
    <i style={{backgroundColor:tag.color}}/>{tag.name}
  </span>;
}

function Task({card,config,onEdit,onMove,onComplete,onStart,onEnd,dragging,before}:{
  card:Card; config:Config; onEdit:()=>void; onMove:()=>void; onComplete:()=>void;
  onStart:(event:DragEvent)=>void; onEnd:()=>void; dragging:boolean; before:boolean;
}) {
  const done = card.column === config.columns.length-1;
  const count = card.items.filter(item => item.checked).length;
  const due = !done && when(card.due);
  const label = config.labels[card.label];
  const detailsId = useId();
  const details = [card.notes, ...card.values.map((v,i) => v && config.fields[i].name + " " + v),
    label?.name, due, card.items.length ? count + " of " + card.items.length + " checklist items done" : ""]
    .filter(Boolean).join(". ");
  return <article className="task" draggable data-card={card.id} data-done={done} data-dragging={dragging} data-before={before}
    onDragStart={onStart} onDragEnd={onEnd}>
    <button type="button" className="tick icon-btn" title={done ? "Reopen task" : "Mark complete"}
      aria-label={(done ? "Reopen " : "Complete ") + card.title} onClick={onComplete}>
      {done ? <CircleCheck/> : <Circle/>}
    </button>
    <button type="button" className="card-body" onClick={onEdit} aria-label={"Edit " + card.title} aria-describedby={details ? detailsId : undefined}>
      <span className="task-title">{card.title}</span>
      {card.notes && <span className="description">{card.notes}</span>}
      {card.values.some(Boolean) && <span className="custom-values">
        {card.values.map((value,i) => value && <span key={i}>
          <span>{config.fields[i].name}</span> <b>{value}</b>
        </span>)}
      </span>}
      {(label || due || card.items.length > 0) && <span className="meta">
        {label && <TagName tag={label}/>}
        {due && <span><CalendarDays/>{due}</span>}
        {card.items.length > 0 && <span><ListChecks/>{count}/{card.items.length}</span>}
      </span>}
    </button>
    {details && <span hidden id={detailsId}>{details}</span>}
    <button type="button" className="move icon-btn" onClick={onMove} aria-label={"Move " + card.title}
      title="Move task"><ArrowRightLeft/></button>
  </article>;
}

export default function App({config,versionId,preview,customize}:Props) {
  const {board,update,warning,backup,invalid} = useBoard(config,versionId,preview);
  const [query,setQuery] = useState("");
  const [filter,setFilter] = useState("");
  const [moving,setMoving] = useState<Card|null>(null);
  const [clearing,setClearing] = useState(false);
  const [drag,setDrag] = useState("");
  const [target,setTarget] = useState<Drop|null>(null);
  const [message,setMessage] = useState("");
  const root = useRef<HTMLDivElement>(null);
  const focusAfterUpdate = useRef("");
  const {cards,draft,layout} = board;
  const {columns,theme} = config;
  const last = columns.length - 1;
  const done = cards.filter(c => c.column === last).length;
  const results = cards.filter(c => matches(c,query,filter,config));
  const filtered = !!(query || filter);
  const samples = cards.filter(c => c.sample).length;
  const Mark = {board:Columns3,bakery:ChefHat,work:BriefcaseBusiness,home:House}[theme.icon];

  // A card changes DOM parents when moving between columns.
  useLayoutEffect(() => {
    if (!focusAfterUpdate.current) return;
    const target = root.current?.querySelector<HTMLElement>(focusAfterUpdate.current);
    focusAfterUpdate.current = "";
    target?.focus();
  },[cards]);

  function focusCard(id: string,button: string) {
    focusAfterUpdate.current = '[data-card="' + CSS.escape(id) + '"] .' + button;
  }

  function clearFilter() {
    setFilter("");
    setQuery("");
  }
  function edit(draft: Card | null) {
    update({...board,draft});
  }
  function finish(next:Card[],status:string) {
    update({...board,cards:next,draft:null});
    setMoving(null);
    setMessage(status);
  }
  function shift(id:string,column:number,before?:string) {
    if (!drag) focusCard(id,moving ? "move" : "tick");
    finish(move(cards,id,column,before),"Moved to " + columns[column].name);
  }
  function endDrag() { setDrag(""); setTarget(null); }

  function position(event:DragEvent<HTMLElement>,column:number):Drop {
    const nodes = Array.from(event.currentTarget.querySelectorAll<HTMLElement>("[data-card]"));
    const before = nodes.find(el => {
      const rect = el.getBoundingClientRect();
      return event.clientY < rect.top + rect.height/2;
    })?.dataset.card;
    return {column,before};
  }

  return <div ref={root} className="tasks" data-palette={theme.palette} data-font={theme.font} data-layout={layout}
    data-density={theme.density} data-unsaved={warning && !invalid ? "" : undefined}
    style={{"--accent":theme.accent, "--action":buttonColor(theme.accent), colorScheme:theme.appearance === "system" ? "light dark" : theme.appearance} as CSSProperties}>
    <header className="board-header">
      <div className="brand">
        {config.logo ? <img alt="" src={config.logo} className="remix-logo"/> : <span className="mark"><Mark/></span>}
        <h1>{config.title}</h1>
      </div>
      <label className="search"><Search/>
        <input type="search" placeholder="Search tasks" aria-label="Search tasks" value={query} onChange={e => setQuery(e.target.value)}/>
      </label>
      {customize}
      {!invalid && <button type="button" className="main create" onClick={() => edit(newCard(config,0))}><Plus/>New task</button>}
    </header>
    {warning && <div className="notice" role="alert">
      <span>{warning}</span>
      {!invalid && <button onClick={() => update(board)}>Retry save</button>}
      <button onClick={backup}>Download private backup</button>
    </div>}
    {!invalid && <main>
      <div className="toolbar">
        <div className="views" role="group" aria-label="View">
          <button aria-pressed={layout === "board"} onClick={() => update({...board,layout:"board"})}><Columns3/> Board</button>
          <button aria-pressed={layout === "list"} onClick={() => update({...board,layout:"list"})}><List/> List</button>
        </div>
        {config.labels.length > 0 && <label className="filter"><Tags/>
          <select aria-label="Filter by label" value={filter} onChange={e => setFilter(e.target.value)}>
            <option value="">All labels</option>
            {config.labels.map((label,i) => <option key={i} value={i}>{label.name}</option>)}
            <option value="-1">No label</option>
          </select>
        </label>}
        <div className="progress" role="status">
          {filtered ? <button onClick={clearFilter}><X/>Clear filters ({results.length})</button> :
            <><span>{done} of {cards.length} done</span><progress aria-label="Tasks completed" value={done} max={cards.length||1}/></>}
        </div>
      </div>

      {filtered && !results.length ? <section className="blank"><Search/><h2>No matching tasks</h2>
        <button className="subtle" onClick={clearFilter}>Show all tasks</button></section> :
        <div className="lanes">
          {columns.map((column,i) => {
            const here = results.filter(c => c.column === i);
            const Status = i === 0 ? CircleDashed : i === last ? CircleCheck : CircleDot;
            const draggingOver = target?.column === i;
            return <section key={i} className="lane" aria-label={column.name} data-column={i}
              style={{"--tone":column.color} as CSSProperties} data-over={draggingOver}
              onDragOver={event => {
                if (!drag) return;
                event.preventDefault();
                event.dataTransfer.dropEffect = "move";
                setTarget(position(event,i));
              }}
              onDragLeave={event => {
                if (!(event.relatedTarget instanceof Node) || !event.currentTarget.contains(event.relatedTarget)) setTarget(null);
              }}
              onDrop={event => {
                if (!drag) return;
                event.preventDefault();
                shift(drag,i,position(event,i).before);
                endDrag();
              }}>
              <div className="lane-heading">
                <Status/><h2>{column.name}</h2><span>{here.length}</span>
                <button className="icon-btn" aria-label={"New task in " + column.name} title="Add task"
                  onClick={() => edit(newCard(config,i))}><Plus/></button>
              </div>
              <div className="stack" data-append={draggingOver && !target.before}>
                {here.map(card => <Task key={card.id} card={card} config={config} onEdit={() => edit(card)}
                  onComplete={() => shift(card.id,i === last ? 0 : last)} onMove={() => setMoving(card)}
                  dragging={card.id === drag} before={draggingOver && target.before === card.id}
                  onStart={e => {
                    e.dataTransfer.effectAllowed = "move";
                    e.dataTransfer.setData("text/plain",card.id);
                    setDrag(card.id);
                  }} onEnd={endDrag}/>)}
              </div>
              <button type="button" className="add-card" aria-label={"Add task to " + column.name}
                onClick={() => edit(newCard(config,i))}><Plus/>Add task</button>
            </section>;
          })}
        </div>}
      <div className="footnote">
        <span>{preview ? "Temporary preview" : warning ? "Changes pending" : <><Check/>Saved in this browser</>}</span>
        {samples > 0 && <button onClick={() => setClearing(true)}>Clear sample tasks</button>}
      </div>
      <span className="sr" role="status">{message}</span>
    </main>}
    {draft && <Editor draft={draft} config={config} editing={cards.some(c => c.id === draft.id)} change={edit}
      close={() => edit(null)} warning={warning}
      submit={() => {
        focusCard(draft.id,"card-body");
        finish(saveCard(cards,draft),"Task saved");
        clearFilter();
      }}
      remove={() => {
        focusAfterUpdate.current = ".create";
        finish(cards.filter(c => c.id !== draft.id),"Task deleted");
      }}/>}
    {moving && <Move card={moving} close={() => setMoving(null)} columns={columns}
      siblings={results.filter(c => c.column === moving.column)} move={(column,before) => shift(moving.id,column,before)}/>}
    {clearing && <Confirm title="Clear sample tasks?"
      detail={"Remove " + samples + " untouched sample " + (samples === 1 ? "task" : "tasks") + " from this board? Tasks you added, edited or moved will stay."}
      close={() => setClearing(false)}
      accept={() => {
        focusAfterUpdate.current = ".create";
        finish(cards.filter(c => !c.sample),"Samples cleared");
        setClearing(false);
        clearFilter();
      }}/>}
  </div>;
}

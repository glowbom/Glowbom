import { useLayoutEffect, useRef, useState } from "react";
import { Trash2 } from "lucide-react";
import { endTime, first, last, problem, save, type Entry, type Schedule } from "./calendar";
import type { Config } from "./config";

type Props = {
  config:Config; schedule:Schedule; update:(next:Schedule)=>void;
  select:(day:string)=>void; warning:string; preview:boolean;
};

export default function Editor({config,schedule,update,select,warning,preview}:Props) {
  const [confirm,setConfirm] = useState(false);
  const ref = useRef<HTMLDialogElement>(null);
  const draft = schedule.draft!;
  const previous = schedule.events.find(e=>e.id===draft.id);
  const error = problem(draft);
  const change = (patch:Partial<Entry>) => update({...schedule,draft:{...draft,...patch}});
  const cancel = () => confirm ? setConfirm(false) : update({...schedule,draft:null});
  useLayoutEffect(()=>{
    const dialog = ref.current!;
    dialog.showModal();
    return ()=>dialog.close();
  },[confirm]);
  return <dialog key={String(confirm)} ref={ref} aria-labelledby="event-title"
    onCancel={e=>{e.preventDefault(); cancel();}}>
    {confirm && previous ? <>
      <h2 id="event-title">{previous.weekly ? "Delete the whole series?" : "Delete this event?"}</h2>
      <p>“{previous.title}”{previous.weekly ? " and all its weekly occurrences" : ""} will be removed permanently.</p>
      <footer>
        <button onClick={cancel}>Cancel</button>
        <button className="danger" onClick={()=>update({
          draft:null, events:schedule.events.filter(item=>item.id!==draft.id),
        })}>{previous.weekly ? "Delete series" : "Delete event"}</button>
      </footer>
    </> : <form onSubmit={e=>{
      e.preventDefault();
      if (error) return;
      update(save(schedule));
      select(draft.day);
    }}>
      <h2 id="event-title">{previous?.weekly ? "Edit weekly series" : previous ? "Edit event" : "New event"}</h2>
      <label>Title<input required maxLength={120} placeholder="Add a title" value={draft.title}
        onChange={e=>change({title:e.target.value})}/></label>
      <div className="fields">
        <label>{draft.weekly ? "First date" : "Date"}<input type="date" required min={first} max={last} value={draft.day}
          onChange={e=>change({day:e.target.value})}/></label>
        <label>Calendar<select value={draft.calendar} onChange={e=>change({calendar:Number(e.target.value)})}>
          {config.calendars.map((c,i)=><option key={i} value={i}>{c.name}</option>)}
        </select></label>
      </div>
      <div className="toggles">
        <label><input type="checkbox" checked={draft.allDay} onChange={e=>change({allDay:e.target.checked})}/>All day</label>
        <label><input type="checkbox" checked={draft.weekly} onChange={e=>change({weekly:e.target.checked})}/>Repeat weekly</label>
      </div>
      {!draft.allDay && <div className="fields">
        <label>Starts<input type="time" value={draft.start} required
          onChange={e=>change({start:e.target.value,end:endTime(e.target.value,config.duration)})}/></label>
        <label>Ends<input type="time" value={draft.end} required onChange={e=>change({end:e.target.value})}/></label>
      </div>}
      {draft.weekly && <label>Repeat until (optional)<input type="date" min={draft.day || first} max={last}
        value={draft.until} onChange={e=>change({until:e.target.value})}/></label>}
      <label>Notes (optional)<textarea rows={2} maxLength={1500} value={draft.notes} onChange={e=>change({notes:e.target.value})}/></label>
      <p role="status">{warning || error || (preview ? "Changes in this preview are temporary." :
        previous?.weekly ? "Changes apply to the whole series." : "Saved in this browser only.")}</p>
      <footer>
        {previous && <button className="trash" type="button" aria-label="Delete" onClick={()=>setConfirm(true)}><Trash2/></button>}
        <button type="button" onClick={cancel}>Cancel</button>
        <button className="primary" disabled={!!error}>{previous ? "Save changes" : "Save event"}</button>
      </footer>
    </form>}
  </dialog>;
}

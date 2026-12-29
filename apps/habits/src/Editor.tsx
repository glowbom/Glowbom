import { useLayoutEffect, useRef, useState } from "react";
import { Archive } from "lucide-react";
import { symbols } from "./config";
import { archive, problem, save, type Tracker, type Draft } from "./habits";

type Props = { tracker:Tracker; update:(next:Tracker) => void; warning:string };

export function Modal({cancel,children}:{cancel:() => void;children:React.ReactNode}) {
  const ref = useRef<HTMLDialogElement>(null);
  useLayoutEffect(() => {
    const dialog = ref.current!;
    dialog.showModal();
    return () => dialog.close();
  },[]);
  return <dialog className="sheet" ref={ref} aria-labelledby="dialog-title" onCancel={e => {
    e.preventDefault();
    cancel();
  }}>{children}</dialog>;
}

export default function Editor({tracker,update,warning}:Props) {
  const [confirm,setConfirm] = useState(false);
  const draft = tracker.draft!;
  const item = tracker.habits.find(h => h.id === draft.id);
  const error = problem(tracker);
  const patch = (values:Partial<Draft>) => update({...tracker,draft:{...draft,...values}});
  const cancel = () => confirm ? setConfirm(false) : update({...tracker,draft:null});
  return <Modal key={String(confirm)} cancel={cancel}>
    {confirm && item ? <>
      <h2 id="dialog-title">Archive this habit?</h2>
      <p>“{item.name}” will leave your daily list. All check-ins stay saved. Restore it under Archived habits. This discards unsaved edits.</p>
      <footer>
        <button onClick={cancel}>Cancel</button>
        <button className="main" onClick={() => update(archive(tracker,item.id,true))}>Archive habit</button>
      </footer>
    </> : <form onSubmit={e => {
      e.preventDefault();
      if (!error) update(save(tracker));
    }}>
      <h2 id="dialog-title">{item ? "Edit habit" : "Add habit"}</h2>
      <label>Habit name
        <input required maxLength={40} value={draft.name} placeholder="e.g. Stretch before bed" onChange={e => patch({name:e.target.value})}/>
      </label>
      <div className="fields">
        <label>Icon
          <select value={draft.icon} onChange={e => patch({icon:e.target.value as Draft["icon"]})}>
            {symbols.map(symbol => <option key={symbol} value={symbol}>{symbol[0].toUpperCase()+symbol.slice(1)}</option>)}
          </select>
        </label>
        <label>Color
          <input type="color" value={draft.color} onChange={e => patch({color:e.target.value})}/>
        </label>
      </div>
      <p>{item ? "Renaming keeps your history. For a new goal, choose Add habit." : "This habit stays in this tracker. Shared setups leave it out."}</p>
      <p role="status">{warning || error || "Cancel discards this draft."}</p>
      <footer>
        {item && <button className="archive" type="button" onClick={() => setConfirm(true)}><Archive size={18}/> Archive</button>}
        <button type="button" onClick={cancel}>Cancel</button>
        <button className="main" disabled={!!error}>{item ? "Save changes" : "Save habit"}</button>
      </footer>
    </form>}
  </Modal>;
}

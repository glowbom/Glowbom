import { useLayoutEffect, useRef, useState } from "react";
import { Trash2 } from "lucide-react";
import type { Config } from "./config";
import { entryLimit, parseCents, save, valid, type Draft, type Ledger } from "./ledger";

type Props = {
  config: Config;
  ledger: Ledger;
  update: (ledger:Ledger) => void;
  notice: string;
  monthName: string;
};

export default function Editor({config,ledger,update,notice,monthName}:Props) {
  const ref = useRef<HTMLDialogElement>(null);
  const [confirm,setConfirm] = useState(false);
  const item = ledger.draft;
  const editing = item?.id !== null;
  const budget = parseCents(ledger.budgetDraft ?? "");
  const full = !editing && ledger.entries.length >= entryLimit;
  const canSave = item ? valid(item) && !full : budget !== null;
  const change = (values:Partial<Draft>) => update({...ledger,draft:{...item!,...values}});

  useLayoutEffect(() => {
    const dialog = ref.current!;
    dialog.showModal();
    return () => dialog.close();
  },[]);
  useLayoutEffect(() => {
    const dialog = ref.current!;
    dialog.scrollTop = 0;
    dialog.querySelector<HTMLElement>(confirm ? ".cancel" : "input")?.focus();
  },[confirm]);

  function cancel() {
    if (confirm) setConfirm(false);
    else update({...ledger,draft:null,budgetDraft:null});
  }

  return <dialog className="sheet" ref={ref} aria-labelledby="entry-title" onCancel={e => {
    e.preventDefault();
    cancel();
  }}>
    {confirm && item ? <>
      <h2 id="entry-title">Delete this entry?</h2>
      <p>This permanently removes “{ledger.entries.find(e => e.id === item.id)?.label}” and the changes you made here.</p>
      <footer>
        <button className="cancel" onClick={cancel}>Cancel</button>
        <button className="danger" onClick={() =>
          update({...ledger,draft:null,entries:ledger.entries.filter(e => e.id !== item.id)})}>Delete entry</button>
      </footer>
    </> : <form onSubmit={e => {
      e.preventDefault();
      if (!canSave) return;
      if (item) update(save(ledger));
      else update({...ledger,budgetDraft:null,budgets:{...ledger.budgets,[ledger.month]:budget!}});
    }}>
      <h2 id="entry-title">{item ? editing ? "Edit entry" : "Add entry" : "Spending budget"}</h2>
      {item ? <>
        <div role="group" aria-label="Entry type" className="types">
          {(["expense","income"] as const).map(kind => <button key={kind} type="button" aria-pressed={item.kind === kind}
            onClick={() => change({kind})}>{kind === "expense" ? "Expense" : "Income"}</button>)}
        </div>
        <label>Amount ({config.currency})
          <input inputMode="decimal" required maxLength={24} placeholder="0.00" value={item.amount}
            onChange={e => change({amount:e.target.value})}/>
        </label>
        {item.amount && !parseCents(item.amount) && <p>Use a positive amount up to 999999999.99, with up to two decimal places.</p>}
        <label>Description
          <input required maxLength={100} value={item.label} placeholder={item.kind === "expense" ? "e.g. Groceries" : "e.g. Paycheck"}
            onChange={e => change({label:e.target.value})}/>
        </label>
        <label>Category
          <select value={item.category} onChange={e => change({category:Number(e.target.value)})}>
            {config.categories.map((category,i) => <option value={i} key={i}>{category.name}</option>)}
          </select>
        </label>
        <label>Date
          <input type="date" required min="1000-01-01" max="9999-12-31" value={item.date}
            onChange={e => change({date:e.target.value})}/>
        </label>
        {full && <p>Each copy holds up to 20,000 entries. Make a new copy to keep recording entries.</p>}
      </> : <>
        <p>Set a limit for {monthName}. Enter zero for no limit.</p>
        <label>Spending limit ({config.currency})
          <input inputMode="decimal" maxLength={24} placeholder="0.00" required value={ledger.budgetDraft ?? ""}
            onChange={e => update({...ledger,budgetDraft:e.target.value})}/>
        </label>
        {ledger.budgetDraft && budget === null && <p>Use a number from 0 to 999999999.99 with up to two decimal places.</p>}
      </>}
      <p role="status">{notice || (canSave ? "Cancel discards this draft." : "Complete all fields to save.")}</p>
      <footer>
        {item && editing && <button type="button" className="remove" aria-label="Delete entry" title="Delete entry"
          onClick={() => setConfirm(true)}><Trash2 size={20}/></button>}
        <button type="button" onClick={cancel}>Cancel</button>
        <button className="primary" disabled={!canSave}>{item ? editing ? "Save changes" : "Save entry" : "Save budget"}</button>
      </footer>
    </form>}
  </dialog>;
}

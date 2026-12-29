import { useState } from "react";
import { Plus, X } from "lucide-react";
import { currencies, type Config } from "./config";
import { decimal, parseCents } from "./ledger";

export default function Setup({draft, change}:{draft:Config; change:(config:Config) => void}) {
  const [budget,setBudget] = useState(draft.monthlyBudgetCents ? decimal(draft.monthlyBudgetCents) : "");
  const list = draft.categories;
  function patch(index:number, values:Partial<Config["categories"][number]>) {
    change({...draft,categories:list.map((c,i) => i === index ? {...c,...values} : c)});
  }

  return <>
    <div className="r-theme">
      <label>Currency
        <select value={draft.currency} onChange={e => change({...draft,currency:e.target.value as Config["currency"]})}>
          {currencies.map(code => <option key={code}>{code}</option>)}
        </select>
      </label>
      <label>Default monthly budget
        <input value={budget} inputMode="decimal" placeholder="Optional" maxLength={16} onChange={e => {
          const value = e.target.value;
          setBudget(value);
          change({...draft,monthlyBudgetCents:value ? (parseCents(value) ?? -1) : 0});
        }}/>
      </label>
    </div>
    <p>{draft.monthlyBudgetCents < 0 ? "Use a positive amount with up to two decimal places." :
      "Each copy uses one currency. Leave the budget blank for no limit."}</p>
    <details>
      <summary>Categories ({list.length})</summary>
      {list.map((c,i) => <div key={i} className="money-category">
        <input type="color" aria-label={"Category "+(i+1)+" color"} value={c.color} onChange={e => patch(i,{color:e.target.value})}/>
        <input aria-label={"Category "+(i+1)+" name"} maxLength={32} value={c.name} onChange={e => patch(i,{name:e.target.value})}/>
        <button disabled={list.length === 1} aria-label={"Remove category "+(i+1)} onClick={() =>
          change({...draft,categories:list.filter((_,index) => index !== i)})}><X/></button>
      </div>)}
      <div className="r-tools">
        {list.length < 16 && <button onClick={() =>
          change({...draft,categories:[...list,{name:"", color:"#008971"}]})}><Plus/> Add category</button>}
      </div>
      <p>Use one to 16 different names. Changes only apply to the new copy.</p>
    </details>
  </>;
}

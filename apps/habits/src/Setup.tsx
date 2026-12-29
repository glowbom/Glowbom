import { Plus, X } from "lucide-react";
import { symbols, type Config, type Habit } from "./config";

export default function Setup({draft,change}:{draft:Config;change:(next:Config) => void}) {
  const list = draft.habits;
  function patch(index:number, values:Partial<Habit>) {
    change({...draft,habits:list.map((h,i) => i === index ? {...h,...values} : h)});
  }
  return <>
    <label>Daily message
      <input maxLength={100} value={draft.message} onChange={e => change({...draft,message:e.target.value})}/>
    </label>
    <div className="r-theme">
      <label>First day of the week
        <select value={draft.weekStart} onChange={e => change({...draft,weekStart:e.target.value as Config["weekStart"]})}>
          <option value="monday">Monday</option><option value="sunday">Sunday</option>
        </select>
      </label>
    </div>
    <details>
      <summary>Starter habits ({list.length})</summary>
      <p>These names appear in shared setups. Use Add habit in your tracker for private changes.</p>
      {list.map((h,i) => <div className="habit-setup" key={i}>
        <input aria-label={"Habit "+(i+1)+" name"} value={h.name} maxLength={40} onChange={e => patch(i,{name:e.target.value})}/>
        <input aria-label={"Habit "+(i+1)+" color"} type="color" value={h.color} onChange={e => patch(i,{color:e.target.value})}/>
        <select aria-label={"Habit "+(i+1)+" icon"} value={h.icon} onChange={e => patch(i,{icon:e.target.value as Habit["icon"]})}>
          {symbols.map(symbol => <option key={symbol} value={symbol}>{symbol[0].toUpperCase()+symbol.slice(1)}</option>)}
        </select>
        <button disabled={list.length===1} aria-label={"Remove starter habit "+(i+1)} onClick={() =>
          change({...draft,habits:list.filter((_,index) => index !== i)})}><X/></button>
      </div>)}
      <div className="r-tools">
        {list.length < 16 && <button onClick={() =>
          change({...draft,habits:[...list,{name:"",icon:"leaf",color:"#13795d"}]})}><Plus/>Add starter habit</button>}
      </div>
      <p>Use one to 16 different names. This creates a new copy with its own history.</p>
    </details>
  </>;
}

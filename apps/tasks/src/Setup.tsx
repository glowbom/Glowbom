import { Plus, X } from "lucide-react";
import { kinds, type Config } from "./config";

export default function Setup({draft,change}:{draft:Config; change:(value:Config) => void}) {
  return <div className="board-setup">
    {(["columns","labels","fields"] as const).map(key => {
      const title = {columns:"Columns", labels:"Labels", fields:"Card fields"}[key];
      const noun = {columns:"column", labels:"label", fields:"field"}[key];
      const limit = {columns:8, labels:12, fields:6}[key];
      const rows = draft[key];
      function replace(index:number, edits:object) {
        change({...draft,[key]:rows.map((row,i) => i === index ? {...row,...edits} : row)});
      }
      return <details key={key}>
        <summary>{title} ({rows.length})</summary>
        {key === "columns" && <p>The last column counts as complete.</p>}
        {rows.map((item,i) => <div className="setup-row" key={i}>
          <input aria-label={noun + " " + (i+1) + " name"} maxLength={32}
            value={item.name} onChange={e => replace(i,{name:e.target.value})}/>
          {"color" in item ? <input type="color" aria-label={noun + " " + (i+1) + " color"}
            value={item.color} onChange={e => replace(i,{color:e.target.value})}/> :
            <select aria-label={"Field " + (i+1) + " type"} value={item.type}
              onChange={e => replace(i,{type:e.target.value})}>
              {kinds.map(kind => <option key={kind} value={kind}>{kind}</option>)}
            </select>}
          {(key !== "columns" || rows.length > 2) &&
            <button type="button" aria-label={"Remove " + noun + " " + (i+1)}
              onClick={() => change({...draft,[key]:rows.filter((_,j) => j !== i)})}><X/></button>}
        </div>)}
        {rows.length < limit && <button type="button" onClick={() => change({...draft,[key]:[...rows,
          key === "fields" ? {name:"",type:"text"} : {name:"",color:"#5067ba"}]})}>
          <Plus/> Add {noun}
        </button>}
      </details>;
    })}
  </div>;
}

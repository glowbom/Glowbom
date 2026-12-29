import { Plus, X } from "lucide-react";
import type { Config } from "./config";

type Props = {draft:Config; change:(config:Config)=>void};

export default function Setup({draft,change}:Props) {
  const list = draft.calendars;
  const update = (i:number, patch:Partial<Config["calendars"][number]>) => change({
    ...draft, calendars:list.map((c,k) => i===k ? {...c,...patch} : c),
  });
  return <>
    <div className="r-theme">
      <label>Week starts on
        <select value={draft.weekStart} onChange={e=>change({...draft,weekStart:e.target.value as Config["weekStart"]})}>
          <option value="sunday">Sunday</option><option value="monday">Monday</option>
        </select>
      </label>
      <label>Time format
        <select value={draft.format} onChange={e=>change({...draft,format:e.target.value as Config["format"]})}>
          <option value="12h">12 hours</option><option value="24h">24 hours</option>
        </select>
      </label>
      <label>Minutes per event
        <input type="number" min={5} max={480} value={draft.duration || ""}
          onChange={e=>change({...draft,duration:Number(e.target.value)})}/>
      </label>
    </div>
    <details>
      <summary>Calendar names and colors</summary>
      {list.map((cal,i)=><div className="cal-setup" key={i}>
        <input type="color" aria-label={"Calendar "+(i+1)+" color"} value={cal.color}
          onChange={e=>update(i,{color:e.target.value})}/>
        <input aria-label={"Calendar "+(i+1)+" name"} value={cal.name} maxLength={24}
          onChange={e=>update(i,{name:e.target.value})}/>
        {list.length > 1 && <button aria-label={"Remove calendar "+(i+1)}
          onClick={()=>change({...draft,calendars:list.filter((_,index)=>index!==i)})}><X/></button>}
      </div>)}
      {list.length < 8 && <div className="r-tools">
        <button onClick={()=>change({...draft,calendars:[...list,{name:"",color:"#12685b"}]})}><Plus/>Add calendar</button>
      </div>}
      <p>This changes a new calendar setup. Your current events stay where they are.</p>
    </details>
  </>;
}

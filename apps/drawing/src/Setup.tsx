import { Minus, Plus } from "lucide-react";
import type { Config } from "./config";

export default function Setup({draft, change}: {draft:Config; change:(next:Config)=>void}) {
  const {colors} = draft;
  return <>
    <div className="r-theme">
      <label>Drawing mode
        <select value={draft.mode} onChange={e => change({...draft, mode:e.target.value as Config["mode"]})}>
          <option value="pen">Freehand</option><option value="pixel">Pixel art</option>
        </select>
      </label>
      <label>Background
        <input type="color" value={draft.background} onChange={e => change({...draft,background:e.target.value})}/>
      </label>
      <label>Guides
        <select value={String(draft.guides)} onChange={e => change({...draft,guides:e.target.value === "true"})}>
          <option value="true">On</option><option value="false">Off</option>
        </select>
      </label>
    </div>
    {draft.mode === "pen" && <label>Starting width · {draft.width} px
      <input type="range" min="1" max="64" value={draft.width} onChange={e => change({...draft,width:+e.target.value})}/>
    </label>}
    <details><summary>Swatches ({colors.length})</summary>
      <div className="swatch-editor">
        {colors.map((c,i) => <div key={i}>
          <input type="color" aria-label={"Color " + (i+1)} value={c}
            onChange={e => change({...draft,colors:colors.map((old,j) => j===i ? e.target.value : old)})}/>
          <button aria-label={"Remove color " + (i+1)} disabled={colors.length===2}
            onClick={() => change({...draft,colors:colors.filter((_,j)=>j!==i)})}><Minus/></button>
        </div>)}
      </div>
      {colors.length < 12 && <button onClick={() => {
        let n = 0;
        while (colors.includes("#"+n.toString().padStart(6,"0"))) n++;
        change({...draft,colors:[...colors,"#"+n.toString().padStart(6,"0")]});
      }}><Plus/> Add color</button>}
    </details>
  </>;
}

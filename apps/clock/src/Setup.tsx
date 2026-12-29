import { useMemo } from "react";
import { ArrowUp, Plus, X } from "lucide-react";
import type { Config } from "./config";

type Props = {draft:Config;change:(next:Config)=>void;editCities:boolean};

const defaults = ["UTC","America/Los_Angeles","America/New_York","America/Sao_Paulo","Europe/London","Europe/Paris",
  "Europe/Berlin","Asia/Kolkata","Asia/Tokyo","Asia/Singapore","Africa/Cairo","Australia/Sydney","Pacific/Auckland"];

const zoneName = (zone: string) => zone.split("/").at(-1)!.replaceAll("_"," ");

function earlier<T>(items: T[], i: number) {
  const copy = items.slice();
  [copy[i-1],copy[i]] = [copy[i],copy[i-1]];
  return copy;
}

export default function Setup({draft,change,editCities}:Props) {
  const zones = useMemo(() => {
    const available = Intl.supportedValuesOf?.("timeZone") ?? [];
    return [...new Set([...defaults,...available,...draft.cities.map(city => city.zone)])]
      .sort((a,b) => zoneName(a).localeCompare(zoneName(b)));
  },[draft.cities]);
  function cityAt(index:number, patch:Partial<Config["cities"][number]>) {
    change({...draft,cities:draft.cities.map((city,i) => i === index ? {...city,...patch} : city)});
  }
  function presetAt(index:number, patch:Partial<Config["presets"][number]>) {
    change({...draft,presets:draft.presets.map((preset,i) => i === index ? {...preset,...patch} : preset)});
  }
  function newCity() {
    const zone = zones.find(zone => !draft.cities.some(c => c.name === zoneName(zone))) ?? "UTC";
    change({...draft,cities:[...draft.cities,{zone,name:zoneName(zone)}]});
  }

  return <>
    <div className="r-theme">
      <label>Time format
        <select value={draft.format} onChange={e => change({...draft,format:e.target.value as Config["format"]})}>
          <option value="12h">12-hour</option><option value="24h">24-hour</option>
        </select>
      </label>
      <label>Clock seconds
        <select value={String(draft.showSeconds)} onChange={e => change({...draft,showSeconds:e.target.value === "true"})}>
          <option value="true">Show</option><option value="false">Hide</option>
        </select>
      </label>
      <label>Timer sound
        <select value={String(draft.chime)} onChange={e => change({...draft,chime:e.target.value === "true"})}>
          <option value="true">On</option><option value="false">Off</option>
        </select>
      </label>
    </div>
    <details className="clock-cities" open={editCities}>
      <summary>Cities ({draft.cities.length})</summary>
      <p>Pick a time zone and give it a name. Use 1 to 12 different names.</p>
      {draft.cities.map(({name,zone},i) => <div key={i} className="clock-line">
        <label>City {i+1}
          <input maxLength={32} value={name} onChange={e => cityAt(i,{name:e.target.value})}/>
        </label>
        <label>Time zone {i+1}
          <select value={zone} onChange={e => {
            const next = e.target.value;
            cityAt(i,{zone:next,name:!name || name === zoneName(zone) ? zoneName(next) : name});
          }}>
            {zones.map(z => <option key={z} value={z}>{zoneName(z)} · {z}</option>)}
          </select>
        </label>
        <div className="clock-ops">
          {i>0 && <button aria-label={"Move city "+(i+1)+" up"} onClick={() => change({...draft,cities:earlier(draft.cities,i)})}><ArrowUp/></button>}
          {draft.cities.length > 1 && <button aria-label={"Remove city "+(i+1)} onClick={() =>
            change({...draft,cities:draft.cities.filter((_,index) => index !== i)})}><X/></button>}
        </div>
      </div>)}
      {draft.cities.length < 12 && <div className="r-tools"><button onClick={newCity}><Plus/>Add city</button></div>}
    </details>
    <details>
      <summary>Timer presets ({draft.presets.length})</summary>
      <p>Use 1 to 8 different names. Enter 1 to 86,399 seconds. The first preset opens by default.</p>
      {draft.presets.map(({name,seconds},i) => <div key={i} className="clock-line">
        <label>Preset {i+1}
          <input maxLength={24} value={name} onChange={e => presetAt(i,{name:e.target.value})}/>
        </label>
        <label>Seconds {i+1}
          <input type="number" min={1} max={86399} inputMode="numeric" value={seconds || ""}
            onChange={e => presetAt(i,{seconds:Number(e.target.value)})}/>
        </label>
        <div className="clock-ops">
          {i>0 && <button aria-label={"Move preset "+(i+1)+" up"} onClick={() => change({...draft,presets:earlier(draft.presets,i)})}><ArrowUp/></button>}
          {draft.presets.length > 1 && <button aria-label={"Remove preset "+(i+1)} onClick={() =>
            change({...draft,presets:draft.presets.filter((_,index) => index !== i)})}><X/></button>}
        </div>
      </div>)}
      {draft.presets.length < 8 && <div className="r-tools"><button onClick={() =>
        change({...draft,presets:[...draft.presets,{name:"",seconds:60}]})}><Plus/>Add preset</button></div>}
    </details>
  </>;
}

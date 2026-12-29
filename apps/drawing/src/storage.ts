import { useEffect, useRef, useState } from "react";
import { initial, readSketch, type Sketch } from "./drawing";
import type { Config } from "./config";

export const sketchKey = (version: string) => "glowbom.drawing.sketch.v1." + version;
const unavailable = "Your changes are only in this tab. Allow browser storage or free some space, then retry.";
const conflict = "Another tab changed this sketch. Save a backup of this tab before reloading to see the latest sketch.";
const damaged = "The saved sketch could not be read. It has not been overwritten. Back it up before trying another browser.";

export function writeSketch(storage: Pick<Storage,"getItem"|"setItem">, key: string, previous: string | null, state: Sketch) {
  if (storage.getItem(key) !== previous) return null;
  const value = JSON.stringify(state);
  storage.setItem(key,value);
  return value;
}

function restore(config: Config, version: string, preview: boolean) {
  const fresh = () => initial(config, preview || version === "original");
  if (preview) return { sketch:fresh(), raw:null, error:"" };
  let raw: string | null;
  try { raw = localStorage.getItem(sketchKey(version)); }
  catch { return {sketch:fresh(), raw:null, error:unavailable}; }
  if (raw === null) return {sketch:fresh(),raw,error:""};
  try { return {sketch:readSketch(raw),raw,error:""}; }
  catch { return {sketch:initial(config,false),raw,error:damaged}; }
}

export function useSketch(config: Config, version: string, preview: boolean) {
  const key = sketchKey(version);
  const [first] = useState(() => restore(config,version,preview));
  const [sketch,setSketch] = useState(first.sketch);
  const [warning,setWarning] = useState(first.error);
  const saved = useRef(first.raw);
  const invalid = first.error === damaged;

  function update(next: Sketch) {
    if (invalid) return;
    setSketch(next);
    if (preview) return;
    try {
      const value = writeSketch(localStorage,key,saved.current,next);
      if (value === null) { setWarning(conflict); return; }
      saved.current = value;
      setWarning("");
    } catch { setWarning(unavailable); }
  }
  useEffect(() => {
    if (preview) return;
    function changed(event: StorageEvent) {
      if (event.key === key || event.key === null) setWarning(conflict);
    }
    function guard(event: BeforeUnloadEvent) {
      if (!invalid && warning) { event.preventDefault(); event.returnValue = true; }
    }
    window.addEventListener("storage",changed);
    window.addEventListener("beforeunload",guard);
    return () => {
      window.removeEventListener("storage",changed);
      window.removeEventListener("beforeunload",guard);
    };
  },[key,preview,warning,invalid]);

  function backup() {
    const data = invalid ? first.raw! : JSON.stringify({config,sketch},null,2);
    const a = document.createElement("a");
    a.href = URL.createObjectURL(new Blob([data],{type:"application/json"}));
    a.download = "drawing-private-backup.json";
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href),5000);
  }
  return {sketch,update,warning,backup,invalid};
}

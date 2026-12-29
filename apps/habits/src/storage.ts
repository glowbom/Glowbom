import { useEffect, useRef, useState } from "react";
import { initial, readTracker, type Tracker } from "./habits";
import type { Config } from "./config";

export const trackerKey = (version: string) => "glowbom.habits.tracker.v1." + version;
const unavailable = "Your changes are only in this tab. Allow browser storage or free some space, then retry.";
const conflict = "Another tab changed this tracker. Save a backup of this tab before reloading to see the latest tracker.";
const damaged = "The saved tracker could not be read. It has not been overwritten. Back it up before trying another browser.";

export function writeTracker(storage: Pick<Storage,"getItem"|"setItem">, key: string, previous: string | null, state: Tracker) {
  if (storage.getItem(key) !== previous) return null;
  const value = JSON.stringify(state);
  storage.setItem(key,value);
  return value;
}

function restore(config: Config, version: string, preview: boolean) {
  const fresh = () => initial(config, preview);
  if (preview) return { tracker:fresh(), raw:null, error:"" };
  let raw: string | null;
  try { raw = localStorage.getItem(trackerKey(version)); }
  catch { return {tracker:fresh(), raw:null, error:unavailable}; }
  if (raw === null) return {tracker:fresh(),raw,error:""};
  try { return {tracker:readTracker(raw),raw,error:""}; }
  catch { return {tracker:initial(config,false),raw,error:damaged}; }
}

export function useTracker(config: Config, version: string, preview: boolean) {
  const key = trackerKey(version);
  const [first] = useState(() => restore(config,version,preview));
  const [tracker,setTracker] = useState(first.tracker);
  const [warning,setWarning] = useState(first.error);
  const saved = useRef(first.raw);
  const invalid = first.error === damaged;

  function update(next: Tracker) {
    if (invalid) return;
    setTracker(next);
    if (preview) return;
    try {
      const value = writeTracker(localStorage,key,saved.current,next);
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
    const data = invalid ? first.raw! : JSON.stringify({config,tracker},null,2);
    const a = document.createElement("a");
    a.href = URL.createObjectURL(new Blob([data],{type:"application/json"}));
    a.download = "habits-private-backup.json";
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href),5000);
  }
  return {tracker,update,warning,backup,invalid};
}

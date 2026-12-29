import { useEffect, useRef, useState } from "react";
import { initial, readSchedule, type Schedule } from "./calendar";
import type { Config } from "./config";

export const scheduleKey = (version: string) => "glowbom.calendar.schedule.v1." + version;
const unavailable = "Your changes are only in this tab. Allow browser storage or free some space, then retry.";
const conflict = "Another tab changed this schedule. Save a backup of this tab before reloading to see the latest schedule.";
const damaged = "The saved schedule could not be read. It has not been overwritten. Back it up before trying another browser.";

export function writeSchedule(storage: Pick<Storage,"getItem"|"setItem">, key: string, previous: string | null, state: Schedule) {
  if (storage.getItem(key) !== previous) return null;
  const value = JSON.stringify(state);
  storage.setItem(key,value);
  return value;
}

function restore(config: Config, version: string, preview: boolean) {
  const fresh = () => initial(config, preview);
  if (preview) return { schedule:fresh(), raw:null, error:"" };
  let raw: string | null;
  try { raw = localStorage.getItem(scheduleKey(version)); }
  catch { return {schedule:fresh(), raw:null, error:unavailable}; }
  if (raw === null) return {schedule:fresh(),raw,error:""};
  try { return {schedule:readSchedule(raw,config),raw,error:""}; }
  catch { return {schedule:initial(config,false),raw,error:damaged}; }
}

export function useSchedule(config: Config, version: string, preview: boolean) {
  const key = scheduleKey(version);
  const [first] = useState(() => restore(config,version,preview));
  const [schedule,setSchedule] = useState(first.schedule);
  const [warning,setWarning] = useState(first.error);
  const saved = useRef(first.raw);
  const invalid = first.error === damaged;

  function update(next: Schedule) {
    if (invalid) return;
    setSchedule(next);
    if (preview) return;
    try {
      const value = writeSchedule(localStorage,key,saved.current,next);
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
    const data = invalid ? first.raw! : JSON.stringify({config,schedule},null,2);
    const a = document.createElement("a");
    a.href = URL.createObjectURL(new Blob([data],{type:"application/json"}));
    a.download = "calendar-private-backup.json";
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href),5000);
  }
  return {schedule,update,warning,backup,invalid};
}

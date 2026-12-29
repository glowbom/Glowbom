import { useEffect, useRef, useState } from "react";
import { ready, readTimer, type Timer } from "./clock";
import type { Config } from "./config";

const unavailable = "This timer is only in this tab. Allow browser storage or free some space, then retry.";
const damaged = "The saved timer could not be read. We kept it unchanged. Open a new copy in Customize to start fresh.";
const conflict = "Another tab changed this timer. Reload to use that timer, or keep this tab open to finish here.";

export function writeTimer(storage: Pick<Storage,"getItem"|"setItem">, key: string, previous: string | null, timer: Timer) {
  if (storage.getItem(key) !== previous) return null;
  const value = JSON.stringify(timer);
  storage.setItem(key,value);
  return value;
}

function restore(config: Config, key: string, preview: boolean) {
  const fresh = ready(config.presets[0].seconds,0,config.chime);
  if (preview) return {timer:fresh,raw:null,error:""};
  let raw: string | null;
  try { raw = localStorage.getItem(key); }
  catch { return {timer:fresh,raw:null,error:unavailable}; }
  if (raw === null) return {timer:fresh,raw,error:""};
  try { return {timer:readTimer(raw,config),raw,error:""}; }
  catch { return {timer:fresh,raw,error:damaged}; }
}

export function useTimer(config: Config, versionId: string, preview: boolean) {
  const key = "glowbom.clock.timer.v1." + versionId;
  const [initial] = useState(() => restore(config,key,preview));
  const [timer,setTimer] = useState(initial.timer);
  const [warning,setWarning] = useState(initial.error);
  const saved = useRef(initial.raw);
  const invalid = initial.error === damaged;

  function update(next: Timer) {
    if (invalid) return;
    setTimer(next);
    if (preview) return;
    try {
      const value = writeTimer(localStorage,key,saved.current,next);
      if (value === null) { setWarning(conflict); return; }
      saved.current = value;
      setWarning("");
    } catch { setWarning(unavailable); }
  }

  useEffect(() => {
    if (preview || invalid) return;
    function changed(event: StorageEvent) {
      if ((event.key === key || event.key === null) && saved.current !== event.newValue) setWarning(conflict);
    }
    const guard = (event: BeforeUnloadEvent) => {
      if (warning) { event.preventDefault(); event.returnValue = true; }
    };
    window.addEventListener("storage",changed);
    window.addEventListener("beforeunload",guard);
    return () => {
      window.removeEventListener("storage",changed);
      window.removeEventListener("beforeunload",guard);
    };
  }, [key,preview,invalid,warning]);

  return {timer,update,warning,invalid,canRetry:warning === unavailable};
}

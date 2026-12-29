import { useEffect, useRef, useState } from "react";
import { initial, readLedger, type Ledger } from "./ledger";
import type { Config } from "./config";

export const ledgerKey = (version: string) => "glowbom.money.ledger.v1." + version;
const unavailable = "Your changes are only in this tab. Allow browser storage or free some space, then retry.";
const conflict = "Another tab changed this ledger. Save a backup of this tab before reloading to see the latest ledger.";
const damaged = "The saved ledger could not be read. It has not been overwritten. Back it up before trying another browser.";

export function writeLedger(storage: Pick<Storage,"getItem"|"setItem">, key: string, previous: string | null, state: Ledger) {
  if (storage.getItem(key) !== previous) return null;
  const value = JSON.stringify(state);
  storage.setItem(key,value);
  return value;
}

function restore(config: Config, version: string, preview: boolean) {
  const fresh = () => initial(config, preview);
  if (preview) return { ledger:fresh(), raw:null, error:"" };
  let raw: string | null;
  try { raw = localStorage.getItem(ledgerKey(version)); }
  catch { return {ledger:fresh(), raw:null, error:unavailable}; }
  if (raw === null) return {ledger:fresh(),raw,error:""};
  try { return {ledger:readLedger(raw,config),raw,error:""}; }
  catch { return {ledger:initial(config,false),raw,error:damaged}; }
}

export function useLedger(config: Config, version: string, preview: boolean) {
  const key = ledgerKey(version);
  const [first] = useState(() => restore(config,version,preview));
  const [ledger,setLedger] = useState(first.ledger);
  const [warning,setWarning] = useState(first.error);
  const saved = useRef(first.raw);
  const invalid = first.error === damaged;

  function update(next: Ledger) {
    if (invalid) return;
    setLedger(next);
    if (preview) return;
    try {
      const value = writeLedger(localStorage,key,saved.current,next);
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
    const data = invalid ? first.raw! : JSON.stringify({config,ledger},null,2);
    const a = document.createElement("a");
    a.href = URL.createObjectURL(new Blob([data],{type:"application/json"}));
    a.download = "money-private-backup.json";
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href),5000);
  }
  return {ledger,update,warning,backup,invalid};
}

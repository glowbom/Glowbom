import { useEffect, useRef, useState } from "react";
import { initial, readBoard, type Board } from "./board";
import type { Config } from "./config";

export const boardKey = (version: string) => "glowbom.tasks.board.v1." + version;
const unavailable = "Your changes are only in this tab. Allow browser storage or free some space, then retry.";
const conflict = "Another tab changed this board. Save a backup of this tab before reloading to see the latest board.";
const damaged = "The saved board could not be read. It has not been overwritten. Back it up before trying another browser.";

export function writeBoard(storage: Pick<Storage,"getItem"|"setItem">, key: string, previous: string | null, state: Board) {
  if (storage.getItem(key) !== previous) return null;
  const value = JSON.stringify(state);
  storage.setItem(key,value);
  return value;
}

function restore(config: Config, version: string, preview: boolean) {
  const fresh = () => initial(config, preview || version === "original");
  if (preview) return { board:fresh(), raw:null, error:"" };
  let raw: string | null;
  try { raw = localStorage.getItem(boardKey(version)); }
  catch { return {board:fresh(), raw:null, error:unavailable}; }
  if (raw === null) return {board:fresh(),raw,error:""};
  try { return {board:readBoard(raw,config),raw,error:""}; }
  catch { return {board:initial(config,false),raw,error:damaged}; }
}

export function useBoard(config: Config, version: string, preview: boolean) {
  const key = boardKey(version);
  const [first] = useState(() => restore(config,version,preview));
  const [board,setBoard] = useState(first.board);
  const [warning,setWarning] = useState(first.error);
  const saved = useRef(first.raw);
  const invalid = first.error === damaged;

  function update(next: Board) {
    if (invalid) return;
    setBoard(next);
    if (preview) return;
    try {
      const value = writeBoard(localStorage,key,saved.current,next);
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
    const data = invalid ? first.raw! : JSON.stringify({config,board},null,2);
    const a = document.createElement("a");
    a.href = URL.createObjectURL(new Blob([data],{type:"application/json"}));
    a.download = "tasks-private-backup.json";
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href),5000);
  }
  return {board,update,warning,backup,invalid};
}

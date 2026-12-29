import { z } from "zod";
import { schema, starter } from "./config";
import { referenced, type Board } from "./archive";

const library = z.strictObject({
  active:z.string(),
  names:z.array(z.strictObject({id:z.string(), title:z.string()})),
});
export type Library = z.infer<typeof library>;
export type Saved = Board & {id:string; revision:number};
export type Workspace = {saved:Saved; library:Library};

export function initial():Workspace {
  return {
    saved:{id:"original",revision:0,config:starter,media:new Map()},
    library:{active:"original",names:[{id:"original",title:starter.title}]},
  };
}

export const blocked = "Browser storage unavailable. Download your board ZIP before leaving. Allow storage or free space, then retry.";
const stale = "Another tab changed this board. Download your edits or use Save as copy before reloading.";

function checkSaved(id:string, value:Saved | undefined):Saved {
  if (!value && id === "original") return initial().saved;
  if (!value || value.id !== id || !Number.isSafeInteger(value.revision)) throw new Error(blocked);
  const config = schema.parse(value.config);
  return {...value,config,media:referenced(config,value.media)};
}

type Read = {mode:"read"; id?:string};
type Write = {mode:"copy"|"save"; data:Saved};

// The board, its images and the selected version change in a single transaction.
// Compare the last loaded revision before allowing a different tab to save.
export function store(op:Read|Write):Promise<Workspace> {
  return new Promise((resolve,reject) => {
    if (!window.indexedDB) { reject(new Error(blocked)); return; }
    const open = indexedDB.open("glowbom.canvas.boards.v1",1);
    open.onerror = open.onblocked = () => reject(new Error(blocked));
    open.onupgradeneeded = () => open.result.createObjectStore("workspace");
    open.onsuccess = () => {
      const db = open.result;
      try {
        const tx = db.transaction("workspace",op.mode === "read" && !op.id ? "readonly" : "readwrite");
        const data = tx.objectStore("workspace");
        let result:Workspace;
        let error = blocked;
        tx.oncomplete = () => resolve(result);
        tx.onabort = () => reject(new Error(error));
        const index = data.get("index");
        index.onsuccess = () => {
          const info = library.parse(index.result ?? initial().library);
          const id = op.mode === "read" ? op.id ?? info.active : op.data.id;
          const current = data.get(id);
          current.onsuccess = () => {
            let saved:Saved;
            if (op.mode === "read") {
              saved = checkSaved(id,current.result);
              info.active = id;
              if (op.id) data.put(info,"index");
            } else {
              if ((current.result?.revision ?? 0) !== op.data.revision) {
                error = stale;
                tx.abort();
                return;
              }
              saved = {...op.data,revision:op.data.revision+1};
              data.put(saved,id);
              if (op.mode === "copy") {
                info.active = id;
                info.names.push({id,title:saved.config.title});
                data.put(info,"index");
              }
            }
            result = {saved,library:info};
          };
        };
      } catch { reject(new Error(blocked)); }
      finally { db.close(); }
    };
  });
}


import { useEffect, useRef, useState } from "react";
import { createRoot } from "react-dom/client";
import { Check, Download, Palette, Upload } from "lucide-react";
import App from "./App";
import Setup from "./Setup";
import type { Config, Item } from "./config";
import { app, decode, encode } from "./remix";
import { attachment, exportZip, importFile, referenced, type Board, type Media } from "./archive";
import { blocked, initial, store, type Workspace } from "./storage";
import "./remix.css";

const problem = (e:unknown) => e instanceof Error ? e.message : "Check the file and try again.";
const notify = (status:string, message:string) => {
  if (parent !== window) parent.postMessage({type:"glowbom:pack",app,status,message},location.origin);
};

function Library() {
  const [library,setLibrary] = useState(initial().library);
  const [saved,setSaved] = useState<Board>(initial().saved);
  const [preview,setPreview] = useState<Board | null>(null);
  const [previewId,setPreviewId] = useState(0);
  const [ready,setReady] = useState(false);
  const [modal,setModal] = useState(false);
  const [error,setError] = useState("");
  const [warning,setWarning] = useState("");
  const [busy,setBusy] = useState("");
  const revision = useRef(0);
  const changes = useRef(0);
  const dirty = useRef(false);
  const writes = useRef(Promise.resolve());
  const task = useRef<AbortController | null>(null);
  const picker = useRef<HTMLInputElement>(null);
  const review = useRef<HTMLElement>(null);
  const current = preview ?? saved;
  const version = preview ? "preview-" + previewId : library.active;
  const media = useRef<Media>(new Map());

  // Keep per-version undo images available until switching versions.
  function activate(workspace:Workspace) {
    revision.current = workspace.saved.revision;
    media.current = workspace.saved.media;
    dirty.current = false;
    setWarning(""); setError(""); setPreview(null); setModal(false);
    setSaved(workspace.saved); setLibrary(workspace.library);
  }

  useEffect(() => {
    store({mode:"read"}).then(activate).catch(() => setWarning(blocked)).finally(() => setReady(true));
    function warn(event:BeforeUnloadEvent) {
      if (dirty.current) { event.preventDefault(); event.returnValue = true; }
    }
    window.addEventListener("beforeunload",warn);
    return () => window.removeEventListener("beforeunload",warn);
  },[]);

  function save(board:Board) {
    const id = library.active;
    const token = ++changes.current;
    dirty.current = true;
    writes.current = writes.current.then(async () => {
      if (token !== changes.current) return;
      try {
        const data = {...board,media:referenced(board.config,board.media),id,revision:revision.current};
        const {saved} = await store({mode:"save",data});
        revision.current = saved.revision;
        if (token === changes.current) {
          dirty.current = false;
          setWarning("");
        }
      } catch (e) { setWarning(problem(e)); }
    });
  }

  function change(items:Item[]) {
    if (task.current) return;
    const config = {...current.config,items};
    try {
      decode(encode(config));
      referenced(config,media.current);
    } catch (e) { setError(problem(e)); return; }
    const board = {config,media:media.current};
    setError("");
    if (preview) setPreview(board);
    else { setSaved(board); save(board); }
  }

  async function addImage(file:File) {
    const previous = media.current;
    const {path,blob} = await attachment(file);
    if (previous !== media.current || task.current) throw new Error("Try adding the image again.");
    const next = new Map(previous);
    next.set(path,blob);
    media.current = next;
    return path;
  }

  async function run(label:string, action:(signal:AbortSignal)=>Promise<void>) {
    if (task.current) return;
    const control = new AbortController();
    task.current = control;
    setBusy(label); setError("");
    try { await action(control.signal); }
    catch (e) {
      if (!control.signal.aborted) {
        const message = problem(e);
        setError(message); notify("error",message);
      }
    } finally { task.current = null; setBusy(""); }
  }

  function show(board:Board) {
    setPreviewId(id => id + 1);
    media.current = board.media;
    setModal(false); setError(""); setPreview(board);
    notify("preview","Review the preview above. Save as copy to keep it, or Cancel to go back.");
  }
  function cancel() {
    media.current = saved.media;
    setPreview(null); setError("");
    requestAnimationFrame(() => document.querySelector<HTMLButtonElement>(".cv-customize")?.focus());
    notify("canceled","Preview canceled. Your board is unchanged.");
  }
  function load(file:File) {
    void run("Checking the board…",async signal => {
      const board = await importFile(file,signal);
      if (!signal.aborted) show(board);
    });
  }
  function openVersion(id?:string) {
    void run(id ? "Opening board…" : "Saving a copy…",async () => {
      await writes.current;
      if (dirty.current && id) throw new Error("Save your edits before switching boards.");
      if (!id && dirty.current && preview) throw new Error("Download the preview, then cancel and retry saving the original board.");
      const {config} = current;
      const workspace = id ? await store({mode:"read",id}) : await store({mode:"copy",data:{
        id:crypto.randomUUID(),revision:0,config,media:referenced(config,current.media),
      }});
      activate(workspace);
      notify("saved",id ? "Opened your board." : "Saved a new copy in this browser. Switch versions in Customize.");
    });
  }
  function download(config:Config) {
    void run("Preparing your ZIP…",async signal => {
      const blob = await exportZip(config,current.media,signal);
      if (signal.aborted) return;
      const link = document.createElement("a");
      link.href = URL.createObjectURL(blob);
      link.download = "Canvas board.zip";
      link.click();
      window.setTimeout(() => URL.revokeObjectURL(link.href),60000);
    });
  }
  useEffect(() => {
    document.title = current.config.title + " · Glowbom";
  },[current.config.title]);
  useEffect(() => { if (preview) review.current?.focus(); },[version]);

  useEffect(() => {
    if (!ready) return;
    function receive(event:MessageEvent) {
      const data = event.data;
      if (parent === window || event.origin !== location.origin || event.source !== parent || data?.app !== app) return;
      if (data.type === "glowbom:ping") notify("ready","");
      if (data.type !== "glowbom:preview") return;
      if (modal || preview || task.current || document.querySelector("[data-unsaved], dialog[open]")) {
        notify("busy","Finish your current edit or preview before importing another board.");
        return;
      }
      if (data.file instanceof File) { load(data.file); return; }
      try {
        if (typeof data.text !== "string") throw new Error("Choose a Canvas ZIP file.");
        const config = decode(data.text);
        show({config,media:referenced(config,new Map())});
      } catch (e) { notify("error",problem(e)); }
    }
    window.addEventListener("message",receive);
    notify("ready","");
    return () => window.removeEventListener("message",receive);
  },[ready,modal,preview]);

  if (!ready) return <div role="status" className="remix-panel cv-notice">Opening Canvas…</div>;
  const notice = <>
    {busy && <div role="status">{busy}
      {(busy === "Checking the board…" || busy === "Preparing your ZIP…") &&
        <button onClick={() => { task.current?.abort(); notify("canceled","Canceled."); }}>Cancel</button>}
    </div>}
    {error && <div role="alert">{error} <button onClick={() => setError("")}>Dismiss</button></div>}
    {warning && <div role="alert">{warning} {dirty.current && !preview &&
      <><button onClick={() => save(saved)}>Retry save</button><button onClick={() => openVersion()}>Save as copy</button></>}</div>}
  </>;
  const choose = () => picker.current?.click();
  return <div className="canvas-root">
    <input hidden type="file" ref={picker} accept=".zip,application/zip,.json,application/json"
      onChange={e => { const file = e.target.files?.[0]; e.target.value = ""; if (file) load(file); }}/>
    {preview && <section className="remix-panel remix-review" tabIndex={-1} aria-label="Preview" ref={review}>
      <div><strong>Preview</strong><p>Save a separate board with your edits and images.</p></div>
      <button disabled={!!busy} onClick={cancel}>Cancel</button>
      <button disabled={!!busy} className="r-main" onClick={() => openVersion()}><Check/> Save as copy</button>
    </section>}
    {!modal && (busy || error || warning) && <div className="remix-panel cv-notice">{notice}</div>}
    <App key={version} config={current.config} items={current.config.items} change={change}
      media={current.media} addImage={addImage} versionId={version} preview={!!preview} suspended={modal || !!busy}
      tools={<>
        {!preview && <button className="cv-load" aria-label="Import ZIP" title="Import ZIP" disabled={!!busy} onClick={choose}><Upload size={18}/></button>}
        <button className="cv-save" aria-label="Download board ZIP" title="Download board ZIP" disabled={!!busy}
          onClick={() => download(current.config)}><Download size={18}/></button>
      </>}
      customize={<button className="cv-customize" aria-label="Customize" title="Customize" disabled={!!busy}
        onClick={() => { setError(""); setModal(true); }}><Palette size={18}/><span>Customize</span></button>}/>
    {modal && <Setup current={current.config} library={library} preview={!!preview} busy={!!busy}
      close={() => { if (!task.current) { setModal(false); setError(""); } }} open={openVersion}
      show={config => show({config,media:referenced(config,current.media)})} choose={choose}
      download={download} notice={notice}/>}
  </div>;
}

createRoot(document.getElementById("root")!).render(<Library/>);

import { useEffect, useRef, useState } from "react";
import { isTauri } from "@tauri-apps/api/core";
import type { KaraokeProject } from "./types";
import { checkProject, readArchive, reviewProject, writeArchive } from "./lib/archive";
import { openKaraokeProjectFromDisk, saveTextToDisk } from "./lib/desktop";
import { fileBaseName } from "./lib/lyrics";
import { downloadText, PROJECT_EXTENSION, serializeProject } from "./lib/project";

type Sheet =
  | { kind:"busy"; label:string }
  | { kind:"error"; message:string }
  | { kind:"review"; project:KaraokeProject }
  | { kind:"save" };

function tellParent(status: string, message: string) {
  if (parent !== window) parent.postMessage({ type:"glowbom:pack",app:"karaoke",status,message },location.origin);
}

function filename(project: KaraokeProject) {
  return fileBaseName(project.artist,project.title);
}

async function saveOriginal(project: KaraokeProject) {
  const text = serializeProject(checkProject(project));
  const name = filename(project) + "." + PROJECT_EXTENSION;
  if (!(await saveTextToDisk(text,name))) downloadText(text,name,"application/json");
}

export function useProjectFiles(options:{
  project:KaraokeProject | null; load:(value:KaraokeProject)=>void; hasDraft:boolean; timing:boolean;
}) {
  const { project,load,hasDraft,timing } = options;
  const [sheet,setSheet] = useState<Sheet | null>(null);
  const picker = useRef<HTMLInputElement>(null);
  const dialog = useRef<HTMLDialogElement>(null);
  const pending = useRef<AbortController | null>(null);

  function show(next: Sheet) {
    setSheet(next);
    if (!dialog.current?.open) dialog.current?.showModal();
  }

  function close() {
    pending.current?.abort();
    pending.current = null;
    dialog.current?.close();
    setSheet(null);
  }

  function cancel() {
    if (sheet?.kind === "review" || pending.current) {
      tellParent("canceled","Canceled. Your project is unchanged.");
    }
    close();
  }

  function fail(error: unknown) {
    const message = error instanceof Error ? error.message : "Choose a Karaoke project and try again.";
    show({kind:"error",message});
    tellParent("error",message);
  }

  async function preview(file: File) {
    if (pending.current || dialog.current?.open) return;
    const request = new AbortController();
    pending.current = request;
    show({kind:"busy",label:"Checking your project…"});
    try {
      const next = /\.zip$/i.test(file.name) ? await readArchive(file,request.signal) : reviewProject(await file.text());
      if (request.signal.aborted) return;
      show({kind:"review",project:next});
      tellParent("preview","Review the project above. Choose Open project or Cancel.");
    } catch (error) {
      if (!request.signal.aborted) fail(error);
    } finally {
      if (pending.current === request) pending.current = null;
    }
  }

  async function open() {
    if (!isTauri()) { picker.current?.click(); return; }
    try {
      const text = await openKaraokeProjectFromDisk();
      if (text) show({kind:"review",project:reviewProject(text)});
    } catch { fail(new Error("Cannot read this file. Choose another Karaoke project.")); }
  }

  function save() {
    if (!project) { fail(new Error("Add the song audio before saving the project.")); return; }
    if (isTauri()) void saveOriginal(project).catch(fail);
    else show({kind:"save"});
  }

  async function downloadZip() {
    if (!project || pending.current) return;
    const request = new AbortController();
    pending.current = request;
    show({kind:"busy",label:"Preparing your ZIP…"});
    try {
      const file = await writeArchive(project,request.signal);
      if (request.signal.aborted) return;
      const link = document.createElement("a");
      link.href = URL.createObjectURL(file);
      link.download = filename(project)+".zip";
      link.click();
      window.setTimeout(() => URL.revokeObjectURL(link.href),5000);
      close();
    } catch (error) {
      if (!request.signal.aborted) fail(error);
    } finally {
      if (pending.current === request) pending.current = null;
    }
  }

  useEffect(() => {
    if (window === parent) return;
    function receive(event: MessageEvent) {
      const data = event.data;
      if (event.origin !== location.origin || event.source !== parent || data?.app !== "karaoke") return;
      if (data.type === "glowbom:ping") tellParent("ready","");
      if (data.type !== "glowbom:preview") return;
      if (pending.current || dialog.current?.open || timing || document.fullscreenElement) {
        tellParent("busy","Close the dialog, finish timing or leave full screen before importing.");
      } else if (!(data.file instanceof File) || !/\.zip$/i.test(data.file.name)) {
        tellParent("error","Choose a Karaoke ZIP.");
      } else void preview(data.file);
    }
    window.addEventListener("message",receive);
    tellParent("ready","");
    return () => window.removeEventListener("message",receive);
  },[timing]);

  useEffect(() => () => pending.current?.abort(),[]);
  const incoming = sheet?.kind === "review" ? sheet.project : undefined;
  const controls = <>
    <input type="file" accept=".zip,application/zip,.karaoke,application/json" ref={picker} hidden
      onChange={event => {
        const file = event.currentTarget.files?.[0];
        event.currentTarget.value = "";
        if (file) void preview(file);
      }}/>
    <dialog className="project-files" ref={dialog} onCancel={cancel} aria-label="Karaoke project">
      {sheet?.kind === "busy" && <p role="status">{sheet.label}</p>}
      {sheet?.kind === "error" && <p role="alert">{sheet.message}</p>}
      {incoming && <>
        <p className="review-heading">Project preview</p>
        <h2>{incoming.title}</h2>
        <p>{incoming.artist && incoming.artist + " · "}{incoming.cues.length} timed lines</p>
        <audio controls preload="metadata" aria-label="Preview recording" src={incoming.vocalAudio.dataUrl}/>
        {hasDraft ? <p><strong>Opening this project will replace your current work in this tab.</strong> Cancel and save your changes first to keep them.</p> :
          <p>Your project stays on this device. Opening it does not change the original file.</p>}
      </>}
      {sheet?.kind === "save" && <>
        <h2>Save project</h2>
        <p>The download includes your recordings, lyrics, timing, language guides and background. Only share media you can use.</p>
      </>}
      <footer>
        <button className="button button--glass" onClick={cancel}>{sheet?.kind === "error" ? "Close" : "Cancel"}</button>
        {incoming && <button className="button button--primary" onClick={() => {
          load(incoming);
          close();
          tellParent("saved","Opened in this tab. Choose Save project to download your changes.");
        }}>Open project</button>}
        {sheet?.kind === "save" && project && <>
          <button className="button button--glass" onClick={() => {
            void saveOriginal(project).catch(fail);
            close();
          }}>Download .karaoke</button>
          <button className="button button--primary" onClick={() => void downloadZip()}>Download ZIP</button>
        </>}
      </footer>
    </dialog>
  </>;
  return {controls,open,save};
}

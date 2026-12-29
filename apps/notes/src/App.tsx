import { useEffect, useRef, useState, type CSSProperties, type ReactNode } from "react";
import {
  BookHeart, BookOpen, CalendarDays, ChefHat, ChevronDown, FilePenLine, Folder, Leaf,
  ListChecks, NotebookPen, Pin, Plus, Search, Sun, X,
} from "lucide-react";
import { Editor, type Removal } from "./Editor";
import { matchNotes, newNote, summary, type Note } from "./notes";
import { useNotebook } from "./storage";
import type { Config, Template } from "./config";
import "./styles.css";

interface Props {
  config: Config;
  customize: ReactNode;
  versionId: string;
  preview: boolean;
}

const marks = { notebook: NotebookPen, kitchen: ChefHat, journal: BookHeart };
const icons = { list: ListChecks, calendar: CalendarDays, sun: Sun, book: BookOpen, chef: ChefHat, leaf: Leaf };

function palette(accent: string) {
  const [r, g, b] = [1, 3, 5].map(start => {
    const n = parseInt(accent.slice(start, start + 2), 16) / 255;
    return n <= 0.04045 ? n / 12.92 : ((n + 0.055) / 1.055) ** 2.4;
  });
  return {
    "--accent": accent,
    "--on-accent": r * 0.2126 + g * 0.7152 + b * 0.0722 > 0.179 ? "#000" : "#fff",
  } as CSSProperties;
}

function Templates({ templates, choose }: { templates: Template[]; choose: (value: Template) => void }) {
  return <div className="templates">
    {templates.map(template => {
      const Icon = icons[template.icon];
      return <button key={template.name} onClick={() => choose(template)}>
        <Icon />{template.name}
      </button>;
    })}
  </div>;
}

function Modal({ title, close, children }: { title: string; close: () => void; children: ReactNode }) {
  const dialog = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const node = dialog.current!;
    node.showModal();
    if (node.querySelector(".danger")) node.querySelector<HTMLButtonElement>(".cancel")?.focus();
    return () => node.close();
  }, []);
  return <dialog ref={dialog} aria-label={title} onCancel={close}>
    <h2>{title}</h2>
    {children}
    <button className="cancel" onClick={close}>Cancel</button>
  </dialog>;
}

function selectedId(key: string) {
  try { return localStorage.getItem(key); } catch { return null; }
}

export default function App({ config, customize, versionId, preview }: Props) {
  const { notes, change, status, retry } = useNotebook(versionId, preview);
  const selectionKey = "glowbom-notes:last:" + versionId;
  const [selected, setSelected] = useState(() => preview ? null : selectedId(selectionKey));
  const [mobileEditor, setMobileEditor] = useState(false);
  const [choosing, setChoosing] = useState(false);
  const [removal, setRemoval] = useState<Removal>();
  const [folder, setFolder] = useState("");
  const [search, setSearch] = useState("");
  const [fresh, setFresh] = useState("");
  const Mark = marks[config.theme.icon];
  const visible = matchNotes(notes, search, folder, config.sort);
  const active = notes.find(note => note.id === selected) ?? visible[0];
  const folders = Array.from(new Set([...config.folders, ...notes.map(note => note.folder)]));
  const failed = status === "failed" || status === "conflict";

  function open(id: string) {
    setSelected(id);
    setMobileEditor(true);
    setFresh("");
    if (!preview) {
      try { localStorage.setItem(selectionKey, id); } catch { /* Selection is optional. */ }
    }
  }

  function create(template?: Template) {
    const note = newNote(folder || config.folders[0], template);
    setChoosing(false);
    setSearch("");
    change(note);
    open(note.id);
    setFresh(note.id);
  }

  function remove() {
    if (!removal) return;
    const { note, task } = removal;
    if (task) {
      change({ ...note, items: note.items.filter(item => item.id !== task.id),
        updated: Date.now(), revision: note.revision + 1 });
    } else {
      change(note, true);
      setMobileEditor(false);
      setSelected(null);
      if (notes.length === 1) { setFolder(""); setSearch(""); }
    }
    setRemoval(undefined);
  }

  return <main className="notes" style={palette(config.theme.accent)}
    data-unsaved={failed || status === "saving" ? "" : undefined}
    data-font={config.theme.typeface} data-width={config.theme.width} data-paper={config.theme.paper}>
    <header>
      <div className="brand">{config.logo ? <img className="remix-logo" src={config.logo} alt=""/> : <Mark />}<h1>{config.title}</h1></div>
      {!!notes.length && <div className="create">
        <button onClick={() => create()}><Plus /> New note</button>
        <button aria-label="Choose template" title="Choose template" onClick={() => setChoosing(true)}>
          <ChevronDown />
        </button>
      </div>}
      <fieldset disabled={failed || status === "saving"} title={failed ? "Save your changes before customizing" : undefined}>{customize}</fieldset>
    </header>

    {status === "loading" ? <p role="status">Opening notes…</p>
    : status === "unavailable" ? <div className="error" role="alert">
      <p>Couldn’t open your notes. Allow this site to store data in your browser and try again.</p>
      <button onClick={retry}>Retry</button>
    </div> : <>
      {failed && <div className="error" role="alert">
        <p>{status === "conflict"
          ? "This note changed in another tab. Download your unsaved edits before reloading."
          : "Changes aren’t saved. Free up space and retry, or download your edits before leaving."}</p>
        {status === "failed" && <button onClick={retry}>Retry</button>}
      </div>}
      {!notes.length ? <div className="welcome">
        <div className="start">
          <div className="stationery" aria-hidden="true"><span><Mark /></span></div>
          <h2>Start your first note</h2>
          <p>{preview ? "Preview notes disappear when you leave." : "Saved only in this browser."}</p>
          <button className="primary" onClick={() => create()}><FilePenLine /> New note</button>
          <h3>Or use a template</h3>
          <Templates templates={config.templates} choose={create} />
        </div>
      </div> : <div className="workspace" data-editing={mobileEditor}>
        <aside aria-label="Notes list">
          <div className="filters">
            <label className="search"><Search />
              <input type="search" aria-label="Search notes" placeholder="Search notes" value={search}
                onChange={e => setSearch(e.target.value)} />
            </label>
            <div className="filter-row">
              <label className="folder"><Folder />
                <select aria-label="Filter by folder" value={folder} onChange={e => setFolder(e.target.value)}>
                  <option value="">All folders</option>
                  {folders.map(name => <option key={name}>{name}</option>)}
                </select>
              </label>
              <span>{visible.length}</span>
            </div>
          </div>
          <div className="entries">
            {visible.map(note => <Entry key={note.id} note={note} current={active?.id === note.id} open={open} />)}
            {!visible.length && <div className="empty">
              <p>No matching notes</p>
              <button onClick={() => { setFolder(""); setSearch(""); }}><X /> Clear filters</button>
            </div>}
          </div>
        </aside>
        {active && <Editor key={active.id} config={config} note={active} autofocus={active.id === fresh}
          back={() => setMobileEditor(false)} edit={note => {
            setSelected(note.id);
            if (folder && note.folder !== folder) setFolder("");
            change(note);
          }} confirm={setRemoval} />}
        {!active && <div className="empty">Choose another folder or clear your search.</div>}
      </div>}
      {!!notes.length && <footer role="status">
        {preview ? "Preview only" : failed ? "Unsaved changes" : status === "saving" ? "Saving…" : "Saved in this browser"}
      </footer>}
    </>}

    {choosing && <Modal title="Choose a template" close={() => setChoosing(false)}>
      <Templates templates={config.templates} choose={create} />
    </Modal>}
    {removal && <Modal title={removal.task ? "Remove this item?" : "Delete this note?"} close={() => setRemoval(undefined)}>
      <p>“{removal.task ? removal.task.text || "List item" : removal.note.title || "Untitled"}” will be permanently removed from this version.</p>
      <button className="danger" onClick={remove}>{removal.task ? "Remove" : "Delete"}</button>
    </Modal>}
  </main>;
}

function Entry({ note, current, open }: { note: Note; current: boolean; open: (id: string) => void }) {
  return <button className="entry" onClick={() => open(note.id)} aria-current={current}>
    <div><strong>{note.title.trim() || "Untitled"}</strong>{note.pinned && <Pin aria-label="Pinned" />}</div>
    <span>{summary(note) || "Empty note"}</span>
    <div className="detail">
      <span>{note.folder}</span>
      <time>{new Date(note.updated).toLocaleDateString(undefined, { month: "short", day: "numeric" })}</time>
    </div>
  </button>;
}

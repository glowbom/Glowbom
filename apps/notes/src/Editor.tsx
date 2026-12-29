import { useLayoutEffect, useRef } from "react";
import { ArrowLeft, Check, Download, Folder, Pin, PinOff, Plus, Trash2, X } from "lucide-react";
import type { Config } from "./config";
import { downloadNote, newTask, summary, type Note, type Task } from "./notes";

export type Removal = { note: Note; task?: Task };

interface Props {
  config: Config;
  note: Note;
  autofocus: boolean;
  back: () => void;
  edit: (note: Note) => void;
  confirm: (removal: Removal) => void;
}

export function Editor({ config, note, autofocus, back, edit, confirm }: Props) {
  const body = useRef<HTMLTextAreaElement>(null);
  const focusTask = useRef("");
  const tasks = useRef<HTMLDivElement>(null);
  function patch(fields: Partial<Note>) {
    edit({ ...note, ...fields, revision: note.revision + 1, updated: Date.now() });
  }
  function update(task: Task) {
    patch({ items: note.items.map(item => item.id === task.id ? task : item) });
  }
  function insert(position: number) {
    const item = newTask();
    focusTask.current = item.id;
    const items = [...note.items];
    items.splice(position, 0, item);
    patch({ items });
  }
  useLayoutEffect(() => {
    if (focusTask.current) {
      tasks.current?.querySelector<HTMLInputElement>(`[data-item="${focusTask.current}"]`)?.focus();
      focusTask.current = "";
    }
  }, [note.items]);
  useLayoutEffect(() => {
    if (CSS.supports("field-sizing", "content")) return;
    const field = body.current!;
    function resize() {
      const scroller = field.closest(".page-scroll")!;
      const offset = scroller.scrollTop;
      field.style.height = "auto";
      field.style.height = field.scrollHeight + "px";
      scroller.scrollTop = offset;
    }
    resize();
    window.addEventListener("resize", resize);
    return () => window.removeEventListener("resize", resize);
  }, [note.body]);

  const words = config.showWordCount ? summary(note).match(/\S+/g)?.length ?? 0 : 0;
  const date = new Date(note.updated);
  return <section className="editor" aria-label="Note editor">
    <div className="editor-bar">
      <button className="back" aria-label="Back to notes" onClick={back}><ArrowLeft /></button>
      <label className="folder">
        <Folder />
        <select aria-label="Note folder" value={note.folder} onChange={e => patch({ folder: e.target.value })}>
          {Array.from(new Set([...config.folders, note.folder])).map(folder => <option key={folder}>{folder}</option>)}
        </select>
      </label>
      <button title={note.pinned ? "Unpin note" : "Pin note"} aria-pressed={note.pinned}
        aria-label={note.pinned ? "Unpin note" : "Pin note"} onClick={() => patch({ pinned: !note.pinned })}>
        {note.pinned ? <PinOff /> : <Pin />}
      </button>
      <button title="Download note" aria-label="Download note" onClick={() => downloadNote(note)}><Download /></button>
      <button title="Delete note" aria-label="Delete note" onClick={() => confirm({ note })}><Trash2 /></button>
    </div>
    <div className="page-scroll">
      <div className="page">
        <div className="byline">
          <time dateTime={date.toISOString()}>{date.toLocaleDateString(undefined, { month: "long", year: "numeric", day: "numeric" })}</time>
          {config.showWordCount && <span>{words} {words === 1 ? "word" : "words"}</span>}
        </div>
        <input className="note-title" autoFocus={autofocus} aria-label="Note title" placeholder="Untitled" value={note.title}
          onChange={e => patch({ title: e.target.value })}
          onKeyDown={e => { if (e.key === "Enter" && !e.nativeEvent.isComposing) body.current?.focus(); }} />
        <div className="tasks" ref={tasks}>
          {note.items.map((task, index) =>
            <div key={task.id} className="task">
              <label>
                <input type="checkbox" checked={task.done} aria-label={`Complete item ${index + 1}`}
                  onChange={e => update({ ...task, done: e.target.checked })} />
                <span>{task.done && <Check />}</span>
              </label>
              <input type="text" aria-label={`Item ${index + 1}`} data-item={task.id} value={task.text} placeholder="List item"
                onChange={e => update({ ...task, text: e.target.value })}
                onKeyDown={e => { if (e.key === "Enter" && !e.nativeEvent.isComposing) insert(index + 1); }} />
              <button aria-label={`Remove item ${index + 1}`} onClick={() => confirm({ note, task })}><X /></button>
            </div>)}
        </div>
        <button className="add-item" onClick={() => insert(note.items.length)}><Plus /> Add item</button>
        <textarea aria-label="Note body" ref={body} placeholder="Start writing…" value={note.body}
          onChange={e => patch({ body: e.target.value })} />
      </div>
    </div>
  </section>;
}

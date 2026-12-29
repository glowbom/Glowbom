import type { Config, Template } from "./config";

export interface Task {
  id: string;
  text: string;
  done: boolean;
}

export interface Note {
  id: string;
  title: string;
  body: string;
  items: Task[];
  pinned: boolean;
  folder: string;
  updated: number;
  revision: number;
}

export function newTask(text = ""): Task {
  return { id: crypto.randomUUID(), text, done: false };
}

export function newNote(folder: string, template?: Template): Note {
  return {
    id: crypto.randomUUID(),
    title: "",
    body: template?.body ?? "",
    items: template?.items.map(newTask) ?? [],
    pinned: false,
    folder,
    updated: Date.now(),
    revision: 1,
  };
}

export function summary(note: Note) {
  return [note.body.trim(), ...note.items.map(item => item.text)].join(" ").trim();
}

export function matchNotes(notes: Note[], search: string, folder: string, sort: Config["sort"]) {
  const query = search.trim().toLowerCase();
  return notes.filter(note =>
    (!folder || note.folder === folder) &&
    (!query || [note.title, summary(note)].join(" ").toLowerCase().includes(query))
  ).sort((a, b) => {
    if (a.pinned !== b.pinned) return a.pinned ? -1 : 1;
    if (sort === "alphabetical") return (a.title || "Untitled").localeCompare(b.title || "Untitled");
    return b.updated - a.updated;
  });
}

export function plainText(note: Note) {
  const tasks = note.items.map(item => (item.done ? "[x] " : "[ ] ") + item.text);
  return [note.title, tasks.join("\n"), note.body].filter(Boolean).join("\n\n");
}

export function downloadNote(note: Note) {
  const url = URL.createObjectURL(new Blob([plainText(note)], { type: "text/plain;charset=utf-8" }));
  const link = document.createElement("a");
  link.href = url;
  link.download = (note.title.trim().replace(/[/\\:*?"<>|]/g, "_").slice(0, 80) || "Note") + ".txt";
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

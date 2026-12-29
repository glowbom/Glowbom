import { useEffect, useRef, useState } from "react";
import type { Note } from "./notes";

interface Change {
  note: Note;
  remove: boolean;
}

export function canWrite(current: Note | undefined, { note, remove }: Change) {
  return (current?.revision ?? 0) === note.revision - (remove ? 0 : 1);
}

class OtherEdit extends Error {}

function openDatabase() {
  return new Promise<IDBDatabase>((resolve, reject) => {
    const request = indexedDB.open("glowbom-notes", 1);
    request.onupgradeneeded = () => {
      const store = request.result.createObjectStore("notes", { keyPath: ["version", "id"] });
      store.createIndex("version", "version");
    };
    request.onerror = () => reject(request.error);
    request.onsuccess = () => resolve(request.result);
  });
}

function readAll(db: IDBDatabase, version: string) {
  return new Promise<Note[]>((resolve, reject) => {
    const store = db.transaction("notes").objectStore("notes");
    const request = store.index("version").getAll(version);
    request.onerror = () => reject(request.error);
    request.onsuccess = () => resolve(request.result);
  });
}

function save(db: IDBDatabase, version: string, change: Change) {
  return new Promise<void>((resolve, reject) => {
    const tx = db.transaction("notes", "readwrite");
    const store = tx.objectStore("notes");
    const key = [version, change.note.id];
    const request = store.get(key);
    request.onsuccess = () => {
      if (!canWrite(request.result, change)) {
        reject(new OtherEdit());
        tx.abort();
      } else if (change.remove) store.delete(key);
      else store.put({ ...change.note, version });
    };
    tx.onabort = () => reject(tx.error);
    tx.oncomplete = () => resolve();
  });
}

// Keep the failed edit and everything after it in order until a retry succeeds.
export function useNotebook(version: string, preview: boolean) {
  const [notes, setNotes] = useState<Note[]>([]);
  const [status, setStatus] = useState<"loading" | "unavailable" | "ready" | "saving" | "failed" | "conflict">("loading");
  const [attempt, setAttempt] = useState(0);
  const db = useRef<IDBDatabase | null>(null);
  const queue = useRef<Change[]>([]);
  const writing = useRef(false);

  useEffect(() => {
    if (preview) {
      setStatus("ready");
      return;
    }
    let closed = false;
    setStatus("loading");
    openDatabase().then(async connection => {
      if (closed) return connection.close();
      db.current = connection;
      const saved = await readAll(connection, version);
      if (!closed) {
        setNotes(saved);
        setStatus("ready");
      }
    }).catch(() => {
      if (!closed) setStatus("unavailable");
    });
    function guard(event: BeforeUnloadEvent) {
      if (queue.current.length) {
        event.preventDefault();
        event.returnValue = true;
      }
    }
    window.addEventListener("beforeunload", guard);
    return () => {
      closed = true;
      window.removeEventListener("beforeunload", guard);
      db.current?.close();
    };
  }, [version, preview, attempt]);

  async function flush() {
    if (writing.current || !db.current) return;
    writing.current = true;
    setStatus("saving");
    try {
      while (queue.current.length) {
        await save(db.current, version, queue.current[0]);
        queue.current.shift();
      }
      setStatus("ready");
    } catch (error) {
      setStatus(error instanceof OtherEdit ? "conflict" : "failed");
    } finally {
      writing.current = false;
    }
  }

  function change(note: Note, remove = false) {
    setNotes(previous => {
      const others = previous.filter(other => other.id !== note.id);
      return remove ? others : [note, ...others];
    });
    if (!preview) {
      queue.current.push({ note, remove });
      if (status !== "failed" && status !== "conflict") void flush();
    }
  }

  function retry() {
    if (status === "unavailable") setAttempt(n => n + 1);
    else void flush();
  }

  return { notes, change, status, retry };
}

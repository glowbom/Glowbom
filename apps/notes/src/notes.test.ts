import { describe, expect, it } from "vitest";
import { example, schema, starter } from "./config";
import { matchNotes, newNote, plainText } from "./notes";
import { canWrite } from "./storage";

describe("Note settings", () => {
  it("accepts complete settings without mutating them", () => {
    for (const config of [starter, example]) expect(schema.parse(config)).toEqual(config);
  });

  it("rejects duplicate labels, unknown keys, oversized content and invalid colors", () => {
    const template = starter.templates[0];
    for (const patch of [
      { folders: ["Personal", "personal "] },
      { title: "    " },
      { templates: [template, template] },
      { templates: [{ ...template, body: "x".repeat(4001) }] },
      { templates: [{ ...template, code: "anything" }] },
      { notes: [] },
      { theme: { ...starter.theme, accent: "red" } },
    ]) expect(schema.safeParse({ ...starter, ...patch }).success).toBe(false);
  });

  it("keeps private checklist edits out of the template and other notes", () => {
    const template = starter.templates[0];
    const first = newNote("Work", template);
    first.items[0].done = true;
    first.items[0].text = "Secret";
    const second = newNote("Ideas", template);
    expect(second.id).not.toEqual(first.id);
    expect(second.items[0]).toMatchObject({ done: false, text: "Bread" });
    expect(second.items[0].id).not.toEqual(first.items[0].id);
    expect(JSON.stringify(starter)).not.toContain("Secret");
  });
});

describe("Notebook", () => {
  const family = { ...newNote("Home"), title: "Family trip", body: "Pack tents", updated: 2 };
  const stationery = { ...newNote("Work", starter.templates[0]), title: "Office", updated: 4 };
  const agenda = { ...newNote("Work"), title: "Tasks", pinned: true, updated: 1 };
  const notes = [family, stationery, agenda];

  it("combines folder, title, note text and item search", () => {
    expect(matchNotes(notes, " TRIP ", "", "recent")).toEqual([family]);
    expect(matchNotes(notes, "Tent", "Work", "recent")).toEqual([]);
    expect(matchNotes(notes, "bread", "Work", "recent")).toEqual([stationery]);
    expect(matchNotes(notes, "pack", "Home", "recent")).toEqual([family]);
  });

  it("sorts pinned notes first without changing the source", () => {
    expect(matchNotes(notes, "", "", "recent")).toEqual([agenda, stationery, family]);
    expect(matchNotes(notes, "", "", "alphabetical")).toEqual([agenda, family, stationery]);
    expect(notes[0]).toBe(family);
  });

  it("rejects stale edits and deletes from another tab", () => {
    const edited = { ...family, revision: 2 };
    expect(canWrite(undefined, { note: family, remove: false })).toBe(true);
    expect(canWrite(family, { note: edited, remove: false })).toBe(true);
    expect(canWrite(edited, { note: edited, remove: false })).toBe(false);
    expect(canWrite(undefined, { note: edited, remove: false })).toBe(false);
    expect(canWrite(edited, { note: family, remove: true })).toBe(false);
    expect(canWrite(edited, { note: edited, remove: true })).toBe(true);
  });

  it("saves the entire checklist and body in a text download", () => {
    const note = newNote("Work", starter.templates[0]);
    note.title = "Picnic";
    note.items[1].done = true;
    note.body = "Meet at noon.";
    expect(plainText(note)).toEqual("Picnic\n\n[ ] Bread\n[x] Milk\n[ ] Apples\n\nMeet at noon.");
  });
});

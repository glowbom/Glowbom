import { describe, expect, it } from "vitest";
import {
  buttonColor, dateString, initial, matches, move, newCard, readBoard, saveCard, when, type Card,
} from "./board";
import { example, schema, starter } from "./config";
import { decode, encode } from "./remix";
import { boardKey, writeBoard } from "./storage";

function task(id: string, column = 0): Card {
  return { ...newCard(starter, column, id), title: id };
}

describe("Task edits and movement", () => {
  it("trims a new task and keeps only named checklist items", () => {
    const draft = { ...task("a"), title: "  Pack boxes  ", items: [
      { text: "  ", checked: false }, { text: "  Fold lids ", checked: true },
    ] };
    expect(saveCard([], draft)).toEqual([{
      ...task("a"), title: "Pack boxes", items: [{ text: "Fold lids", checked: true }],
    }]);
    expect(draft.items).toHaveLength(2);
    expect(() => saveCard([], { ...draft, title: "   " })).toThrow(/title/);
  });

  it("edits in place and appends only when changing columns", () => {
    const cards = [task("a"), task("b"), task("c", 1)];
    const edited = { ...cards[0], title: "Edited" };
    expect(saveCard(cards, edited)).toEqual([edited, cards[1], cards[2]]);
    const changed = { ...edited, column: 1 };
    expect(saveCard(cards, changed)).toEqual([cards[1], cards[2], changed]);
    expect(cards[0]).toEqual(task("a"));
  });

  it("places a card before a visible target without moving the other hidden cards", () => {
    const cards = [task("a"), task("hidden", 1), task("b", 1), task("c", 1)];
    const moved = move(cards, "a", 1, "b");
    expect(moved).toEqual([cards[1], task("a", 1), cards[2], cards[3]]);
    expect(move(moved, "a", 1, "c")).toEqual([cards[1], cards[2], task("a", 1), cards[3]]);
    expect(move(moved, "a", 2).at(-1)).toEqual(task("a", 2));
    expect(cards[0].column).toBe(0);
  });

  it("ignores missing, self and wrong-column targets", () => {
    const cards = [task("a"), task("b", 1)];
    expect(move(cards, "missing", 0)).toEqual(cards);
    for (const target of ["a", "b", "missing"]) {
      expect(move(cards, "a", 0, target)).toEqual(cards);
    }
  });

  it("protects moved and edited samples when clearing untouched samples", () => {
    const { cards } = initial(starter, true);
    const rows = move(saveCard(cards, { ...cards[0], title: "Mine" }), cards[1].id, 1);
    expect(rows.filter(c => !c.sample).map(c => c.id)).toEqual([cards[0].id, cards[1].id]);
    expect(cards.every(c => c.sample)).toBe(true);
  });
});

describe("Finding tasks", () => {
  it("combines the label filter with searches across all card details", () => {
    const card = {
      ...newCard(example, 0, "a"), title: "Gift cookies", notes: "Use ribbon", due: "2028-02-29",
      label: 0, values: ["River", "36", "16:30"], items: [{ text: "Seal bag", checked: true }],
    };
    for (const term of ["  COOKIES ", "ribbon", "2028-02", "classic", "riv", "36", "16:30", "seal bag"]) {
      expect(matches(card, term, "0", example)).toBe(true);
    }
    expect(matches(card, "cookies", "1", example)).toBe(false);
    expect(matches(card, "cookies", "-1", example)).toBe(false);
    expect(matches(card, "missing", "", example)).toBe(false);
    expect(matches({ ...card, label: -1 }, "cookies", "-1", example)).toBe(true);
  });

  it("uses local calendar dates for deadlines across a year boundary", () => {
    const today = new Date(2027, 11, 31, 23, 50);
    expect(dateString(today)).toBe("2027-12-31");
    expect(when("", today)).toBe("");
    expect(when("2027-12-31", today)).toBe("Today");
    expect(when("2028-01-01", today)).toBe("Tomorrow");
    expect(when("2027-12-30", today)).toMatch(/^Overdue/);
    expect(when("2028-01-02", today)).not.toMatch(/^Overdue/);
  });
});

describe("Shareable board setup", () => {
  it("supports a two-column list with no labels and one field of each type", () => {
    const setup = schema.parse({
      ...example, columns: example.columns.slice(0, 2), labels: [],
      theme: { ...example.theme, layout: "list" },
      fields: [...example.fields, { name: "Pickup day", type: "date" }],
    });
    expect(decode(encode(setup))).toEqual(setup);
    const preview = initial(setup, true);
    expect(preview.layout).toBe("list");
    expect(preview.cards.every(c => c.column < 2 && c.label === -1)).toBe(true);
    expect(readBoard(JSON.stringify(preview), setup)).toEqual(preview);
    expect(newCard(setup, 0, "a").values).toEqual(["", "", "", ""]);
  });

  it("rejects ambiguous names, unsupported fields, invalid colors and oversized boards", () => {
    for (const patch of [
      { columns: [starter.columns[0]] },
      { columns: Array.from({ length: 9 }, (_, i) => ({ name: String(i), color: "#113355" })) },
      { columns: [...starter.columns, { ...starter.columns[0], name: "TO DO " }] },
      { labels: [starter.labels[0], starter.labels[0]] },
      { labels: [{ name: "Bad color", color: "red" }] },
      { fields: [...example.fields, { name: "customer", type: "time" }] },
      { fields: [{ name: "Price", type: "script" }] },
      { fields: Array.from({ length: 7 }, (_, i) => ({ name: String(i), type: "text" })) },
    ]) {
      expect(schema.safeParse({ ...starter, ...patch }).success).toBe(false);
    }
  });

  it("keeps sample cards and private orders out of the setup and new copies", () => {
    const setup = structuredClone(example);
    const preview = initial(setup, true);
    expect(preview.cards[0].values).toEqual(["Maya", "24", "16:00"]);
    preview.cards[0].values[0] = "Private customer";
    const file = encode(setup);
    expect(file).not.toMatch(/Maya|Private customer|Brown butter cookies/);
    expect(initial(decode(file), false)).toEqual({ layout: "board", cards: [], draft: null });
    expect(() => decode(encode({ ...setup, ...preview }))).toThrow();
    expect(() => decode(JSON.stringify({ config: setup, board: preview }))).toThrow();
  });
});

describe("Private board recovery", () => {
  it("restores the last layout, saved checklist and a separate unfinished draft", () => {
    const card = {
      ...newCard(example, 1, "a"), title: "Cookies", label: 1, due: "2028-02-29",
      values: ["River", "36", "16:30"], items: [{ text: "Mix", checked: true }],
    };
    const board = { layout: "list", cards: [card], draft: { ...card, title: "", notes: "Unsaved edits" } };
    expect(readBoard(JSON.stringify(board), example)).toEqual(board);
    expect(() => readBoard(JSON.stringify(board), starter)).toThrow();
  });

  it("rejects broken JSON, duplicate cards and drafts that no longer fit the board", () => {
    const card = task("a");
    expect(() => readBoard("{", starter)).toThrow();
    for (const patch of [
      { cards: [card, card] }, { cards: [{ ...card, title: " " }] },
      { cards: [{ ...card, due: "2027-02-29" }] }, { cards: [{ ...card, column: 3 }] },
      { draft: { ...card, label: 4 } }, { draft: { ...card, values: ["extra"] } },
    ]) {
      const raw = JSON.stringify({ ...initial(starter, false), ...patch });
      expect(() => readBoard(raw, starter)).toThrow();
    }
  });

  it("isolates copies and refuses to overwrite another tab's edits or deletion", () => {
    const data = new Map<string, string>();
    const store = {
      getItem: (key: string) => data.get(key) ?? null,
      setItem: (key: string, value: string) => { data.set(key, value); },
    };
    const original = boardKey("original");
    const copy = boardKey("copy-1");
    const blank = initial(starter, false);
    const saved = writeBoard(store, original, null, blank);
    expect(saved).toBe(JSON.stringify(blank));
    const newer = writeBoard(store, original, saved, { ...blank, draft: task("a") });
    expect(newer).not.toBe(saved);
    expect(writeBoard(store, original, saved, blank)).toBeNull();
    expect(writeBoard(store, copy, null, blank)).toBe(saved);
    expect(store.getItem(original)).toBe(newer);
    data.delete(original);
    expect(writeBoard(store, original, newer, blank)).toBeNull();
    expect(data.has(original)).toBe(false);
    expect(store.getItem(copy)).toBe(saved);
  });

  it("allows retry after a storage failure without advancing the saved version", () => {
    const board = initial(starter, false);
    const store = {
      getItem: () => null,
      setItem: () => { if (blocked) throw new Error("Quota exceeded"); },
    };
    let blocked = true;
    expect(() => writeBoard(store, "board", null, board)).toThrow("Quota exceeded");
    blocked = false;
    expect(writeBoard(store, "board", null, board)).toBe(JSON.stringify(board));
  });
});

it("keeps dark accents and tones down very light button colors", () => {
  expect(buttonColor("#4155c6")).toBe("rgb(65,85,198)");
  const gray = Number(buttonColor("#ffffff").slice(4).split(",")[0]);
  expect(gray).toBeLessThanOrEqual(118);
});

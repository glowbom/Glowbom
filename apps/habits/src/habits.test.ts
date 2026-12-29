import { describe, expect, it } from "vitest";
import { starter, example, schema } from "./config";
import { initial, save, archive, readTracker, check, week, streak, edit, localDay, problem, shift, buttonColor } from "./habits";
import { encode } from "./remix";
import { writeTracker } from "./storage";

const today = "2024-03-01";
const base = initial(starter,false,today);
const first = base.habits[0];
describe("Habit check-ins", () => {
  it("uses local dates, calendar days and configurable weeks", () => {
    expect(localDay(new Date(2025,0,1,0,1))).toBe("2025-01-01");
    expect(shift(today,-1)).toBe("2024-02-29");
    expect(shift("2024-03-10",1)).toBe("2024-03-11");
    expect(week("2024-01-01","sunday")[0]).toBe("2023-12-31");
    expect(week("2024-01-01","monday")[6]).toBe("2024-01-07");
  });

  it("allows one check-in per date, undo, and no future dates", () => {
    const a = check(base,first.id,today,false,today);
    expect(check(a,first.id,today,false,today)).toEqual(a);
    expect(check(a,first.id,today,true,today)).toEqual(base);
    for (const d of ["2024-02-30","2024-03-02",""]) expect(() => check(a,first.id,d,false,today)).toThrow();
  });

  it("does not break an unfinished day or bridge a missed day", () => {
    const dates = ["2024-02-28","2024-02-29"];
    expect(streak(dates,today)).toBe(2);
    expect(streak([...dates,today],today)).toBe(3);
    expect(streak(dates,shift(today,1))).toBe(0);
    expect(streak([...dates,"2024-03-02"],"2024-03-02")).toBe(1);
  });

  it("preserves history through drafts, edits, archive and restore", () => {
    const checked = check(base,first.id,today);
    const draft = {...edit(checked.habits[0]),name:"My private activity"};
    const state = save(readTracker(JSON.stringify({...checked,draft})));
    expect(state.habits[0]).toMatchObject({name:draft.name,checks:[today]});
    const hidden = archive(state,first.id,true);
    expect(check(hidden,first.id,today,true)).toEqual(hidden);
    expect(archive(hidden,first.id,false)).toEqual(state);
    expect(problem({...hidden,draft:{...draft,id:null}})).toContain("archived");
    expect(encode(starter)).not.toContain(draft.name);
    expect(encode(starter)).not.toContain(today);
  });

  it("adds private habits with individual IDs and validates saved data", () => {
    const draft = {...edit(),name:" Run "};
    expect(save({...base,draft},"one").habits.at(-1)).toMatchObject({name:"Run",id:"one",checks:[]});
    expect(() => save({...base,draft},first.id)).toThrow();
    for (const habits of [[first,first],[{...first,checks:[today,today]}],[{...first,checks:["bad"]}],[]]) {
      expect(() => readTracker(JSON.stringify({...base,habits}))).toThrow();
    }
  });

  it("shares only setup, keeps preview activity temporary and rejects invalid habits", () => {
    expect(initial(example,true).habits[0].checks.length).toBeGreaterThan(0);
    expect(initial(example,false).habits[0].checks).toEqual([]);
    expect(schema.safeParse({...starter,habits:[first]}).success).toBe(false);
    expect(schema.safeParse({...starter,habits:[starter.habits[0],{...starter.habits[0],name:"DRINK WATER"}]}).success).toBe(false);
    expect(buttonColor("#ffffff")).not.toBe("rgb(255,255,255)");
  });

  it("rejects stale writes from another tab", () => {
    let value:string|null = null;
    const storage = {getItem:() => value, setItem:(_key:string,next:string) => {value=next}};
    expect(writeTracker(storage,"local",null,base)).toBe(JSON.stringify(base));
    expect(writeTracker(storage,"local",null,initial(example,true))).toBeNull();
    expect(value).toBe(JSON.stringify(base));
  });
});

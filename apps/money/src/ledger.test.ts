import { describe, expect, it } from "vitest";
import { example, schema, starter } from "./config";
import { decimal, entryLimit, edit, initial, localDay, moveMonth, parseCents, readLedger, save, summary, valid } from "./ledger";
import { encode } from "./remix";
import { writeLedger } from "./storage";

describe("Amounts and calendar dates", () => {
  it("parses decimal digits without rounding a fraction of a cent", () => {
    for (const [amount, value] of [["1.15",115],[".1",10],["0,29",29],["0",0],["999999999.99",99999999999]] as const) {
      expect(parseCents(amount)).toBe(value);
      expect(parseCents(decimal(value))).toBe(value);
    }
    for (const amount of ["-1","1.","1.999","1e2","NaN","2,000","","1000000000.00"]) expect(parseCents(amount)).toBeNull();
  });

  it("uses local calendar dates and rolls the year at January", () => {
    expect(localDay(new Date(2025,0,1,0,1))).toBe("2025-01-01");
    expect(moveMonth("2025-01",-1)).toBe("2024-12");
    expect(moveMonth("2024-12",1)).toBe("2025-01");
    expect(moveMonth("9999-12",1)).toBe("9999-12");
    expect(edit("2020-02").date).toBe("2020-02-01");
  });

  it("requires a real date, positive amount and description", () => {
    const d = {...edit("2024-02"),date:"2024-02-29",amount:"0.01",label:"Tea"};
    expect(valid(d)).toBe(true);
    for (const patch of [{date:"2023-02-29"},{date:""},{amount:"0"},{label:" "}]) expect(valid({...d,...patch})).toBe(false);
  });
});

describe("Monthly ledgers", () => {
  it("keeps samples out of saved ledgers, even on a bakery copy", () => {
    expect(initial(starter,false).entries).toEqual([]);
    expect(initial(example,false).entries).toEqual([]);
    const sample = initial(example,true);
    expect(summary(sample,example)).toMatchObject({income:178000,expenses:70035,net:107965,budget:120000});
    expect(encode(example)).not.toContain(sample.entries[0].label);
  });

  it("adds cents, separates category expenses, and moves edits to the selected month", () => {
    let ledger = initial(example,false);
    const month = ledger.month;
    for (const [i,amount] of ["0.10","0.20","0.31","0.05"].entries()) {
      ledger = save({...ledger,draft:{...edit(month),amount,label:"Item",category:i === 3 ? 1 : 0,kind:i===2 ? "income":"expense"}},String(i));
    }
    const stats = summary(ledger,example);
    expect(stats).toMatchObject({net:-4,income:31,expenses:35});
    expect(stats.spending.map(c => c.total)).toEqual([30,5]);
    expect(summary({...ledger,budgets:{[month]:0}},example).budget).toBe(0);
    const next = moveMonth(month,1);
    ledger = save({...ledger,draft:{...edit(month,ledger.entries[0]),date:next+"-01"}},"unused");
    expect(ledger.entries).toHaveLength(4);
    expect(ledger.month).toBe(next);
    expect(summary(ledger,example).expenses).toBe(5);
    expect(summary({...ledger,month},example).expenses).toBe(30);
  });

  it("resumes an incomplete draft and rejects malformed saved data", () => {
    const ledger = {...initial(example,true),draft:edit("2025-01")};
    expect(readLedger(JSON.stringify(ledger),example)).toEqual(ledger);
    for (const patch of [{entries:[ledger.entries[0],ledger.entries[0]]},
      {entries:[{...ledger.entries[0],category:10}]},{budgetDraft:"0"},{month:"2025-00"}]) {
      expect(() => readLedger(JSON.stringify({...ledger,...patch}),example)).toThrow();
    }
  });

  it("rejects transactions or duplicate categories in shared setups", () => {
    for (const patch of [{entries:[]},{currency:"XXX"},{monthlyBudgetCents:.5},{categories:[]},
      {categories:[starter.categories[0],{...starter.categories[0],name:"GROCERIES"}]}]) {
      expect(schema.safeParse({...starter,...patch}).success).toBe(false);
    }
  });

  it("stops new entries at the same limit used during restore", () => {
    const ledger = initial(starter,true);
    const entries = Array.from({length:entryLimit},(_,i) => ({...ledger.entries[0],id:String(i)}));
    const draft = {...edit(ledger.month),label:"New",amount:"13.15"};
    expect(() => save({...ledger,entries,draft},"new")).toThrow(/full/);
    const changed = save({...ledger,entries,draft:{...draft,id:"1"}},"unused");
    expect(readLedger(JSON.stringify(changed),starter).entries[1].cents).toBe(1315);
  });

  it("refuses stale replacement of a newer save", () => {
    let value:string|null = null;
    const store = {getItem:() => value, setItem:(_key:string,next:string) => {value=next}};
    const state = initial(starter,false);
    const previous = writeLedger(store,"local",null,state);
    expect(previous).toBe(JSON.stringify(state));
    expect(writeLedger(store,"local",null,initial(example,true))).toBeNull();
    expect(value).toBe(previous);
  });
});

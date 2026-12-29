import { describe, expect, it } from "vitest";
import { schema, starter, example } from "./config";
import { create, endTime, forDay, grid, ical, initial, localDay, month, problem, readSchedule, save, shift, time, valid } from "./calendar";
import { writeSchedule } from "./storage";
import { encode } from "./remix";

const today = "2028-02-29";
const entry = {...create(today,30,"id"),title:"Test event",notes:"Two lines\nMore, here;"};
const empty = initial(starter,false,today);

describe("Calendar",()=>{
  it("uses local dates and clamps days to real month boundaries",()=>{
    expect(valid("2027-02-29")).toBe(false);
    expect(valid(today)).toBe(true);
    expect(month("2028-01-31",1)).toBe(today);
    expect(month("2028-01-31",-1)).toBe("2027-12-31");
    expect(localDay(new Date(2026,11,31,23,59))).toBe("2026-12-31");
    expect(shift("2027-03-14",1)).toBe("2027-03-15");
    expect(grid("2027-08-01","sunday")[0]).toBe("2027-08-01");
    expect(grid("2027-08-01","monday")[0]).toBe("2027-07-26");
    expect(grid("2027-08-01","monday")).toHaveLength(42);
  });
  it("validates blank, timed and all-day events",()=>{
    expect(problem({...entry,title:"  "})).toMatch(/title/);
    expect(problem({...entry,start:"10:00"})).toMatch(/later/);
    expect(problem({...entry,start:"",allDay:true})).toBe("");
    expect(problem({...entry,weekly:true,until:"2028-02-15"})).toMatch(/end date/);
    expect(endTime("23:50",30)).toBe("23:59");
    expect(time("00:00","12h")).toBe("12:00 AM");
    expect(time("12:00","12h")).toBe("12:00 PM");
    expect(time("19:00","24h")).toBe("19:00");
  });
  it("round-trips drafts, updates the same event and validates saved data",()=>{
    const restored = readSchedule(JSON.stringify({...empty,draft:entry}),starter);
    const created = save(restored);
    expect(created.events).toEqual([entry]);
    const changed = save({...created,draft:{...entry,title:"Edited"}});
    expect(changed.events).toHaveLength(1);
    expect(changed.events[0].title).toBe("Edited");
    expect(changed.draft).toBeNull();
    for (const events of [[entry,entry],[{...entry,calendar:4}],[{...entry,day:"2028-02-30"}]])
      expect(()=>readSchedule(JSON.stringify({...empty,events}),starter)).toThrow();
  });
  it("lists all-day entries first and respects inclusive weekly limits",()=>{
    const series = {...entry,weekly:true,until:"2028-03-14"};
    const other = {...entry,id:"single",day:"2028-03-14",allDay:true};
    expect(forDay([series,other],other.day)).toEqual([other,series]);
    expect(forDay([series],"2028-03-07")).toEqual([series]);
    for (const date of ["2028-02-22","2028-03-06","2028-03-21"])
      expect(forDay([series],date)).toEqual([]);
  });
  it("keeps personal events and preview data out of every setup",()=>{
    expect(empty.events).toEqual([]);
    expect(initial(example,true,today).events.length).toBeGreaterThan(1);
    expect(encode(starter)).not.toContain(today);
    expect(schema.safeParse({...starter,events:[entry]}).success).toBe(false);
    expect(schema.safeParse({...starter,calendars:[starter.calendars[0],starter.calendars[0]]}).success).toBe(false);
    expect(schema.safeParse({...example,duration:0}).success).toBe(false);
  });
  it("protects newer records against stale tabs",()=>{
    const store = new Map<string,string>();
    const local = {getItem:(k:string)=>store.get(k) ?? null,setItem:(k:string,v:string)=>{store.set(k,v);}};
    const saved = writeSchedule(local,"key",null,empty);
    expect(writeSchedule(local,"key",null,{...empty,draft:entry})).toBeNull();
    expect(store.get("key")).toBe(saved);
  });
  it("escapes and folds private iCalendar data and uses an exclusive end for all-day events",()=>{
    const text = ical([{...entry,allDay:true,weekly:true,until:"2028-03-07"},
      {...entry,id:"timed",title:"犬".repeat(60)}],starter);
    expect(text).toContain("DTEND;VALUE=DATE:20280301");
    expect(text).toContain("DTSTART:20280229T090000");
    expect(text).toContain("RRULE:FREQ=WEEKLY;UNTIL=20280307");
    expect(text).toContain("DESCRIPTION:Two lines\\nMore\\, here\\;");
    expect(text.replaceAll("\r\n ","")).toContain("犬".repeat(60));
    expect(text.split("\r\n").every(line=>new TextEncoder().encode(line).length<=75)).toBe(true);
  });
});

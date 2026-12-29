import { describe, expect, it } from "vitest";
import { starter, schema } from "./config";
import { asFields, asSeconds, cityFormatter, cityTime, countdown, phase, readTimer, ready, shortDuration, timeLeft, toggle, wallTime } from "./clock";
import { writeTimer } from "./storage";

describe("Timer", () => {
  it("preserves the deadline across reload and catches up on wake", () => {
    const timer = toggle(ready(1500,0,true),200);
    expect(phase(timer,300)).toBe("Running");
    const restored = readTimer(JSON.stringify(timer),starter);
    expect(timeLeft(restored,100)).toBe(1500000);
    expect(timeLeft(restored,1250)).toBe(1498950);
    expect(phase(restored,1500200)).toBe("Time is up");
    expect(timeLeft(restored,1600200)).toBe(0);
    expect(toggle(restored,1600200).deadline).toBe(3100200);
  });

  it("resumes without rounding and keeps drafts independent", () => {
    const running = toggle(ready(3,null,false),500);
    const paused = toggle(running,1612);
    expect(phase(paused,1800)).toBe("Paused");
    expect(timeLeft(paused,8000)).toBe(1888);
    expect(toggle(paused,8000).deadline).toBe(9888);
    const timer = {...ready(3,null,false),draft:asFields(120)};
    expect(readTimer(JSON.stringify(timer),starter)).toEqual(timer);
    expect(asSeconds(timer.draft)).toBe(120);
  });

  it("checks custom inputs and countdown boundaries", () => {
    for (const seconds of [1,2,90,3599,3600,46881,86399]) expect(asSeconds(asFields(seconds))).toBe(seconds);
    for (const bad of ["99","60","","-1","2e1","1.2","abc"]) {
      expect(asSeconds({hours:"",minutes:"",seconds:bad})).toBe(0);
    }
    expect(asSeconds({hours:"24",minutes:"0",seconds:"0"})).toBe(0);
    expect(countdown(1)).toBe("00:01");
    expect(countdown(0)).toBe("00:00");
    expect(countdown(3599001)).toBe("01:00:00");
    expect(shortDuration(3671)).toBe("1h 1m 11s");
  });

  it("preserves unreadable data and blocks stale writes", () => {
    const initial = ready(60,null,true);
    expect(() => readTimer(JSON.stringify({...initial,heldMs:61000}),starter)).toThrow();
    expect(() => readTimer(JSON.stringify({...initial,preset:0}),starter)).toThrow();
    let raw = null as string | null;
    const storage = {getItem:() => raw,setItem:(_key:string,value:string) => { raw = value; }};
    const stored = writeTimer(storage,"key",null,initial);
    expect(stored).toBe(JSON.stringify(initial));
    expect(writeTimer(storage,"key",null,toggle(initial,200))).toBeNull();
    expect(raw).toBe(stored);
    expect(writeTimer(storage,"key",stored,toggle(initial,300))).not.toBeNull();
  });
});

describe("World clock", () => {
  it("uses the rules for daylight saving time and fractional zones", () => {
    const zone = cityFormatter("America/New_York");
    expect(cityTime(new Date("2026-03-08T06:59:00Z"),zone,starter).time).toBe("1:59");
    expect(cityTime(new Date("2026-03-08T07:00:00Z"),zone,starter).time).toBe("3:00");
    expect(cityTime(new Date("2026-12-01T22:00:00Z"),cityFormatter("Asia/Kathmandu"),starter).time).toBe("3:45");
    expect(cityTime(new Date(2026,11,1,22),cityFormatter(Intl.DateTimeFormat().resolvedOptions().timeZone),starter))
      .toMatchObject({relative:"Today",offset:"Same time"});
  });
  it("shows midnight, noon and seconds in both formats", () => {
    expect(wallTime(0,1,20,starter)).toEqual({time:"12:01",period:"AM"});
    expect(wallTime(12,59,20,starter)).toEqual({time:"12:59",period:"PM"});
    expect(wallTime(0,1,2,{format:"24h",showSeconds:true})).toEqual({time:"00:01:02",period:""});
  });
  it("rejects unknown zones, duplicate labels, empty lists and invalid presets", () => {
    for (const patch of [{cities:[]},{cities:[{name:"Example",zone:"Mars/Base"}]},
      {cities:[starter.cities[0],starter.cities[0]]},{presets:[]},{presets:[{name:"Tea",seconds:86400}]},
      {presets:[{name:"Tea",seconds:1.5}]},{presets:[{name:"Tea",seconds:0}]}]) {
      expect(schema.safeParse({...starter,...patch}).success).toBe(false);
    }
  });
});

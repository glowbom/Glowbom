extends RefCounted
## Ten game minutes per second, with the night compressed into eight seconds.
## The clock waits at 22:00 for the player to authorize the daily expenses.
const BEDTIME := 900
const END := 980
const STARTS := [0, 60, 300, 380, 600, 680, BEDTIME, END]
const ROUTINE := ["arrive", "desk", "lunch", "desk", "exercise", "desk", "sleep"]
const NEXT := ["Sit down", "Lunch", "Back to work", "Exercise", "Back to work", "End day", "Wake up"]
var elapsed := 0.0
var paused := false
var fast := false

var phase: int:
	get:
		return mini(ROUTINE.size()-1, STARTS.bsearch(elapsed, false)-1)

var activity: String:
	get:
		return "desk" if elapsed == BEDTIME else ROUTINE[phase]

var progress: float:
	get:
		var index := phase
		return inverse_lerp(STARTS[index], STARTS[index+1], elapsed)

var hour: float:
	get:
		if elapsed <= BEDTIME:
			return 7.0 + elapsed / 60.0
		return fmod(22.0 + 9.0 * progress, 24.0)

var focus: int:
	get:
		return 5 * (int(elapsed >= 380) + int(elapsed >= 680))

func tick(seconds: float) -> bool:
	if paused or elapsed == BEDTIME:
		return false
	var limit := END if elapsed > BEDTIME else BEDTIME
	elapsed = minf(limit, elapsed + seconds * (40.0 if fast else 10.0))
	return elapsed >= END

func skip() -> void:
	elapsed = STARTS[phase+1]

func sleep() -> void:
	elapsed = BEDTIME + .001
	paused = false

func to_dict() -> Dictionary:
	return {"elapsed": minf(END-.001, snappedf(elapsed, .001)), "paused": paused, "fast": fast}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("paused") is bool or not data.get("fast") is bool:
		return false
	var time: Variant = data.get("elapsed")
	if not (time is float or time is int) or not is_finite(time) or time < 0 or time >= END:
		return false
	if time > BEDTIME and data.paused:
		return false
	elapsed = time
	paused = data.paused
	fast = data.fast
	return true

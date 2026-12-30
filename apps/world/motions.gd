extends RefCounted
## Visual motion only. The runner's capsule, jump and clock stay in world.gd.
## Each group chooses a clip once, when it starts. All history is per player.

const Walker = preload("res://walker.gd")
const GAITS := ["idle", "walk", "run"]
const BLEND := 0.10
var groups := {}
var previous := {}
var trigger := ""
var clip := {}
var _pending: Array[String] = []
var _clock := 0.0
var _duration := 0.0
var _gait := ""
var _wait := 0.0
var _outgoing := {}
var _fade := 0.0
var _continuing := false
var _rng := RandomNumberGenerator.new()

func configure(settings: Array) -> void:
	groups.clear()
	previous.clear()
	reset()
	for group in settings:
		groups[group.trigger] = group

func reset() -> void:
	_pending.clear()
	clip = {}
	trigger = ""
	_gait = ""
	_outgoing = {}
	_fade = 0.0

func _start(action: String, seconds := 0.0) -> void:
	var group: Dictionary = groups[action]
	var count: int = group.clips.size()
	var last: int = previous.get(action, -1)
	var index := 0
	if group.mode == "sequence":
		index = (last + 1) % count
	elif group.mode == "random":
		if last >= 0 and count > 1 and group.get("avoidRepeat", true):
			# Uniform draw from all the other choices without retries.
			index = (_rng.randi_range(1, count - 1) + last) % count
		else:
			index = _rng.randi_range(0, count - 1)
	previous[action] = index
	trigger = action
	_continuing = false
	clip = group.clips[index]
	_clock = 0.0
	_duration = seconds if seconds > 0 else float(clip.duration)

func _stop() -> void:
	if not clip.is_empty():
		_outgoing = sample(clip.frames, _clock / _duration)
		_fade = _weight()
	trigger = ""
	clip = {}

func takeoff(airtime: float) -> void:
	_pending.clear()
	_stop()
	_gait = ""
	if groups.has("jump"):
		_start("jump", airtime)

func event(action: String) -> void:
	if not groups.has(action):
		return
	if trigger in GAITS:
		_stop()
	if trigger.is_empty():
		_start(action)
	elif action not in _pending:
		_pending.append(action)

func finish(earned_title: bool) -> void:
	# The last pickup may sit on the finish line. Let that move complete.
	_pending.clear()
	if trigger != "marker":
		_stop()
	event("finish")
	event("medal")
	if earned_title:
		event("title")

func _delay() -> float:
	return groups.get(_gait, {}).get("interval", 0.0)

func _weight() -> float:
	var blend := minf(BLEND, _duration * 0.2)
	var start := smoothstep(0.0, blend, _clock)
	if trigger in GAITS and _delay() == 0:
		return 1.0 if _continuing else start
	return start * smoothstep(0.0, blend, _duration - _clock)

func advance(avatar: Walker, delta: float, gait: String) -> void:
	if groups.is_empty():
		return
	if gait != _gait:
		if trigger in GAITS or (trigger == "jump" and gait != ""):
			_stop()
		_gait = gait
		_wait = _delay()
	if not clip.is_empty():
		_clock += delta
		if _clock >= _duration:
			if trigger in GAITS and _delay() == 0:
				# A repeated cycle interpolates straight through its endpoints.
				var overflow := _clock - _duration
				var old := clip
				_start(gait)
				_clock = overflow
				if clip == old and clip.frames[0].pose == clip.frames[-1].pose:
					_continuing = true
				else:
					_outgoing = sample(old.frames, 1.0)
					_fade = 1.0
			else:
				_stop()
				_wait = _delay()
	if clip.is_empty():
		if not _pending.is_empty():
			_start(_pending.pop_front())
		elif groups.has(gait):
			_wait -= delta
			if _wait <= 0.0:
				_start(gait)
	if _fade > 0.0:
		avatar.apply_pose(_outgoing, _fade)
		_fade = maxf(0.0, _fade - delta / BLEND)
	if not clip.is_empty():
		avatar.apply_pose(sample(clip.frames, _clock / _duration), _weight())

# The schema and importers require identical channels in all poses of a clip.
# Only those channels change, so a wave keeps the runner's normal stride.
static func sample(frames: Array, at: float) -> Dictionary:
	var i := 1
	while i < frames.size() - 1 and frames[i].at < at:
		i += 1
	var a: Dictionary = frames[i - 1]
	var b: Dictionary = frames[i]
	var t := clampf(inverse_lerp(a.at, b.at, at), 0.0, 1.0)
	var result := {}
	for key: String in a.pose:
		var left = a.pose[key]
		var right = b.pose[key]
		if key.ends_with("Spread"):
			result[key] = lerpf(left, right, t)
		elif key.ends_with("Fingers"):
			var curl := []
			for digit in 5:
				curl.append(lerpf(left[digit], right[digit], t))
			result[key] = curl
		else:
			var rotation := Vector3.ZERO
			for axis in 3:
				var degrees := wrapf(right[axis] - left[axis], -180.0, 180.0)
				if degrees == -180 and right[axis] > left[axis]:
					degrees = 180
				rotation[axis] = left[axis] + degrees * t
			result[key] = rotation
	return result

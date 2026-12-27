extends RefCounted
## Clips are data. A pose is sampled from time or a saved routine phase,
## never integrated from the previous frame. Rotations stay in degrees here.
const Config := preload("res://custom_config.gd")
const Team := preload("res://team.gd")

static func data() -> Dictionary:
	var cache := Config.model_cache()
	if not cache.has("animation_tracks"):
		var doc := Config.section("animations").duplicate()
		doc.clips = doc.get("clips",{}).duplicate()
		for name in doc.clips:
			doc.clips[name] = doc.clips[name].duplicate()
		cache.animation_tracks = doc
	return cache.animation_tracks

static func workouts() -> Array:
	var names: Variant = data().get("bindings",{}).get("founder.exercise",[])
	return names if names is Array else [names]

static func clip(event: String, day := 0) -> Dictionary:
	var name: Variant = data().get("bindings",{}).get(event,"")
	if name is Array:
		name = name[posmod(day,name.size())]
	return data().get("clips",{}).get(name,{})

static func _vec(v: Array) -> Vector3:
	return Vector3(v[0],v[1],v[2])

# Compile sparse channels once. Omitting a value in a middle key means
# interpolate between its neighbours, not return to a neutral pose.
static func sample(source: Dictionary, phase: float) -> Dictionary:
	if source.is_empty():
		return {}
	var tracks: Dictionary = source.get("_channels",{})
	if not tracks:
		for frame in source["keys"]:
			for field in frame:
				if field=="t":
					continue
				if not tracks.has(field):
					tracks[field] = []
				tracks[field].append([float(frame.t),_vec(frame[field])])
		source._channels = tracks
	var cycles: int = source.get("cycles",1)
	var t := fposmod(maxf(0.,phase)*cycles,1.) if phase<1. else 1.
	var ease: String = source.get("ease","smooth")
	var pose := {}
	for field in tracks:
		var keys: Array = tracks[field]
		var index := 0
		while index<keys.size()-1 and keys[index][0]<t:
			index += 1
		var end: Array = keys[index]
		if index==0 or t>=end[0]:
			pose[field] = end[1]
		else:
			var start: Array = keys[index-1]
			var f := inverse_lerp(start[0],end[0],t)
			if ease=="smooth":
				f = smoothstep(0.,1.,f)
			elif ease=="step":
				f = 0.
			pose[field] = (start[1] as Vector3).lerp(end[1],f)
	return pose

static func loop(source: Dictionary, seconds: float) -> Dictionary:
	return sample(source,fposmod(seconds/source.get("seconds",2.),1.)) if source else {}

static func agent(id: int, job: String, seconds: float, walking: bool, meeting: bool, stride: float) -> Dictionary:
	var event := "walk" if walking else ("meeting" if meeting else job)
	var source := clip("agent."+Team.IDS[id]+"."+event)
	if not source:
		source = clip("agents."+event)
	return sample(source,fposmod(stride/TAU,1.)) if walking else loop(source,seconds)

static func object_tracks(slot: String, path: String) -> Array:
	var result := []
	for track in data().get("objects",[]):
		if track.target==slot or track.target==path:
			result.append(track)
	return result

static func object_pose(track: Dictionary, seconds: float, event: String, progress: float) -> Dictionary:
	var when: String = track.get("event","always")
	if when!="always" and when!=event:
		return {}
	var source: Dictionary = data().clips[track.clip]
	if when in ["exercise","lunch","sleep","arrive","meeting"]:
		return sample(source,progress)
	return loop(source,seconds)

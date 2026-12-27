extends RefCounted
## Validate the entire animation document before accepting a pack. Only
## listed joints, events and already validated model slots are addressable.
const Config := preload("res://custom_config.gd")
const Team := preload("res://team.gd")
const DESK := ["idle","work","build","pitch","scale","won","lost"]
const DAY := ["arrive","sleep","exercise","lunch"]
const JOBS := ["idle","vacant","sales","contract","hosting","walk","meeting"]
const BONES := ["hips","body","head","hand_l","hand_r","foot_l","foot_r","elbow_l","elbow_r","knee_l","knee_r",
	"hand_l_rotation","hand_r_rotation","foot_l_rotation","foot_r_rotation"]
const PROPS := ["position","rotation"]

static func _number(v: Variant, lo: float, hi: float) -> bool:
	return (v is float or v is int) and is_finite(v) and v>=lo and v<=hi

static func _vector(v: Variant, limit: float) -> bool:
	return v is Array and v.size()==3 and _number(v[0],-limit,limit) and _number(v[1],-limit,limit) and _number(v[2],-limit,limit)

static func _validate_clip(source: Variant) -> String:
	if not source is Dictionary or not source.get("keys") is Array or source["keys"].size()<2 or source["keys"].size()>128:
		return "Use 2–128 keys."
	for field in source:
		if field not in ["keys","seconds","cycles","ease","anchor","yaw"]:
			return "Unknown clip field "+field.left(28)+"."
	if not _number(source.get("seconds",2),.2,120) or source.get("ease","smooth") not in ["smooth","linear","step"]:
		return "Use 0.2–120 seconds and smooth, linear or step easing."
	var cycles: Variant = source.get("cycles",1)
	if not _number(cycles,1,16) or floorf(cycles)!=cycles:
		return "Use 1–16 whole cycles."
	if not _number(source.get("yaw",0),-360,360):
		return "Use a yaw in degrees."
	if source.has("anchor"):
		var a: Variant = source.anchor
		if not _vector(a,4) or not _number(a[0],-2.55,3.15) or not _number(a[1],-.1,1.) or not _number(a[2],-1.55,3.25):
			return "Workout anchor must be inside the studio."
	var last := -1.
	var fields := {}
	for frame in source["keys"]:
		if not frame is Dictionary or not _number(frame.get("t"),0,1) or frame.t<=last or (last<0 and frame.t!=0):
			return "Start at t=0 and increase time strictly through t=1."
		last = frame.t
		for field in frame:
			if field=="t":
				continue
			if field not in BONES and field not in PROPS:
				return "Unknown channel "+field.left(28)+". See ANIMATIONS.txt."
			var angle: bool = field in ["body","head","rotation"] or field.ends_with("_rotation")
			if not _vector(frame[field],1440. if angle else (12. if field=="position" else 3.)):
				return "Check "+field+" at t="+str(last)+". Use a bounded [x,y,z] vector."
			fields[field] = true
	if last!=1. or not fields:
		return "Supply at least one channel and end at t=1."
	if (fields.has("rotation") or fields.has("position")) and fields.keys().any(func(k): return k in BONES):
		return "Separate character channels and object channels into different clips."
	return ""

static func _prop(source: Dictionary) -> bool:
	for frame in source["keys"]:
		if frame.has("position") or frame.has("rotation"):
			return true
	return false

static func _event(key: String) -> bool:
	var words := key.split(".")
	if words.size()==2:
		if words[0]=="founder":
			return words[1] in DESK+DAY+["walk"]
		return words[0]=="agents" and words[1] in JOBS
	return words.size()==3 and words[0]=="agent" and words[1] in Team.IDS and words[2] in JOBS

static func rooms(scene: Dictionary, target: String) -> Array:
	var result := []
	for slot: String in scene.models:
		if slot!="founder" and (target==slot or target==scene.models[slot]):
			var room := "office" if slot.begins_with("office_") or slot=="lounge" else "studio"
			if room not in result:
				result.append(room)
	for i in scene.objects.size():
		var item: Dictionary = scene.objects[i]
		if (target=="objects."+str(i) or target==item.model) and item.room not in result:
			result.append(item.room)
	return result

static func _objects(tracks: Array, clips: Dictionary, scene: Dictionary, models: Dictionary) -> String:
	var paths: Dictionary = scene.models.duplicate()
	paths.erase("founder")
	for i in scene.objects.size():
		paths["objects."+str(i)] = scene.objects[i].model
	var used := {}
	for track in tracks:
		if not track is Dictionary or not track.get("target") is String or not track.get("clip") is String:
			return "Each animated object needs a target and clip."
		for field in track:
			if field not in ["target","clip","group","pivot","event"]:
				return "Unknown object track field "+field.left(32)+"."
		if not clips.has(track.clip) or not _prop(clips[track.clip]):
			return "Choose an object clip with position or rotation."
		if not _vector(track.get("pivot",[0,0,0]),12) or track.get("event","always") not in DAY+DESK+["always","meeting"]:
			return "Check the object event and pivot."
		var event: String = track.get("event","always")
		var locations := rooms(scene,track.target)
		if (event=="meeting" and "office" not in locations) or (event in DAY+DESK and event!="idle" and "studio" not in locations):
			return "Choose an event in the same room as "+track.target.left(72)+"."
		var group: Variant = track.get("group","")
		if not group is String or group.length()>32:
			return "Use a group name from the model."
		var resolved := false
		for slot in paths:
			var path: String = paths[slot]
			if (slot!=track.target and path!=track.target) or path in ["","none"]:
				continue
			var model: Dictionary = models.get(path,Config.catalog().get(path,{}))
			if group and not model.parts.any(func(p): return p.get("group","")==group):
				return "No group "+group+" in "+path.left(72)+"."
			var handle: String = slot+"/"+group
			if used.has(handle):
				return "Use one animation per object or group at "+handle+"."
			used[handle] = true
			resolved = true
		if not resolved:
			return "Bind a furniture model or placed object before animating "+track.target.left(72)+"."
	return ""

static func validate(data: Dictionary, scene: Dictionary, models: Dictionary) -> String:
	for key in data:
		if key not in ["clips","bindings","objects"]:
			return "Unknown field animations."+key.left(30)+"."
	var clips: Variant = data.get("clips",{})
	var bindings: Variant = data.get("bindings",{})
	var objects: Variant = data.get("objects",[])
	if not clips is Dictionary or not bindings is Dictionary or not objects is Array or clips.size()>64 or bindings.size()>128 or objects.size()>64:
		return "Use up to 64 clips, 128 bindings and 64 object tracks."
	for name: String in clips:
		if not name.is_valid_ascii_identifier() or name.length()>48:
			return "Use a short clip name like pull_ups."
		var issue := _validate_clip(clips[name])
		if issue:
			return name+" — "+issue
	for key: String in bindings:
		if not _event(key):
			return "Unknown animation event "+key.left(48)+"."
		var names: Variant = bindings[key]
		if not names is Array:
			names = [names]
		elif key!="founder.exercise" or names.is_empty() or names.size()>16:
			return "Only founder.exercise accepts a list of 1–16 clips."
		for name in names:
			if not name is String or not clips.has(name) or _prop(clips[name]):
				return "Choose an existing character clip for "+key+"."
	return _objects(objects,clips,scene,models)

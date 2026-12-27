extends RefCounted
## Only inert geometry is accepted. Validate all files, including any currently
## unused templates, before assembling meshes or swapping the running scene.
const Config := preload("res://custom_config.gd")
const Lunch := preload("res://lunch.gd")
const JOINTS := ["root","body","head","eyes","ear_l","ear_r","tail","wing_l","wing_r",
	"arm_l","arm_r","forearm_l","forearm_r","hand_l","hand_r","thigh_l","thigh_r",
	"shin_l","shin_r","foot_l","foot_r"]
const SHAPES := ["box","cylinder","sphere","cone","capsule","mesh"]
const PART := ["group","shape","position","size","color","rotation","joint","metallic","roughness","emission","texture"]
const INSTANCE := ["model","room","position","rotation","scale"]
const REPEATS := {"office_desk":12,"office_chair":12,"office_computer":12,
	"office_controls":12,"office_objects":12,"office_lamp":2,"office_plant":6,"palm":6}

static func _num(v: Variant, low: float, high: float) -> bool:
	return (v is float or v is int) and is_finite(v) and v>=low and v<=high

static func _vec(v: Variant, low: float, high: float, n := 3) -> bool:
	if not v is Array or v.size()!=n:
		return false
	for value in v:
		if not _num(value,low,high):
			return false
	return true

static func _mesh(part: Dictionary) -> String:
	var points: Variant = part.get("vertices")
	var faces: Variant = part.get("triangles")
	if not points is Array or points.size()<3 or points.size()>1024:
		return "needs 3–1024 vertices."
	if not faces is Array or faces.is_empty() or faces.size()>2048:
		return "needs 1–2048 triangles."
	var vectors := PackedVector3Array()
	for point in points:
		if not _vec(point,-.5,.5):
			return "needs vertices in the unit box from -0.5 to 0.5."
		vectors.append(Vector3(point[0],point[1],point[2]))
	for face in faces:
		if not _vec(face,0,points.size()-1):
			return "has a triangle outside the vertex list."
		for id in face:
			if floorf(id)!=id:
				return "needs integer vertex indices."
		var a := vectors[int(face[0])]
		var b := vectors[int(face[1])]
		var c := vectors[int(face[2])]
		if (c-a).cross(b-a).length_squared()<1e-15:
			return "has a triangle with zero area."
	if part.has("uv"):
		if not part.uv is Array or part.uv.size()!=points.size():
			return "needs one UV pair for every vertex."
		for uv in part.uv:
			if not _vec(uv,0.,1.,2):
				return "needs UV pairs between 0 and 1."
	return ""

static func _part(p: Variant, images: Dictionary) -> String:
	if not p is Dictionary or p.get("shape") not in SHAPES:
		return "needs a supported shape. See MODELS.txt."
	for key in p:
		if key in PART or (p.shape=="mesh" and key in ["vertices","triangles","uv"]):
			continue
		if key=="top" and p.shape=="cylinder" and _num(p.top,0.,2.):
			continue
		return "has an invalid field "+str(key).left(30)+"."
	if p.get("joint","root") not in JOINTS:
		return "has an unknown joint. See CHARACTERS.txt."
	if p.has("group") and (not p.group is String or not p.group.is_valid_ascii_identifier() or p.group.length()>32):
		return "needs a short group name like hair or seat_cushion."
	if not _vec(p.get("position"),-12,12) or not _vec(p.get("size"),.001,16):
		return "needs position within ±12 m and size from 0.001 to 16 m."
	if p.has("rotation") and not _vec(p.rotation,-360,360):
		return "needs rotation [x,y,z] in degrees from -360 to 360."
	var tint: Variant = p.get("color")
	if not tint is String or (tint not in ["$hoodie","$jeans"] and not (
			tint.length()==7 and tint.begins_with("#") and Color.html_is_valid(tint))):
		return "needs a #RRGGBB color."
	if not _num(p.get("metallic",0),0,1) or not _num(p.get("roughness",.68),0,1) or not _num(p.get("emission",0),0,3):
		return "needs metallic and roughness from 0 to 1, and emission from 0 to 3."
	if p.has("texture") and (not p.texture is String or not images.has(p.texture)):
		return "references a missing image in images/."
	return _mesh(p) if p.shape=="mesh" else ""

static func _file(data: Dictionary, images: Dictionary) -> String:
	if data.size()!=1 or not data.get("parts") is Array or data.parts.is_empty() or data.parts.size()>256:
		return "needs one parts list containing 1–256 pieces."
	var triangles := 0
	for i in data.parts.size():
		var error := _part(data.parts[i],images)
		if error:
			return "part %d "%(i+1)+error
		triangles += data.parts[i].get("triangles",[]).size()
	if triangles>8192:
		return "exceeds 8,192 custom triangles."
	return ""

static func _placement(item: Variant) -> String:
	if not item is Dictionary or item.get("room") not in ["studio","office"] or not item.get("model") is String:
		return "needs a room and model path."
	for key in item:
		if key not in INSTANCE:
			return "has an unsupported field. See MODELS.txt."
	if not _vec(item.get("position"),-12,12) or not _vec(item.get("rotation",[0,0,0]),-360,360) \
			or not _vec(item.get("scale",[1,1,1]),.01,4):
		return "needs a position within ±12 m, rotation in degrees and scale between 0.01 and 4."
	return ""

static func validate(scene: Dictionary, team: Dictionary, supplied: Dictionary, images: Dictionary) -> String:
	var library := Config.catalog().duplicate()
	for path: String in supplied:
		var issue := _file(supplied[path],images)
		if issue:
			return path+" "+issue
		library[path] = supplied[path]
	var people := {}
	var furniture := {}
	for slot in scene.models:
		var path: String = scene.models[slot]
		if path=="":
			continue
		if slot=="founder":
			people[path] = 1
		elif path!="none":
			furniture[path] = furniture.get(path,0)+REPEATS.get(slot,1)
	for member in team.members.values():
		if member.model:
			people[member.model] = people.get(member.model,0)+1
	if scene.objects.size()>64:
		return "Use at most 64 placed objects in scene.json."
	for i in scene.objects.size():
		var item: Variant = scene.objects[i]
		var issue := _placement(item)
		if issue:
			return "scene.objects[%d] "%i+issue
		furniture[item.model] = furniture.get(item.model,0)+1
	# Only one lunch and one drink are visible at a time. A replacement
	# model can be selected by a menu even if no scene slot names it.
	var total := 0
	for food in [true,false]:
		var largest := 0
		for id in (Lunch.DISHES if food else Lunch.DRINKS):
			var path := Lunch.dish(id) if food else Lunch.drink(id)
			if not library.has(path):
				return "Missing lunch model "+path+"."
			var parts: Array = library[path].parts
			if supplied.has(path) and parts.any(func(part): return part.get("joint","root")!="root"):
				return path+" needs only root joints for food and drinks."
			largest = maxi(largest,parts.size())
		var served: bool = scene.models.meal=="" if food else Lunch.serves_drink(scene.models)
		if served:
			total += largest
	for path: String in people.keys()+furniture.keys():
		if not library.has(path):
			return "Missing 3D model "+path.left(72)+". Use a file in models/."
		var joints := {}
		var parts: Array = library[path].parts
		for p in parts:
			joints[p.get("joint","root")] = true
			if people.has(path) and (not _vec(p.position,-1.5,1.5) or not _vec(p.size,.001,2.)):
				return path+" needs character positions within ±1.5 m and sizes up to 2 m."
		if people.has(path) and not (joints.has("head") and joints.has("body")):
			return path+" needs head and body joints for a character."
		if furniture.has(path) and (joints.size()!=1 or not joints.has("root")):
			return path+" uses character joints. Use only root for furniture and placed objects."
		total += parts.size()*(people.get(path,0)+furniture.get(path,0))
	if total>6144:
		return "Use fewer pieces or copies. This pack would create more than 6,144 parts."
	return ""

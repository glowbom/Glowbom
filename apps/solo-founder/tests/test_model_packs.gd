extends SceneTree
## Run after python3 build.py --packs-only. No save files or GPU required.
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const Config := preload("res://custom_config.gd")
const Kit := preload("res://model_kit.gd")
const SAMPLES := {
	"Solo Founder Starter": "", "Tokyo After Hours": "", "First Light": "models/woman.json",
	"Cat Founder": "models/cat.json", "Dragon Founder": "models/dragon.json",
	"Aegean Studio": "models/woman.json", "Studio Makeover": "models/woman_bob.json",
	"Motion Studio": "models/woman_bob.json"
}
const MODEL := "models/pennant.json"
const PRINT := "images/stripe.png"
const FLAG := {
	"shape":"mesh", "position":[0.1,0.25,0], "size":[0.2,0.1,0.01], "color":"#FFFFFF",
	"vertices":[[-0.5,-0.5,0],[-0.5,0.5,0],[0.5,0,0]], "triangles":[[0,1,2]],
	"uv":[[0.25,1],[0.25,0],[0.75,0.5]], "texture":PRINT
}
const POLE := {
	"shape":"cylinder", "position":[0,0.15,0], "size":[0.01,0.3,0.01],
	"top":0.5, "color":"#AD7138", "metallic":0.4
}
const PLACE := {"room":"office", "position":[-1,1,2], "rotation":[0,90,0], "scale":[2,2,2], "model":MODEL}
var failures := 0
var pack := Pack.new()
var png: PackedByteArray
var accepted: PackedByteArray

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	_samples()
	var stripe := Image.create(4,2,false,Image.FORMAT_RGB8)
	stripe.fill(Color.WHITE)
	stripe.fill_rect(Rect2i(1,0,2,2), Color("225495"))
	png = stripe.save_png_to_buffer()
	accepted = _zip([POLE,FLAG], {"objects":[PLACE]})
	var issue := pack.preview(accepted)
	_check(issue.is_empty(), "Preview custom geometry "+issue)
	if not issue:
		pack.accept()
		_geometry()
		_invalid_models()
		_limits()
		_check(pack.preview(_zip([POLE,FLAG],{"models":{"founder":"models/woman.json"},"objects":[PLACE]})).is_empty(), "Preview a founder over the active pack")
		var pending := pack.candidate.duplicate()
		_reject("Bad placement during preview", [POLE], {"objects":[PLACE.merged({"scale":[0,1,1]},true)]})
		_check(pack.candidate==pending and Kit.path_for("founder")=="models/woman.json", "Keep the prior preview")
		pack.discard()
		_check(Kit.path_for("founder")=="" and Config.model(MODEL).parts.size()==2, "Return to the accepted models")
	Config.reset()
	if not failures:
		print("Passed model ZIPs, documentation, textured geometry, limits and preview isolation.")
	quit(1 if failures else 0)

func _samples() -> void:
	for title in SAMPLES:
		var path := "res://dist/"+str(title)+".zip"
		if not FileAccess.file_exists(path):
			_check(false, "Missing "+path+". Run python3 build.py --packs-only first.")
			continue
		var bytes := FileAccess.get_file_as_bytes(path)
		var result := Pack.parse(bytes)
		_check(not result.error, title+" "+result.error)
		if result.error:
			continue
		var files: Dictionary = Archive.decode(bytes).files
		for doc in ["START_HERE.md","MODELS.txt","FURNITURE.txt","CHARACTERS.txt","SCENE.txt","STORY.txt","ANIMATIONS.txt"]:
			var original: String = "START_HERE.txt" if doc=="START_HERE.md" else doc
			_check(files.has(doc) and files[doc]==FileAccess.get_file_as_bytes("res://custom/"+original), title+" "+doc)
		var scene: Dictionary = result.sections.scene
		_check(scene.models.founder==SAMPLES[title], title+" founder")
		# Built-in fallback would otherwise conceal an incomplete editable ZIP.
		var paths: Array = scene.models.values()
		for item in scene.objects:
			paths.append(item.model)
		for person in result.sections.team.members.values():
			paths.append(person.model)
		for model in paths:
			if model not in ["","none"]:
				_check(result.sections.models.has(model), title+" missing "+model)
		match title:
			"Solo Founder Starter":
				if files.has("MODELS.txt"):
					_examples(files["MODELS.txt"].get_string_from_utf8())
				_check(result.sections.models==Config.catalog() and result.changes.is_empty(), "Starter contains all templates")
			"Dragon Founder":
				_check(result.sections.team.members.pulse.model=="models/cat.json", "Teammate model")
			"Aegean Studio":
				_check(scene.models.meal=="models/greek_lunch.json" and result.images.has(scene.sky), "Local food and skyline")

func _examples(guide: String) -> void:
	# The scene, pedestal and bookend in the guide should work when copied verbatim.
	var snippets := RegEx.create_from_string("(?ms)^\\{.*?^\\}").search_all(guide)
	_check(snippets.size()>=3, "Include scene, model and triangle examples")
	for snippet in snippets:
		var data: Variant = JSON.parse_string(snippet.get_string())
		if not data is Dictionary:
			_check(false, "Malformed example in MODELS.txt")
			continue
		var scene: Dictionary = data if data.has("models") else {}
		var parts: Array = data.get("parts",[data] if data.has("shape") else [POLE])
		var result := Pack.parse(_zip(parts,scene,{},false))
		_check(not result.error,"MODELS.txt example "+result.error)

func _zip(parts: Array, scene := {}, team := {}, texture := true) -> PackedByteArray:
	var files := {"manifest.json":'{"format":"solo-founder","version":1,"name":"Harbour flag"}',
		"scene.json":JSON.stringify(scene), "team.json":JSON.stringify(team), MODEL:JSON.stringify({"parts":parts})}
	if texture:
		files[PRINT] = png
	return Archive.encode(files)

func _geometry() -> void:
	var room := Node3D.new()
	Kit.decorate(room,"studio")
	_check(not room.get_child_count(), "Office object stays out of the studio")
	Kit.decorate(room,"office")
	_check(room.get_child_count()==1, "Place the pennant once")
	if room.get_child_count():
		var post := room.get_child(0) as Node3D
		_check((post.transform*Vector3.RIGHT).is_equal_approx(Vector3(-1,1,0)), "Apply local scale, rotation and position")
		var found := []
		for item: MeshInstance3D in post.get_children():
			if item.mesh is CylinderMesh:
				found.append("pole")
				_check(is_equal_approx(item.mesh.top_radius,0.25) and is_equal_approx(item.scale.y,0.3), "Cylinder taper and height")
			if item.mesh is ArrayMesh:
				found.append("flag")
				var arrays := item.mesh.surface_get_arrays(0)
				_check(arrays[Mesh.ARRAY_VERTEX].size()==3 and arrays[Mesh.ARRAY_VERTEX][2]==Vector3(0.5,0,0), "Triangle vertices")
				_check(arrays[Mesh.ARRAY_TEX_UV][2].is_equal_approx(Vector2(0.75,0.5)), "Explicit texture coordinates")
				var texture: Texture2D = item.material_override.albedo_texture
				_check(texture!=null and texture==Config.image(PRINT) and texture.get_width()==4, "Bind the included PNG")
		_check(found.has("pole") and found.has("flag"), "Mesh and primitive both render")
	room.free()

func _reject(label: String, parts: Array, scene := {}, team := {}, texture := true) -> void:
	var bytes := _zip(parts,scene,team,texture)
	_check(not bytes.is_empty() and not pack.preview(bytes).is_empty(), "Reject "+label)
	_check(pack.active.get("bytes")==accepted and Config.model(MODEL).get("parts",[]).size()==2 and Config.image(PRINT)!=null,
		"Preserve the accepted flag and texture after "+label)

func _invalid_models() -> void:
	# Even unselected parts in a pack must be checked before the player can bind them.
	for change in [{"group":5},{"group":""},{"shape":"script"},{"joint":"antenna"},{"script":"unknown"},{"size":[0.0009,1,1]},
			{"size":[1,16.1,1]},{"rotation":[361,0,0]},{"top":2.1},{"emission":3.1},{"color":"$unknown"}]:
		_reject(str(change),[POLE.merged(change,true)])
	for change in [{"triangles":[[0,1,3]]},{"triangles":[[0,1.5,2]]},{"triangles":[[0,1,1]]},
			{"vertices":[[0,0,0],[0,0.51,0],[0.5,0,0]]},{"uv":[[0,1]]},{"uv":[[0,1],[0,0],[1.5,1]]}]:
		_reject(str(change),[FLAG.merged(change,true)])
	_reject("missing texture",[FLAG],{}, {},false)
	_reject("missing model",[POLE],{"models":{"desk":"models/missing.json"}})
	_reject("unknown slot",[POLE],{"models":{"unknown":MODEL}})
	_reject("prop as founder",[POLE],{"models":{"founder":MODEL}})
	_reject("prop as teammate",[POLE],{},{"members":{"pulse":{"model":MODEL}}})
	_reject("actor as chair",[POLE],{"models":{"chair":"models/cat.json"}})
	_reject("oversize actor",[POLE.merged({"joint":"head","size":[1,2.1,1]},true),POLE.merged({"joint":"body"})],
		{"models":{"founder":MODEL}})

func _limits() -> void:
	var many := []
	many.resize(257)
	many.fill(POLE)
	_reject("257 parts",many)
	many.resize(256)
	_reject("repeated furniture over budget",many,{"models":{"office_desk":MODEL,"office_chair":MODEL,"desk":MODEL}})
	var points := []
	points.resize(1025)
	points.fill([0,0,0])
	var mesh := FLAG.merged({"vertices":points},true)
	mesh.erase("uv")
	points[1] = [0.5,0,0]
	points[2] = [0,0.5,0]
	_reject("1025 vertices",[mesh])
	var faces := []
	faces.resize(2049)
	faces.fill([0,1,2])
	_reject("2049 triangles on one part",[FLAG.merged({"triangles":faces},true)])
	faces.resize(2048)
	var limit := FLAG.merged({"triangles":faces},true)
	_check(not Pack.parse(_zip([limit,limit,limit,limit])).error, "Allow 8192 triangles across four parts")
	_reject("8193 triangles in a model",[limit,limit,limit,limit,FLAG])

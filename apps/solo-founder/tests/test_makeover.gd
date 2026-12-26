extends SceneTree
## Exercise two consecutive chat ZIPs while a founder has work in progress.
const Game := preload("res://main.tscn")
const Archive := preload("res://pack_archive.gd")
const Config := preload("res://custom_config.gd")
const Pack := preload("res://custom_pack.gd")
const BOB := "models/woman_bob.json"
const CHAIR := "models/velvet_chair.json"
var failures := 0
var path := "user://makeover-test-%d.json"%randi()

func _initialize() -> void:
	call_deferred("_run")

func _expect(valid: bool, detail: String) -> void:
	if not valid:
		printerr("FAIL ",detail)
		failures += 1

func _game() -> Node:
	var game := Game.instantiate()
	game.store.file_path = path
	game.motion = false
	game.sound = false
	root.add_child(game)
	game.set_process(false)
	return game

func _except_hair(parts: Array) -> Array:
	return parts.filter(func(part): return part.get("group")!="hair")

func _run() -> void:
	var example := FileAccess.get_file_as_bytes("res://dist/Studio Makeover.zip")
	var starter := Archive.decode(Pack.starter())
	var pack := Pack.parse(example)
	if starter.error or pack.error:
		printerr("Build the ZIPs first. ",starter.error,pack.error)
		quit(1)
		return
	for file in [BOB,CHAIR]:
		_expect(pack.sections.models[file]==JSON.parse_string(starter.files[file].get_string_from_utf8()),"Use a real starter model")
	var original: Array = Config.catalog()["models/woman.json"].parts
	var haircut: Array = pack.sections.models[BOB].parts
	_expect(haircut!=original and _except_hair(original)==_except_hair(haircut),"Haircut preserves face, jewelry, clothes and limbs")
	# A chat may return only the changed files. A subsequent export must
	# supply instructions and any missing references to built-in templates.
	var minimal := Archive.decode(example).files as Dictionary
	for name in minimal.keys():
		if name.ends_with(".txt") or name.ends_with(".md") or name==CHAIR:
			minimal.erase(name)
	example = Archive.encode(minimal)
	var game := _game()
	for id in ["new","start","skip","work","commit"]:
		game._command(id)
	game._shortcut(KEY_K)
	_expect(game.panel=="customize","Open Customize during paid work")
	var before: Dictionary = game.sim.to_dict().duplicate(true)
	game._import_pack(example,"")
	_expect(game.panel=="pack_preview" and game.studio.person._avatar!=null,"Show 3D model on import")
	_expect(game.studio.person._seat.has_node("chair_root") and not game.studio.person._seat.has_node("Chair"),"Replace the animated chair")
	_expect(not game.pack_io.saved_pack(),"Preview does not persist")
	game._command("pack_look")
	for i in 6:
		game._shortcut(KEY_C)
	_expect(game.studio.shot=="founder","Inspect the haircut from the front")
	for activity in ["lunch","exercise","sleep"]:
		game._shortcut(KEY_C)
		game.studio._process(.1)
		var pose: Transform3D = game.studio.camera.transform
		game.studio.orbit(Vector2(60,30))
		game.studio.zoom(-.12)
		game.studio._process(.1)
		_expect(game.studio._activity==activity and not pose.is_equal_approx(game.studio.camera.transform),"Inspect "+activity)
	_expect(game.studio._routine.recline==1.,"Inspect the sleeping pose")
	game._command("back")
	game._command("back")
	_expect(game.studio.person._avatar==null and game.studio.person._seat.has_node("Chair"),"Discard restores both models")
	game._import_pack(example,"")
	game._command("pack_apply")
	_expect(game.pack_io.saved_pack()==example and game.sim.to_dict()==before,"Keep work and cash on apply")
	var outgoing := Archive.decode(game.packs.editable())
	var files: Dictionary = outgoing.files
	_expect(files.has("START_HERE.md") and files.has("FURNITURE.txt") and files.has("CHARACTERS.txt"),"Include editing guides")
	_expect(files.has(BOB) and files.has(CHAIR) and not files.has("companies.json"),"Include both models without company saves")
	# A second request modifies actual part geometry under the same filename.
	var variant: Dictionary = JSON.parse_string(files[BOB].get_string_from_utf8())
	var count := 0
	for part in variant.parts:
		if part.get("group")=="hair":
			part.size[1] *= .9
			part.position[1] += part.size[1]/18.
			count += 1
	_expect(count>0,"Hair pieces are labeled")
	files[BOB] = JSON.stringify(variant)
	game._import_pack(Archive.encode(files),"")
	_expect(game.panel=="pack_preview" and Config.model(BOB)!=Config.catalog()[BOB],"Edited JSON takes priority over built-in models")
	_expect(Config.model(CHAIR)==pack.sections.models[CHAIR],"Preserve chair on follow-up")
	_expect(_except_hair(Config.model(BOB).parts)==_except_hair(haircut),"Only hair geometry changed")
	game._command("pack_apply")
	game.free()
	game = _game()
	_expect(game.studio.person._avatar!=null and Config.model(BOB)!=Config.catalog()[BOB],"Reload edited character")
	_expect(game.slots[0].company.task.id=="work" and game.slots[0].company.cash==before.cash,"Preserve company after reload")
	game.pack_io.remember(PackedByteArray())
	game.free()
	Config.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if not failures:
		print("Passed ZIP makeover, haircut, animated chair, camera previews, follow-up geometry, work and reload.")
	quit(1 if failures else 0)

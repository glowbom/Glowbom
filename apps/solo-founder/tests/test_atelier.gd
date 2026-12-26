extends SceneTree
## Exercise the same example with the built-in library and with editable
## copies of the assets a player would get in the starter ZIP.
const Archive := preload("res://pack_archive.gd")
const Pack := preload("res://custom_pack.gd")
const Config := preload("res://custom_config.gd")
const Kit := preload("res://model_kit.gd")
const EXAMPLE := "res://examples/atelier/"
var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)

func _initialize() -> void:
	var files := {}
	for file in DirAccess.get_files_at(EXAMPLE):
		if file.ends_with(".json"):
			files[file] = FileAccess.get_file_as_bytes(EXAMPLE+file)
	var pack := Pack.new()
	for editable in [false, true]:
		if editable:
			for path in Config.catalog():
				files[path] = FileAccess.get_file_as_bytes("res://custom/"+path)
		var issue := pack.preview(Archive.encode(files))
		_check(issue.is_empty(), "Atelier ZIP "+issue)
		if issue:
			continue
		var room := Node3D.new()
		for space in ["studio", "office"]:
			Kit.decorate(room, space)
		_check(room.get_child_count()==Config.section("scene").objects.size(), "Mount all decor")
		for item in room.get_children():
			_check(item.get_child_count()>0, "Missing geometry for "+str(item.name))
		for slot in ["desk", "chair", "office_desk", "office_chair", "plant"]:
			var model := Kit.mount(room, slot)
			_check(model.get_child_count()>0, "Mount "+slot)
		# Existing interactive equipment needs each worktop at the original height.
		for slot in ["desk", "office_desk"]:
			var surface := .74 if slot=="desk" else .75
			var width := 3.05 if slot=="desk" else 1.84
			var edge := 0.
			for part in Config.model(Kit.path_for(slot)).parts:
				if part.shape=="box" and is_equal_approx(part.position[1]+part.size[1]*.5,surface):
					edge = maxf(edge, absf(part.position[0])+part.size[0]*.5)
			_check(is_equal_approx(edge,width*.5), "Support the full "+slot+" at the equipment height")
		room.free()
		pack.discard()
	if not failures:
		print("Atelier example loads with built-in and embedded models.")
	quit(1 if failures else 0)

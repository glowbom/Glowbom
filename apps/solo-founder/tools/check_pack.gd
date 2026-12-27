extends SceneTree
## Validate one ZIP with the in-game importer without installing it.
## godot --headless --path . --script res://tools/check_pack.gd -- /path/to/pack.zip
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		printerr("Usage: godot --headless --path . --script res://tools/check_pack.gd -- /path/to/pack.zip")
		quit(2)
		return
	var file := FileAccess.open(args[0],FileAccess.READ)
	if not file:
		printerr("Cannot read ",args[0]," (",error_string(FileAccess.get_open_error()),")")
		quit(2)
		return
	if file.get_length()>Archive.MAX_BYTES:
		printerr("Invalid pack: ZIP exceeds ",Archive.MAX_BYTES," bytes.")
		quit(1)
		return
	var result := Pack.parse(file.get_buffer(file.get_length()))
	if result.error:
		printerr("Invalid pack: ",result.error)
		quit(1)
		return
	print("Valid pack: ",result.name)
	print("Changes: ",", ".join(result.changes) if result.changes else "Built-in defaults")
	quit(0)

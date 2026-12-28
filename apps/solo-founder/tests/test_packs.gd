extends SceneTree
## Exercise the entire pack lifecycle without using the player's storage.
const Pack := preload("res://custom_pack.gd")
const Config := preload("res://custom_config.gd")
const Archive := preload("res://pack_archive.gd")
const Team := preload("res://team.gd")
const Game := preload("res://main.tscn")
const MANIFEST := '{"format":"solo-founder","version":1,"name":"Night shift"}'
var failures := 0
var path := "user://packs-test-%d.json"%randi()

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _make(section: String, data: Variant) -> PackedByteArray:
	return Archive.encode({"manifest.json":MANIFEST,section+".json":JSON.stringify(data)})

func _game() -> Node:
	var game := Game.instantiate()
	game.store.file_path = path
	game.sound = false
	game.motion = false
	root.add_child(game)
	return game

func _run() -> void:
	var starter := Pack.starter()
	var original := Pack.parse(starter)
	_check(not original.error,"Starter round trip "+original.error)
	if original.error:
		quit(1)
		return
	_check(original.images.is_empty() and original.changes.is_empty(),"Starter has only defaults")
	var files: Dictionary = Archive.decode(starter).files
	_check(files.size()==Archive.DOCUMENTS.size()+Config.catalog().size() and files.has("START_HERE.md") and files.has("models/woman.json"),"Instructions included")
	var built := Archive.decode(FileAccess.get_file_as_bytes("res://dist/Solo Founder Starter.zip"))
	_check(built.files==files,"Both starter downloads contain exactly the same templates")
	var game := _game()
	var remix := _make("profile",{"founder":"Ari"})
	game._portal_pack(PackedByteArray([1,2,3]))
	_check(game.panel=="customize" and game._problem and not game.pack_io.saved_pack(),"Portal rejects invalid ZIP")
	game._portal_pack(remix)
	_check(game.panel=="pack_preview" and Config.section("profile").founder=="Ari","Retry through Customize")
	game._portal_pack(starter)
	_check(Config.section("profile").founder=="Ari","Portal cannot replace a pending preview")
	game._command("back")
	game._command("back")
	_check(not game.panel and not game.pack_io.saved_pack() and not game.store.read_saves(),"Cancel without saving")
	game._shortcut(KEY_N)
	game._portal_pack(remix)
	_check(game.panel=="new" and not game.packs.candidate,"Do not interrupt new company setup")
	game._command("start")
	game._command("skip")
	game._command("work")
	game._command("commit")
	var desk_save: String = game.store._read_text()
	game._portal_pack(remix)
	_check(game.panel=="pack_preview" and game.sim.task.id=="work" and game.store._read_text()==desk_save and not game.pack_io.saved_pack(),"Portal preview preserves work and save")
	game._command("back")
	game._command("back")
	game._shortcut(KEY_ESCAPE)
	game._portal_pack(remix)
	_check(game.panel=="pack_preview" and game.previous=="pause","Portal accepts ZIP from the pause screen")
	game._command("back")
	game._command("back")
	game._shortcut(KEY_K)
	var original_save: String = game.store._read_text()
	var before: Dictionary = game.sim.to_dict().duplicate(true)
	var wrong := [
		["manifest",{"version":2,"name":"Other","format":"solo-founder"}],
		["manifest",{"version":1,"name":"","format":"solo-founder"}],
		["manifest",{"version":true,"name":"Other","format":"solo-founder"}],
		["manifest",{"version":1,"name":"Other","format":[]}],
		["profile",{"founder":"too long".repeat(6)}],
		["profile",{"location":"New\nCity"}],
		["profile",{"portrait":"res://portraits/Pulse.png"}],
		["profile",{"questions":[{"prompt":"Where?","choices":[{"label":"A","boom":1},{"label":"B","boom":true}]}]}],
		["profile",{"questions":[null]}],
		["team",{"rooms":["one"]}],
		["team",{"members":{"pulse":{"name":"Bruna"}}}],
		["team",{"members":{"g":{"portrait":"images/missing.jpg"}}}],
		["team",{"members":{"nobody":{}}}],
		["scene",{"lighting":{"office":{"energy":-1}}}],
		["scene",{"props":[{"script":"oops.gd"}]}],
		["scene",{"desk":"invalid"}],
		["startups",{"unknown":{}}],
		["story",{"prologue":{"first":false}}],
		["story",{"meetings":{"chats":{"rides":[null]}}}],
	]
	for entry in wrong:
		var bad := _make(entry[0],entry[1])
		game._import_pack(bad,"")
		_check(game.panel=="customize" and game._problem and not game.packs.active,"Reject "+str(entry))
	var tile := Image.create(48,48,false,Image.FORMAT_RGB8)
	tile.fill(Color("bb3355"))
	var photo := Archive.encode({"manifest.json":MANIFEST,"images/me.jpg":tile.save_jpg_to_buffer(),
		"profile.json":'{"portrait":"images/me.jpg","founder":"Me","company":"Side Quest"}',
		"team.json":'{"members":{"pulse":{"name":"Navigator","portrait":"images/me.jpg"}}}'})
	game._import_pack(photo,"")
	_check(game.panel=="pack_preview" and Team.NAMES[0]=="Navigator","Photo preview "+game._notice)
	_check(Team.PORTRAITS[0]==Config.image("images/me.jpg"),"Picture loaded from ZIP")
	game._shortcut(KEY_ESCAPE)
	_check(Team.NAMES[0]=="Pulse" and not game.pack_io.saved_pack(),"Discard photo without saving")
	var tokyo := FileAccess.get_file_as_bytes("res://dist/Tokyo After Hours.zip")
	if tokyo.is_empty():
		printerr("Build example ZIPs with python3 build.py --packs-only first.")
		quit(1)
		return
	game._portal_pack(tokyo)
	_check(game.panel=="pack_preview","Preview sample "+game._notice)
	if game.panel!="pack_preview":
		quit(1)
		return
	_check(Team.NAMES[0]=="Yuzu" and Config.section("profile").startup=="rides","Sample overrides")
	game._command("pack_look")
	for i in 6:
		_check(game._pack_camera==i and game.studio.visiting==(i>=3),"Camera %d"%i)
		game._shortcut(KEY_C)
	game._command("back")
	game._command("pack_apply")
	_check(game.pack_io.saved_pack()==tokyo and not game._problem,"Persist actual archive")
	_check(game.store._read_text()==original_save and game.sim.to_dict()==before,"Unchanged save and ongoing task")
	_check(Pack.parse(Pack.starter()).changes.is_empty(),"Starter never inherits an imported pack")
	game._import_pack(_make("team",{"members":{"pulse":{"portrait":"unknown"}}}),"")
	_check(game.panel=="customize" and Team.NAMES[0]=="Yuzu","Broken import keeps active settings")
	game._command("back")
	_check(game.panel=="pause","Back to game menu")
	game.free()
	game = _game()
	_check(Team.NAMES[0]=="Yuzu" and game.slots.size()==1,"Restart with pack and original company")
	game._command("new")
	_check(game.panel=="questions","Interview")
	game._shortcut(KEY_2)
	game._shortcut(KEY_2)
	_check(game.panel=="new" and game._track=="clips" and game._repeat and game._names==["Nao Kurose","Neon Frame"],"Interview steers new company")
	game._command("start")
	_check(game.sim.funding.repeat_founder and game.sim.track=="clips","Start custom game")
	game._command("skip")
	game._command("agents")
	game._command("back")
	game._command("pause")
	game._command("customize")
	game._command("pack_reset")
	game._command("back")
	_check(Team.NAMES[0]=="Yuzu" and game.pack_io.saved_pack()==tokyo,"Cancel reset")
	game._command("pack_reset")
	game._command("pack_apply")
	_check(Team.NAMES[0]=="Pulse" and not game.pack_io.saved_pack(),"Restore original")
	_check(game.store.read_saves().size()==2 and game.sim.name=="Neon Frame","Both companies survive reset")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if not failures:
		print("Passed starter, bad packs, pictures, sample ZIP, preview, questions, saves, restart and reset.")
	quit(1 if failures else 0)

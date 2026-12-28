extends SceneTree
## Exercise the ZIP as a player would, without touching the real pack or saves.
const Game := preload("res://main.tscn")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const Config := preload("res://custom_config.gd")
const Preview := preload("res://ui_preview.gd")
const Layout := preload("res://ui_layout.gd")
const UI := preload("res://ui.gd")
const MANIFEST := '{"format":"solo-founder","version":1,"name":"After hours"}'
var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failures+=1

func _zip(data: Dictionary) -> PackedByteArray:
	return Archive.encode({"manifest.json":MANIFEST,"ui.json":JSON.stringify(data)})

func _validation() -> void:
	var defaults := Config.defaults("ui")
	var original := Archive.decode(Pack.starter())
	_check(original.files.has("UI.txt") and original.files.has("ui.json"),"Ship guide and schema")
	var legacy := Pack.parse(Archive.encode({"manifest.json":MANIFEST}))
	_check(not legacy.error and legacy.sections.ui==defaults,"Original pack uses the default UI")
	var focused := Pack.parse(_zip({"hud":"focused","rules":[
		{"target":"project","label":"Design"},
		{"screen":"project","target":"ideas","label":"Brainstorm"},
		{"screen":"crew","target":"people","label":"Hiring"},
	]}))
	_check(not focused.error and UI.Dock.focused(focused.sections.ui),"Explicit focused packs keep the new menus with custom labels")
	var old := Pack.parse(_zip({"rules":[{"target":"@camera","offset":[12,0]}]}))
	_check(not old.error and not UI.Dock.focused(old.sections.ui),"Packs moving a legacy toolbar keep those buttons")
	for invalid in [
		{"hud":"missing"},{"hud":false},
		{"colors":{"accent":"red"}},{"fonts":{"body":"res://bad.ttf"}},{"fonts":{"body_percent":145}},
		{"colors":{"unknown":"#000000"}},{"start":{"clock":"now"}},{"border":1.5},
		{"pause_order":["back","home"]},{"rules":[null]},{"buttons":[42]},
		{"rules":[{"screen":"pack_preview","target":"pack_apply","hidden":true}]},
		{"rules":[{"target":"pause","action":"career_sell"}]},
		{"rules":[{"target":"@clock","hidden":true}]},{"rules":[{"target":"walk","offset":[1]}]},
		{"rules":[{"target":"@panel","scale":0}]},{"rules":[{"target":"walk","opacity":0}]},
		{"rules":[{"target":"walk","anchor":"middle"}]},{"rules":[{"target":"walk","icon":"res://x.png"}]},
		{"buttons":[{"action":"work","anchor":"top","icon":"work","width":12}]},
		{"buttons":[{"action":"publish","anchor":"top","icon":"work"}]},
		{"buttons":[{"action":"work","anchor":"top","icon":"work","script":"run"}]},
		{"shortcuts":[{"key":"K","action":"work"}]},{"shortcuts":[{"key":"B","action":"commit"}]},
		{"shortcuts":[{"key":"B","action":"build"},{"key":"B","action":"walk"}]}
	]:
		_check(Pack.parse(_zip(invalid)).error!="","Reject "+str(invalid))

func _combine(sample: PackedByteArray) -> void:
	var manager := Pack.new()
	var world := Archive.encode({"manifest.json":MANIFEST,"profile.json":'{"founder":"Iris"}',"locations.json":'{"default":"drama"}'})
	_check(not manager.preview(world),"Existing pack")
	manager.accept()
	_check(not manager.preview(sample) and manager.can_combine_ui(),"Offer to use both")
	_check(not manager.combine_ui() and not manager.can_combine_ui(),"Build composite once")
	_check(Config.section("profile").founder=="Iris" and Config.section("ui").title.first=="MIDNIGHT","Preview both together")
	manager.discard()
	_check(manager.active.bytes==world and Config.section("ui")==Config.defaults("ui"),"Discard keeps the original pack")
	manager.preview(sample)
	manager.combine_ui()
	manager.accept()
	var round_trip := Pack.parse(manager.editable())
	_check(not round_trip.error and round_trip.sections.profile.founder=="Iris" and round_trip.sections.locations.default=="drama" and round_trip.sections.ui==Config.section("ui"),"Back up merged world for follow-up")
	Config.reset()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_validation()
	var sample := FileAccess.get_file_as_bytes("res://dist/Midnight Studio.zip")
	_combine(sample)
	var game := Game.instantiate()
	game.store.file_path = "user://interface-%d.json"%randi()
	game.sound = false
	game.motion = false
	root.add_child(game)
	game.set_process(false)
	game._shortcut(KEY_K)
	game._import_pack(sample,"")
	_check(game.panel=="pack_preview" and not game.packs.active,"Preview before applying")
	game._command("pack_ui")
	var preview: Preview = game.ui.get_child(0)
	_check(preview.sample.AMBER==Color("79e7ef") and preview.AMBER==Color("ffb440"),"Recovery navigation uses original colors")
	preview.sample.get_node("build").pressed.emit()
	_check(preview._result.text.ends_with("build") and not game.current and not game.store.read_saves(),"Preview reports action without launching")
	game._command("ui_phone")
	preview = game.ui.get_child(0)
	_check(preview.sample.size==Vector2(390,844) and preview.sample.portrait,"Preview mobile controls from desktop")
	_check(preview.sample.get_node("locations").size.x==46,"Narrow override uses the icon-only button")
	for i in Preview.PAGES.size():
		game._shortcut(KEY_RIGHT)
	_check(game._ui_page==0,"Visit every sample page")
	game._shortcut(KEY_ESCAPE)
	game._command("pack_apply")
	game._command("back")
	_check(game.ui.get_node("new").accessibility_name=="Start a venture","Custom title button")
	game._shortcut(KEY_N)
	game._shortcut(KEY_ENTER)
	game._shortcut(KEY_ESCAPE)
	_check(game.ui.get_node("camera").position==Vector2(29,109),"Move a group to the left")
	_check(game.ui.get_node("agents").position.x==87,"Move adjacent team rail")
	game.ui.get_node("locations").pressed.emit()
	_check(game.panel=="locations","Extra button navigates to the actual city picker")
	game._shortcut(KEY_ESCAPE)
	game._shortcut(KEY_B)
	_check(game.panel=="build","Assigned shortcut opens drawing")
	_check(game.book._tools.pen.get_theme_stylebox("normal").bg_color==Color("1b4262"),"Drawing tools use the selected palette")
	game._shortcut(KEY_J)
	_check(game.panel=="build","Desk shortcuts stay out of menus")
	game._shortcut(KEY_ESCAPE)
	game._shortcut(KEY_ESCAPE)
	var row: Button = game.ui.find_child("locations",true,false)
	_check(row.get_index()==2,"Move city choice up in the pause menu")
	game._command("home")
	game._shortcut(KEY_K)
	game._import_pack(_zip({
		"start":{"clock":"paused","camera":"desk","skip_intro":true},
		"rules":[{"target":"camera","action":"work","icon":"work","label":"Contract"},
			{"target":"@clock","anchor":"top_left","offset":[-800,-400]},
			{"target":"ideas","hidden":true},{"target":"walk","viewport":"narrow","offset":[0,25]}]
	}),"")
	game._command("pack_apply")
	game._command("back")
	game._shortcut(KEY_N)
	game._shortcut(KEY_ENTER)
	_check(game.panel=="" and game.sim.clock.paused and game.camera_index==1,"Custom start applies to new ventures")
	_check(game.ui.day_hud.position==Vector2.ZERO and not game.ui.get_node("ideas").visible,"Clamp offscreen positions and hide optional tools")
	game.ui.get_node("camera").pressed.emit()
	_check(game.action=="work" and not game.sim.task,"Retargeted button opens normal confirmation")
	game._command("back")
	game._shortcut(KEY_K)
	game._command("pack_reset")
	game._command("pack_apply")
	game._command("back")
	_check(game.ui.get_node("project").visible and game.ui.AMBER==Color("ffb440"),"Restore controls")
	game._shortcut(KEY_B)
	_check(game.panel=="career" and game._career_tab=="public","Reset restores the Audience shortcut")
	game._shortcut(KEY_B)
	_check(not game.panel and game.sim.clock.paused,"Default shortcut leaves the current clock untouched")
	var file: String = game.store.file_path
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	Config.reset()
	if not failures:
		print("Passed interface rules, preview isolation, merging, layout, actions and reset.")
	quit(1 if failures else 0)

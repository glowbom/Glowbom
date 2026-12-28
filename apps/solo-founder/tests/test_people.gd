extends SceneTree
## Follow an actual company through a paid day, a saved meeting, a night
## reassignment and a hybrid day at home. Use only a temporary save.
const Game := preload("res://main.tscn")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const Config := preload("res://custom_config.gd")
var failures := 0

func _check(ok: bool, note: String) -> void:
	if not ok:
		printerr("FAIL ",note)
		failures += 1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game := Game.instantiate()
	game.store.file_path = "user://people-%d.json"%randi()
	game.sound = false
	game.motion = false
	root.add_child(game)
	game.set_process(false)
	var sim = game.sim
	game._shortcut(KEY_N)
	game._opening.company_field.text = "Turnstile"
	game._shortcut(KEY_P)
	game._shortcut(KEY_2)
	game._shortcut(KEY_ENTER)
	game._shortcut(KEY_ESCAPE)
	_check(sim.work_info().policy=="hybrid" and sim.name=="Turnstile","Pick the startup policy without losing typed input")
	_check(not game.workplace.visible,"Wake up at home")
	game._shortcut(KEY_T)
	_check(game.workplace.destination!=null and sim.clock.elapsed==30 and sim.journey().key=="commute","Leave home at 07:30")
	game._shortcut(KEY_T)
	_check(game.workplace.room and not game.studio.visible and sim.clock.elapsed==60,"Go to work at 08:00")
	var stage = game.workplace
	var first = stage.room
	game._command("camera")
	game._command("zoom_out")
	game._shortcut(KEY_H)
	game._shortcut(KEY_H)
	_check(stage.room==first,"Keep room and camera when redrawing HUD")
	game.ui.get_node("crew").pressed.emit()
	game.ui.find_child("people",true,false).pressed.emit()
	_check(game.panel=="people" and stage.picture.size.x<game.ui.size.x*game.ui.scale.x,"Show the team beside the 3D floor")
	game._shortcut(KEY_2)
	game.ui.find_child("people_do_hire_0",true,false).pressed.emit()
	game._command("people_do_fire_0")
	_check(sim.work_info().staff.size()==1 and sim.cash==1680,"Dismissal requires confirmation")
	game._shortcut(KEY_3)
	game._command("people_do_private_1")
	game._shortcut(KEY_1)
	game.ui.find_child("people_do_meet_0",true,false).pressed.emit()
	_check(not game.panel and sim.task.id=="meet" and stage.room._mode=="meeting","Meet at the private office")
	game._shortcut(KEY_R)
	_check(not game.studio.outing and not sim.points,"Stay at meeting")
	for id in ["pause","home","continue","slot0"]:
		game._command(id)
	_check(sim.task.person==0 and stage.visible and stage.room._mode=="meeting","Restore meeting in the same space")
	for i in 24:
		game._process(.25)
	_check(not sim.task and sim.points==5 and stage.room._mode=="work","Clock completes a meeting exactly once")
	for leg in ["", "", "to_gym", "workout", "homebound", ""]:
		game._shortcut(KEY_T)
		_check(sim.journey().get("key","")==leg,"Follow the route through "+leg)
	_check(sim.clock.elapsed==680 and not stage.visible and not game.panel,"Home before bedtime")
	game._shortcut(KEY_T)
	_check(game.panel=="bedtime" and not stage.visible,"Return home at night")
	var before: int = sim.night_plan().net
	game._shortcut(KEY_A)
	game._command("job_contract")
	game._shortcut(KEY_ESCAPE)
	_check(game.panel=="bedtime" and sim.night_plan().net==before+150,"Assign an overnight job without leaving the review")
	game._shortcut(KEY_S)
	_check(game.ui.night._shift.visible and sim.cash==1680 and sim.week==1,"Show the night shift before settlement")
	game._shortcut(KEY_T)
	_check(sim.cash==1680+150-250-45-40 and sim.week==2,"Settle contract, daily bills, salary and rent")
	game._shortcut(KEY_T)
	_check(not stage.visible,"Hybrid home day")
	game._shortcut(KEY_P)
	_check(stage.visible and stage.room._team.size()==1,"Remote team video wall")
	game._command("people_do_call_0")
	_check(sim.task.id=="call" and stage.room._mode=="call","Video call at home")
	game._shortcut(KEY_T)
	game._shortcut(KEY_P)
	game._shortcut(KEY_3)
	game._command("people_do_policy_office")
	game._shortcut(KEY_ESCAPE)
	_check(stage.visible and sim.work_info().at_office and game.saved,"Change policy while running a company")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.store.file_path))
	game.free()
	_pack()
	if not failures:
		print("Passed onboarding, office and video meetings, night shift, work policy and ZIP round trip.")
	quit(1 if failures else 0)

func _pack() -> void:
	var pack := Pack.new()
	var starter := Archive.decode(Pack.starter())
	_check(starter.files.has_all(["workplace.json","WORKPLACE.txt"]),"Starter includes guide and templates")
	var rules := Config.defaults("workplace").duplicate(true)
	rules.default_policy = "office"
	rules.brands[0].name = "Paper Plane"
	rules.candidates[0].agenda = "Fix onboarding"
	var docs := {
		"manifest.json":starter.files["manifest.json"],"workplace.json":JSON.stringify(rules),
		"profile.json":'{"questions":[{"prompt":"Where?","choices":[{"label":"Here","policy":"hybrid"},{"label":"At home","policy":"remote"}]}]}',
		"ui.json":'{"shortcuts":[{"key":"Y","action":"people"}]}'
	}
	_check(not pack.preview(Archive.encode(docs)),"Preview a workplace pack")
	pack.accept()
	var round_trip := Pack.parse(pack.editable())
	_check(not round_trip.error and round_trip.sections.workplace==rules,"Keep workplaces in exported packs")
	docs["workplace.json"] = '{"default_policy":"invalid"}'
	_check(pack.preview(Archive.encode(docs))!="" and Config.section("workplace")==rules,"Invalid policy leaves active pack untouched")
	Config.reset()

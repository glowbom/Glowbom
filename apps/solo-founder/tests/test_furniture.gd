extends SceneTree
## Run the live studio and meetings with furniture replaced or entirely hidden.
const Config := preload("res://custom_config.gd")
const Studio := preload("res://studio.gd")
const Company := preload("res://company.gd")
const Routine := preload("res://routine.gd")
const ScenePack := preload("res://scene_pack.gd")
const MODEL := "models/stand.json"
const DESK := {
	"desk": Vector3(0,0,-.83), "monitor": Vector3(0,.74,-1.115), "laptop": Vector3(-.90,.74,-.90),
	"phone": Vector3(.78,.74,-.79), "controls": Vector3(0,.74,-.55), "lamp": Vector3(-1.307,.74,-.944),
	"stationery": Vector3(0,.74,-.83),
}
const ROOM := {
	"bed": Routine.BED, "nightstand": Vector3(-.915,0,2.932), "wall_art": Vector3(-2.742,1.59,1.74),
	"gym": Routine.MAT, "cafe": Routine.CAFE, "bookcase": Vector3(-2.204,0,-1.321),
	"servers": Vector3(1.897,0,-.953), "walls": Vector3.ZERO, "floor": Vector3.ZERO,
}
const OFFICE := {
	"office_floor": Vector3.ZERO, "office_windows": Vector3.ZERO, "lounge": Vector3(3.22,0,-3.89),
	"office_bookcase": Vector3(-3.35,0,-4.65), "office_plant": Vector3(-5.5,0,-4.48),
	"office_lamp": Vector3(5.,0,-3.89),
}
const STATION := {
	"office_desk": Vector3(0,0,-.71), "office_controls": Vector3(0,.75,-.52),
	"office_computer": Vector3(0,.75,-.71), "office_objects": Vector3(0,.75,-.71),
}
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", reason)

func _anchors(parent: Node3D, offsets: Dictionary, hidden: bool) -> void:
	for slot in offsets:
		var node := parent.get_node_or_null(slot + "_root") as Node3D
		_check(node != null and node.position.is_equal_approx(offsets[slot]), slot + " is mounted at the correct origin")
		if node:
			_check(node.get_child_count()==(0 if hidden else 1), slot + " respects the none option")

func _exercise(hidden: bool) -> void:
	var scene := Config.defaults("scene").duplicate(true)
	for slot in scene.models:
		if slot != "founder":
			scene.models[slot] = "none" if hidden else MODEL
	scene.desk.cup = [-.62,-.54,20]
	scene.palms = [[2.1,-1.,1.3]]
	var model := {"parts":[{"shape":"box", "position":[0,.036,0], "size":[.1,.072,.18], "color":"#21797C"}]}
	var portrait := GradientTexture2D.new()
	Config.install({"scene":scene,"profile":{"portrait":"images/photo.png"},"models":{MODEL:model}}, {"images/photo.png":portrait})
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(1440,900)
	root.add_child(view)
	var studio := Studio.new()
	view.add_child(studio)
	var sim := Company.new()
	sim.jobs[0] = "contract"
	sim.jobs[1] = "sales"
	studio.show_agents(false,sim.jobs,0)
	studio.focus("office",sim,false)
	studio.set_day(11.,"desk",0.)
	studio._process(0.)
	_anchors(studio.desk, DESK, hidden)
	_anchors(studio.person._seat, {"chair":Vector3.ZERO}, hidden)
	_anchors(studio.room, ROOM, hidden)
	_anchors(studio.room._meal, {"meal":Vector3.ZERO}, hidden)
	_anchors(studio.room, {"palm":Vector3(2.1,0,-1.)}, hidden)
	_check(studio.room.get_node("palm_root").scale.is_equal_approx(Vector3.ONE*1.3),"Scale palm by configured height")
	for slot in scene.desk:
		var at := ScenePack.pose(scene.desk[slot],.74)
		_anchors(studio.desk,{slot:at.origin},hidden)
		var item := studio.desk.get_node(slot+"_root") as Node3D
		_check(item.transform.is_equal_approx(at),"Keep the position and angle of "+slot)
	var screen := studio.desk.get_node_or_null("Walnut workstation") as MeshInstance3D
	_check((screen==null)==hidden,"No empty studio mesh")
	_check(studio.desk.has_node("FounderPortrait") != hidden,"Portrait follows frame visibility")
	_check(studio.desk._screen_light.visible != hidden and studio.room._reading.visible != hidden,"Model lighting")
	if screen:
		_check(screen.mesh.get_surface_count()==1 and screen.mesh.surface_get_array_len(0)==12,"Keep exactly three live display panels")
		_check(screen.mesh.surface_get_material(0)==studio.desk._glass and studio.desk._glass.get_shader_parameter("connected"),"Connect the monitor feed")
	_check(studio.room._leds.size()==(0 if hidden else 24),"Server indicators")
	studio.room.progress(20, 3)
	if studio.room._leds:
		_check(studio.room._leds[5].visible and not studio.room._leds[6].visible,"Server lights follow capacity")
	for id in Studio.TARGETS:
		var center: Vector3 = Studio.TARGETS[id].get_center()
		_check(studio.item_at(studio.camera.unproject_position(center))==id,"Studio interaction "+id)
	studio.set_day(12.5,"lunch",.5)
	studio._process(0.)
	_check(studio.person._seat.position.z>.45, "The founder rolls back the workstation chair")
	_check(studio.room._meal.position.y>1. and studio.room._meal.visible!=hidden,"Carry lunch with no built-in cafe")
	studio.set_day(17.5,"exercise",.5)
	studio._process(0.)
	studio.set_day(23.,"sleep",.85)
	studio._process(0.)
	studio.show_agents(true,sim.jobs,0)
	var office := studio.agents
	_anchors(office.room, OFFICE, hidden)
	_anchors(office._desks[0], STATION, hidden)
	_anchors(office._people[0], {"office_chair": Vector3.ZERO}, hidden)
	var display := office._desks[0].get_node_or_null("Workstation") as MeshInstance3D
	_check((display==null)==hidden,"No empty office mesh")
	if display:
		_check(display.mesh.surface_get_array_len(0)==4,"Keep only the office display")
		_check(display.material_override.get_shader_parameter("job")==2,"Contract status on custom computer")
	office.frame(Vector2(1440,900),65,90)
	var point := office.camera.unproject_position(office._stations[0].to_global(Vector3(0,1.13,-.12)))
	_check(office.pick(point)==0,"Desk hit target")
	office.meet([0,1])
	office.animate(7.)
	_check(office._people[0]._chair.position.z>.4,"The chair rolls back")
	office.animate(7.)
	_check(office._people[0]._chair.position==Vector3.ZERO,"The chair returns")
	view.free()
	Config.reset()

func _run() -> void:
	_exercise(false)
	_exercise(true)
	if not failures:
		print("Passed replacement and hidden furniture, screens, task targets, lighting, meals and moving chairs.")
	quit(1 if failures else 0)

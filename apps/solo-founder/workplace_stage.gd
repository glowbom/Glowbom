extends ColorRect
## Keep the loft and the team floor in different worlds. The exposed side
## of the screen becomes the viewfinder when the management panel is open.
const Company := preload("res://company.gd")
const Space := preload("res://work_space.gd")
const LoftWalk := preload("res://loft_walk.gd")
const OfficeWalk := preload("res://office_walk.gd")
const SCENES := {
	"gathering":preload("res://gathering_space.gd"),
	"car":preload("res://car_space.gd"),
	"transit":preload("res://transit_space.gd"),
	"gym":preload("res://gym_space.gd"),
	"cafe":preload("res://cafe_space.gd"),
}
var room: Space
var destination: Node3D
var feed := SubViewport.new()
var picture := TextureRect.new()
var _last := []
var _created_on := -1

func _ready() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	color = Color("080d15")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	feed.own_world_3d = true
	feed.msaa_3d = Viewport.MSAA_2X
	feed.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(feed)
	picture.texture = feed.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(picture)

func view() -> Node3D:
	return destination if destination else room

func _release_room() -> void:
	var old := view()
	# Rapid input can replace a room before the renderer finishes creating
	# its sky. Let that first draw complete before disposing of the textures.
	if _created_on==Engine.get_frames_drawn() and DisplayServer.get_name()!="headless":
		feed.remove_child(old)
		RenderingServer.frame_post_draw.connect(old.queue_free,CONNECT_ONE_SHOT)
	else:
		old.free()
	room = null
	destination = null

func close() -> void:
	visible = false
	_last.clear()
	if view():
		_release_room()
		feed.size = Vector2i(2,2)

func start_walk(day: int) -> OfficeWalk:
	return room.start_walk(day)

func direction(input: Vector2) -> Vector3:
	var right := room.camera.basis.x
	return (right*input.x+right.cross(Vector3.UP)*input.y).limit_length()

func tap(point: Vector2) -> void:
	if room._visit:
		room._visit.tap(room.camera,point-picture.position,"")

func sync(sim: Company) -> void:
	if destination:
		var stop := sim.journey()
		if stop.get("key")==_last[0]:
			destination.seek(sim.clock.hour,stop.progress)
	elif room:
		room.set_hour(sim.clock.hour)

func _visit_stop(sim: Company, stop: Dictionary, motion: bool) -> void:
	var data: Dictionary = Company.Config.section("office").journey.get(stop.scene,{})
	var guest := {}
	if stop.scene=="cafe":
		var staff: Array = sim.work_info().staff
		if stop.key=="coffee":
			for person in staff:
				if person.id==sim.task.person:
					guest = person
		elif staff:
			guest = staff[(sim.week-1)%staff.size()]
	var inputs := [stop.key,stop.scene,sim.week,sim.founder,guest.get("id",-1)]
	if inputs!=_last:
		if view():
			_release_room()
		_created_on = Engine.get_frames_drawn()
		destination = SCENES[stop.scene].new()
		destination.motion = motion
		feed.add_child(destination)
		if stop.scene=="gathering":
			destination.configure(sim.week,sim.founder,Company.Gatherings.presentation(sim))
		elif stop.scene=="cafe":
			destination.configure(sim.week,sim.founder,guest,stop.key=="coffee",data)
		else:
			destination.configure(sim.week,sim.founder,data.merged({"leg":stop.key}))
		if destination.has_method("set_pov"):
			destination.set_pov(sim.workforce.first_person())
		_last = inputs
	destination.motion = motion
	destination.seek(sim.clock.hour,stop.progress)

func present(sim: Company, panel: String, card: Rect2, preview: bool, motion: bool,
		outing: LoftWalk = null) -> void:
	var mode := "work"
	var board := panel=="people"
	var task: String = sim.task.get("id","")
	var stop := sim.journey()
	if not preview and stop.get("scene","") in SCENES:
		_frame_feed(board,card)
		_visit_stop(sim,stop,motion)
		return
	if outing and not outing is OfficeWalk:
		close()
		return
	if outing:
		mode = "walk"
	elif task in ["meet","call","mentor"]:
		mode = "meeting" if task=="meet" else "call"
	elif not board and sim.clock.phase not in [1,2,3]:
		close()
		return
	var data := sim.work_info()
	var venue: String = data.venue if data.at_office or preview else "home"
	var off_hours := sim.clock.phase not in [1,2,3] or sim.clock.elapsed>=sim.clock.BEDTIME
	if off_hours and task!="mentor" and not preview:
		close()
		return
	if venue=="home" and mode=="work" and (not board or not data.staff or off_hours):
		close()
		return
	if venue!="home" and mode=="work" and sim.clock.phase==2 and not preview:
		mode = "lunch"
	var roster := []
	var guests: Array = data.staff
	var target := -1
	if task=="mentor":
		# Visiting mentors never become employees, even during a saved call.
		var guest: Dictionary = sim.accelerator.mentor(sim.task.topic).duplicate()
		guest.mentor = true
		guests = [guest]
		target = 0
		if off_hours or not data.at_office:
			venue = "home"
	for p: Dictionary in guests:
		if p.id==sim.task.get("person",-1):
			target = roster.size()
		roster.append([p.id,p.name,p.role,p.get("look",0),p.get("mentor",false)])
	_frame_feed(board,card)
	var brand: String = sim.name if venue=="hq" else data.brand
	var inputs := [venue,brand,roster,mode,target,sim.founder,sim.week,sim.logo]
	if inputs!=_last:
		if view():
			_release_room()
		room = Space.new()
		_created_on = Engine.get_frames_drawn()
		room.motion = motion
		feed.add_child(room)
		var logo: Texture2D
		if venue=="hq":
			logo = preload("res://hq_logo.gd").company_mark(sim)
		room.configure(venue,brand,guests,mode,target,sim.founder,sim.week,outing as OfficeWalk,logo)
		_last = inputs
	room.motion = motion
	room.set_hour(sim.clock.hour)

func _frame_feed(board: bool, card: Rect2) -> void:
	var area := Rect2(Vector2.ZERO,get_viewport_rect().size)
	if board:
		# Also accommodate a panel moved to the right or top in a UI pack.
		var left := Rect2(0,0,card.position.x,area.size.y)
		var right := Rect2(card.end.x,0,area.size.x-card.end.x,area.size.y)
		var above := Rect2(0,0,area.size.x,card.position.y)
		var below := Rect2(0,card.end.y,area.size.x,area.size.y-card.end.y)
		area = right
		for option: Rect2 in [left,above,below]:
			if option.get_area()>area.get_area():
				area = option
	picture.position = area.position.round()
	picture.size = area.size.round().max(Vector2(2,2))
	feed.size = Vector2i(picture.size)
	visible = true

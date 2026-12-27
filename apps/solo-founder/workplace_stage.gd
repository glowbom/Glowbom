extends ColorRect
## Keep the loft and the team floor in different worlds. The exposed side
## of the screen becomes the viewfinder when the management panel is open.
const Company := preload("res://company.gd")
const Space := preload("res://work_space.gd")
const LoftWalk := preload("res://loft_walk.gd")
const OfficeWalk := preload("res://office_walk.gd")
var room: Space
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

func _release_room() -> void:
	# Rapid input can replace a room before the renderer finishes creating
	# its sky. Let that first draw complete before disposing of the textures.
	if _created_on==Engine.get_frames_drawn() and DisplayServer.get_name()!="headless":
		feed.remove_child(room)
		RenderingServer.frame_post_draw.connect(room.queue_free,CONNECT_ONE_SHOT)
	else:
		room.free()
	room = null

func close() -> void:
	visible = false
	_last.clear()
	if room:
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

func present(sim: Company, panel: String, card: Rect2, preview: bool, motion: bool,
		outing: LoftWalk = null) -> void:
	var mode := "work"
	var board := panel=="people"
	var task: String = sim.task.get("id","")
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
	var inputs := [venue,data.brand,roster,mode,target,sim.founder,sim.week]
	if inputs!=_last:
		if room:
			_release_room()
		room = Space.new()
		_created_on = Engine.get_frames_drawn()
		room.motion = motion
		feed.add_child(room)
		room.configure(venue,data.brand,guests,mode,target,sim.founder,sim.week,outing as OfficeWalk)
		_last = inputs
	room.motion = motion
	room.set_hour(sim.clock.hour)

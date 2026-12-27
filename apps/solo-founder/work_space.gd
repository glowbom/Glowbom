extends Node3D
## A separate world for the founder's team. Simulation time and rewards are
## owned by Company. Resizing, orbiting or pausing only changes the shot.
const Floor := preload("res://work_floor.gd")
const Headquarters := preload("res://hq_floor.gd")
const Desk := preload("res://team_desk.gd")
const Founder := preload("res://founder.gd")
const Person := preload("res://teammate.gd")
const Routine := preload("res://routine.gd")
const MovingParts := preload("res://moving_parts.gd")
const OfficeWalk := preload("res://office_walk.gd")
const Rules := preload("res://office_rules.gd")
const Plan := preload("res://office_plan.gd")
const Config := preload("res://custom_config.gd")
const Kit := preload("res://model_kit.gd")
const DISPLAY := Vector3(0,1.124,-.94)

var camera := Camera3D.new()
var motion := true:
	set(enabled):
		if motion==enabled:
			return
		motion = enabled
		set_process(enabled)
		if _feed:
			_feed.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_ONCE
var _room: Floor
var _founder: Founder
var _team: Array[Person] = []
var _meters: Array[Node3D] = []
var _desks := Desk.Resources.new()
var _routine := Routine.new()
var _mode: String
var _focus := -1
var _feed: SubViewport
var _time := 0.
var _yaw := 0.
var _pitch := 0.
var _zoom := 1.
var _angle := 0
var _visit: OfficeWalk
var _stations: Array[Transform3D] = []
var _hour := 12.
var _marker: MeshInstance3D

class Colleague extends "res://teammate.gd":
	# Raise the glass to the face while the opposite hand rests by the plate.
	func drink(glass: Node3D, place: Transform3D, amount: float) -> void:
		var cup := Vector3(.206,.747,-.559).lerp(Vector3(.036,_height+.015,-.35),amount)
		if glass:
			glass.transform = place*Transform3D(Basis(Vector3.RIGHT,.57*amount),cup)
		for i in 2:
			var sign_x := 2.*i-1.
			var shoulder := _spine.transform*Vector3(sign_x*_width*.943,_height-.532,-.093)
			var wrist := cup+Vector3(.072,.068,.035) if i else Vector3(-.176,.8,-.39)
			var upper := .294 if _avatar else .285
			var lower := .254 if _avatar else .252
			var elbow := _bend(shoulder,wrist,Vector3(.37*sign_x,-1.,.41),upper,lower)
			_place(_arms[i*3],shoulder,elbow,upper)
			_place(_arms[i*3+1],elbow,wrist,lower)
			_arms[i*3+2].position = wrist
			_arms[i*3+2].rotation = Vector3(.25,.52,1.35) if i else Vector3.ZERO

func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_frame)

func _ready() -> void:
	set_process(motion)
	add_child(camera)
	camera.near = .037
	camera.far = 55.
	camera.current = true
	get_viewport().size_changed.connect(_frame)
	var grade := ColorRect.new()
	var film := ShaderMaterial.new()
	film.shader = preload("res://art/film.gdshader")
	film.set_shader_parameter("menu",.11)
	grade.material = film
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grade)
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func set_hour(hour: float) -> void:
	_hour = hour
	if _room:
		_room.set_hour(hour)
		if _mode in ["walk","lunch"]:
			_animate_break()

func start_walk(day: int) -> OfficeWalk:
	var visit := OfficeWalk.new()
	visit.enter(day,_stations,_lunch_clip() if _mode=="lunch" else -1.,_room.settings)
	return visit

func configure(venue: String, brand: String, people: Array, mode: String, focus: int, founder: String,
		day := 1, visit: OfficeWalk = null, logo: Texture2D = null) -> void:
	if _room:
		_room.free()
		_desks = Desk.Resources.new()
	_team.clear()
	_meters.clear()
	_stations = []
	_visit = visit
	_marker = null
	_feed = null
	_focus = focus if focus>=0 and focus<people.size() else -1
	_mode = mode if _focus>=0 or mode in ["walk","lunch"] else "work"
	_room = Headquarters.new() if venue=="hq" else Floor.new()
	_room.venue = venue
	_room.brand = brand
	_room.logo = logo
	add_child(_room)
	_founder = Founder.new()
	_founder.name = "Founder"
	_founder.set_meta("name",founder)
	_room.add_child(_founder)
	var chair: String = _room.settings.models.office_chair
	if chair:
		for piece in _founder._seat.get_children():
			piece.free()
		if chair!="none":
			Kit.mount(_founder._seat,chair,"root","office_chair")
	var remote := venue=="home" or _mode=="call"
	var layout := Plan.stations(_room.settings,people.size()+1)
	var owner := _station(0 if not remote else 5,"contract",false)
	if not remote:
		owner.transform = layout[0]
	_founder.transform = owner.transform
	_stations.append(owner.transform)
	if remote and people:
		_conference(people)
	elif not remote:
		for i in people.size():
			var member: Dictionary = people[i]
			var look := _look(member)
			var job: String = ["hosting","sales","idle","contract"][look]
			# Leave a clear sight line past the back workstation's display.
			var rear := i==3 or (i==1 and people.size()==2)
			var desk := _station(5 if rear else look+1,job,i==_focus)
			desk.transform = layout[i+1]
			_stations.append(desk.transform)
			var colleague := _hire(_room,member,false)
			colleague.transform = desk.transform
			colleague.set_meta("job",job)
		if venue=="shared" and _room.settings.show_decor:
			# Neighbouring booths belong to other tenants on this floor.
			for side in [-1.,1.]:
				var neighbour := _station(1 if side<0 else 3,"idle",false)
				neighbour.position = Vector3(5.46*side,0,-.37)
				neighbour.rotation.y = side*1.32
	if _mode in ["walk","lunch"]:
		_room.cafeteria(day,people.size())
		_founder._seat.reparent(owner,false)
		_routine.workout = day-1
		if _visit:
			_marker = MeshInstance3D.new()
			var ring := TorusMesh.new()
			ring.inner_radius = .103
			ring.outer_radius = .127
			_marker.mesh = ring
			var paint := StandardMaterial3D.new()
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.albedo_color = Color("ffbf54")
			_marker.material_override = paint
			_room.add_child(_marker)
	elif _mode=="meeting":
		for x in [-.63,.63]:
			_room.shade(_room,_room.meeting+Vector3.RIGHT*x,.89,.63)
		_routine.away = 1.
		_routine.rise = 1.
		_routine.weight = 1.
		_routine.origin = _founder.transform.affine_inverse()*(_room.meeting-Vector3.RIGHT*.63)
		_routine.yaw = -1.69-_founder.rotation.y
	reset()
	_process(0.)

static func _look(member: Dictionary) -> int:
	return int(member.get("look",int(member.id)%4))

static func dress(person: Person, look: int, visiting: bool, mentor := false, chair := "", city := "sf") -> void:
	var profile := Rules.appearance(look,mentor,city)
	person.setup(int(profile.rig),visiting,profile.colors,profile.model,chair)

func _hire(parent: Node, member: Dictionary, visitor: bool) -> Person:
	var person := Colleague.new()
	parent.add_child(person)
	var mentor: bool = member.get("mentor",false)
	person.name = "Mentor%d"%member.id if mentor else "Human%d"%member.id
	dress(person,_look(member),visitor,mentor,_room.settings.models.office_chair,member.get("city","sf"))
	_team.append(person)
	return person

func _station(index: int, job: String, selected: bool) -> Desk:
	var desk := Desk.new()
	_room.add_child(desk)
	desk.replacements = _room.settings.models
	desk.setup(index,_desks)
	desk.configure(job,selected)
	_room.shade(desk,Vector3(0,0,-.67),2.85,1.89)
	_room.shade(desk,Vector3.ZERO,1.39,1.3)
	return desk

# All call tiles share a single orthographic render into the founder's actual
# monitor. Rows sit at different depths to crop each video at the shoulders.
func _conference(people: Array) -> void:
	_feed = SubViewport.new()
	_feed.own_world_3d = true
	_feed.size = Vector2i(928,384)
	_feed.msaa_3d = Viewport.MSAA_2X
	_feed.render_target_update_mode = SubViewport.UPDATE_ALWAYS if motion else SubViewport.UPDATE_ONCE
	_room.add_child(_feed)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.position = Vector3(0,0,4)
	lens.size = 1.
	_feed.add_child(lens)
	for side in [-1.,1.]:
		var fill := DirectionalLight3D.new()
		_feed.add_child(fill)
		fill.look_at(Vector3(side,-.73,-1.))
		fill.light_color = Color("ffe1cb") if side<0 else Color("b0dafe")
		fill.light_energy = 1.18 if side<0 else .78
	var callers := [people[_focus]] if _mode=="call" else people
	var cols := 2 if callers.size()>1 else 1
	var rows := 2 if callers.size()>2 else 1
	var extent := Vector2(1.*_feed.size.x/_feed.size.y/cols,1./rows)
	for i in cols*rows:
		var slot := Node3D.new()
		_feed.add_child(slot)
		var row := floori(float(i)/cols)
		slot.position = Vector3(extent.x*(i%cols-.5*(cols-1)),extent.y*(.5*(rows-1)-row),row*1.6)
		slot.scale = Vector3.ONE*extent.y
		var width := extent.aspect()
		_block(slot,Vector3(0,0,-.52),Vector2(width,1.),Color("132330"))
		if i>=callers.size():
			continue
		var peer: Dictionary = callers[i]
		var profile := Rules.appearance(_look(peer),peer.get("mentor",false),peer.get("city","sf"))
		var wall := Color(profile.background)
		_block(slot,Vector3(0,0,-.49),Vector2(width-.041,.953),wall)
		for j in 3:
			_block(slot,Vector3(.5*width-.092-.068*j,0,-.42),Vector2(.026,.953),wall.lightened(.16))
		var who := _hire(slot,peer,true)
		who.rotation.y = PI
		# Allow headroom for custom ears, hair and horns in a video tile.
		var height := .23
		if profile.model:
			for piece in Config.model(profile.model).parts:
				var joint: String = piece.get("joint","root")
				if joint not in ["head","ear_l","ear_r"]:
					continue
				var size := Kit._vec(piece.size)
				var bounds := Kit._pose(piece,Vector3.ONE)*AABB(-size*.5,size)
				height = maxf(height,bounds.end.y+(.108 if joint!="head" else 0.))
		who.scale = Vector3.ONE*minf(1.64,.374/height)
		who.position.y = .07-1.19*who.scale.x if profile.model else -1.83
		_block(slot,Vector3(0,-.403,.76),Vector2(width,.201),Color("132330"))
		Floor.caption(slot,peer.name,Vector3(0,-.394,.79),.146,width-.32,Color.WHITE)
		if _mode=="call":
			for j in 5:
				_meters.append(_block(slot,Vector3(-.5*width+.089+.033*j,-.4,.79),Vector2(.017,.13),Color("6be6be")))
	var screen := MeshInstance3D.new()
	var face := QuadMesh.new()
	face.size = Vector2(.89,.361)
	screen.mesh = face
	screen.position = DISPLAY
	screen.rotation.x = -.064
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = _feed.get_texture()
	screen.material_override = glass
	_room.add_child(screen)

func _block(parent: Node, at: Vector3, size: Vector2, color: Color) -> MeshInstance3D:
	var block := MeshInstance3D.new()
	var face := QuadMesh.new()
	face.size = size
	block.position = at
	block.mesh = face
	var finish := StandardMaterial3D.new()
	finish.albedo_color = color
	finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	block.material_override = finish
	parent.add_child(block)
	return block

func _process(delta: float) -> void:
	if not _room:
		return
	_time += minf(delta,.12)
	if _mode in ["walk","lunch"]:
		return # The clock drives the break and the walk, including reduced motion.
	MovingParts.update(_room,_time,"meeting" if _mode!="work" else "idle",fposmod(_time/6.,1.))
	if _mode=="meeting":
		_speak()
	else:
		_founder.animate(_time,"idle")
	for i in _meters.size():
		var level := absf(sin(10.*_time+.83*i))
		_meters[i].scale.y = .14+level*smoothstep(-.2,.4,sin(_time*PI/3.))*.84
	for i in _team.size():
		var person := _team[i]
		person.animate(_time,person.get_meta("job","idle"),_mode!="work" or i==_focus)

func _break_phase() -> float:
	var schedule: Dictionary = Config.section("gameplay").schedule
	return (_hour-schedule.lunch_start)*60./schedule.lunch_minutes

func _lunch_clip() -> float:
	# Two bites over the break. The middle of the regular lunch clip is
	# seated, so the approach from the loft desk never plays at the office.
	return .397+.206*fposmod(_break_phase()*2.,1.)

func _animate_break() -> void:
	var phase := _break_phase()
	var scheduled := phase>=0. and phase<1.
	phase = clampf(phase,0.,1.)
	var eating := not _visit or _visit.action=="lunch"
	var pose := _visit.routine if _visit else _routine
	if not _visit:
		pose.sample("lunch",_lunch_clip())
	if _visit:
		_marker.visible = not _visit.path.is_empty()
		if _marker.visible:
			_marker.position = _visit.path[-1]+Vector3.UP*.035
	_founder.transform = Transform3D(Basis.IDENTITY,_room.offset if eating else Vector3.ZERO)
	if pose.away<=0.:
		_founder.transform = _stations[0]
	_founder.pose_day(pose,_room.serve(pose))
	for i in _team.size():
		var person: Colleague = _team[i]
		var place := Plan.lunch_seat(_room.settings,i,_team.size())
		var local := person.transform.affine_inverse()*place if scheduled else Transform3D.IDENTITY
		person.meeting_pose(local,0.,0.,0.,0.,0.)
		person.animate(_time,"idle" if scheduled else person.get_meta("job"),scheduled)
		var cup: Node3D = _room.drinks[i] if i<_room.drinks.size() else null
		if scheduled:
			var sip := smoothstep(.22,.94,sin(phase*10.8+i*2.6)) if cup else 0.
			person.drink(cup,place,sip)
		elif cup:
			cup.transform = place.translated_local(Vector3(.206,.747,-.559))
	MovingParts.update(_room,_time,"lunch" if eating else "idle",phase)
	if _visit:
		_frame()

func _speak() -> void:
	# Two alternating three-second turns. The founder stands and gestures with
	# the existing wrist solver so a replacement avatar participates too.
	var beat := sin(_time*5.3)
	var turn := sin(_time*PI/3.)
	var talk := smoothstep(-.13,.33,turn)
	_routine.breath = sin(_time*2.6)
	_routine.pose = {
		"hand_r":Vector3(.21,1.133+.065*beat,-.354+.036*beat).lerp(Vector3(.07,1.04,-.203),talk),
		"hand_r_rotation":Vector3(0.,22.,-43.),
		"head":Vector3(3.8*beat*talk,-2.9*beat,1.5)
	}
	_founder.pose_day(_routine)
	var other := _team[_focus]
	var at := Transform3D(Basis(Vector3.UP,1.69),_room.meeting+Vector3.RIGHT*.63)
	other.meeting_pose(other.transform.affine_inverse()*at,1.,0.,0.,1.,talk)

func orbit(movement: Vector2) -> void:
	var delta := movement/get_viewport().get_visible_rect().size
	_yaw = clampf(_yaw-1.9*delta.x,-.73,.73)
	_pitch = clampf(_pitch+delta.y,-.21,.39)
	_frame()

func zoom(delta: float) -> void:
	_zoom = clampf(_zoom+delta,.62,1.48)
	_frame()

func next_camera() -> void:
	_angle = 1-_angle
	_yaw = 0.
	_pitch = 0.
	_zoom = 1.
	_frame()

func reset() -> void:
	_angle = 0
	_yaw = 0.
	_pitch = 0.
	_zoom = 1.
	_frame()

func _frame() -> void:
	if not _room:
		return
	var aspect := maxf(.4,get_viewport().get_visible_rect().size.aspect())
	var count := _team.size()
	var center := Vector3(0,1.01,-.12)
	var key := "call" if _feed else _mode
	if _visit and _visit.action=="lunch":
		key = "lunch"
	var shot: Dictionary = Config.section("office").cameras[key]
	var angles: Array = shot.angles if _angle==0 else shot.alternate
	var pan := deg_to_rad(angles[0])
	var tilt := deg_to_rad(angles[1])
	var width := 3.55 if count==0 else (5.42 if count<3 else 7.13)
	var height := 3.08 if count==0 else (3.44 if count==1 else 4.94)
	if key=="work" and _room.venue=="hq" and _angle==0:
		# Center the logo between the team and the HUD unless a pack
		# supplies its own work camera.
		width = 7.45
		height = 5.28
		center.z = -.21
		if angles==Config.defaults("office").cameras.work.angles:
			pan = deg_to_rad(-3.75)
	elif key=="work" and count>=2:
		tilt += .15
		center.z = -.21
	if key=="work" and aspect<.77:
		pan *= .18
		tilt += .18
	if _visit and key=="walk":
		center = _visit.routine.origin+Vector3.UP*.84
		width = 2.4
		height = 3.74
	elif _mode=="lunch" or _visit:
		center = _room.table+Vector3(0,.83,-.16)
		width = 3.91 if count else 2.62
		height = 2.62 if count else 2.15
		if not count:
			center.x -= .72
	elif _feed:
		center = DISPLAY
		width = 1.31
		height = .771
	elif _mode=="meeting":
		center = _room.meeting+Vector3.UP*1.205
		width = 2.47
		height = 1.87
	elif _room.venue in Rules.ROOMS:
		# Preserve the authored shot for stock layouts and follow custom desks.
		var template: Dictionary = Config.defaults("office")[_room.venue]
		if template.desks[count]!=_room.settings.desks[count]:
			var bounds := AABB(_stations[0].origin,Vector3.ZERO)
			for station in _stations:
				bounds = bounds.expand(station.origin)
			center += bounds.get_center()
			width = maxf(width,bounds.size.x+2.35)
			height = maxf(height,bounds.size.z+2.)
	center += Kit._vec(shot.offset)
	camera.fov = 38.
	var distance := .5*_zoom*maxf(width/aspect,height)/tan(deg_to_rad(camera.fov*.5))/float(shot.zoom)
	if _feed:
		pan += clampf(_yaw,-.1,.1)
		tilt += clampf(_pitch,-.16,.33)
	else:
		pan += _yaw
		tilt += _pitch
	var axis := Basis(Vector3.UP,pan)*Basis(Vector3.RIGHT,-tilt)
	camera.transform = Transform3D(axis,center+axis.z*distance)

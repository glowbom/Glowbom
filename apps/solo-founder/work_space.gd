extends Node3D
## A separate world for the founder's team. Simulation time and rewards are
## owned by Company. Resizing, orbiting or pausing only changes the shot.
const Floor := preload("res://work_floor.gd")
const Desk := preload("res://team_desk.gd")
const Founder := preload("res://founder.gd")
const Person := preload("res://teammate.gd")
const Routine := preload("res://routine.gd")
const MovingParts := preload("res://moving_parts.gd")
const OfficeWalk := preload("res://office_walk.gd")
# Four regular colleagues, followed by the three visiting office-hours mentors.
const BODY := [5,8,7,3,9,4,6]
const COLORS := [
	["d49272","171416","47383a","168679","efe4d0"],
	["96563d","291817","68402a","a05332","ddd3ad"],
	["894938","241c22","5b3741","f0bb70","274155"],
	["c88761","151423","433642","476c8d","efd5b1"],
	["cc875f","5f291f","d87d52","274d69","80d5c6"],
	["895235","261723","562f40","78488b","ebdabb"],
	["b57860","454044","e1d5cc","3c5d48","26383e"]
]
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
			var elbow := _bend(shoulder,wrist,Vector3(.37*sign_x,-1.,.41),.285,.252)
			_place(_arms[i*3],shoulder,elbow,.285)
			_place(_arms[i*3+1],elbow,wrist,.254)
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
	visit.enter(day,_stations,_lunch_clip() if _mode=="lunch" else -1.)
	return visit

func configure(venue: String, brand: String, people: Array, mode: String, focus: int, founder: String,
		day := 1, visit: OfficeWalk = null) -> void:
	if _room:
		_room.free()
	_team.clear()
	_meters.clear()
	_stations = []
	_visit = visit
	_marker = null
	_feed = null
	_focus = focus if focus>=0 and focus<people.size() else -1
	_mode = mode if _focus>=0 or mode in ["walk","lunch"] else "work"
	_room = Floor.new()
	_room.venue = venue
	_room.brand = brand
	add_child(_room)
	_founder = Founder.new()
	_founder.name = "Founder"
	_founder.set_meta("name",founder)
	_room.add_child(_founder)
	var remote := venue=="home" or _mode=="call"
	var owner := _station(0 if not remote else 5,"contract",false)
	_place(owner,0,1 if remote else people.size()+1)
	_founder.transform = owner.transform
	_stations.append(owner.transform)
	if remote and people:
		_conference(people)
	elif not remote:
		for i in people.size():
			var member: Dictionary = people[i]
			var job: String = ["hosting","sales","idle","contract"][member.id]
			# Leave a clear sight line past the back workstation's display.
			var rear := i==3 or (i==1 and people.size()==2)
			var desk := _station(5 if rear else member.id+1,job,i==_focus)
			_place(desk,i+1,people.size()+1)
			_stations.append(desk.transform)
			var colleague := _hire(_room,member,false)
			colleague.transform = desk.transform
			colleague.set_meta("job",job)
		if venue=="shared":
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
			_room.shade(_room,Vector3(x,0,2.51),.89,.63)
		_routine.away = 1.
		_routine.rise = 1.
		_routine.weight = 1.
		_routine.origin = _founder.transform.affine_inverse()*Vector3(-.63,0,2.51)
		_routine.yaw = -1.69-_founder.rotation.y
	reset()
	_process(0.)

func _hire(parent: Node, member: Dictionary, visitor: bool) -> Person:
	var person := Colleague.new()
	parent.add_child(person)
	person.name = "Mentor%d"%(member.id-4) if member.id>=4 else "Human%d"%member.id
	person.setup(BODY[member.id],visitor,COLORS[member.id])
	_team.append(person)
	return person

func _station(index: int, job: String, selected: bool) -> Desk:
	var desk := Desk.new()
	_room.add_child(desk)
	desk.setup(index,_desks)
	desk.configure(job,selected)
	_room.shade(desk,Vector3(0,0,-.67),2.85,1.89)
	_room.shade(desk,Vector3.ZERO,1.39,1.3)
	return desk

func _place(desk: Desk, index: int, count: int) -> void:
	# The first two seats face each other. More colleagues close the U.
	if count==1:
		return
	if index==4 or (index==2 and count==3):
		desk.position = Vector3(-.44,0,-2.17)
		desk.rotation.y = PI+.84
		return
	var side := -1. if index%2==0 else 1.
	if index<2:
		desk.position = Vector3(side*1.61,0,.94 if count>2 else .52)
		desk.rotation.y = side*1.16
	else:
		desk.position = Vector3(side*2.59,0,-1.44)
		desk.rotation.y = side*1.95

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
		var wall := Color(["325065","67433a","424575","476461","435e61","57384e","324258"][peer.id])
		_block(slot,Vector3(0,0,-.49),Vector2(width-.041,.953),wall)
		for j in 3:
			_block(slot,Vector3(.5*width-.092-.068*j,0,-.42),Vector2(.026,.953),wall.lightened(.16))
		var who := _hire(slot,peer,true)
		who.rotation.y = PI
		who.scale = Vector3.ONE*1.64
		who.position.y = -1.83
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

func _lunch_clip() -> float:
	# Two bites over the break. The middle of the regular lunch clip is
	# seated, so the approach from the loft desk never plays at the office.
	return .397+.206*fposmod((_hour-12.)*1.5,1.)

func _animate_break() -> void:
	var scheduled := _hour>=12. and _hour<13.+1./3.
	var phase := clampf((_hour-12.)*.75,0.,1.)
	var eating := not _visit or _visit.action=="lunch"
	var pose := _visit.routine if _visit else _routine
	if not _visit:
		pose.sample("lunch",_lunch_clip())
	if _visit:
		_marker.visible = not _visit.path.is_empty()
		if _marker.visible:
			_marker.position = _visit.path[-1]+Vector3.UP*.035
	_founder.transform = Transform3D(Basis.IDENTITY,Floor.OFFSET if eating else Vector3.ZERO)
	if pose.away<=0.:
		_founder.transform = _stations[0]
	_founder.pose_day(pose,_room.serve(pose))
	for i in _team.size():
		var person: Colleague = _team[i]
		var place := Floor.lunch_seat(i,_team.size())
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
	var at := Transform3D(Basis(Vector3.UP,1.69),Vector3(.63,0,2.51))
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
	var pan := -.22 if _angle==0 else .47
	var tilt := .262 if _angle==0 else .58
	var width := 3.55 if count==0 else (5.42 if count<3 else 7.13)
	var height := 3.08 if count==0 else (3.44 if count==1 else 4.94)
	if count>=2:
		tilt += .15
		center.z = -.21
	if aspect<.77:
		pan *= .18
		tilt += .18
	if _visit and _visit.action!="lunch":
		center = _visit.routine.origin+Vector3.UP*.84
		tilt = .64
		pan = -.15
		width = 2.4
		height = 3.74
	elif _mode=="lunch" or _visit:
		center = Floor.TABLE+Vector3(0,.83,-.16)
		width = 3.91 if count else 2.62
		height = 2.62 if count else 2.15
		if not count:
			center.x = -.72
		tilt = .39 if _angle==0 else .6
		pan = .08 if _angle==0 else -.44
	elif _feed:
		center = DISPLAY
		width = 1.31
		height = .771
		pan = -.427 if _angle==0 else .43
		tilt = .13
	elif _mode=="meeting":
		center = Vector3(0,1.205,2.51)
		pan = -.21 if _angle==0 else .49
		tilt = .088
		width = 2.47
		height = 1.87
	camera.fov = 38.
	var distance := .5*_zoom*maxf(width/aspect,height)/tan(deg_to_rad(camera.fov*.5))
	if _feed:
		pan += clampf(_yaw,-.1,.1)
		tilt += clampf(_pitch,-.16,.33)
	else:
		pan += _yaw
		tilt += _pitch
	var axis := Basis(Vector3.UP,pan)*Basis(Vector3.RIGHT,-tilt)
	camera.transform = Transform3D(axis,center+axis.z*distance)

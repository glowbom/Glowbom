extends Node3D
## A full-size coworking space, seen through the monitor or the office camera.
const MovingParts := preload("res://moving_parts.gd")
const Team := preload("res://team.gd")
const Desk := preload("res://team_desk.gd")
const Person := preload("res://teammate.gd")
const ScenePack := preload("res://scene_pack.gd")
const Config := preload("res://custom_config.gd")
signal framed
signal meeting_changed
const MEETING_DURATION := 14.
var meeting_pair: Array = []
var meeting_phase := 0.
var _motion := true
var _visitor: Person
var _routes: Array[Curve3D] = []
var _shadows: Array[Node3D] = []
var _left := 0
var _push := 0.
var camera := Camera3D.new()
var display_only := false:
	set(value):
		if display_only != value:
			end_meeting()
		display_only = value
var room := preload("res://team_room.gd").new()
var _stations := {}
var _people := {}
var _desks := {}
var _desk_resources := Desk.Resources.new()
var _jobs: Array
var _group := -1
var _selected := 0
var _time := 0.
var _yaw := 0.
var _pitch := 0.
var _zoom := 1.
var _logical := Vector2(512,324)
var _top := 0.
var _bottom := 0.
var _mobile := false
var _floor_plan: Array = []
var _aisles: AStarGrid2D
var _extent := Vector2.ZERO
var _film := ShaderMaterial.new()

func _ready() -> void:
	add_child(camera)
	camera.near = .15
	camera.far = 95.
	add_child(room)
	var overlay := CanvasLayer.new()
	overlay.layer = -1
	add_child(overlay)
	var plate := ColorRect.new()
	overlay.add_child(plate)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_film.shader = preload("res://art/film.gdshader")
	plate.material = _film
	set_process(false)

func _station(index: int) -> void:
	var station := Node3D.new()
	add_child(station)
	_stations[index] = station
	station.name = "Station%d"%index
	var desk := Desk.new()
	station.add_child(desk)
	desk.setup(index,_desk_resources)
	_desks[index] = desk
	var person := Person.new()
	station.add_child(person)
	person.setup(index)
	_people[index] = person
	room.shade(station, Vector3(0,0,-.67),2.85,1.89)
	room.shade(station, Vector3.ZERO,1.39,1.3)

func configure(jobs: Array, selected: int, motion: bool) -> void:
	var group := Team.room(selected)
	var changing_room := group != _group
	if changing_room or (display_only and not motion):
		end_meeting()
	_motion = motion
	_jobs = jobs
	_selected = selected
	if changing_room:
		for i in _stations:
			_stations[i].visible = false
		_group = group
		room.set_dusk([0.,.86,.4][_group])
		_yaw = 0.
		_pitch = 0.
		_zoom = 1.
	for i in Team.MEMBERS[_group]:
		if not _stations.has(i):
			_station(i)
		_stations[i].visible = true
		_desks[i].configure(jobs[i],i==selected)
	if changing_room:
		_layout()
	set_process((motion or not meeting_pair.is_empty()) and not display_only)
	animate(0.)
	if display_only:
		frame(Vector2(512,324),0.,0.)

func _process(delta: float) -> void:
	animate(delta)

func animate(delta: float) -> void:
	if _motion:
		_time += minf(delta,.22)
	if not meeting_pair.is_empty():
		meeting_phase = minf(1.,meeting_phase+delta/MEETING_DURATION)
		if is_equal_approx(meeting_phase,1.):
			meeting_phase = 1.
			end_meeting()
			return
		if not _motion and delta>0.:
			# Keep the captions advancing over a single still frame.
			return
		_move_pair(meeting_phase*MEETING_DURATION if _motion else 5.)
	_pose_room(_time)

# A preview never runs the meeting timer or sends completion signals.
func preview(seconds: float, progress: float) -> void:
	if meeting_pair:
		meeting_phase = progress
		_move_pair(progress*MEETING_DURATION)
	_pose_room(seconds)
	get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE

func _pose_room(seconds: float) -> void:
	MovingParts.update(self,seconds,"meeting" if meeting_pair else "idle",meeting_phase)
	for i in Team.MEMBERS[_group]:
		_people[i].animate(seconds,_jobs[i],i==_selected)
	if _visitor:
		_visitor.animate(seconds,"idle",false)
	if not meeting_pair.is_empty():
		_compose()

func frame(logical: Vector2, top: float, bottom: float) -> void:
	_logical = logical
	_top = top
	_bottom = bottom
	_mobile = logical.aspect()<.85
	_layout()
	if not meeting_pair.is_empty():
		_plan_routes()
		animate(0.)
	else:
		_compose()

func _layout() -> void:
	var members: Array = Team.MEMBERS[_group]
	var key := "portrait_offices" if _mobile else "offices"
	var plan: Array = ScenePack.scene()[key][_group]
	if plan!=_floor_plan:
		_floor_plan = plan
		_aisles = null if plan==Config.defaults("scene")[key][_group] else ScenePack.walking_map(plan)
	_extent = Vector2.ZERO
	for k in members.size():
		var station: Node3D = _stations[members[k]]
		station.transform = ScenePack.pose(plan[k])
		if _aisles:
			var point := station.position.abs()
			_extent.x = maxf(_extent.x,2.*(1.37+point.x+point.z*(0. if _mobile else .24)))
			_extent.y = maxf(_extent.y,2.*(1.36+point.z*.68))

func _compose() -> void:
	var pan := 0. if _mobile else -.241
	var tilt := .69 if _mobile else .542
	if not display_only:
		pan += _yaw
		tilt += _pitch
	var focal := _logical.y*.5/tan(deg_to_rad(17.))
	var usable := _logical.y-_top-_bottom
	var width: float = [10.56,8.52,6.66][_group]
	var height: float = [5.01,4.92,3.19][_group]
	if _mobile:
		width = 6.32
		height = [6.4,4.69,2.92][_group]
	width = maxf(width,_extent.x)
	height = maxf(height,_extent.y)
	var distance := focal*maxf(width/_logical.x,height/usable)
	if not display_only:
		distance *= _zoom
	var target := Vector3(0,.77,.4 if _mobile else .058)
	if _push>0.:
		pan = lerpf(pan,-.29 if _group==0 and not _mobile else -.085,_push)
		tilt = lerpf(tilt,.285,_push)
		var close_up := focal*maxf(3.35/_logical.x,2.89/usable)
		distance = lerpf(distance,close_up,_push)
		target = target.lerp(_meeting_point()+Vector3.UP*1.37,_push)
	var axis := Basis(Vector3.UP,pan)*Basis(Vector3.RIGHT,-tilt)
	var offset := (_top-_bottom)*.5
	camera.fov = 34.
	camera.transform = Transform3D(axis,target+axis.z*distance+axis.y*offset*distance/focal)
	var light := camera.unproject_position(camera.position+Vector3(.363,-.341,-1.)*24.)
	_film.set_shader_parameter("source",light/get_viewport().get_visible_rect().size)
	_film.set_shader_parameter("glare",.94 if _group==0 else .26)
	framed.emit()
	if not is_processing():
		get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE

func anchor(index: int) -> Vector2:
	var station: Node3D = _stations[index]
	var head := station.to_global(Vector3(0,1.49,-.065))
	return camera.unproject_position(head)/get_viewport().get_visible_rect().size

func meet(pair: Array) -> void:
	if _group<0 or pair.size()!=2 or pair[0]==pair[1] or (display_only and not _motion):
		return
	var local: Array = Team.MEMBERS[_group]
	for index in pair:
		if not index is int or index<0 or index>=Team.NAMES.size():
			return
	if pair[0] not in local and pair[1] not in local:
		return
	end_meeting()
	meeting_pair = pair.duplicate()
	meeting_phase = 0.
	for index in pair:
		if index not in local:
			_visitor = Person.new()
			add_child(_visitor)
			_visitor.setup(index,true)
		var shade := Node3D.new()
		add_child(shade)
		room.shade(shade,Vector3.ZERO,.91,.66)
		_shadows.append(shade)
	_plan_routes()
	set_process(not display_only)
	animate(0.)
	if not _motion:
		get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE

func end_meeting() -> void:
	if meeting_pair.is_empty():
		return
	for index in meeting_pair:
		if index in Team.MEMBERS[_group]:
			_people[index].meeting_pose(Transform3D.IDENTITY,0.,0.,0.,0.,0.)
	if _visitor:
		_visitor.free()
		_visitor = null
	for shade in _shadows:
		shade.free()
	_shadows.clear()
	_routes.clear()
	meeting_pair = []
	_push = 0.
	set_process(_motion and not display_only)
	animate(0.)
	_compose()
	meeting_changed.emit()

func _speaker(index: int) -> Person:
	return _people[index] if index in Team.MEMBERS[_group] else _visitor

func meeting_anchor(index: int) -> Vector2:
	if index not in meeting_pair:
		return anchor(index) if index in Team.MEMBERS[_group] else Vector2(-1,-1)
	return camera.unproject_position(_speaker(index).meeting_head())/get_viewport().get_visible_rect().size

func _meeting_point() -> Vector3:
	return ScenePack.meeting_point(_group,_mobile)

func _plan_routes() -> void:
	# Keep the script's speaker order independent of their side of the aisle.
	var a: int = meeting_pair[0]
	var b: int = meeting_pair[1]
	var local: Array = Team.MEMBERS[_group]
	if b not in local:
		_left = a if _stations[a].position.x<0. else b
	elif a not in local:
		_left = b if _stations[b].position.x<0. else a
	else:
		_left = a if _stations[a].position.x<_stations[b].position.x else b
	_routes.clear()
	for index in meeting_pair:
		var side := -1. if index==_left else 1.
		var goal := _meeting_point()+Vector3.RIGHT*side*.622
		var points := PackedVector3Array()
		if _aisles:
			# Route around the transformed desktops instead of using the original marks.
			var start: Vector3 = _stations[index].position if index in local else Vector3(side*.61,0.,6.1)
			points.append(start)
			var path := _aisles.get_point_path(ScenePack.cell(start),ScenePack.cell(goal))
			var corners := NavigationServer2D.simplify_path(path,.105)
			for k in range(1,corners.size()-1):
				points.append(Vector3(corners[k].x,0.,corners[k].y))
		elif index not in local:
			# The visitor enters from the foreground, without a second desk.
			var x := side*(.40 if _mobile else .61)
			if not _mobile and _group==0:
				x = -1.45 if side<0 else 1.76
			points.append(Vector3(x,0.,6.1))
			points.append(Vector3(x,0.,goal.z+.83))
		else:
			var station: Node3D = _stations[index]
			var start := station.position
			points.append(start)
			if _mobile:
				var lane := signf(start.x)
				points.append(start+Vector3(-1.03*lane,0.,.89))
				points.append(Vector3(.4*lane,0.,start.z+1.1))
			else:
				# Round the short end of each desk before entering the aisle.
				var exit_side := 1. if index in [0,5,6,9,10] else -1.
				if index==1:
					exit_side = side
				points.append(station.transform*Vector3(exit_side*1.19,0.,.074))
				match index:
					0: points.append(Vector3(-2.21,0.,-.28))
					1: points.append(Vector3(side*.94,0.,-.97))
					2: points.append(Vector3(2.18,0.,-.247))
					3: points.append(Vector3(-3.02,0.,.17))
					4: points.append(Vector3(-1.02,0.,.48))
					5: points.append(Vector3(2.96,0.,.41))
					8: points.append(Vector3(-2.29,0.,.21))
					9: points.append(Vector3(2.41,0.,.14))
		points.append(goal)
		var route := Curve3D.new()
		route.bake_interval = .044
		for j in points.size():
			var handle := Vector3.ZERO
			if j>0 and j<points.size()-1:
				var incoming := points[j]-points[j-1]
				var outgoing := points[j+1]-points[j]
				handle = (incoming+outgoing).normalized()*.26*minf(incoming.length(),outgoing.length())
			route.add_point(points[j],-handle,handle)
		_routes.append(route)

# Four seconds to meet, two three-second turns, and the same way home.
func _move_pair(seconds: float) -> void:
	var elapsed := minf(seconds,MEETING_DURATION-seconds)
	var returning := seconds>MEETING_DURATION*.5
	var chat := smoothstep(3.53,4.18,elapsed)
	_push = smoothstep(1.07,4.15,elapsed)
	for j in 2:
		var index: int = meeting_pair[j]
		var visitor: bool = index not in Team.MEMBERS[_group]
		var side := -1. if index==_left else 1.
		var route := _routes[j]
		var length := route.get_baked_length()
		var duration := clampf(length/1.45,1.13,3.66 if visitor else 2.89)
		var start := 3.66-duration
		var launch := minf(start-.76,.23*j+.06)
		var rise := 1. if visitor else smoothstep(launch,launch+.71,elapsed)
		var u := clampf((elapsed-start)/duration,0.,1.)
		# A short ease at each end and nearly constant walking speed between.
		var d := length*(.73*u+.27*smoothstep(0.,1.,u))
		var pos := route.sample_baked(d)
		var ahead := route.sample_baked(minf(length,d+.21))-route.sample_baked(maxf(0.,d-.21))
		var walk := smoothstep(0.,.22,d)*smoothstep(0.,.22,length-d)
		var yaw := atan2(-ahead.x,-ahead.z)
		if returning:
			yaw += PI
		if not visitor:
			var station: Node3D = _stations[index]
			var turn := smoothstep(launch+.39,start+.11,elapsed)
			yaw = lerp_angle(station.rotation.y,yaw,turn)
		yaw = lerp_angle(yaw,side*1.75,smoothstep(3.39,4.,elapsed))
		var pose := Transform3D(Basis(Vector3.UP,yaw),pos)
		if not visitor:
			pose = _stations[index].transform.affine_inverse()*pose
		var turn_time := seconds-4.-3.*j
		var speak := smoothstep(0.,.41,turn_time)*smoothstep(0.,.41,3.-turn_time)
		var stride := (length*2.-d if returning else d)*5.41
		_speaker(index).meeting_pose(pose,rise,walk,stride,chat,speak)
		_shadows[j].position = pos
		_shadows[j].visible = rise>.54

func pick(point: Vector2) -> int:
	var ray := camera.project_ray_normal(point)
	var origin := camera.project_ray_origin(point)
	var closest := INF
	var selected := -1
	for index in Team.MEMBERS[_group]:
		var inv: Transform3D = _stations[index].global_transform.affine_inverse()
		for bounds in [AABB(Vector3(-.35,.1,-.3),Vector3(.7,1.37,.65)),
				AABB(Vector3(-.94,.52,-1.11),Vector3(1.88,.88,.8))]:
			var hit: Variant = bounds.intersects_ray(inv*origin,inv.basis*ray)
			if hit != null:
				var depth := (inv*origin).distance_squared_to(hit)
				if depth<closest:
					closest = depth
					selected = index
	return selected

func orbit(delta: Vector2) -> void:
	var move := delta/get_viewport().get_visible_rect().size
	_yaw = clampf(_yaw-1.86*move.x,-.54,.73)
	_pitch = clampf(_pitch+move.y,-.19,.37)
	_compose()

func zoom(delta: float) -> void:
	_zoom = clampf(_zoom+delta,.57,1.16)
	_compose()

func reset() -> void:
	_yaw = 0.
	_pitch = 0.
	_zoom = 1.
	_compose()

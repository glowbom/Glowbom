extends Node3D
## A full-size coworking space, seen through the monitor or the office camera.
const Team := preload("res://team.gd")
const Desk := preload("res://team_desk.gd")
const Person := preload("res://teammate.gd")
const FLOOR_PLANS := [
	[[-3.48,-1.44,-.99],[-.12,-1.48,.52],[3.45,-1.19,1.10],
	 [-3.28,1.73,-1.17],[.08,2.12,-.58],[3.37,1.91,1.33]],
	[[-2.43,-1.57,-.88],[2.25,-1.3,.83],[-2.29,1.85,-1.15],[2.42,1.78,1.09]],
	[[-1.67,.24,-.84],[1.67,.2,.91]]
]
signal framed
var camera := Camera3D.new()
var display_only := false
var room := preload("res://team_room.gd").new()
var _stations := {}
var _people := {}
var _desks := {}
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
	station.name = Team.NAMES[index]
	var desk := Desk.new()
	station.add_child(desk)
	desk.setup(index)
	_desks[index] = desk
	var person := Person.new()
	station.add_child(person)
	person.setup(index)
	_people[index] = person
	room.shade(station, Vector3(0,0,-.67),2.85,1.89)
	room.shade(station, Vector3.ZERO,1.39,1.3)

func configure(jobs: Array, selected: int, motion: bool) -> void:
	_jobs = jobs
	_selected = selected
	var group := Team.room(selected)
	if group != _group:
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
	set_process(motion and not display_only)
	animate(0.)
	if display_only:
		frame(Vector2(512,324),0.,0.)

func _process(delta: float) -> void:
	animate(delta)

func animate(delta: float) -> void:
	_time += minf(delta,.22)
	for i in Team.MEMBERS[_group]:
		_people[i].animate(_time,_jobs[i],i==_selected)

func frame(logical: Vector2, top: float, bottom: float) -> void:
	_logical = logical
	_top = top
	_bottom = bottom
	_mobile = logical.aspect()<.85
	var members: Array = Team.MEMBERS[_group]
	for k in members.size():
		var plan: Array = FLOOR_PLANS[_group][k]
		var point := Vector3(plan[0],0,plan[1])
		var angle: float = plan[2]
		if _mobile:
			var side := 1 if k%2 else -1
			point.x = side*1.4
			point.z = (floorf(k/2.)-(members.size()/2.-1.)*.5)*2.66+.31
			angle = side*.71
		var station: Node3D = _stations[members[k]]
		station.position = point
		station.rotation.y = angle
	_compose()

func _compose() -> void:
	var pan := 0. if _mobile else -.241
	var tilt := .69 if _mobile else .542
	if not display_only:
		pan += _yaw
		tilt += _pitch
	var axis := Basis(Vector3.UP,pan)*Basis(Vector3.RIGHT,-tilt)
	var focal := _logical.y*.5/tan(deg_to_rad(17.))
	var usable := _logical.y-_top-_bottom
	var width: float = [10.56,8.52,6.66][_group]
	var height: float = [5.01,4.92,3.19][_group]
	if _mobile:
		width = 5.76
		height = [6.4,4.69,2.92][_group]
	var distance := focal*maxf(width/_logical.x,height/usable)
	if not display_only:
		distance *= _zoom
	var target := Vector3(0,.77,.4 if _mobile else .058)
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

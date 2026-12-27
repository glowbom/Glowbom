extends Node3D
## Action cameras share a physical set. No interaction depends on the frame rate.
const CAMERA := {
	"founder": [Vector3(.36,1.25,-.894),Vector3(0,1.12,-.162),62.],
	"model_preview": [Vector3(.36,1.25,-.894),Vector3(0,1.12,-.162),62.],
	"paper": [Vector3(-1.06,1.87,-.07),Vector3(-.89,.75,-.47),44.],
	"title": [Vector3(-1.24,1.49,1.366),Vector3(-.407,1.134,-.597),38.],
	"office": [Vector3(-.85,1.75,1.87),Vector3(.054,.94,-.63),44.],
	"desk": [Vector3(-1.13,1.308,.64),Vector3(-.16,1.066,-.706),39.],
	"bay": [Vector3(1.648,1.482,1.307),Vector3(-.07,1.117,-.644),41.],
	"build": [Vector3(-.636,1.34,.388),Vector3(-.101,1.06,-.989),38.],
	"pitch": [Vector3(.475,1.291,.045),Vector3(.753,.837,-.793),38.],
	"scale": [Vector3(.944,1.174,.834),Vector3(1.72,.523,-.645),37.],
	"work": [Vector3(-.394,1.292,-.065),Vector3(-.916,.852,-.864),39.],
	"story": [Vector3(.83,1.4,.691),Vector3(-.299,1.179,-.506),37.],
	"lost": [Vector3(-1.19,1.217,.724),Vector3(-.431,1.11,-.393),36.],
	"won": [Vector3(-1.04,1.364,.942),Vector3(-.413,1.216,-.67),39.]
}
const TARGETS := {
	"agents": AABB(Vector3(-.56,.887,-1.166),Vector3(1.12,.462,.194)),
	"build": AABB(Vector3(-1.18,.737,-.63),Vector3(.545,.039,.299)),
	"pitch": AABB(Vector3(.684,.735,-.871),Vector3(.193,.241,.176)),
	"scale": AABB(Vector3(1.613,0,-1.24),Vector3(.546,1.01,.633)),
	"work": AABB(Vector3(-1.144,.733,-1.135),Vector3(.49,.312,.456))
}
const MovingParts := preload("res://moving_parts.gd")
var preview_time := -1.
const Routine := preload("res://routine.gd")
const ScenePack := preload("res://scene_pack.gd")
var _light: Dictionary
var _day_sun: Color
var _routine := Routine.new()
var _activity := "desk"
var _task := "idle"
var _hour := 18.4
var _progress := 0.
var _preview_pose := false

var camera := Camera3D.new()
var person := preload("res://founder.gd").new()
var desk := preload("res://desk.gd").new()
var room := preload("res://apartment.gd").new()
var environment := Environment.new()
var sky := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var film := ShaderMaterial.new()
var shot := "title"
var motion := true
var _lens := Vector3.ZERO
var _focus := Vector3.ZERO
var _fov := 39.
var _yaw := 0.
var _pitch := 0.
var _zoom := 1.
var _time := 0.
var _night := 0.
var _menu := 1.
var _bars := 0.
var _dirty := true
var _snap := true
var feed := SubViewport.new()
var agents := preload("res://agent_office.gd").new()
var visiting := false
var _refresh := 0.

func _ready() -> void:
	_light = ScenePack.scene().lighting.studio
	_day_sun = Color(_light.sun)
	sky.shader = preload("res://art/day_sky.gdshader")
	sky.set_shader_parameter("city",ScenePack.sky_texture())
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = sky
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_32
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(_light.ambient)
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	add_child(camera)
	camera.near = .028
	camera.far = 32.
	camera.current = true
	add_child(sun)
	sun.position = Vector3(.87,1.51,-4.37)
	sun.look_at(Vector3.ZERO)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 7.2
	sun.shadow_bias = .15
	sun.shadow_normal_bias = 1.47
	sun.shadow_opacity = .82
	sun.light_angular_distance = 2.7
	var bounce := DirectionalLight3D.new()
	bounce.position = Vector3(-1.7,2.6,-1.4)
	bounce.light_color = Color("83a7df")
	bounce.light_energy = .24
	add_child(bounce)
	bounce.look_at(Vector3.ZERO)
	add_child(room)
	add_child(desk)
	add_child(person)
	# A second world lets the monitor show the actual agents at their desks.
	feed.own_world_3d = true
	feed.size = Vector2i(512,324)
	feed.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(feed)
	feed.add_child(agents)
	agents.camera.make_current()
	desk.monitor(feed.get_texture())
	var plate := ColorRect.new()
	var post := CanvasLayer.new()
	post.layer = -1
	add_child(post)
	post.add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film.shader = preload("res://art/film.gdshader")
	plate.material = film
	get_viewport().size_changed.connect(reset)
	reset()
	_process(0.0)

func show_agents(open: bool, jobs: Array, index: int) -> void:
	visiting = open
	feed.size = Vector2i(get_viewport().get_visible_rect().size) if open else Vector2i(512,324)
	feed.msaa_3d = Viewport.MSAA_2X if open else Viewport.MSAA_DISABLED
	agents.display_only = not open
	agents.configure(jobs,index,motion)
	feed.render_target_update_mode = SubViewport.UPDATE_ALWAYS if open and motion else SubViewport.UPDATE_ONCE
	room.visible = not open
	person.visible = not open
	desk.visible = not open

func focus(name_: String, sim: RefCounted, animate: bool) -> void:
	motion = animate
	preview_time = -1.
	_routine.workout = sim.week-1
	_task = sim.task.get("id","idle")
	if name_ != shot:
		shot = name_
		reset()
	_dirty = true
	room.progress(sim.capacity,sim.milestones)
	desk.set_progress(sim.customers,sim.product)

func set_day(hour: float, activity: String, progress: float, preview := false) -> void:
	if preview and activity!=_activity:
		reset()
	_preview_pose = preview
	_hour = clampf(hour,0.,24.)
	_activity = activity if activity in ["arrive","sleep","exercise","lunch"] else "desk"
	_progress = clampf(progress,0.,1.)
	_dirty = true

func _lighting() -> void:
	var h := 18.4 if shot in ["title","won"] else (23. if shot=="lost" else _hour)
	_night = 1.-smoothstep(5.42,7.14,h)+smoothstep(18.48,20.79,h)
	var daylight := smoothstep(6.54,10.34,h)*(1.-smoothstep(15.,18.4,h))
	var east := (1.-smoothstep(7.,17.,h))*(1.-_night)
	sun.position = Vector3(.87+2.91*east,1.51+2.38*daylight,-4.37)
	sun.look_at(Vector3.ZERO)
	sun.light_color = Color("ffac67").lerp(_day_sun,daylight).lerp(Color("7294de"),_night)
	sun.light_energy = lerpf(2.17-.36*daylight,.43,_night)*_light.energy
	# A close portrait looks into the light from the monitor. Reduce the
	# sunset key so light skin, fur and other pale materials keep detail.
	if shot in ["founder","model_preview"]:
		sun.light_energy *= .45
	environment.ambient_light_energy = lerpf(.38+.211*daylight,.209,_night)*_light.energy
	sky.set_shader_parameter("evening",_night)
	sky.set_shader_parameter("daylight",daylight)

func _day_shot(aspect: float, at: Vector3, from: Vector3, angle: float) -> void:
	var r := _routine
	var pos := Vector3(-.36,1.7,2.13)
	var subject := r.origin+Vector3.UP*(.945+.11*r.rise)
	var fov := 51.
	var portrait := aspect<.98
	match _activity:
		"sleep","arrive":
			pos = pos.lerp(Vector3(.156,1.61,3.38),r.travel)
			var bedside := Vector3(-1.718,2.572,.78) if portrait else Vector3(-.848,2.327,2.837)
			pos = pos.lerp(bedside,r.recline)
			subject = subject.lerp(Routine.BED+Vector3(0,.618,.166),r.recline)
			fov = lerpf(55.,49.,r.recline)
		"lunch":
			pos = pos.lerp(Vector3(.589,1.736,3.408),r.travel)
			pos = pos.lerp(Vector3(1.894,1.529,3.527),r.close)
			subject = subject.lerp(Routine.CAFE+Vector3(.328,1.037,.02),r.close)
			fov = lerpf(56.,51.,r.close)
		"exercise":
			pos = pos.lerp(Vector3(.449,1.242,3.378),r.travel)
			subject.y = lerpf(subject.y,1.123,r.travel)
			if r.custom_exercise:
				var offset: Vector3 = r.pose.get("hips",Vector3.ZERO)
				var level := 1.22+clampf(offset.y*.48,-.42,.56)*r.weight
				subject.y = lerpf(subject.y,level,r.travel)
				pos.x = lerpf(pos.x,1.37,r.travel*smoothstep(1.9,2.64,r.origin.x))
				if preview_time>=0.:
					subject.y -= .13*r.travel
			fov = 55.+5.*r.travel if r.custom_exercise else 55.
	if portrait:
		fov += (11. if _activity=="exercise" else 8.)*clampf((1.-aspect)*2.,0.,1.)
	if _preview_pose:
		var offset := pos-subject
		var pan := atan2(offset.x,offset.z)+_yaw
		var tilt := clampf(asin(offset.normalized().y)+_pitch,-.45 if r.custom_exercise else .04,1.28)
		var orbit_dir := Vector3(sin(pan)*cos(tilt),sin(tilt),cos(pan)*cos(tilt))
		pos = subject+orbit_dir*offset.length()*_zoom
		pos = pos.clamp(Vector3(-2.71,.18,-1.74),Vector3(3.36,3.04,3.5))
	camera.position = from.lerp(pos,r.frame)
	camera.fov = lerpf(angle,fov,r.frame)
	camera.look_at(at.lerp(subject,r.frame))

func reset() -> void:
	_zoom = 1.
	_yaw = 0.
	_pitch = 0.
	_dirty = true

func orbit(delta: Vector2) -> void:
	var size := get_viewport().get_visible_rect().size
	if shot=="founder":
		_yaw -= delta.x*5.2 / size.x
	else:
		_yaw = clampf(_yaw - delta.x*2.5 / size.x,-.48 if shot == "title" else -.79,.82)
	_pitch = clampf(_pitch + delta.y*1.2 / size.y,-.16,.65)
	_dirty = true

func zoom(delta: float) -> void:
	_zoom = clampf(_zoom+delta,.65,1.26)
	_dirty = true

func item_at(point: Vector2) -> String:
	var origin := camera.project_ray_origin(point)
	var ray := camera.project_ray_normal(point)
	for id in TARGETS:
		if TARGETS[id].intersects_ray(origin,ray) != null:
			return id
	var keys := AABB(Vector3(-.205,.742,-.635),Vector3(.416,.07,.18))
	return "build" if keys.intersects_ray(origin,ray) != null else ""

func _process(delta: float) -> void:
	if visiting:
		return
	if motion and shot in ["office","desk","bay","title","founder"]:
		_refresh += delta
		if _refresh > .18:
			agents.animate(_refresh)
			feed.render_target_update_mode = SubViewport.UPDATE_ONCE
			_refresh = 0.
	if not motion and not _dirty:
		return
	_dirty = false
	if motion:
		_time += minf(.1,delta)
	var blend := 1. if _snap or not motion else 1. - exp(-5.1 * delta)
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var portrait := aspect < .98
	var at: Vector3 = CAMERA[shot][1]
	var from: Vector3 = CAMERA[shot][0]
	var angle: float = CAMERA[shot][2]
	if portrait:
		angle = 53. if shot == "office" else 48.
		if shot == "title":
			from = Vector3(-1.018,1.467,1.347)
			at = Vector3(-.195,1.16,-.434)
			if aspect >= .70:
				at = Vector3(-.38,1.192,-.434)
		elif shot in ["pitch","scale","build","work"]:
			at.y -= .14
		elif shot in ["story","lost","won"]:
			at.y -= .131
	elif shot == "title":
		angle = clampf(64./aspect,36.,53.)
	var offset := from - at
	var drift := .009 * sin(_time*.31)
	var pan := atan2(offset.x,offset.z) + _yaw + drift
	var tilt := clampf(asin(offset.normalized().y)+_pitch,.026,1.03)
	var radius := offset.length()*_zoom
	_lens = _lens.lerp(Vector3(clampf(pan,-1.14,1.14),tilt,radius),blend)
	_focus = _focus.lerp(at,blend)
	_fov = lerpf(_fov,angle,blend)
	camera.fov = _fov
	camera.position = _focus + Vector3(sin(_lens.x)*cos(_lens.y),sin(_lens.y),cos(_lens.x)*cos(_lens.y))*_lens.z
	camera.position.x = clampf(camera.position.x,-2.29,2.55)
	camera.position.y = minf(camera.position.y,2.98)
	camera.position.z = maxf(camera.position.z,-.2)
	camera.look_at(_focus)
	# The lens fits between the founder and monitor even when rotated.
	if shot in ["founder","model_preview"]:
		var around := Vector3(sin(pan)*cos(tilt),sin(tilt),cos(pan)*cos(tilt))
		camera.position = at+around*minf(radius,.836)
		camera.fov = 72. if portrait else 67.
		var framing := at
		if shot=="model_preview":
			if aspect>=1.16:
				framing += around.cross(Vector3.UP)*.20
			else:
				camera.fov = 86.
				framing.y -= .285
		camera.look_at(framing)
	var free_camera := shot in ["office","desk","bay","founder"]
	var active := _activity!="desk" and free_camera
	var seconds := preview_time if preview_time>=0. else _time
	var event := _task if free_camera else (shot if shot in ["build","pitch","work","scale","won","lost"] else "idle")
	if active:
		_routine.sample(_activity,_progress)
		_day_shot(aspect,at,from,angle)
		person.pose_day(_routine)
	else:
		person.animate(seconds,event)
	MovingParts.update(self,seconds,_activity if active else event,_progress)
	_lighting()
	room.set_day(_night,_routine if active else null)
	_menu = lerpf(_menu,1.0 if shot == "title" else 0.0,blend)
	var cutaway := shot in ["pitch","work","build","scale","story","won","lost"]
	_bars = lerpf(_bars,clampf((2.28-aspect)*.16,.0,.08) if cutaway and aspect>1.25 else 0.,blend)
	film.set_shader_parameter("widescreen",_bars)
	var emitter := camera.position + Vector3(.389,.014,-.921)*20.
	var source := camera.unproject_position(emitter)/get_viewport().get_visible_rect().size
	var glare := (1.-_night)*smoothstep(.0,.1,minf(minf(source.x,1.-source.x),minf(source.y,1.-source.y)))
	film.set_shader_parameter("source",source)
	film.set_shader_parameter("glare",glare)
	film.set_shader_parameter("menu",_menu)
	film.set_shader_parameter("portrait",float(aspect<.70))
	film.set_shader_parameter("seconds",_time)
	desk.animate(_time)
	_snap = false

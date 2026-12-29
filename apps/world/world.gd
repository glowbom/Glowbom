extends Node3D

# The same trail and player run in the editor and the browser.
const Backdrop = preload("res://backdrop.gd")
const Town = preload("res://town.gd")
const Walker = preload("res://walker.gd")
const Trail = preload("res://trail.gd")
const START := Trail.START + Vector3.UP * 0.055
const BEARING := -0.106
var trail: Trail
var distance_along := 0.0
var guiding := true
var incline := 0.0
var body := CharacterBody3D.new()
var avatar := Walker.new()
var camera := Camera3D.new()
var town: Town
var sun := DirectionalLight3D.new()
var label := Label.new()
var config: Dictionary
var targets: Array[Vector3] = []
var beacons: Array[Node3D] = []
var visited := 0
var yaw := 0.0
var pitch := 0.054
var elapsed := 0.0
var interval := 0.0
var jumping := false
var web
var revision := 0
var motion := true
var rain: MultiMeshInstance3D
var weathering: ImageTexture

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.036
	noise.fractal_octaves = 6
	noise.seed = 1897
	var texture := noise.get_seamless_image(256, 256)
	texture.generate_mipmaps()
	weathering = ImageTexture.create_from_image(texture)
	if OS.has_feature("web"):
		web = JavaScriptBridge.get_interface("window")
		motion = not web.worldReducedMotion
	else:
		var ui := CanvasLayer.new()
		add_child(ui)
		ui.add_child(label)
		label.position = Vector2(22, 20)
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_outline_color", Color("#182431"))
		label.add_theme_constant_override("outline_size", 6)
	add_child(sun)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 48
	add_child(body)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.78
	collider.shape = capsule
	collider.position.y = 0.9
	body.add_child(collider)
	body.floor_snap_length = 0.32
	body.collision_mask = 3
	add_child(camera)
	camera.fov = 64
	camera.near = 0.14
	camera.far = 2000
	camera.current = true
	if web:
		_load_request()
	else:
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://starter.json"))
		load_world(data.config, {})

func _load_request() -> void:
	var request = JSON.parse_string(web.worldLoad)
	revision = int(request.revision)
	load_world(request.config, request.state if request.state is Dictionary else {})

func load_world(settings: Dictionary, state: Dictionary) -> void:
	if not town or config != settings:
		config = settings.duplicate(true)
		_build_scene()
	_restore_player(state)

func _build_scene() -> void:
	_light()
	if town:
		remove_child(town)
		town.queue_free()
		body.remove_child(avatar)
		avatar.queue_free()
		avatar = Walker.new()
	town = Town.new()
	add_child(town)
	town.build(config)
	trail = town.trail
	var backdrop := Backdrop.new()
	town.add_child(backdrop)
	backdrop.build(config)
	rain = null
	if config.time == "rain" and motion:
		rain = _shower()
		town.add_child(rain)
	targets = town.landmarks()
	beacons.clear()
	for point in targets:
		var beacon := _beacon()
		town.add_child(beacon)
		beacon.position = point
		beacons.append(beacon)
	body.add_child(avatar)
	avatar.build(config)

func _restore_player(state: Dictionary) -> void:
	visited = clampi(int(state.get("visited", 0)), 0, 7)
	_respawn()
	if state.has_all(["x","y","z","yaw"]):
		var saved := Vector3(float(state.x),float(state.y),float(state.z))
		var along := trail.curve.get_closest_offset(saved)
		var on_shore := Rect2(1,247,154,16).has_point(Vector2(saved.x,saved.z))
		on_shore = on_shore or Rect2(10.4,207,15.1,40).has_point(Vector2(saved.x,saved.z))
		on_shore = on_shore or Rect2(105,209,4,38).has_point(Vector2(saved.x,saved.z))
		on_shore = on_shore and absf(saved.y-1.6)<0.15
		if saved.is_finite() and is_finite(float(state.yaw)) and (on_shore or saved.distance_to(trail.at(along)) < 6):
			body.position = saved + Vector3.UP*0.035
			distance_along = along
			yaw = float(state.yaw)
			avatar.rotation.y = yaw
			guiding = state.get("guiding",false) == true
	interval = 0.0

func _light() -> void:
	var evening: bool = config.time == "sunset"
	var mist := Color("#f9bd99" if evening else "#bcd7ee")
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://bay.gdshader")
	sky_material.set_shader_parameter("vapor", weathering)
	sky_material.set_shader_parameter("blue", Color(config.sky))
	sky_material.set_shader_parameter("horizon", mist)
	sky_material.set_shader_parameter("cloud_top", Color("#ffdfaf" if evening else "#fff8e8"))
	sky_material.set_shader_parameter("cloud_base", Color("#a67182" if evening else "#a5b4c9"))
	sky_material.set_shader_parameter("sun_direction", Vector3(-0.79,0.39,0.47).normalized() if evening else Vector3(0.56,0.74,0.38).normalized())
	if config.time == "rain":
		mist = Color("#475065")
		sky_material.set_shader_parameter("blue", Color(config.sky).darkened(0.86))
		sky_material.set_shader_parameter("horizon", mist)
		sky_material.set_shader_parameter("cloud_top", Color("#556275"))
		sky_material.set_shader_parameter("cloud_base", Color("#202634"))
		sky_material.set_shader_parameter("sun_direction", Vector3.DOWN)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#efdcff" if evening else "#c9d5ef")
	env.ambient_light_energy = 0.55 if evening else 0.65
	env.fog_enabled = true
	env.fog_light_color = mist
	env.fog_density = 0.00085
	env.fog_sky_affect = 0.06
	camera.environment = env
	sun.rotation_degrees = Vector3(-23, -59, 0) if evening else Vector3(-48, 56, 0)
	sun.light_color = Color("#ffad76" if evening else "#ffdeac")
	sun.light_energy = 0.58
	if config.time == "rain":
		env.fog_density = 0.0034
		env.ambient_light_color = Color("#91a5c8")
		env.ambient_light_energy = 0.38
		sun.light_color = Color("#879dbd")
		sun.light_energy = 0.15

func _beacon() -> Node3D:
	var beacon := Node3D.new()
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#ffc44a")
	gold.emission_enabled = true
	gold.emission = Color("#f39a0e")
	gold.emission_energy_multiplier = 0.42
	var ring := TorusMesh.new()
	ring.inner_radius = 0.95
	ring.outer_radius = 1.06
	ring.rings = 24
	ring.ring_segments = 6
	ring.material = gold
	var marker := MeshInstance3D.new()
	marker.mesh = ring
	marker.position.y = 0.12
	beacon.add_child(marker)
	var gem := MeshInstance3D.new()
	var stone := BoxMesh.new()
	stone.size = Vector3(0.5, 0.5, 0.5)
	stone.material = gold
	gem.mesh = stone
	gem.rotation = Vector3(0.785, 0.0, 0.62)
	gem.position.y = 1.45
	beacon.add_child(gem)
	return beacon

func _respawn() -> void:
	distance_along = 0.0
	guiding = true
	incline = 0.0
	body.position = START
	body.velocity = Vector3.ZERO
	yaw = BEARING
	pitch = 0.054
	avatar.rotation.y = BEARING

func _unhandled_input(event: InputEvent) -> void:
	if web:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_look(event.relative)
	if event.is_action_pressed("ui_accept"):
		jumping = true
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_respawn()

func _look(pixels: Vector2) -> void:
	if pixels.length_squared() > 0:
		guiding = false
	yaw = wrapf(yaw - pixels.x * 0.005, -PI, PI)
	pitch = clampf(pitch + pixels.y * 0.004, -0.34, 0.96)

func _physics_process(delta: float) -> void:
	if web and revision != int(web.worldRevision):
		_load_request()
	var move := Vector2.ZERO
	var running := false
	var turn := 0.0
	var looking := false
	if web:
		move = Vector2(web.worldX, web.worldZ)
		running = web.worldRun
		if web.worldReset:
			_respawn()
			web.worldReset = false
		if web.worldJump:
			jumping = true
			web.worldJump = false
		looking = web.worldDX != 0 or web.worldDY != 0
		_look(Vector2(web.worldDX, web.worldDY))
		web.worldDX = 0
		web.worldDY = 0
		turn = float(web.worldTurn)
	else:
		move.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		move.y = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		running = Input.is_key_pressed(KEY_SHIFT)
		looking = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		turn = float(Input.is_key_pressed(KEY_Q)) - float(Input.is_key_pressed(KEY_E))
	if turn != 0:
		guiding = false
		yaw += turn * delta * 2.35
	_drive(move, running, delta, looking or turn != 0)
	_follow()
	_progress(delta)

# Holding forward follows the turns. Sideways movement or turning gives control
# back to the player. Facing along the path and walking forward rejoins it.
func _drive(move: Vector2, running: bool, delta: float, steering := false) -> void:
	var direction := Vector3(move.x, 0, move.y).limit_length().rotated(Vector3.UP, yaw)
	if steering or absf(move.x) > 0.2 or move.y > 0.0:
		guiding = false
	elif move.y < -0.01 and motion:
		var bearing := trail.bearing(distance_along)
		var middle := trail.at(distance_along)
		if absf(angle_difference(yaw, bearing)) < 0.23 and middle.distance_to(body.position) < 1.75:
			guiding = true
		if guiding:
			var ahead := trail.at(distance_along + 1.65)
			var tangent := ahead - body.position
			direction = tangent.slide(Vector3.UP).normalized() * minf(-move.y,1)
			var end := trail.length - distance_along
			yaw = lerp_angle(yaw, trail.view_angle(distance_along), 1.0-exp(-8.0*delta))
			if end < 0.3:
				direction = Vector3.ZERO
	var velocity := direction * (8.5 if running else 4.8)
	if guiding and distance_along >= trail.length - 0.4 and motion:
		avatar.rotation.y = lerp_angle(avatar.rotation.y, yaw, minf(delta*8,1))
	elif direction.length_squared() > 0.01:
		avatar.rotation.y = lerp_angle(avatar.rotation.y, atan2(-direction.x, -direction.z), minf(delta * 14, 1))
	velocity.y = body.velocity.y - 19 * delta
	if body.is_on_floor():
		velocity.y = 6.2 if jumping else -0.15
	jumping = false
	body.velocity = velocity
	body.move_and_slide()
	distance_along = trail.curve.get_closest_offset(body.position)
	if body.position.y < -2:
		_respawn()
	avatar.animate(delta, Vector2(body.velocity.x, body.velocity.z).length(), body.is_on_floor())

func _follow() -> void:
	var focus := body.position + Vector3.UP * 1.68
	var slope := (trail.at(distance_along + 3) - trail.at(distance_along - 3)).y / 6.0
	var tilt := clampf(-slope * 0.88, -0.22, 0.46)
	if absf(body.position.z) < 75:
		# Lift the camera above the inner railing when looking across the bay.
		tilt += 0.23 * absf(sin(yaw))
	if body.position.z > 247:
		tilt -= 0.158 * trail.coast_view(distance_along)
	if body.position.x < -81 and body.position.z < -224:
		tilt += 0.135 * trail.ridge_view(body.position.z)
	var crest := smoothstep(trail.length-12,trail.length-0.4,distance_along)
	tilt = lerpf(tilt,0.077,crest)
	incline = lerpf(incline, tilt if guiding and motion else 0.0, 0.12)
	# Open on the bridge above Fort Point and keep both towers in the final view.
	var opening := 1.0-smoothstep(2,20,distance_along) if guiding and motion else 0.0
	# Frame the towers more closely as the trail reaches the edge of the bluff.
	# In portrait, preserve the width of the view across the span.
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var wide := smoothstep(0.55,1.54,aspect)
	var overlook := crest if motion else 0.0
	var portrait := clampf(rad_to_deg(2.0 * atan(0.516 / aspect)),87.0,105.0)
	camera.fov = lerpf(64,lerpf(portrait,44,wide),overlook)
	focus.y += 0.37 * overlook
	var angle := pitch + incline - 0.195*opening
	var arm := 4.95 + 0.65*opening + 2.85*wide*overlook
	var offset := Vector3(0, sin(angle), cos(angle)).rotated(Vector3.UP, yaw) * arm
	var query := PhysicsRayQueryParameters3D.create(focus, focus + offset, 1, [body.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var distance := offset.length()
	if hit:
		distance = maxf(0.12, focus.distance_to(hit.position) - 0.22)
	avatar.visible = distance > 0.84
	camera.position = focus + offset.normalized() * distance
	camera.look_at(focus)
	if rain:
		rain.position = camera.position

func _shower() -> MultiMeshInstance3D:
	var shower := MultiMeshInstance3D.new()
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.instance_count = 1650
	var streak := QuadMesh.new()
	streak.size = Vector2(0.013, 0.19)
	var material := ShaderMaterial.new()
	material.shader = preload("res://rain.gdshader")
	streak.material = material
	drops.mesh = streak
	var rng := RandomNumberGenerator.new()
	rng.seed = 245
	for i in drops.instance_count:
		var start := Vector3(rng.randf_range(-10, 10), rng.randf_range(-5, 8), rng.randf_range(-10, 10))
		drops.set_instance_transform(i, Transform3D(Basis.IDENTITY, start))
	shower.multimesh = drops
	shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shower

func _progress(delta: float) -> void:
	elapsed += delta
	interval -= delta
	var nearest := -1
	var distance := INF
	var angle := 0.0
	var count := 0
	for i in targets.size():
		var offset := targets[i] - body.position
		if offset.length() < 1.85:
			visited |= 1 << i
		beacons[i].visible = not (visited & (1 << i))
		if not beacons[i].visible:
			count += 1
			continue
		if motion:
			beacons[i].rotation.y = elapsed * 1.6
			beacons[i].get_child(1).position.y = 1.45 + sin(elapsed * 2.8) * 0.11
		var remaining := trail.sights[i] - distance_along
		var center := trail.at(distance_along)
		var meters := absf(remaining) + center.distance_to(body.position)
		if meters < distance:
			nearest = i
			distance = meters
			var step := clampf(remaining,-3.2,3.2)
			var to_path := trail.at(distance_along + step) - body.position
			angle = atan2(to_path.x, -to_path.z) + yaw
	if interval > 0:
		return
	interval = 0.14
	var goal := "All sights found"
	if nearest != -1:
		goal = "%s · %d m" % [config.landmarks[nearest], ceili(distance)]
	if web:
		web.worldUpdate(revision, snappedf(body.position.x, 0.01), snappedf(body.position.y, 0.01), snappedf(body.position.z, 0.01), snappedf(yaw, 0.001), visited, count, goal, angle, body.is_on_floor(), guiding)
	else:
		label.text = "%s    %d/3     %s\nWASD to move   Drag to look   Shift to run   Space to jump   R to return" % [config.district, count, goal]

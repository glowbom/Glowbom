extends Node3D

# The same trail and player run in the editor and the browser.
const Backdrop = preload("res://backdrop.gd")
const Town = preload("res://town.gd")
const CityMap = preload("res://city_map.gd")
const DramaMap = preload("res://drama_map.gd")
const Walker = preload("res://walker.gd")
const Animal = preload("res://animal.gd")
const Trail = preload("res://trail.gd")
const Career = preload("res://career.gd")
const Encounters = preload("res://encounters.gd")
const START := Trail.START + Vector3.UP * 0.055
const BEARING := -0.106
var motions := preload("res://motions.gd").new()
var sound := preload("res://audio.gd").new()
var career: Career
var suspended := {}
var encounters: Encounters
var setup: Dictionary
var movement: Dictionary
var drive_speed := 0.0
var slide := Vector3.ZERO
var slowdown := 0.0
var last_tick := 0
var pause_id := 0
var trail: Trail
var distance_along := 0.0
var guiding := true
var viewing := false
var incline := 0.0
var body := CharacterBody3D.new()
var avatar: Walker
var camera := Camera3D.new()
var scenery: Node3D
var town: Town
var waterfront: Node3D
var streets: Trail.Streets
var wharf: Trail.Wharf
var embarcadero: Trail.Embarcadero
var bridge_leg := false
var marker_names: Array = []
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
var jump_in_flight := false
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
	add_child(sound)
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
		if data.config.has("map"):
			# Keep a native project opened with a new walk separate from the
			# original journey, just as browser copies have independent saves.
			save_path = "user://world-map-" + JSON.stringify(data.config.map.path).sha256_text() + ".json"
		load_world(data.config, _native_save())

func _load_request() -> void:
	var request = JSON.parse_string(web.worldLoad)
	revision = int(request.revision)
	load_world(request.config, request.state if request.state is Dictionary else {})

func load_world(settings: Dictionary, state: Dictionary) -> void:
	suspended = {}
	setup = settings.duplicate(true)
	if not setup.has("game"):
		setup.game = {}
	setup.game.merge(JSON.parse_string(FileAccess.get_file_as_string("res://starter.json")).config.game)
	sound.configure(setup.game.get("audio",{}))
	career = Career.new(setup,state.get("career",{}))
	movement = career.rules.movement
	var biped: bool = setup.game.hero.model in ["human", "robot"]
	motions.configure(setup.game.get("motions", []) if motion and biped else [])
	_begin_crossing(state)

func _begin_crossing(state: Dictionary = {}) -> void:
	viewing = false
	var settings := setup.duplicate(true)
	settings.time = career.weather.time
	if encounters:
		remove_child(encounters)
		encounters.queue_free()
	if not scenery or config != settings:
		config = settings
		_build_scene()
	_prepare_route()
	avatar.build(config,career.look)
	encounters = Encounters.new()
	add_child(encounters)
	encounters.build(trail,career.entries,career.reverse,motion)
	_restore_player(state)
	sound.begin(config.time,career.crossing)
	last_tick = 0
	slowdown = maxf(0.0,float(state.get("slowdown",0)))
	_follow()

func _action(command: String, number := 0) -> void:
	if command == "view" and scenery is DramaMap and career.result.is_empty():
		if viewing:
			viewing = false
			_follow()
		elif scenery.frame_view(camera,distance_along):
			viewing = true
			avatar.visible = false
		last_tick = 0
	elif command.begins_with("free:"):
		_explore(command.trim_prefix("free:"))
	elif not suspended.is_empty():
		if command == "resume":
			load_world(setup,suspended)
	elif command == "buy" and career.buy():
		sound.cue("gear")
		avatar.build(config,career.look)
	elif (command.begins_with("next:") and career.advance(command.trim_prefix("next:"))) \
			or (command.begins_with("course:") and career.select_course(command.trim_prefix("course:"))) \
			or (command == "next" and career.advance()) or (command == "replay" and career.retry(number)):
		_begin_crossing()
	interval = 0.0

func _save_state() -> Dictionary:
	return {"x":body.position.x,"y":body.position.y,"z":body.position.z,
		"yaw":yaw,"visited":visited,"guiding":guiding,"career":career.snapshot(),
		"slowdown":slowdown,"bridgeLeg":bridge_leg,"offset":distance_along}

func _explore(place: String) -> void:
	if not career.allowed("both") or not career.result.is_empty() or place not in ["bay","city","view"]:
		return
	var entering := suspended.is_empty()
	if entering:
		suspended = _save_state().duplicate(true)
	var pos := Trail.Streets.FORK if entering else body.position
	# Each pair of endpoints has a continuous route. Project the current
	# position onto the one that includes both this arm and the destination.
	var city := pos.x > 701.5 and pos.x < 800 and pos.z >= 297.5
	var west := pos.x < 696.5
	var journey := "bay"
	if place == "view":
		journey = "full" if city else "both"
	elif place == "city":
		journey = "fullBack" if west else "bayBack"
	elif west:
		journey = "bothBack"
	var leg := not entering and bridge_leg
	career.explore(place,journey)
	if entering:
		_begin_crossing()
	else:
		_prepare_route()
	bridge_leg = leg
	distance_along = trail.locate(pos,bridge_leg)
	if entering:
		body.position = pos+Vector3.UP*0.04
	guiding = true
	if motion:
		yaw = trail.return_angle(distance_along) if career.reverse else trail.bearing(distance_along)
		avatar.rotation.y = yaw
	if streets:
		streets.stream(pos)
	last_tick = 0
	_follow()

func _remove_city() -> void:
	if wharf:
		for segment in [wharf,embarcadero]:
			remove_child(segment)
			segment.queue_free()
		wharf = null
		embarcadero = null
	if streets:
		for part in [streets, waterfront]:
			remove_child(part)
			part.queue_free()
		streets = null
		waterfront = null

func _build_scene() -> void:
	_light()
	_remove_city()
	if scenery:
		remove_child(scenery)
		scenery.queue_free()
		town = null
		body.remove_child(avatar)
		avatar.queue_free()
	# All heroes share the same collision capsule and route clearance.
	avatar = Animal.new() if config.game.hero.model in ["cat","dragon"] else Walker.new()
	if career.custom_map:
		trail = Trail.new("custom",career.reverse,config.map.path)
		var city_map := DramaMap.new() if DramaMap.matches(config.map) else CityMap.new()
		add_child(city_map)
		city_map.build(config,trail.curve)
		scenery = city_map
	else:
		town = Town.new()
		add_child(town)
		town.build(config)
		var backdrop := Backdrop.new()
		town.add_child(backdrop)
		backdrop.build(config)
		scenery = town
	rain = null
	if config.time == "rain" and motion:
		rain = _shower()
		scenery.add_child(rain)
	beacons.clear()
	body.add_child(avatar)

func _prepare_route() -> void:
	# Bridge-only races omit the city. Prepare the waterfront before the
	# clock starts and let each block cull its detail beyond viewing range.
	if career.custom_map:
		trail.place_markers(career.reverse)
	elif career.route == "bridge":
		_remove_city()
		trail = town.trail
	else:
		if not streets:
			waterfront = Trail.Waterfront.new()
			add_child(waterfront)
			waterfront.build(config)
			streets = Trail.Streets.new()
			add_child(streets)
			streets.build(config)
		if not wharf:
			wharf = Trail.Wharf.new()
			add_child(wharf)
			wharf.build(config)
			embarcadero = Trail.Embarcadero.new()
			add_child(embarcadero)
			embarcadero.build(config)
		trail = Trail.new(career.route,career.reverse)
	targets = trail.targets
	marker_names = config.landmarks
	if town:
		town.gate.disabled = streets != null
		marker_names = marker_names + career.rules.routes.landmarks + career.rules.routes.bayLandmarks
	for beacon in beacons:
		beacon.queue_free()
	beacons.clear()
	if career.destination != "":
		targets = []
		return
	for point in targets:
		var beacon := _beacon()
		scenery.add_child(beacon)
		beacon.position = point
		beacons.append(beacon)

func _restore_player(state: Dictionary) -> void:
	visited = clampi(int(state.get("visited", 0)), 0, (1 << targets.size()) - 1)
	_respawn()
	if state.has_all(["x","y","z","yaw"]):
		var saved := Vector3(float(state.x),float(state.y),float(state.z))
		var leg: bool = state.get("bridgeLeg",bridge_leg) == true
		var previous := clampf(float(state.get("offset",-1)),-1,trail.length)
		var along := trail.locate(saved, leg, previous)
		var on_shore := Rect2(1,247,154,16).has_point(Vector2(saved.x,saved.z))
		on_shore = on_shore or Rect2(10.4,207,15.1,40).has_point(Vector2(saved.x,saved.z))
		on_shore = on_shore or Rect2(105,209,4,38).has_point(Vector2(saved.x,saved.z))
		on_shore = on_shore and absf(saved.y-1.6)<0.15
		var can_resume := on_shore or saved.distance_to(trail.at(along)) < 6
		if career.custom_map:
			can_resume = saved.distance_to(trail.at(along)) < config.map.width*0.5 + 0.2
		if saved.is_finite() and is_finite(float(state.yaw)) and can_resume:
			body.position = saved + Vector3.UP*0.035
			bridge_leg = leg
			distance_along = along
			yaw = float(state.yaw)
			avatar.rotation.y = yaw
			guiding = state.get("guiding",false) == true
	if streets:
		streets.stream(body.position)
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
	motions.reset()
	bridge_leg = not career.custom_map and (career.route == "bridge" or (trail.split_at > 0 and career.reverse))
	distance_along = trail.length if career.reverse else 0.0
	if career.destination != "":
		bridge_leg = false
		distance_along = trail.locate(Trail.Streets.FORK,false)
	guiding = true
	incline = 0.0
	jumping = false
	jump_in_flight = false
	body.position = trail.at(distance_along) + Vector3.UP * 0.055
	body.velocity = Vector3.ZERO
	drive_speed = 0.0
	slide = Vector3.ZERO
	yaw = trail.return_angle(distance_along) if career.reverse else trail.bearing(distance_along)
	if not career.custom_map and career.route == "bridge" and not career.reverse:
		yaw = BEARING
	if wharf and motion and body.position.distance_to(Trail.Embarcadero.BAY) < 1:
		yaw = Trail.Embarcadero.VIEW_ANGLE
	pitch = 0.054
	avatar.rotation.y = yaw

func _approaching_hands() -> bool:
	return career.course in ["cityBack","waterfront"] or (trail.split_at > 0 and bridge_leg == career.reverse)

func _unhandled_input(event: InputEvent) -> void:
	if web:
		return
	if event is InputEventKey and event.pressed and not event.echo and career.result.is_empty():
		if event.keycode == KEY_V:
			_action("view")
		if event.keycode == KEY_F and career.allowed("both"):
			_action("free:bay" if suspended.is_empty() else "resume")
		elif not suspended.is_empty() and event.keycode in [KEY_1,KEY_2,KEY_3]:
			_action("free:"+["bay","city","view"][event.keycode-KEY_1])
	if not career.result.is_empty():
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_B: _action("buy")
				KEY_ENTER: _action("next:"+career.suggested())
				KEY_R: _action("replay",career.crossing)
				KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
					_action("next:"+Career.COURSES[event.keycode-KEY_1])
				KEY_0: _action("next:waterfrontBack")
				KEY_MINUS: _action("next:both")
				KEY_EQUAL: _action("next:bothBack")
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_look(event.relative)
	if event.is_action_pressed("ui_accept"):
		jumping = true
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		viewing = false
		_respawn()

func _look(pixels: Vector2) -> void:
	if viewing:
		camera.rotation.y -= pixels.x*0.003
		camera.rotation.x = clampf(camera.rotation.x-pixels.y*0.003,-1.35,1.35)
		return
	if pixels.length_squared() > 0:
		guiding = false
	yaw = wrapf(yaw - pixels.x * 0.005 * movement.turnSpeed, -PI, PI)
	pitch = clampf(pitch + pixels.y * 0.004, -0.34, 0.96)

func _physics_process(delta: float) -> void:
	if web and revision != int(web.worldRevision):
		_load_request()
	if web and pause_id != int(web.worldPauseID):
		last_tick = 0
		drive_speed = 0.0
		# The dialog can open between HUD updates, especially on a fast run.
		# Save the exact position and time we are about to suspend.
		interval = 0
		pause_id = int(web.worldPauseID)
	if web and web.worldAction != "":
		var command: String = web.worldAction
		web.worldAction = ""
		_action(command,int(web.worldReplay))
	if not career.result.is_empty() or (web and web.worldPaused):
		last_tick = 0
		if interval <= 0:
			_progress(0)
		# Settle the stride at the finish and let View trail keep its camera.
		if not career.result.is_empty():
			if web and not web.worldPaused:
				_look(Vector2(web.worldDX,web.worldDY))
				web.worldDX = 0
				web.worldDY = 0
				yaw += float(web.worldTurn)*delta*2.35*movement.turnSpeed
			if not web or not web.worldPaused:
				avatar.animate(delta,0,true)
				var action := motions.trigger
				motions.advance(avatar, delta, "")
				if action != motions.trigger:
					interval = 0
			if wharf and motion and guiding and body.position.distance_to(Trail.Embarcadero.BAY) < 1.4:
				avatar.rotation.y = lerp_angle(avatar.rotation.y,Trail.Embarcadero.VIEW_ANGLE,1.0-exp(-6.0*delta))
			_follow()
		return
	var move := Vector2.ZERO
	var running := false
	var turn := 0.0
	var looking := false
	if web:
		move = Vector2(web.worldX, web.worldZ)
		running = web.worldRun
		if web.worldReset:
			viewing = false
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
	if viewing:
		if move.is_zero_approx() and not jumping:
			camera.rotation.y += turn*delta*1.55
			last_tick = 0
			if interval <= 0:
				_progress(0)
			return
		viewing = false
		interval = 0
	if turn != 0:
		guiding = false
		yaw += turn * delta * 2.35 * movement.turnSpeed
	# Use elapsed play time even if a slower device drops physics frames.
	var now := Time.get_ticks_usec()
	var seconds := (now-last_tick) / 1000000.0 if last_tick else delta
	last_tick = now
	_drive(move, running, delta, looking or turn != 0, seconds)
	_follow()
	_progress(delta)

# Ramp only speed, so the guide can still follow tight turns. Durations
# cover the full sprint range. A partial stick movement takes less time.
func _pace(direction: Vector3, speed: float, delta: float, arrived: bool) -> Vector3:
	var desired := direction*speed
	if movement.acceleration == 0 and movement.braking == 0:
		return desired
	var target := desired.length()
	var seconds: float = movement.acceleration if target > drive_speed else movement.braking
	if arrived or seconds == 0:
		drive_speed = target
		return desired
	var full := minf(20.0,(career.rules.runSpeed + career.extra_speed)*career.weather.speed)
	drive_speed = move_toward(drive_speed,target,full*delta/seconds)
	if target == 0:
		return slide.normalized()*drive_speed
	# Respect forced slowdowns at the handprints and during encounters.
	drive_speed = minf(drive_speed,speed)
	return desired.normalized()*drive_speed

# Holding forward follows the turns. Sideways movement or turning gives control
# back to the player. Facing along the path and walking forward rejoins it.
func _drive(move: Vector2, running: bool, delta: float, steering := false, seconds := -1.0) -> void:
	if not career.result.is_empty():
		return
	if career.destination == "" and (career.clock > 0 or jumping or move.length_squared() > 0.0001):
		career.clock += delta if seconds < 0 else seconds
	var direction := Vector3(move.x, 0, move.y).limit_length().rotated(Vector3.UP, yaw)
	var arrived := false
	if steering or absf(move.x) > 0.2 or move.y > 0.0:
		guiding = false
	elif move.y < -0.01 and motion:
		var bearing := trail.return_angle(distance_along) if career.reverse else trail.bearing(distance_along)
		var middle := trail.at(distance_along)
		if absf(angle_difference(yaw, bearing)) < 0.23 and middle.distance_to(body.position) < 1.75:
			guiding = true
		if guiding:
			var ahead := trail.at(distance_along + (-1.65 if career.reverse else 1.65))
			# Follow the approach right to the palms before looking ahead
			# along the other leg. Otherwise the guide cuts across the U-turn.
			var reaching := _approaching_hands() and body.position.distance_to(Trail.HANDS) < 3.5
			if reaching:
				ahead = Trail.HANDS
			var tangent := ahead - body.position
			direction = tangent.slide(Vector3.UP).normalized() * minf(-move.y,1)
			var end := distance_along if career.reverse else trail.length - distance_along
			var target_yaw := bearing if career.reverse else trail.view_angle(distance_along)
			if career.reverse and career.route == "city":
				target_yaw = trail.toward_fort(bearing,middle)
			elif career.reverse and career.route in ["bay","waterfront","both"] and not bridge_leg:
				target_yaw = trail.shore_angle(bearing,middle,career.route != "bay")
			if reaching:
				target_yaw = 0
			yaw = lerp_angle(yaw,target_yaw,1.0-exp(-8.0*delta*movement.turnSpeed))
			if career.custom_map:
				# The end projects onto itself even if a runner slides past the
				# line. Follow its actual position until we are directly over it.
				end = maxf(end,tangent.slide(Vector3.UP).length())
			if (reaching and body.position.distance_to(Trail.HANDS)<0.11) or (not reaching and end<0.3):
				direction = Vector3.ZERO
				arrived = true
	var speed := career.speed(running,direction.length_squared()>0,delta)
	var palm_gap := body.position.distance_to(Trail.HANDS)
	if guiding and _approaching_hands() and palm_gap < 3.5:
		speed = minf(speed,1.25+1.2*palm_gap*palm_gap)
	if slowdown > 0:
		speed *= 0.54
		slowdown = maxf(0,slowdown-delta)
	# A wet surface preserves momentum through turns and after releasing the pad.
	# Course guidance helps with tight corners without eliminating the slide.
	var desired := _pace(direction,speed,delta,arrived)
	if career.grip < 1 and not (career.custom_map and arrived):
		var drag := (1.0-career.grip) * (0.095 if guiding and direction != Vector3.ZERO else 0.32)
		slide = slide.lerp(desired,1.0-exp(-delta/drag))
		if slide.length_squared() < 0.0004:
			slide = Vector3.ZERO
	else:
		slide = desired
	var velocity := slide
	if guiding and not career.reverse and distance_along >= trail.length - 0.4 and motion:
		avatar.rotation.y = lerp_angle(avatar.rotation.y, yaw, minf(delta*8*movement.turnSpeed,1))
	elif direction.length_squared() > 0.01:
		avatar.rotation.y = lerp_angle(avatar.rotation.y, atan2(-direction.x, -direction.z), minf(delta * 14 * movement.turnSpeed, 1))
	velocity.y = body.velocity.y - movement.gravity * delta
	var grounded := body.is_on_floor()
	if grounded:
		if jumping:
			sound.cue("jump")
		# Scale takeoff speed to hold the same height at different gravities.
		velocity.y = 6.2 * sqrt(movement.jumpHeight * movement.gravity / 19.0) if jumping else -0.15
		if jumping:
			jump_in_flight = true
			motions.takeoff(2.0 * velocity.y / movement.gravity)
	jumping = false
	body.velocity = velocity
	body.move_and_slide()
	if streets:
		streets.stream(body.position)
	distance_along = trail.locate(body.position,bridge_leg,distance_along)
	var recovery_height := trail.at(distance_along).y-3.0 if career.custom_map else -2.0
	if body.position.y < recovery_height:
		_respawn()
	if career.clock > 0 and not career.entries.is_empty():
		var index := encounters.update_run(delta,body.position,distance_along,career.clock,career.hit)
		if index >= 0:
			var cost := career.collect(index)
			sound.obstacle(career.entries[index].type)
			slowdown = minf(cost,0.8)
			if web:
				web.worldPenalty(revision,career.entries[index].name,cost)
			interval = 0
	var phase := avatar.phase
	var pace := Vector2(body.velocity.x, body.velocity.z).length()
	avatar.animate(delta, pace, body.is_on_floor())
	if body.is_on_floor():
		if not grounded:
			if jump_in_flight or velocity.y < -3.5:
				motions.event("land")
			if velocity.y < -3.5:
				sound.cue("land")
		else:
			sound.stride(phase,avatar.phase,pace)
		jump_in_flight = false
	var gait := "idle" if pace < 0.1 else ("run" if running else "walk")
	motions.advance(avatar, delta, gait if body.is_on_floor() else "")
	if motion and career.route != "bridge" and palm_gap < 1.95 and body.is_on_floor():
		avatar.touch_sign(1.0-smoothstep(0.19,1.95,palm_gap))

func _follow() -> void:
	var focus := body.position + Vector3.UP * (1.30 if avatar is Animal else 1.68)
	var slope := (trail.at(distance_along + 3) - trail.at(distance_along - 3)).y / 6.0
	var tilt := clampf(slope * (0.88 if career.reverse else -0.88), -0.22, 0.46)
	if career.custom_map:
		# Follow the slope in either direction without SF-specific camera cuts.
		incline = lerpf(incline,tilt if guiding and motion else 0.0,0.12)
		camera.fov = 64
		_position_camera(focus,pitch+incline,4.95)
		return
	if absf(body.position.z) < 75:
		# Lift the camera above the inner railing when looking across the bay.
		tilt += 0.23 * absf(sin(yaw))
	if not career.reverse or career.course == "cityBack":
		tilt -= 0.158 * trail.coast_view(distance_along)
	if not career.reverse and body.position.x < -81 and body.position.z < -224:
		tilt += 0.135 * trail.ridge_view(body.position.z)
	if wharf:
		tilt += 0.23*(1.0-smoothstep(3,11,body.position.distance_to(Trail.Wharf.PIER)))
	var crest := 0.0 if career.reverse or not bridge_leg else smoothstep(trail.length-12,trail.length-0.4,distance_along)
	tilt = lerpf(tilt,0.077,crest)
	incline = lerpf(incline, tilt if guiding and motion else 0.0, 0.12)
	# Open on the bridge above Fort Point and keep both towers in the final view.
	var opening := 1.0-smoothstep(2,20,distance_along) if guiding and motion and career.course == "bridge" else 0.0
	# Frame the towers more closely as the trail reaches the edge of the bluff.
	# In portrait, preserve the width of the view across the span.
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var wide := smoothstep(0.55,1.54,aspect)
	var overlook := crest if motion else 0.0
	var portrait := clampf(rad_to_deg(2.0 * atan(0.516 / aspect)),87.0,105.0)
	camera.fov = lerpf(64,lerpf(portrait,44,wide),overlook)
	# Fit the call box and the California Street sign in portrait too.
	if guiding and motion and career.course in ["cityBack","full","bay"]:
		var corner := (1.0-wide)*(1.0-smoothstep(0,12,body.position.distance_to(Trail.Streets.POINTS.back())))
		camera.fov += 10*corner
		focus.x -= 0.41*corner
	var bay := 0.0
	if guiding and motion and wharf:
		bay = 1.0-smoothstep(2,24,body.position.distance_to(Trail.Embarcadero.BAY))
		camera.fov += (19.0-39.0*wide)*bay
		focus.y += 0.24*bay
	focus.y += 0.37 * overlook
	var angle := pitch + incline - 0.195*opening
	var arm := 4.95 + 0.65*opening + 2.85*wide*overlook + 0.86*wide*bay
	_position_camera(focus,angle,arm)

func _position_camera(focus: Vector3, angle: float, arm: float) -> void:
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
	if career.route in ["waterfront","both"] and career.mason == 0 and career.clock > 0 \
			and body.position.distance_to(Trail.Streets.FORK) < 3.2:
		# A split saved on this frame must not round past elapsed time.
		career.mason = minf(career.clock,snappedf(career.clock,0.01))
		sound.cue("split")
		interval = 0
	var nearest := -1
	var distance := INF
	var angle := 0.0
	var count := 0
	var prior_markers := visited
	if career.destination != "" and trail.split_at > 0 and body.position.distance_to(Trail.HANDS) < 0.2:
		bridge_leg = not career.reverse
	for i in targets.size():
		var offset := targets[i] - body.position
		var near_hands := not career.custom_map and targets[i] == Trail.HANDS and guiding and motion
		var remaining := trail.sights[i] - distance_along
		var on_leg := not career.custom_map or absf(remaining) < 2.4
		if on_leg and offset.length() < (0.18 if near_hands else 1.85):
			if not (visited & (1 << i)) and career.clock > 0 and career.result.is_empty():
				var checkpoint := trail.split_at > 0 and targets[i] == Trail.HANDS
				sound.cue("split" if checkpoint else "marker")
				motions.event("marker")
			visited |= 1 << i
			if trail.split_at > 0 and targets[i] == Trail.HANDS:
				bridge_leg = not career.reverse
				if career.split == 0 and career.clock > 0:
					career.split = minf(career.clock,snappedf(career.clock,0.01))
					interval = 0
		var collected := (visited & (1 << i)) != 0
		beacons[i].visible = not viewing and not collected
		if collected:
			count += 1
			continue
		if motion:
			beacons[i].rotation.y = elapsed * 1.6
			beacons[i].get_child(1).position.y = 1.45 + sin(elapsed * 2.8) * 0.11
		var center := trail.at(distance_along)
		var meters := absf(remaining) + center.distance_to(body.position)
		if meters < distance:
			nearest = i
			distance = meters
			var step := clampf(remaining,-3.2,3.2)
			var to_path := trail.at(distance_along + step) - body.position
			angle = atan2(to_path.x, -to_path.z) + yaw
	# On the return trip the last marker is at the fence. The runner must
	# still round the hairpin and cross the original starting line.
	if count == targets.size() and career.result.is_empty():
		var end := 0.0 if career.reverse else trail.length
		var offset := end - distance_along
		var finish := trail.at(end)
		distance = absf(offset) + trail.at(distance_along).distance_to(body.position)
		if career.clock > 0 and body.is_on_floor() and absf(offset) < 0.38 and finish.distance_to(body.position) < 1.4:
			career.finish()
			motions.finish(career.result.title != "")
			# Some finishes are on the marker itself. Let the pickup ring first.
			sound.award(career.result,0.38 if visited != prior_markers else 0.0)
			interval = 0
		else:
			var heading := trail.at(distance_along + clampf(offset,-3.2,3.2)) - body.position
			angle = atan2(heading.x, -heading.z) + yaw
	if interval > 0:
		return
	interval = 0.1
	var goal := "Crossing complete"
	if nearest != -1:
		goal = "%s · %d m" % [marker_names[trail.names[nearest]], ceili(distance)]
	elif career.destination != "":
		var index: int = {"view":2,"city":5,"bay":9}[career.destination]
		goal = "%s · %d m" % [marker_names[index],ceili(distance)]
	elif career.course in ["bay","waterfrontBack","bothBack"] and career.result.is_empty():
		goal = "%s · %d m" % [marker_names[9],ceili(distance)]
	elif career.result.is_empty():
		goal = "Finish · %d m" % ceili(distance)
	if web:
		web.worldUpdate(revision, snappedf(body.position.x, 0.01), snappedf(body.position.y, 0.01),
			snappedf(body.position.z, 0.01), snappedf(yaw, 0.001), visited, count, goal, angle,
			body.is_on_floor(), guiding, JSON.stringify(career.display()), slowdown,bridge_leg,distance_along,
			motions.trigger, motions.clip.get("name", ""),
			scenery.view_name(distance_along) if scenery is DramaMap else "", viewing)
	else:
		_native_update(count,goal)

var save_path := "user://world-running-v1.json"

func _native_save() -> Dictionary:
	if DisplayServer.get_name() != "headless" and FileAccess.file_exists(save_path):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(save_path))
		if saved is Dictionary:
			return saved
	return {}

func _native_update(count: int, goal: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if career.destination != "":
		label.text = "Free Run    %s\n1 Bay Bridge   2 California   3 Battery Spencer   F Resume race" % goal
		return
	var result := career.result
	label.text = "%s    Crossing %d    %d/%d    %.1fs    %s" % [
		config.district,career.crossing,count,targets.size(),career.clock,goal]
	if result.is_empty():
		label.text += "\nWASD to move   Drag to look   Shift to run   Space to jump   R to return"
		if career.allowed("both"):
			label.text += "\nF Free Run"
	else:
		label.text += "\n%s   Best %.2fs   +%d points   %s" % [
			result.medal.capitalize(),result.best,result.earned,career.title]
		if result.purchased != "":
			label.text += "\nEquipped " + result.purchased
		elif career.owned < career.rules.upgrades.size():
			var item: Dictionary = career.rules.upgrades[career.owned]
			label.text += "\n%d points   B to buy %s for %d" % [career.points,item.name,item.price]
		label.text += "\nEnter to continue   R to replay"
		if career.allowed("city"):
			label.text += "\n1 Bridge   2 Return   3 To California   4 To Fort Point"
		if career.allowed("full"):
			label.text += "\n5 Full run   6 Full return"
		if career.allowed("bay"):
			label.text += "\n7 City to Bay   8 Bay to City"
		if career.allowed("waterfront"):
			label.text += "\n9 Waterfront   0 Waterfront return"
		if career.allowed("both"):
			label.text += "\n- Bridge to Bridge   = Bridge to Bridge return"
		if career.mason > 0:
			label.text += "\nFort Mason split %.2fs" % career.mason
		if career.split > 0:
			label.text += "\nFort Point split %.2fs" % career.split
	if body.is_on_floor() or not result.is_empty():
		var file := FileAccess.open(save_path,FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(_save_state()))

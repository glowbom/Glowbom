extends SubViewport
## A still 3D set shared by admission photographs and the Demo Day rehearsal.
const Founder := preload("res://founder.gd")
const Routine := preload("res://routine.gd")
const UiSkin := preload("res://ui_skin.gd")
const Config := preload("res://custom_config.gd")
const Kit := preload("res://model_kit.gd")
const Badge := preload("res://program_badge.gd")

func prepare(settings: Dictionary, frame: Dictionary, resolution: Vector2i, thumbnail := false) -> Camera3D:
	own_world_3d = true
	size = resolution
	msaa_3d = Viewport.MSAA_2X if thumbnail else Viewport.MSAA_4X
	render_target_update_mode = UPDATE_ONCE
	var light: Dictionary = settings.lighting
	var camera := Camera3D.new()
	camera.position = Kit._vec(frame.camera)
	camera.fov = frame.fov
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color(light.ambient)
	camera.environment.ambient_light_energy = light.fill
	add_child(camera)
	camera.current = true
	_light(Kit._vec(light.direction),Color(light.key),light.energy,true)
	_light(Kit._vec(light.rim_direction),Color(light.rim),light.rim_energy,false)
	for part in settings.props:
		var prop := MeshInstance3D.new()
		prop.mesh = Kit._mesh(part)
		prop.material_override = Kit._finish(part)
		prop.transform = Kit._pose(part,Kit._vec(part.size))
		add_child(prop)
	return camera

func backdrop(texture: Texture2D) -> void:
	# A distant plane with a centred crop works with the off-axis Demo Day lens.
	var camera := get_camera_3d()
	var top := camera.project_position(Vector2.ZERO,36.)
	var bottom := camera.project_position(Vector2(size),36.)
	var plane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(Vector2(size).aspect(),1.)*(top.y-bottom.y)*1.001
	var crop := quad.size.aspect()/texture.get_size().aspect()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = texture
	material.uv1_scale = Vector3(minf(1.,crop),minf(1.,1./crop),1.)
	material.uv1_offset = (Vector3.ONE-material.uv1_scale)*.5
	plane.mesh = quad
	plane.material_override = material
	plane.position = top.lerp(bottom,.5)
	plane.position.x += camera.frustum_offset.x*36./camera.near
	plane.name = "Backdrop"
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)

func _light(direction: Vector3, tint: Color, energy: float, shadows: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = tint
	sun.light_energy = energy
	sun.light_specular = .48
	sun.shadow_enabled = shadows
	sun.shadow_opacity = .76
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 14.
	add_child(sun)
	sun.look_at(-direction)

func block(pos: Vector3, dimensions: Vector3, tint: Color, glow := false) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	mesh.size = dimensions
	part.mesh = mesh
	part.position = pos
	add_child(part)

func founder(founder_name: String, frame: Dictionary, offset := 0.) -> void:
	var owner := Founder.new()
	owner.name = "Founder"
	owner.set_meta("name",founder_name)
	add_child(owner)
	owner._seat.visible = false
	var r := Routine.new()
	r.away = 1.
	r.rise = 1.
	r.weight = 1.
	r.yaw = PI+deg_to_rad(frame.yaw)
	r.origin = Kit._vec(frame.founder)+Vector3.RIGHT*offset
	for joint in frame.pose:
		if frame.pose[joint]:
			r.pose[joint] = Kit._vec(frame.pose[joint])
	owner.pose_day(r)

func plaque(center: Vector3, dimensions: Vector2, settings: Dictionary, accent: Color) -> void:
	var face := Vector3(dimensions.x,dimensions.y,.08)
	block(center,face+Vector3(.024,.024,.037),Color(settings.trim))
	block(center+Vector3.BACK*.028,face,Color(settings.sign).lerp(accent,.085))

func lettering(copy: String, center: Vector3, bounds: Vector2, color: Color, display := true) -> void:
	var sign := Label3D.new()
	sign.name = "Sign" if display else "Subtitle"
	sign.text = copy
	sign.font = UiSkin.current().display if display else UiSkin.current().body
	sign.font_size = 120
	sign.outline_size = 0
	sign.modulate = color
	var width := sign.font.get_string_size(sign.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sign.font_size).x
	sign.pixel_size = minf(bounds.y/sign.font.get_height(sign.font_size),bounds.x/maxf(width,1.))
	sign.position = center+Vector3.BACK*.081
	add_child(sign)

func emblem(id: int, tint: Color, center: Vector3, side: float) -> void:
	# Project the directory art onto the front face of the plate.
	var camera := get_camera_3d()
	var symbol := center+Vector3.BACK*.08
	var mark := Control.new()
	mark.name = "Badge"
	mark.position = camera.unproject_position(symbol)
	var extent := camera.unproject_position(symbol+Vector3.RIGHT*side)-mark.position
	mark.scale = Vector2.ONE*extent.x/40.
	mark.draw.connect(Badge.draw_badge.bind(mark,id,tint))
	add_child(mark)

func grade() -> void:
	var color := ColorRect.new()
	var film := ShaderMaterial.new()
	film.shader = preload("res://art/film.gdshader")
	film.set_shader_parameter("menu",.06)
	color.material = film
	color.size = size
	add_child(color)

static func filled(copy: String, data: Dictionary) -> String:
	# Resolve tokens in the template once, never inside player-entered text.
	var text := ""
	var start := 0
	for i in copy.length():
		if copy[i]!="{":
			continue
		var end := copy.find("}",i+1)
		if end<0:
			break
		var key := copy.substr(i+1,end-i-1)
		if data.has(key):
			text += copy.substr(start,i-start)+str(data[key])
			start = end+1
	return text+copy.substr(start)

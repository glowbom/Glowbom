extends SubViewport
## A one-exposure portrait. Reuse the same rigs and clothes as the workplace.
## The album keeps the roster at admission, never a rendered bitmap.
const Space := preload("res://work_space.gd")
const UiSkin := preload("res://ui_skin.gd")
const Badge := preload("res://program_badge.gd")
const PRINT := Vector2i(1440,900)
const IVORY := Color("faf4e6")
const CHARCOAL := Color("1a2730")

func expose(photo: Dictionary, thumbnail := false) -> void:
	own_world_3d = true
	size = PRINT/3 if thumbnail else PRINT
	msaa_3d = Viewport.MSAA_2X if thumbnail else Viewport.MSAA_4X
	render_target_update_mode = UPDATE_ONCE
	var team: Array = photo.staff
	var group := not team.is_empty()
	var camera := Camera3D.new()
	camera.position = Vector3(0,1.60,4.62) if group else Vector3(0,1.35,3.44)
	camera.fov = 26.
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("a6c8ff")
	camera.environment.ambient_light_energy = .38
	add_child(camera)
	camera.current = true
	_light(Vector3(-1.1,.61,1.1),Color("ffe9cb"),.92,true)
	_light(Vector3(1.,.18,-1.1),Color("ffce8a"),1.55,false)
	_entrance(photo.program,Color(photo.color),photo.get("badge",0),group)
	_portrait(photo.founder,team)
	var grade := ColorRect.new()
	var film := ShaderMaterial.new()
	film.shader = preload("res://art/film.gdshader")
	film.set_shader_parameter("menu",.06)
	grade.material = film
	grade.size = size
	add_child(grade)
	_caption(photo)

func _light(direction: Vector3, tint: Color, energy: float, shadows: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = tint
	sun.light_energy = energy
	sun.light_specular = .48
	sun.shadow_enabled = shadows
	sun.shadow_opacity = .76
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 8.
	add_child(sun)
	sun.look_at(-direction)

func _box(pos: Vector3, dimensions: Vector3, tint: Color, glow := false) -> void:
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

func _entrance(program: String, accent: Color, badge: int, group: bool) -> void:
	# A timber screen, brass trim and inset lightbox. The sign sits higher
	# for a team, leaving every face clear of both captions.
	_box(Vector3(0,1.5,-.69),Vector3(5.,3.2,.10),Color("18232b"))
	var wood := [Color("824d36"),Color("794531"),Color("9d6340")]
	for side in [-1,1]:
		for i in 9:
			_box(Vector3(side*(1.12+i*.137),1.5,-.597),Vector3(.088,3.2,.115),wood[i%3])
		_box(Vector3(side*1.053,1.5,-.568),Vector3(.011,3.2,.025),Color("ffdeb0"),true)
	var center := Vector3(0,2.31,-.49) if group else Vector3(-.66,1.47,-.49)
	var w := 2.32 if group else 1.36
	var h := .47 if group else .77
	_box(center,Vector3(w+.024,h+.024,.117),Color("c98a45"))
	_box(center+Vector3.BACK*.028,Vector3(w,h,.08),CHARCOAL.lerp(accent,.085))
	var symbol := center+Vector3(-.93,0,.08) if group else center+Vector3(0,.188,.08)
	# Project the directory's vector art at print resolution onto the plate.
	var camera := get_camera_3d()
	var mark := Control.new()
	mark.name = "Badge"
	mark.position = camera.unproject_position(symbol)
	var extent := camera.unproject_position(symbol+Vector3.RIGHT*.24)-mark.position
	mark.scale = Vector2.ONE*extent.x/40.
	mark.draw.connect(Badge.draw_badge.bind(mark,badge,accent))
	add_child(mark)
	var sign := Label3D.new()
	sign.name = "Sign"
	sign.text = program.to_upper()
	sign.font = UiSkin.current().display
	sign.font_size = 120
	sign.outline_size = 0
	sign.modulate = IVORY
	var width := sign.font.get_string_size(sign.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sign.font_size).x
	sign.pixel_size = minf(.0017,(1.73 if group else 1.17)/maxf(width,1.))
	sign.position = center+Vector3(.154,0,.081) if group else center+Vector3(0,-.087,.081)
	add_child(sign)

func _portrait(founder_name: String, staff: Array) -> void:
	var owner := Space.Founder.new()
	owner.name = "Founder"
	owner.set_meta("name",founder_name)
	add_child(owner)
	owner._seat.visible = false
	var r := Space.Routine.new()
	r.away = 1.
	r.rise = 1.
	r.weight = 1.
	r.yaw = PI-.31 if staff.is_empty() else PI-.085
	r.pose = {"head":Vector3(-4,8,-3)}
	if staff.is_empty():
		# The founder gestures toward the sign with an open palm.
		r.pose.hand_r = Vector3(.492,1.215,-.282)
		r.pose.hand_r_rotation = Vector3(3,-72,178)
		r.pose.elbow_r = Vector3(.25,-1,.24)
	var middle := floori(staff.size()*.5)
	r.origin.x = .57 if staff.is_empty() else (middle-staff.size()*.5)*.57
	r.origin.z = .028 if staff.is_empty() else .123
	owner.pose_day(r)
	for i in staff.size():
		var person := Space.Person.new()
		var id := int(staff[i].id)
		person.name = "Teammate"+str(i)
		person.set_meta("name",staff[i].name)
		add_child(person)
		person.setup(Space.BODY[id],true,Space.COLORS[id])
		var x := ((i if i<middle else i+1)-staff.size()*.5)*.57
		var pose := Transform3D(Basis(Vector3.UP,PI-.23*x),Vector3(x,0,.065*x*x))
		person.meeting_pose(pose,1.,0.,0.,.75,0.)
		person.animate(.75+i*.13,"idle",false)

func _caption(photo: Dictionary) -> void:
	# Keep the dedication in the print, including the downloaded copy.
	var strip := ColorRect.new()
	strip.color = IVORY
	strip.position = Vector2(0,756)
	strip.size = Vector2(1440,144)
	strip.scale = Vector2.ONE*(float(size.x)/PRINT.x)
	strip.position *= strip.scale
	add_child(strip)
	var people := PackedStringArray()
	for member in photo.staff:
		people.append(member.name)
	people.insert(floori(people.size()*.5),photo.founder)
	_caption_line(strip,photo.company.to_upper(),Rect2(43,7,1050,77),52,true)
	_caption_line(strip,"   /   ".join(people),Rect2(44,82,1100,45),32)
	_caption_line(strip,"DAY %02d"%photo.day,Rect2(1120,14,274,69),42,true,true)
	_caption_line(strip,"VENTURE %02d"%photo.venture,Rect2(1160,82,234,45),28,false,true)

func _caption_line(strip: Control, copy: String, rect: Rect2, pixels: int, display := false, right := false) -> void:
	var l := Label.new()
	var face: Font = UiSkin.current().display if display else UiSkin.current().body
	var width := face.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	var fit := UiSkin.fitted(face,mini(pixels,floori(pixels*rect.size.x/maxf(1.,width))),rect.size.y)
	l.add_theme_font_override("font",face)
	l.add_theme_font_size_override("font_size",fit)
	l.add_theme_color_override("font_color",CHARCOAL)
	l.text = copy
	l.clip_text = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = rect.position
	l.size = rect.size
	strip.add_child(l)

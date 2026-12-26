extends Node3D
## A tabletop loft. Geometry is built in local coordinates so the entire set
## can live in the main world or in a small dedicated monitor viewport.

const ACCENT := [0x38efd0, 0xffb74e, 0xb094ff]
const PAINT := [0x168e89, 0xd77424, 0x8060ce]
const INK := 0x181c2d
const IRON := 0x334056
const WHITE := 0xcfcac4
const WOOD := 0xcd8453
const LIGHT := 0xffdd90
const BOX := 0
const ROUND := 1
const OVAL := 2
const DRUM := 3
const LIT := 4

var camera := Camera3D.new()
var display_only := false:
	set(value):
		display_only = value
		if is_node_ready():
			_compose()
var _agents: Array[Dictionary] = []
var _jobs: Array = ["vacant", "vacant", "vacant"]
var _selected := 0
var _motion := true
var _clock := 0.
var _yaw := .44
var _pitch := .48
var _rng := RandomNumberGenerator.new()
var _batches := {}
var _shapes: Array[Mesh] = []
var _shadow := ShaderMaterial.new()
var _halo := ShaderMaterial.new()
var _sky := ShaderMaterial.new()
var _packet := Node3D.new()

func _ready() -> void:
	_rng.seed = 3159
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = .1
	camera.far = 31.
	add_child(camera)
	_prepare_meshes()
	_interior()
	for i in range(3):
		_station(i)
	add_child(_packet)
	_piece(_packet,ROUND|LIT,Vector3.ZERO,Vector3.ONE*.14,0xffefc6)
	_glow(_packet,Vector3.ZERO,.64,0xff9750)
	_bake()
	get_viewport().size_changed.connect(_compose)
	_compose()
	configure(_jobs,_selected,_motion)

func configure(jobs: Array, selected: int, motion: bool) -> void:
	_jobs = jobs.duplicate()
	_selected = selected
	_motion = motion
	for i in _agents.size():
		var desk := _agents[i]
		var hired: bool = _jobs[i] != "vacant"
		desk.bot.visible = hired
		desk.sleep.visible = not hired
		desk.border.visible = selected == i
		desk.work.visible = hired
		for role in desk.icons:
			desk.icons[role].visible = _jobs[i] == role
		desk.light.light_energy = .49 if hired else .235
	_animate()

func orbit(delta: Vector2) -> void:
	var size := get_viewport().get_visible_rect().size
	_yaw = clampf(_yaw-delta.x*2.3/size.x,.07,.92)
	_pitch = clampf(_pitch+delta.y*1.45/size.y,.27,.89)
	_compose()

func _compose() -> void:
	var aspect := maxf(get_viewport().get_visible_rect().size.aspect(),.1)
	var narrow := aspect < 1.25
	var view := Basis(Vector3.UP,_yaw)*Basis(Vector3.RIGHT,-_pitch)
	var bounds := Rect2()
	for x in [-4.32,4.32]:
		for z in [-2.59,2.59]:
			for y in [-.43,3.27 if z<0 or x<0 else .1]:
				var local := view.inverse()*Vector3(x,y,z)
				bounds = bounds.expand(Vector2(local.x,local.y))
	var area := Vector2(.973,.386) if narrow else Vector2(.627,.793)
	var anchor := Vector2(.5,.299) if narrow else Vector2(.322,.511)
	if display_only:
		area = Vector2(.98,.95)
		anchor = Vector2(.5,.5)
	camera.size = maxf(bounds.size.x / (area.x*aspect),bounds.size.y / area.y)
	var offset := bounds.get_center()+Vector2((.5-anchor.x)*aspect,anchor.y-.5)*camera.size
	camera.transform = Transform3D(view,view*Vector3(offset.x,offset.y,15.))

func pick(point: Vector2) -> int:
	var origin := camera.project_ray_origin(point)
	var ray := camera.project_ray_normal(point)
	var nearest := INF
	var id := -1
	for i in _agents.size():
		var node: Node3D = _agents[i].node
		var inv := node.global_transform.affine_inverse()
		var start := inv*origin
		for box in [AABB(Vector3(-.95,.03,.16),Vector3(1.9,1.12,1.02)),
				AABB(Vector3(-.68,.15,-.57),Vector3(1.36,2.07,.92))]:
			var hit = box.intersects_ray(start,inv.basis*ray)
			if hit != null and start.distance_to(hit) < nearest:
				nearest = start.distance_to(hit)
				id = i
	return id

func _process(delta: float) -> void:
	if not _motion or not is_visible_in_tree():
		return
	_clock += minf(delta,.08)
	_animate()

func _animate() -> void:
	if _agents.is_empty():
		return
	_sky.set_shader_parameter("clock",_clock)
	_packet.visible = false
	var staff: Array[int] = []
	for i in 3:
		if _jobs[i] != "vacant":
			staff.append(i)
	var from := -1
	var to := -1
	var review := 0.
	if staff.size() > 1 and staff.size() > _jobs.count("idle"):
		var pair := int(_clock / 4.5) % staff.size()
		from = staff[pair]
		to = staff[(pair+1)%staff.size()]
		if _jobs[from] == "idle" and _jobs[to] == "idle":
			from = staff[(pair+2)%staff.size()]
		var phase := fmod(_clock,4.5)
		review = smoothstep(1.9,2.5,phase)*(1.-smoothstep(3.7,4.4,phase))
		var f := clampf((phase-2.5)/1.22,0.,1.)
		_packet.visible = f>0. and f<1.
		_packet.position = _agents[from].node.position.lerp(_agents[to].node.position,f)
		_packet.position += Vector3(0,1.84+.82*sin(f*PI),.12)
		_packet.rotation = Vector3(_clock*2.,_clock*3.,.78)
	for i in 3:
		var a := _agents[i]
		var active: bool = _jobs[i] != "idle" and _jobs[i] != "vacant"
		var t := _clock+i*2.37
		var peer := 0.
		if from == i or to == i:
			peer = review*signf((to-from) if from==i else (from-to))
		a.bot.position.y = sin(t*2.65)*.035
		a.head.rotation.y = .13*sin(t*1.27) + peer*.73 + .22*minf(1.,i*.64) + .24*(_yaw-.44)
		a.head.rotation.x = -.18 + sin(t*1.85)*.061 + (.19 if active else 0.) - absf(peer)*.23
		a.head.rotation.z = .065*sin(t*1.44)
		a.eyes.scale.y = 1.-.93*smoothstep(.905,1.,cos(2.*t+4.25))
		for hand in 2:
			var lift := .5+.5*sin(t*12.+hand*PI)
			a.hands[hand].position.y = .873 + lift*(.093 if active else .019)
			if (peer > 0. and hand==1) or (peer < 0. and hand==0):
				a.hands[hand].position.y += .27*review
		a.spark.position.x = .426*sin(t*2.7)
		a.border.scale.x = 1.+.015*sin(t*2.)

# Pool by parent, shape and finish. Windows, floorboards, foliage and props
# share the same draw calls even when their colours are all different.
func _prepare_meshes() -> void:
	var cube := BoxMesh.new()
	cube.subdivide_width = 3
	cube.subdivide_height = 3
	cube.subdivide_depth = 3
	var arrays := cube.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in vertices.size():
		var core := vertices[i].clampf(-.29,.29)
		normals[i] = (vertices[i]-core).normalized()
		vertices[i] = core+normals[i]*.21
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var rounded := ArrayMesh.new()
	rounded.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var sphere := SphereMesh.new()
	sphere.radial_segments = 12
	sphere.rings = 6
	var cylinder := CylinderMesh.new()
	cylinder.height = 1.
	cylinder.radial_segments = 16
	cylinder.rings = 1
	_shapes = [BoxMesh.new(),rounded,sphere,cylinder]
	_shadow.shader = Shader.new()
	_shadow.shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never;
void fragment(){
	ALBEDO=vec3(.034,.018,.045);
	float d=length(2.*UV-1.);
	ALPHA=.69*(1.-smoothstep(.07,1.,d));
}
"""
	_halo.shader = Shader.new()
	_halo.shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
uniform vec3 tint : source_color;
void vertex() {
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	ALBEDO=tint;
	ALPHA=.55*pow(max(0.,1.-2.*length(UV-.5)),3.);
}
"""

func _node(parent: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = p
	return n

func _piece(parent: Node3D, style: int, p: Vector3, size: Vector3, tint: int, rot := Vector3.ZERO) -> void:
	if not _batches.has(parent):
		_batches[parent] = {}
	if not _batches[parent].has(style):
		_batches[parent][style] = []
	var pose := Transform3D(Basis.from_euler(rot).scaled_local(size),p)
	_batches[parent][style].append([pose,Color.hex((tint<<8)|255)])

func _bake() -> void:
	for parent in _batches:
		for style: int in _batches[parent]:
			var items: Array = _batches[parent][style]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = _shapes[style&3]
			mm.instance_count = items.size()
			for i in items.size():
				mm.set_instance_transform(i,items[i][0])
				mm.set_instance_color(i,items[i][1])
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mat.roughness = .46 if (style&3) == ROUND else .71
			var group := MultiMeshInstance3D.new()
			if style & LIT:
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group.multimesh = mm
			group.material_override = mat
			parent.add_child(group)
	_batches.clear()

func _plane(parent: Node3D, p: Vector3, size: Vector2, mat: Material, tilt := 0.) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var image := MeshInstance3D.new()
	image.mesh = quad
	image.material_override = mat
	image.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(image)
	image.position = p
	image.rotation.x = tilt

func _shade(parent: Node3D, p: Vector3, w: float, depth: float) -> void:
	_plane(parent,p,Vector2(w,depth),_shadow,-PI/2.)

func _glow(parent: Node3D, p: Vector3, width: float, tint: int) -> void:
	var mat := _halo.duplicate() as ShaderMaterial
	mat.set_shader_parameter("tint",Color.hex((tint<<8)|255))
	_plane(parent,p,Vector2.ONE*width,mat)

func _lamp(parent: Node3D, p: Vector3, color: int, power: float, radius: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = Color.hex((color<<8)|255)
	lamp.light_energy = power
	lamp.light_specular = .43
	lamp.omni_range = radius
	lamp.omni_attenuation = 1.8
	parent.add_child(lamp)
	lamp.position = p
	return lamp

func _interior() -> void:
	var void_mat := ShaderMaterial.new()
	void_mat.shader = Shader.new()
	void_mat.shader.code = """
shader_type spatial;
render_mode unshaded;
void fragment() {
	float fade=length((SCREEN_UV-vec2(.36,.46))*vec2(1.26,1.));
	ALBEDO=mix(vec3(.135,.17,.25),vec3(.022,.028,.052),smoothstep(.03,.73,fade));
}
"""
	_plane(camera,Vector3(0,0,-27),Vector2(180,180),void_mat)
	_sky.shader = Shader.new()
	_sky.shader.code = """
shader_type spatial;
render_mode unshaded;
uniform float clock;
float hash(float a){ return fract(sin(a*.731+1.38)*2478.34); }
void fragment() {
	vec2 p=UV;
	vec3 sky=mix(vec3(.215,.18,.43),vec3(1.,.46,.304),smoothstep(.004,.596,p.y));
	float d=length((p-vec2(.594,.313))*vec2(3.5,1.));
	sky+=vec3(.43,.28,.12)*exp(-3.1*d)+vec3(.66,.77,.45)*(1.-smoothstep(.102,.107,d));
	for (int i=0; i<3; i++){
		float layer=float(i);
		vec2 t=p*vec2(55.-layer*14.,13.-layer*3.5);
		float b=hash(floor(t.x)+layer*19.);
		if(p.y>.347+.17*layer+b*.25){
			sky=mix(vec3(.56,.29,.38),vec3(.10,.12,.245),layer*.46);
			vec2 uv=vec2(fract(t.x)*6.,t.y*4.);
			float light=hash(floor(p.x*216.)+floor(uv.y)*122.7);
			if(fract(uv.x)<.52&&fract(uv.y)<.39&&light<.36) sky+=vec3(.83,.58,.24)*(.58+.15*sin(clock*1.7+light*26.));
		}
	}
	float shine=.075*(1.-smoothstep(.05,.13,abs(fract((p.x+p.y*.14)*2.4)-.3)));
	ALBEDO = sky + shine;
}
"""
	_plane(self,Vector3(0,1.81,-2.424),Vector2(8.32,2.64),_sky)
	# A warm floating wood slab with a rebated luminous edge.
	_piece(self,ROUND,Vector3(0,-.434,0),Vector3(8.2,.093,4.66),INK)
	_piece(self,BOX|LIT,Vector3(0,-.229,0),Vector3(8.472,.032,4.996),0xeb8f4a)
	_piece(self,BOX,Vector3(0,-.314,0),Vector3(8.44,.141,4.99),INK)
	_piece(self,BOX,Vector3(0,-.125,0),Vector3(8.5,.18,5.02),0x60382c)
	for row in range(18):
		for i in range(4):
			var cut := -.46 if row%2==0 else .6
			var a := -4.25+i*2.125+(cut if i>0 else 0.)
			var b := -4.25+(i+1)*2.125+(cut if i<3 else 0.)
			_piece(self,BOX,Vector3((a+b)*.5,-.021,-2.36+row*.278),
				Vector3(b-a-.007,.042,.272),[0xba754a,0xbc8054,0xac6c44,0xcc8751][_rng.randi_range(0,3)])
	_piece(self,BOX,Vector3(-4.15,1.53,0),Vector3(.18,3.1,4.98),0x24424b)
	_piece(self,BOX,Vector3(0,.34,-2.405),Vector3(8.43,.68,.15),INK)
	for i in range(7):
		var x := -4.145+i*1.38
		_piece(self,BOX,Vector3(x,1.94,-2.34),Vector3(.082,2.51,.14),INK)
		_piece(self,BOX,Vector3(x+.02,1.92,-2.26),Vector3(.025,2.49,.012),0x806451)
	for y in [.69,2.63,3.116]:
		_piece(self,BOX,Vector3(0,y,-2.36),Vector3(8.46,.083,.195),INK)
	_piece(self,BOX,Vector3(-4.15,3.119,0),Vector3(.21,.091,5.),INK)
	_piece(self,BOX,Vector3(0,.68,-2.194),Vector3(8.47,.1,.37),WOOD)
	_piece(self,BOX|LIT,Vector3(0,.61,-2.013),Vector3(8.28,.021,.024),LIGHT)
	# Reading nook and trailing plants on the short wall.
	for i in range(24):
		_piece(self,BOX,Vector3(-4.038,1.53,-2.31+i*.2),Vector3(.047,3.06,.044),0x33505b)
	for y in [.55,1.36,2.17]:
		_piece(self,BOX,Vector3(-3.835,y,-.37),Vector3(.48,.075,3.55),WOOD)
		_piece(self,BOX|LIT,Vector3(-3.61,y-.047,-.37),Vector3(.018,.014,3.52),0xf9a75b)
		for i in range(16):
			var h := _rng.randf_range(.32,.61)
			_piece(self,BOX,Vector3(-3.82,y+.045+h/2,-1.95+.119*i),Vector3(.3,h,.099),
				[0x995a37,0x354651,0xb89368,0x496971][_rng.randi_range(0,3)])
		_plant(Vector3(-3.82,y+.05,.82),.51)
	# A few tendrils curl over the shelves.
	for j in range(3):
		var z := .52+j*.272
		for n in 6+j*2:
			var stem := Vector3(-3.509,2.31-.115*n,z+.039*sin(.81*n+j))
			_piece(self,DRUM,stem,Vector3(.017,.167,.017),0x305233)
			_piece(self,OVAL,stem+Vector3(.037,-.028,0),Vector3(.082,.21,.118),
				[0x428350,0x75a747,0x78a448][n%3],Vector3(.74 if n%2==0 else -.71,0,.305))
	_plant(Vector3(-3.55,0,1.918),1.24)
	_plant(Vector3(3.56,0,-1.69),1.46)
	_plant(Vector3(-2.67,.73,-2.17),.54)
	_plant(Vector3(.942,.73,-2.17),.4)
	_piece(self,ROUND,Vector3(1.92,.34,-1.8),Vector3(2.32,.67,.51),0x885335)
	for i in range(3):
		_piece(self,BOX,Vector3(1.173+.748*i,.36,-1.535),Vector3(.718,.5,.037),WOOD)
		_piece(self,BOX,Vector3(1.173+.748*i,.48,-1.51),Vector3(.19,.026,.026),INK)
	# A pocket server on the sideboard, with a copper tray of samples.
	_piece(self,ROUND,Vector3(2.467,.957,-1.79),Vector3(.64,.55,.396),INK)
	for i in range(3):
		_piece(self,BOX,Vector3(2.467,.807+.146*i,-1.58),Vector3(.534,.109,.03),IRON)
		for x in [2.302,2.391]:
			_piece(self,BOX|LIT,Vector3(x,.807+.146*i,-1.56),Vector3(.054,.031,.021),ACCENT[i])
	for j in range(4):
		_piece(self,BOX,Vector3(1.592,.701+.063*j,-1.806),Vector3(.546,.057,.38),
			[INK,0xb19266,0x37616c,0xbe713e][j],Vector3(0,.037*j,0))
	for x in [-2.65,0.,2.65]:
		_piece(self,BOX,Vector3(x,3.093,-1.714),Vector3(.052,.052,1.28),INK)
		_piece(self,DRUM,Vector3(x,2.89,-1.095),Vector3(.027,.44,.027),INK)
		_piece(self,DRUM,Vector3(x,2.69,-1.095),Vector3(.169,.115,.169),0x956038)
		_piece(self,DRUM,Vector3(x,2.62,-1.095),Vector3(.41,.107,.41),0x39445c)
		_piece(self,DRUM,Vector3(x,2.577,-1.095),Vector3(.603,.145,.603),IRON)
		_piece(self,DRUM|LIT,Vector3(x,2.492,-1.095),Vector3(.584,.05,.584),LIGHT)
		_glow(self,Vector3(x,2.405,-1.05),1.64,0xff9a43)
		_lamp(self,Vector3(x,2.28,-1.05),0xffb46c,1.25,2.62)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("c2d8ff")
	fill.light_energy = .67
	fill.shadow_enabled = true
	fill.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	fill.directional_shadow_max_distance = 23.
	fill.shadow_opacity = .53
	fill.shadow_normal_bias = 1.38
	fill.shadow_bias = .23
	add_child(fill)
	fill.position = Vector3(4.,6.,6.)
	fill.look_at(global_position)

func _plant(p: Vector3, scale_: float) -> void:
	_shade(self,p+Vector3.UP*.012,.94*scale_,.75*scale_)
	_piece(self,DRUM,p+Vector3.UP*.195*scale_,Vector3(.49,.39,.49)*scale_,0xebccb0)
	_piece(self,DRUM,p+Vector3.UP*.39*scale_,Vector3(.439,.028,.439)*scale_,0x483429)
	for i in range(14):
		var angle := 2.39996*i
		var h := _rng.randf_range(.4,.89)
		var out := Vector3(sin(angle),0,cos(angle))
		var center := out*(.44-.29*h)+Vector3.UP*(.31+h*.45)
		_piece(self,OVAL,p+center*scale_,Vector3(.16,h,.092)*scale_,
			[0x2d8159,0x4b9a56,0x588449,0x87af5e][i%4],Vector3(1.72-h*1.58,angle,0))

func _station(i: int) -> void:
	var room := _node(self,Vector3((i-1)*2.39,0,.28 if i!=1 else -.63))
	room.rotation.y = [.26,.12,-.131][i]
	var accent: int = ACCENT[i]
	var paint: int = PAINT[i]
	var border := _node(room,Vector3.ZERO)
	var sleep := _node(room,Vector3.ZERO)
	var work := _node(room,Vector3.ZERO)
	var light := _lamp(room,Vector3(0,.99,.78),accent,.8,1.48)
	# Woven mat and the inlaid light border mark the current selection.
	_piece(room,ROUND,Vector3(0,.018,.322),Vector3(2.03,.038,2.22),0x333948)
	_piece(room,ROUND,Vector3(0,.04,.322),Vector3(1.976,.018,2.177),paint)
	_piece(room,ROUND,Vector3(0,.052,.322),Vector3(1.919,.014,2.105),0x293143)
	_piece(border,ROUND|LIT,Vector3(0,.045,.322),Vector3(2.078,.022,2.246),accent)
	_shade(room,Vector3(0,.064,.48),2.35,2.04)
	_shade(room,Vector3(0,.067,-.098),1.46,1.46)
	# Swivel chair, oak desktop and dark equipment caddy.
	_piece(room,DRUM,Vector3(0,.11,-.106),Vector3(.79,.092,.79),INK)
	_piece(room,DRUM,Vector3(0,.26,-.106),Vector3(.22,.31,.22),IRON)
	_piece(room,ROUND,Vector3(0,.483,-.106),Vector3(.918,.232,.827),INK)
	_piece(room,ROUND,Vector3(0,.984,-.443),Vector3(.899,1.024,.267),IRON,Vector3(-.12,0,0))
	_piece(room,ROUND,Vector3(0,1.461,-.455),Vector3(.751,.243,.26),paint)
	for side in [-1,1]:
		_piece(room,BOX,Vector3(.75*side,.37,.748),Vector3(.118,.614,.56),IRON)
		_piece(room,BOX,Vector3(.75*side,.115,.748),Vector3(.165,.1,.827),INK)
	_piece(room,ROUND,Vector3(0,.665,.716),Vector3(1.927,.14,.9),0x673b2d)
	_piece(room,ROUND,Vector3(0,.747,.716),Vector3(1.958,.109,.932),WOOD)
	_piece(room,BOX,Vector3(0,.536,1.05),Vector3(1.533,.331,.127),IRON)
	_piece(room,BOX|LIT,Vector3(0,.667,1.118),Vector3(1.482,.026,.014),accent)
	_piece(work,BOX|LIT,Vector3(0,.168,1.001),Vector3(1.381,.023,.023),accent)
	_piece(room,ROUND,Vector3(0,.811,.552),Vector3(.939,.033,.405),INK)
	for row in range(3):
		for col in range(10):
			_piece(room,BOX,Vector3(-.383+col*.085,.836,.444+row*.103),Vector3(.071,.02,.076),0x626b7f)
	# Angled back-to-back dispatch displays, with role-specific telemetry.
	var display := _node(room,Vector3(0,1.045,.956))
	display.rotation.x = -.19
	_piece(display,ROUND,Vector3.ZERO,Vector3(.979,.468,.069),0x101423)
	_piece(display,ROUND,Vector3(0,0,.037),Vector3(.911,.409,.013),0x24364b)
	_piece(display,BOX,Vector3(0,-.231,-.032),Vector3(.157,.151,.047),IRON)
	_piece(display,BOX,Vector3(0,0,-.041),Vector3(.862,.334,.019),paint)
	var spark := _node(work,Vector3(0,1.28,.959))
	_piece(spark,BOX|LIT,Vector3.ZERO,Vector3(.067,.016,.039),WHITE)
	var icons := {}
	for role in ["idle","sales","hosting","contract"]:
		var icon := _node(display,Vector3(0,0,.053))
		icons[role] = icon
		for line in range(3):
			var w := .11+(.148 if line==1 else .068)
			_piece(icon,BOX|LIT,Vector3(.245-w*.25,.082-line*.08,0),Vector3(w,.029,.011),accent if line==0 else 0xa9b5cb)
		match role:
			"idle":
				for n in range(3):
					_piece(icon,OVAL|LIT,Vector3(-.326+n*.115,0,0),Vector3.ONE*.056,accent)
			"sales":
				for n in range(5):
					var h := .058+.041*n
					_piece(icon,BOX|LIT,Vector3(-.346+n*.064,-.116+h/2.,0),Vector3(.043,h,.009),accent)
			"hosting":
				for n in range(3):
					_piece(icon,BOX|LIT,Vector3(-.221,.093-n*.093,0),Vector3(.278,.057,.008),accent)
					_piece(icon,BOX,Vector3(-.119,.093-n*.093,.009),Vector3(.036,.036,.011),INK)
			"contract":
				for n in range(2):
					for side in [-1,1]:
						_piece(icon,BOX|LIT,Vector3(-.221+side*.104,.05-n*.1,.009),
							Vector3(.047,.157,.018),accent,Vector3(0,0,side*(.716 if n==0 else -.716)))
	var standby := _node(sleep,display.position)
	standby.rotation = display.rotation
	for s in [Vector3(.188,.044,.025),Vector3(.044,.188,.025)]:
		_piece(standby,BOX|LIT,Vector3(0,0,.065),s,accent)
	# Books, espresso and the LED seat number.
	for n in 3:
		_piece(room,BOX,Vector3(-.699,.834+n*.054,.831),Vector3(.334,.051,.445),
			[INK,0xf0d39f,paint][n],Vector3(0,.15-.097*n,0))
	_piece(room,DRUM,Vector3(.683,.918,.66),Vector3(.178,.226,.178),WHITE)
	_piece(room,DRUM,Vector3(.683,.885,.66),Vector3(.18,.061,.18),paint)
	_piece(room,ROUND,Vector3(.781,.932,.66),Vector3(.079,.119,.062),WHITE)
	_piece(room,DRUM,Vector3(.683,1.032,.66),Vector3(.15,.009,.15),0x502c20)
	_shade(room,Vector3(.681,.804,.665),.414,.369)
	_piece(room,BOX,Vector3(0,.503,1.121),Vector3(.532,.227,.021),INK)
	_digit(room,-.087,0,accent)
	_digit(room,.087,i+1,accent)
	_robot(room,accent,paint,i)
	var agent := _agents[i]
	agent.node = room
	agent.icons = icons
	agent.work = work
	agent.sleep = sleep
	agent.border = border
	agent.light = light
	agent.spark = spark

func _digit(room: Node3D, x: float, digit: int, color: int) -> void:
	var mask: String = ["1111110","0110000","1101101","1111001"][digit]
	for s in range(7):
		if mask[s]=="0":
			continue
		var h := s in [0,3,6]
		var dx := 0. if h else (.044 if s<3 else -.044)
		var dy: float = [.079,.039,-.039,-.079,-.039,.039,0.][s]
		_piece(room,BOX|LIT,Vector3(x+dx,.504+dy,1.136),Vector3(.081,.021,.012) if h else Vector3(.021,.076,.012),color)

func _robot(room: Node3D, accent: int, paint: int, i: int) -> void:
	var bot := _node(room,Vector3.ZERO)
	var head := _node(bot,Vector3(0,1.682,-.063))
	var eyes := _node(head,Vector3(0,.013,.418))
	var hands := []
	_piece(bot,ROUND,Vector3(0,.92,-.038),Vector3(.689,.637,.561),WHITE)
	_piece(bot,ROUND,Vector3(0,1.179,-.038),Vector3(.576,.106,.465),paint)
	_piece(bot,DRUM,Vector3(0,1.263,-.038),Vector3(.29,.227,.29),IRON)
	_piece(bot,OVAL|LIT,Vector3(0,1.03,.25),Vector3(.138,.138,.061),accent)
	_piece(head,ROUND,Vector3(0,0,-.063),Vector3(1.057,.789,.775),paint)
	_piece(head,ROUND,Vector3.ZERO,Vector3(1.086,.807,.764),WHITE)
	_piece(head,ROUND,Vector3(0,-.014,.256),Vector3(.959,.658,.317),0x0c1423)
	_piece(head,ROUND,Vector3(0,-.005,.355),Vector3(.874,.557,.137),0x101c2a)
	for s in [-1,1]:
		var hand := _node(bot,Vector3(s*.279,.88,.494))
		hands.append(hand)
		_piece(hand,OVAL,Vector3.ZERO,Vector3(.227,.188,.24),WHITE)
		_piece(hand,OVAL,Vector3(0,.025,-.086),Vector3(.232,.192,.167),paint)
		_piece(bot,OVAL,Vector3(s*.376,1.021,.071),Vector3(.222,.255,.298),paint)
		_piece(bot,OVAL,Vector3(s*.34,.969,.249),Vector3(.172,.182,.399),IRON,Vector3(.269,0,s*.28))
		_piece(head,DRUM,Vector3(s*.548,0,-.027),Vector3(.404,.133,.404),IRON,Vector3(0,0,PI/2.))
		_piece(head,DRUM|LIT,Vector3(s*.615,0,-.027),Vector3(.298,.022,.298),accent,Vector3(0,0,PI/2.))
		_piece(head,DRUM,Vector3(s*.629,0,-.027),Vector3(.213,.032,.213),paint,Vector3(0,0,PI/2.))
		_piece(eyes,ROUND|LIT,Vector3(s*.178,.038,.015),Vector3(.093,.194,.065),accent)
		_piece(head,ROUND|LIT,Vector3(s*.046,-.102,.431),Vector3(.105,.024,.023),accent,Vector3(0,0,s*.244))
		_glow(head,Vector3(s*.177,.042,.461),.455,paint)
		if i==0:
			_piece(head,ROUND,Vector3(s*.346,.432,-.038),Vector3(.151,.224,.162),paint,Vector3(0,0,-s*.314))
			_piece(head,OVAL|LIT,Vector3(s*.382,.558,-.038),Vector3.ONE*.103,accent)
		elif i==2:
			_piece(head,ROUND,Vector3(s*.257,.403,-.02),Vector3(.194,.206,.204),paint,Vector3(0,0,s*.768))
	if i==1:
		_piece(head,DRUM,Vector3(0,.489,-.035),Vector3(.042,.208,.042),INK)
		_piece(head,OVAL|LIT,Vector3(0,.604,-.035),Vector3.ONE*.158,accent)
		_glow(head,Vector3(0,.614,-.028),.504,accent)
	if i==2:
		_piece(head,OVAL,Vector3(-.487,-.109,.228),Vector3(.037,.082,.626),IRON,Vector3(.24,-.41,0))
		_piece(head,OVAL,Vector3(-.37,-.16,.52),Vector3(.114,.097,.131),paint)
	_agents.append({"head":head,"bot":bot,"eyes":eyes,"hands":hands})

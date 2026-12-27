extends Node3D
## A workstation in metres. Static objects share a mesh and one surface per
## finish. All three displays use a single atlas with a strip of decimal glyphs.

const Config := preload("res://custom_config.gd")
const ScenePack := preload("res://scene_pack.gd")
const Kit := preload("res://model_kit.gd")
const AcceptanceShot := preload("res://acceptance_shot.gd")
const DISPLAYS = preload("res://props/displays.webp")
const WALNUT = preload("res://props/worktop.webp")
const NOTES = preload("res://props/notebook.webp")
const BLACK := 0x16191d
const METAL := 0x383c41
const BRASS := 0xd49249
const FLAT := 0
const POLISHED := 1
const LIGHT := 2
const DESK := 3
const PAPER := 4
const DISPLAY := 5
const KEYS := 6

const GLASS = """
shader_type spatial;
render_mode unshaded;
uniform sampler2D displays : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D agent_feed : source_color, filter_linear;
uniform bool connected = false;
uniform float phase;
uniform float shops;
uniform float version;
const vec2 size = vec2(2048.0,1280.0);

vec3 number(vec2 at, float value) {
	// Sample inside the interval for each integer, even near a power of ten.
	float digits = floor(log2(max(value+.25,1.0))/log2(10.0))+1.;
	float place = digits-1.0-floor(at.x/30.0);
	float digit = mod(floor((value+.25) / pow(10., max(0.,place))),10.);
	vec2 pos = vec2(1626.+digit*41.+mod(at.x,30.)-15.,1193.+at.y);
	float mask = step(0.,place)*step(0.,at.x)*step(0.,at.y)*step(at.y,49.);
	return max(vec3(0.),textureLod(displays,pos/size,1.15).rgb - vec3(.075,.098,.17))*mask;
}

void fragment() {
	vec2 p = UV*size;
	vec3 ink = texture(displays,UV).rgb;
	ink += number(p-vec2(1126.,149.),shops) + number(p-vec2(1378.,149.),version);
	if(connected && p.x>48. && p.x<862. && p.y>54. && p.y<570.) {
		ink = texture(agent_feed, (p-vec2(48.,54.))/vec2(814.,516.)).rgb;
	}
	float edge = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 glare = vec3(.16,.18,.24)*edge*edge;
	float warm = length((p-vec2(120.,80.))/vec2(430.,368.));
	glare += vec3(.16,.081,.034)*(1.-smoothstep(0.,1.,warm));
	ALBEDO = ink * (1.02 + .013*sin(phase*3.)) + glare;
}
"""

var _glass := ShaderMaterial.new()
var _screen_light := OmniLight3D.new()
var _batches: Array[SurfaceTool] = []
var _used := {}
var _frame := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()
var _layout: Dictionary
var _souvenir: Node3D
var _exposure := {}

func _replace(slot: String, anchor: Vector3, yaw := 0.) -> bool:
	if not Kit.has_model(slot):
		return false
	Kit.mount(self, slot).transform = Transform3D(Basis(Vector3.UP, yaw), anchor)
	return true

func _placed(slot: String) -> bool:
	if not Kit.has_model(slot):
		return false
	Kit.mount(self, slot).transform = ScenePack.pose(_layout[slot], .74)
	return true

func _hidden(slot: String) -> bool:
	return Kit.path_for(slot) == "none"

func _ready() -> void:
	_layout = ScenePack.scene().desk
	_rng.seed = 1751
	_glass.shader = Shader.new()
	_glass.shader.code = GLASS
	_glass.set_shader_parameter("displays", DISPLAYS)
	for i in range(7):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(_glass if i == DISPLAY else _finish(i))
		_batches.append(tool)
	if not _replace("desk", Vector3(0,0,-.83)):
		_table()
	_monitor()
	_laptop()
	_phone()
	if not _replace("controls", Vector3(0,.74,-.55)):
		_controls()
	_lamp()
	if not _placed("cup"):
		_cup()
	if not _placed("books_left"):
		_books(_layout.books_left,.206,.264,[0x393841,0x86412d,0x465552])
	if not _placed("books_back"):
		_books(_layout.books_back,.227,.185,[0x914934,0x372c32])
	if not _placed("books_right"):
		_books(_layout.books_right,.25,.22,[0x464653,0xb4773f])
	if not _replace("stationery", Vector3(0,.74,-.83)):
		_stationery()
	if not _placed("plant"):
		_plant()
	var custom_frame := _placed("frame")
	var portrait := Config.image(Config.section("profile").get("portrait",""))
	if portrait and not _hidden("frame"):
		_picture(portrait, custom_frame)
	var parts := ArrayMesh.new()
	for i in _batches.size():
		if not _used.has(i):
			continue
		var tool := _batches[i]
		tool.index()
		tool.commit(parts)
	_batches.clear()
	if parts.get_surface_count():
		var model := MeshInstance3D.new()
		model.mesh = parts
		model.name = "Walnut workstation"
		add_child(model)
	_screen_light.visible = not _hidden("monitor")
	_screen_light.position = Vector3(-.07, 1.07, -.76)
	_screen_light.light_color = Color("84b4ff")
	_screen_light.omni_range = 1.35
	_screen_light.omni_attenuation = 1.6
	_screen_light.light_specular = .32
	add_child(_screen_light)
	animate(0.)

func set_progress(customers: int, product: int) -> void:
	_glass.set_shader_parameter("shops", float(customers))
	_glass.set_shader_parameter("version", float(product))

# A pack's portrait, custom frame or hidden slot always takes precedence.
# Render only when the newest album entry changes, then free the photo set.
func souvenir(photo: Dictionary) -> void:
	if photo==_exposure or Kit.has_model("frame") or has_node("FounderPortrait"):
		return
	_exposure = photo.duplicate(true)
	if _souvenir:
		_souvenir.queue_free()
		_souvenir = null
	if photo.is_empty():
		return
	var frame := Node3D.new()
	_souvenir = frame
	frame.name = "AcceptanceFrame"
	frame.transform = ScenePack.pose(_layout.frame,.74).rotated_local(Vector3.RIGHT,-.14)
	add_child(frame)
	var shot := AcceptanceShot.new()
	frame.add_child(shot)
	shot.expose(photo,true)
	var backing := MeshInstance3D.new()
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("d49249")
	var border := BoxMesh.new()
	border.size = Vector3(.288,.189,.018)
	backing.mesh = border
	backing.material_override = brass
	backing.position.y = .095
	frame.add_child(backing)
	var picture := MeshInstance3D.new()
	var print_mesh := QuadMesh.new()
	print_mesh.size = Vector2(.272,.17)
	picture.mesh = print_mesh
	picture.position = Vector3(0,.095,.01)
	var paper := StandardMaterial3D.new()
	paper.roughness = .8
	paper.albedo_texture = shot.get_texture()
	picture.material_override = paper
	frame.add_child(picture)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		if is_instance_valid(shot):
			var image := shot.get_texture().get_image()
			if image and not image.is_empty():
				image.generate_mipmaps()
				paper.albedo_texture = ImageTexture.create_from_image(image)
				shot.queue_free()

func monitor(feed: Texture2D) -> void:
	_glass.set_shader_parameter("agent_feed",feed)
	_glass.set_shader_parameter("connected",true)

func animate(time: float) -> void:
	_glass.set_shader_parameter("phase", time)
	_screen_light.light_energy = .71 + .038 * sin(2.5 * time) + .024 * cos(7.2 * time)

func _finish(kind: int) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .72
	if kind == POLISHED:
		mat.metallic = .31
		mat.roughness = .26
	elif kind == DESK or kind == PAPER:
		mat.albedo_texture = WALNUT if kind == DESK else NOTES
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.roughness = .58 if kind == DESK else .91
		mat.albedo_color = Color("b5a59b") if kind == DESK else Color("c3bdb3")
	elif kind == KEYS:
		mat.albedo_texture = DISPLAYS
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	elif kind == LIGHT:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

func _point(st: SurfaceTool, pos: Vector3, n: Vector3, col: Color, uv: Vector2) -> void:
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(pos)

# Clockwise corners face the viewer. Independent normals keep the curved
# surfaces smooth while the chamfers on the case catch the window light.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: int, kind := FLAT,
		n1 := Vector3.ZERO, n2 := Vector3.ZERO, uv := Rect2(0,0,1,1)) -> void:
	_used[kind] = true
	var surface := _batches[kind]
	var color := Color.hex((tint << 8) | 255)
	if n1 == Vector3.ZERO:
		n1 = (c-a).cross(b-a).normalized()
		n2 = n1
	n1 = _frame.basis * n1
	n2 = _frame.basis * n2
	var p := _frame * a
	var q := _frame * c
	_point(surface,p,n1,color,uv.position)
	_point(surface,_frame*b,n2,color,Vector2(uv.end.x,uv.position.y))
	_point(surface,q,n2,color,uv.end)
	_point(surface,p,n1,color,uv.position)
	_point(surface,q,n2,color,uv.end)
	_point(surface,_frame*d,n1,color,Vector2(uv.position.x,uv.end.y))

# Thin top and bottom chamfers on machined parts.
func _box(p: Vector3, size: Vector3, color: int, kind := FLAT, bevel := 0.) -> void:
	var x := Vector3.RIGHT * size.x * .5
	var z := Vector3.BACK * size.z * .5
	var y := Vector3.UP * size.y * .5
	var corners := [-x-z,x-z,x+z,-x+z]
	var lip := Vector3.UP * bevel
	var edges: Array[Vector3] = []
	for offset: Vector3 in corners:
		edges.append(p + offset - offset.sign() * bevel)
	for i in range(4):
		var a: Vector3 = p + corners[i]
		var b: Vector3 = p + corners[(i+1)%4]
		var u := edges[i]
		var v := edges[(i+1)%4]
		_quad(b+y-lip,a+y-lip,a-y+lip,b-y+lip,color,kind)
		if bevel > 0:
			_quad(v+y,u+y,a+y-lip,b+y-lip,color,kind)
			_quad(b-y+lip,a-y+lip,u-y,v-y,color,kind)
	_quad(edges[0]+y,edges[1]+y,edges[2]+y,edges[3]+y,color,kind)
	_quad(edges[3]-y,edges[2]-y,edges[1]-y,edges[0]-y,color,kind)

# A turned part defined by a radius and height profile from base to top.
func _turn(p: Vector3, path: Array, color: int, kind := POLISHED, steps := 24) -> void:
	for i in range(steps):
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/steps)
		var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/steps)
		for j in range(1,path.size()):
			var lo: Vector2 = path[j-1]
			var hi: Vector2 = path[j]
			var delta := (hi-lo).normalized()
			var n := Vector3.DOWN*delta.x
			var t := p+Vector3.UP*hi.y
			var s := p+Vector3.UP*lo.y
			_quad(t+a*hi.x,t+b*hi.x,s+b*lo.x,s+a*lo.x,color,kind,
				n+a*delta.y,n+b*delta.y)

func _tube(a: Vector3, b: Vector3, radius: float, color: int, kind := POLISHED, end := -1., steps := 12) -> void:
	var h := a.distance_to(b)
	if h < .00001:
		return
	var saved := _frame
	_frame *= Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),a)
	var r := radius if end < 0 else end
	_turn(Vector3.ZERO,[Vector2.ZERO,Vector2(radius,0),Vector2(r,h),Vector2(0,h)],color,kind,steps)
	_frame = saved

func _wire(a: Vector3, u: Vector3, v: Vector3, b: Vector3, radius := .003, color := BLACK) -> void:
	var last := a
	for i in range(1,15):
		var point := a.bezier_interpolate(u,v,b,float(i)/14.)
		_tube(last,point,radius,color,FLAT,-1,6)
		last = point

func _table() -> void:
	_box(Vector3(0,.705,-.83),Vector3(3.05,.068,1.06),0x724028,FLAT,.006)
	_quad(Vector3(-1.52,.74,-1.355),Vector3(1.52,.74,-1.355),Vector3(1.52,.74,-.305),
		Vector3(-1.52,.74,-.305),0xffffff,DESK)
	_quad(Vector3(-1.525,.734,-.299),Vector3(1.525,.734,-.299),Vector3(1.525,.677,-.299),
		Vector3(-1.525,.677,-.299),0xc4b8a9,DESK,Vector3.ZERO,Vector3.ZERO,Rect2(0,0,1,.052))
	_box(Vector3(0,.625,-1.08),Vector3(2.63,.09,.09),BLACK)
	for x in [-1.31,1.31]:
		_box(Vector3(x,.028,-.83),Vector3(.078,.042,.895),BLACK,POLISHED,.008)
		_box(Vector3(x,.65,-.83),Vector3(.108,.042,.855),METAL,POLISHED,.003)
		_box(Vector3(x,.265,-.83),Vector3(.095,.45,.115),BLACK,POLISHED,.004)
		_box(Vector3(x,.548,-.83),Vector3(.087,.18,.107),METAL,POLISHED)
		for z in [-.46,-1.2]:
			_tube(Vector3(x,0,z),Vector3(x,.014,z),.029,BLACK)

func _monitor() -> void:
	if _replace("monitor", Vector3(0,.74,-1.115)):
		# The live view and dashboard sit 2 mm in front of a custom bezel.
		if not _hidden("monitor"):
			_quad(Vector3(-.532,1.329,-1.113),Vector3(.532,1.329,-1.113),
				Vector3(.532,.911,-1.113),Vector3(-.532,.911,-1.113),0xffffff,DISPLAY,
				Vector3.ZERO,Vector3.ZERO,Rect2(0,0,1600./2048.,622./1280.))
		return
	_box(Vector3(0,.751,-1.12),Vector3(.363,.022,.235),BLACK,POLISHED,.005)
	_box(Vector3(0,.92,-1.205),Vector3(.079,.315,.049),METAL,POLISHED,.006)
	_box(Vector3(0,1.105,-1.167),Vector3(.158,.138,.082),BLACK,FLAT,.01)
	var up := Vector3.UP*.224
	var display := Vector3.UP*.209
	var rear := Vector3.FORWARD*.046
	for i in range(48):
		var t := float(i)/48.
		var x1 := (t-.5)*1.11
		var x2 := (t+1./48.-.5)*1.11
		var a := Vector3(x1,1.12,-1.115+.36*x1*x1)
		var b := Vector3(x2,1.12,-1.115+.36*x2*x2)
		var na := Vector3(-x1*.72,0,1).normalized()
		var nb := Vector3(-x2*.72,0,1).normalized()
		_quad(a+up,b+up,b-up,a-up,0x101115,POLISHED,na,nb)
		_quad(b+up+rear,a+up+rear,a-up+rear,b-up+rear,0x191c23,FLAT,-nb,-na)
		_quad(a+up+rear,b+up+rear,b+up,a+up,METAL,POLISHED)
		_quad(a-up,b-up,b-up+rear,a-up+rear,BLACK)
		if i == 0:
			_quad(a+up+rear,a+up,a-up,a-up+rear,METAL,POLISHED)
		if i == 47:
			_quad(b+up,b+up+rear,b-up+rear,b-up,METAL,POLISHED)
		if i > 0 and i < 47:
			a.z += .0018
			b.z += .0018
			_quad(a+display,b+display,b-display,a-display,0xffffff,DISPLAY,na,nb,
				Rect2((i-1)*1600./46./2048.,0,1600./46./2048.,622./1280.))
	_box(Vector3(.533,.901,-1.009),Vector3(.012,.002,.002),0x94ceff,LIGHT)
	_wire(Vector3(-.03,1.03,-1.17),Vector3(-.32,.78,-1.3),Vector3(.4,.9,-1.29),
		Vector3(.265,.6,-1.39),.005)

func _laptop() -> void:
	_frame = Transform3D(Basis(Vector3.UP,.31),Vector3(-.90,.74,-.90))
	if _replace("laptop", _frame.origin, .31):
		if not _hidden("laptop"):
			_quad(Vector3(-.2,.278,-.123),Vector3(.2,.278,-.123),Vector3(.2,.032,-.123),
				Vector3(-.2,.032,-.123),0xffffff,DISPLAY,Vector3.ZERO,Vector3.ZERO,
				Rect2(0,650./1280.,900./2048.,562./1280.))
		_frame = Transform3D.IDENTITY
		return
	_box(Vector3(0,.01,0),Vector3(.416,.016,.275),0x81828a,POLISHED,.003)
	_box(Vector3(0,.0185,.082),Vector3(.148,.002,.088),0x666970,POLISHED)
	_box(Vector3(0,.0198,.082),Vector3(.145,.001,.085),0x8a8c91,POLISHED)
	_box(Vector3(0,.019,-.047),Vector3(.344,.002,.15),BLACK)
	_keys(.021,-.045,.0224,.003)
	_tube(Vector3(-.191,.021,-.13),Vector3(.191,.021,-.13),.008,BLACK)
	_frame *= Transform3D(Basis(Vector3.RIGHT,-.27),Vector3(0,.023,-.13))
	_box(Vector3(0,.13,0),Vector3(.416,.265,.01),0x45474d,POLISHED,.0025)
	_box(Vector3(0,.13,.005),Vector3(.413,.262,.002),0x090b10,POLISHED)
	_quad(Vector3(-.2,.255,.007),Vector3(.2,.255,.007),Vector3(.2,.009,.007),
		Vector3(-.2,.009,.007),0xffffff,DISPLAY,Vector3.ZERO,Vector3.ZERO,
		Rect2(0,650./1280.,900./2048.,562./1280.))
	_frame = Transform3D.IDENTITY
	_wire(Vector3(-.73,.752,-.993),Vector3(-.371,.746,-1.056),Vector3(-.803,.75,-1.244),
		Vector3(-.31,.752,-1.14))
	_box(Vector3(-.304,.753,-1.111),Vector3(.118,.026,.064),0x37383b,POLISHED,.004)
	for i in range(4):
		_box(Vector3(-.34+.021*i,.753,-1.078),Vector3(.014,.007,.001),BLACK)
	_box(Vector3(-.254,.754,-1.078),Vector3(.005,.002,.001),0x64bdcb,LIGHT)

func _phone() -> void:
	_frame = Transform3D(Basis(Vector3.UP,-.43),Vector3(.78,.74,-.79))
	if _replace("phone", _frame.origin, -.43):
		if not _hidden("phone"):
			_quad(Vector3(-.041,.205,.026),Vector3(.041,.205,.026),Vector3(.041,.037,.026),
				Vector3(-.041,.037,.026),0xffffff,DISPLAY,Vector3.ZERO,Vector3.ZERO,
				Rect2(939./2048.,650./1280.,278./2048.,552./1280.))
		_frame = Transform3D.IDENTITY
		return
	_box(Vector3(0,.006,0),Vector3(.144,.012,.139),0x424751,POLISHED,.0027)
	_box(Vector3(0,.049,-.032),Vector3(.066,.089,.018),METAL,POLISHED)
	_frame *= Transform3D(Basis(Vector3.RIGHT,-.28),Vector3(0,.121,.017))
	_box(Vector3.ZERO,Vector3(.092,.187,.012),0x949698,POLISHED,.002)
	_box(Vector3(0,0,.006),Vector3(.091,.186,.003),0x080b10,POLISHED,.001)
	_quad(Vector3(-.041,.084,.009),Vector3(.041,.084,.009),Vector3(.041,-.084,.009),
		Vector3(-.041,-.084,.009),0xffffff,DISPLAY,Vector3.ZERO,Vector3.ZERO,
		Rect2(939./2048.,650./1280.,278./2048.,552./1280.))
	_box(Vector3(0,.078,.01),Vector3(.023,.006,.001),BLACK)
	_frame = Transform3D.IDENTITY

func _keys(y: float, z: float, pitch: float, height: float) -> void:
	for row in range(6):
		var offset := -pitch*7.5
		for j in range(15):
			if row==5 and j>4 and j<10:
				continue
			var wide := pitch*6 if row==5 and j==4 else pitch
			var pos := Vector3(offset+wide*.5,y,z+pitch*(row-2.5))
			var color := 0x22252a if row>0 and j>0 and j<14 else 0x32343a
			_box(pos,Vector3(wide-.002,height,pitch-.002),color,FLAT,height*.24)
			if wide < pitch*2:
				var p := pos+Vector3.UP*(height*.5+.00035)
				var x := Vector3.RIGHT*pitch*.30
				var d := Vector3.BACK*pitch*.30
				_quad(p-x-d,p+x-d,p+x+d,p-x+d,0xffffff,KEYS,Vector3.UP,Vector3.UP,
					Rect2((1235.+j*52.)/2048.,(666.+row*52.)/1280.,46./2048.,46./1280.))
			offset += wide

func _controls() -> void:
	_box(Vector3(.043,.743,-.59),Vector3(.79,.006,.457),0x262629,FLAT,.001)
	_box(Vector3(0,.755,-.55),Vector3(.378,.018,.162),0x111316,POLISHED,.004)
	_keys(.77,-.55,.024,.012)
	_wire(Vector3(-.084,.756,-.63),Vector3(-.107,.763,-.852),Vector3(-.344,.744,-.71),
		Vector3(-.277,.753,-1.079))
	_frame = Transform3D(Basis(Vector3.UP,-.145),Vector3(.313,.746,-.554))
	_frame.basis = _frame.basis.scaled_local(Vector3(1,1,1.68))
	_turn(Vector3.ZERO,[Vector2(.032,0),Vector2(.035,.005),Vector2(.036,.012)],BLACK)
	_turn(Vector3.ZERO,[Vector2(.035,.012),Vector2(.034,.022),Vector2(.029,.032),Vector2(.02,.038),
		Vector2(.01,.041),Vector2(0,.042)],0x414449,FLAT)
	_tube(Vector3(-.004,.036,-.015),Vector3(.004,.036,-.015),.006,BLACK)
	_frame = Transform3D.IDENTITY

func _lamp() -> void:
	var base := Vector3(-1.307,.74,-.944)
	var c := Vector3(-.934,1.644,-.857)
	var axis := Vector3(.47,-.81,.36).normalized()
	var bulb := c+axis*.205
	var custom := _replace("lamp", base)
	if not custom:
		_lamp_body(base,c,axis,bulb)
	if not _hidden("lamp"):
		_lamp_light(bulb,axis,not custom)

func _lamp_body(base: Vector3, c: Vector3, axis: Vector3, bulb: Vector3) -> void:
	_turn(base,[Vector2(0,0),Vector2(.103,0),Vector2(.103,.018),Vector2(.089,.026),
		Vector2(.035,.033),Vector2(.024,.04),Vector2(0,.04)],BLACK,POLISHED,48)
	var a := base+Vector3.UP*.093
	var b := Vector3(-1.424,1.367,-.991)
	_tube(base,a,.022,BLACK)
	for joint in [a,b,c]:
		_tube(joint+Vector3.FORWARD*.035,joint+Vector3.BACK*.035,.023,BLACK)
		_tube(joint+Vector3.BACK*.034,joint+Vector3.BACK*.041,.013,0x69625b)
		_tube(joint+Vector3.BACK*.041,joint+Vector3.BACK*.047,.007,BRASS,POLISHED,-1,6)
	for z in [-.023,.023]:
		var offset := Vector3(0,0,z)
		_tube(a+offset,b+offset,.009,BLACK)
		_tube(b+offset,c+offset,.009,BLACK)
		_tube(a+offset+Vector3.RIGHT*.033,b+offset+Vector3.RIGHT*.033,.005,METAL)
		_tube(a+offset,b+offset*.25+Vector3(.049,-.163,.014),.004,0x494343)
	_tube(a,a+Vector3.RIGHT*.04,.014,BLACK)
	_tube(b,b+Vector3.RIGHT*.04,.015,BLACK)
	var brace := b.lerp(c,.41)
	_tube(b+Vector3(.025,-.087,0),brace,.005,METAL)
	for i in range(18):
		var x := (b+Vector3(.025,-.087,0)).lerp(brace,.14+i*.036)
		_tube(x,x+Vector3(.003,.003,.001),.009,0x9e8d70,POLISHED,-1,8)
	_wire(base,b+Vector3.FORWARD*.19,a+Vector3.FORWARD*.19,b)
	_wire(b,b+Vector3(.007,.139,-.116),c+Vector3(-.012,.119,-.014),c)
	_tube(c,c+axis*.092,.032,BLACK)
	_tube(c+axis*.054,c+axis*.065,.034,BRASS)
	_frame = Transform3D(Basis(Quaternion(Vector3.UP,-axis)),bulb)
	_turn(Vector3.ZERO,[Vector2(.125,0),Vector2(.124,.029),Vector2(.106,.07),Vector2(.063,.116),
		Vector2(.049,.119),Vector2(.048,.147),Vector2(.042,.16),Vector2(0,.161)],BLACK,POLISHED,40)
	_turn(Vector3.ZERO,[Vector2(.118,.006),Vector2(.118,-.001),Vector2(.125,-.001),
		Vector2(.125,.003)],0x966545,POLISHED,40)
	_tube(Vector3(0,.007,0),Vector3(0,.002,0),.118,0xffdf98,LIGHT,-1,40)
	_tube(Vector3.ZERO,Vector3(0,-.016,0),.05,0xfff7d9,LIGHT,.029)
	_frame = Transform3D.IDENTITY

func _lamp_light(bulb: Vector3, axis: Vector3, scatter_visible: bool) -> void:
	var amber := OmniLight3D.new()
	amber.light_color = Color("ffba69")
	amber.light_energy = 1.12
	amber.light_specular = .44
	amber.omni_range = 1.04
	amber.omni_attenuation = 1.65
	amber.position = bulb+axis*.051
	add_child(amber)
	var cone := SpotLight3D.new()
	cone.position = bulb
	cone.light_color = Color("ffd593")
	cone.light_energy = 1.17
	cone.light_specular = .23
	cone.spot_range = 1.5
	cone.spot_angle = 39.
	cone.spot_angle_attenuation = .69
	add_child(cone)
	cone.look_at(bulb+axis,Vector3.UP)
	if not scatter_visible:
		return
	# A small veil of lens scatter around the exposed bulb in compatibility mode.
	var bloom := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(.66,.66)
	bloom.mesh = quad
	bloom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bloom.position = bulb + axis*.038
	var scatter := ShaderMaterial.new()
	scatter.shader = Shader.new()
	scatter.shader.code = """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never;
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 v = UV - .5;
	float glow = pow(max(0.,1.-length(v)*2.), 3.);
	ALBEDO = vec3(1.,.52,.14);
	ALPHA = glow*.54;
}
"""
	bloom.material_override = scatter
	add_child(bloom)

func _picture(texture: Texture2D, custom: bool) -> void:
	# The frame is part of the desktop mesh. Only the print needs its own texture.
	_frame = ScenePack.pose(_layout.frame,.74)
	if not custom:
		_box(Vector3(0,.009,0),Vector3(.182,.018,.083),METAL,POLISHED,.004)
		_frame.basis *= Basis(Vector3.RIGHT,-.12)
		_box(Vector3(0,.122,0),Vector3(.206,.228,.024),BRASS,POLISHED,.004)
		_box(Vector3(0,.122,.012),Vector3(.191,.213,.004),0xe4d8ba)
	var print_mesh := QuadMesh.new()
	print_mesh.size = Vector2(.172,.194)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = texture
	var crop := print_mesh.size.aspect()/texture.get_size().aspect()
	paper.uv1_scale = Vector3(minf(1.,crop),minf(1.,1./crop),1.)
	paper.uv1_offset = (Vector3.ONE-paper.uv1_scale)*.5
	paper.roughness = .72
	var photo := MeshInstance3D.new()
	photo.name = "FounderPortrait"
	photo.mesh = print_mesh
	photo.material_override = paper
	photo.transform = _frame.translated_local(Vector3(0,.122,.015))
	add_child(photo)
	_frame = Transform3D.IDENTITY

func _cup() -> void:
	_frame = ScenePack.pose(_layout.cup,.74)
	_tube(Vector3.ZERO,Vector3.UP*.006,.062,0x473129,POLISHED,-1,36)
	var bone := 0xe9dabd
	_turn(Vector3.ZERO,[Vector2(.039,.006),Vector2(.045,.012),Vector2(.049,.019),
		Vector2(.052,.112),Vector2(.051,.115),Vector2(.048,.115),Vector2(.047,.111),
		Vector2(.045,.035),Vector2(0,.035)],bone,POLISHED,36)
	_tube(Vector3.UP*.076,Vector3.UP*.079,.0465,0x31160c,POLISHED,-1,36)
	_turn(Vector3.ZERO,[Vector2(.044,.0793),Vector2(.046,.0809)],0xac6227,POLISHED,36)
	_wire(Vector3(-.048,.092,0),Vector3(-.104,.104,0),Vector3(-.106,.039,0),
		Vector3(-.046,.027,0),.008,bone)
	_frame = Transform3D.IDENTITY

func _books(at: Array, w: float, h: float, colors: Array) -> void:
	var y := .74
	for cover in colors:
		_frame = ScenePack.pose(at,y).rotated_local(Vector3.UP,_rng.randf_range(-.07,.07))
		_box(Vector3(0,.016,0),Vector3(w-.004,.027,h-.008),0xdbcfae)
		_box(Vector3(0,.0015,0),Vector3(w,.003,h),cover)
		_box(Vector3(0,.031,0),Vector3(w,.003,h),cover)
		_box(Vector3(-w*.5,.016,0),Vector3(.008,.032,h),cover,POLISHED,.002)
		for j in range(4):
			_box(Vector3(.011,.006+j*.006,h*.5-.0039),Vector3(w-.03,.0006,.0004),0xc6af8b)
		for j in [-1,1]:
			_box(Vector3(-w*.5-.004,.016,j*h*.37),Vector3(.002,.025,.004),BRASS)
		y += .0325
	_frame = Transform3D.IDENTITY

func _stationery() -> void:
	for i in range(3):
		_frame = Transform3D(Basis(Vector3.UP,-.19+.12*i),Vector3(-.931,.741+i*.001,-.493))
		_box(Vector3.ZERO,Vector3(.397,.001,.236),0xdad4c3)
	_frame = Transform3D(Basis(Vector3.UP,.14),Vector3(-.966,.744,-.485))
	_box(Vector3(0,.001,0),Vector3(.365,.003,.253),0x503528)
	_box(Vector3(0,.008,0),Vector3(.359,.011,.246),0xe6d9b7)
	_quad(Vector3(-.178,.014,-.121),Vector3(.178,.014,-.121),Vector3(.178,.014,.121),
		Vector3(-.178,.014,.121),0xffffff,PAPER)
	_box(Vector3(0,.014,0),Vector3(.003,.002,.244),0x937e68)
	for i in range(21):
		var z := i*.0115-.116
		_tube(Vector3(-.009,.017,z),Vector3(.009,.017,z),.0012,BLACK)
	_frame = Transform3D.IDENTITY
	_tube(Vector3(-.651,.747,-.557),Vector3(-.716,.747,-.392),.006,0x162030)
	_tube(Vector3(-.646,.747,-.569),Vector3(-.651,.747,-.557),.001,BRASS,POLISHED,.006)
	_tube(Vector3(-.714,.747,-.396),Vector3(-.716,.747,-.392),.0063,BRASS)
	for i in range(3):
		_frame = Transform3D(Basis(Vector3.UP,_rng.randf_range(-.24,.24)),Vector3(.57+i*.063,.741+i*.001,-.59))
		_box(Vector3.ZERO,Vector3(.076,.0008,.076),[0xd5995b,0xd5bb76,0xb4d3c5][i])
		for j in range(3):
			_box(Vector3(-.008,.0006,-.019+j*.012),Vector3(.041-j*.005,.0003,.0018),0x614334)
	_frame = Transform3D.IDENTITY

func _plant() -> void:
	_frame = ScenePack.pose(_layout.plant,.74)
	_turn(Vector3.ZERO,[Vector2(.077,0),Vector2(.084,.005),Vector2(.087,.013),
		Vector2(.099,.167),Vector2(.098,.173),Vector2(.087,.175),Vector2(.087,.144)],0xada192,FLAT,36)
	_tube(Vector3.UP*.135,Vector3.UP*.148,.089,0x39241b,FLAT)
	for i in range(33):
		var angle := 2.39996*i
		var out := Vector3(cos(angle),0,sin(angle))
		var side := out.cross(Vector3.UP)
		var end := out*_rng.randf_range(.08,.22)+Vector3.UP*_rng.randf_range(.21,.61)
		var mid := end*.44+Vector3.UP*.121
		var center := end*.74+Vector3.UP*.132
		_tube(Vector3.UP*.14,mid,.002,0x465128,FLAT,-1,5)
		var p := mid
		var l := mid
		var r := mid
		var leaf: int = [0x406132,0x56753d,0x66873f,0x2c542e,0x365934][i%5]
		for j in range(1,8):
			var t := float(j)/7.
			var q := mid.bezier_interpolate(center,center+out*.03,end,t)
			var w := sin(t*PI)*.042
			var u := q + side*w-Vector3.UP*w*.36
			var v := q - side*w-Vector3.UP*w*.36
			_quad(p,q,u,l,leaf)
			_quad(p,r,v,q,leaf)
			_quad(p,l,u,q,0x30402a)
			_quad(p,q,v,r,0x30402a)
			p = q
			l = u
			r = v
	_frame = Transform3D.IDENTITY

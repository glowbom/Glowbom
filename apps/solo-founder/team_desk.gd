extends Node3D
## Metres, measured from the operator's seat. Each desk is one indexed mesh
## and one material. Assigning work changes the displays without rebuilding it.

const ScenePack := preload("res://scene_pack.gd")
const Kit := preload("res://model_kit.gd")
const WALNUT = preload("res://props/walnut.webp")
const SCREENS = preload("res://props/displays.webp")
const PAPER = preload("res://props/notebook.webp")
const INK := 0x17191f
const IRON := 0x333841
const SILVER := 0x9c9ea2
const BRASS := 0xae7840
const IVORY := 0xe7dac2
const JOBS := ["vacant","idle","contract","sales","hosting"]

enum Form { BLOCK, CYLINDER, BELL, POT, BALL, LEAF, PLANE }
enum Finish { MATTE, SATIN, TIMBER, SCREEN, SECONDARY, PAPERWORK, KEYS, LIGHT, TRIM, FELT }

# The same finish shader handles painted hardware, textured wood and emissive
# screens. Vertex alpha holds the finish ID, not opacity. Colour is per prop.
const FINISH_SHADER := """
shader_type spatial;
uniform sampler2D city : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pages : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D apps : source_color, filter_linear_mipmap_anisotropic;
uniform int job = 0;
uniform int person = 0;
uniform bool selected = false;
uniform vec2 pool = vec2(5.);
uniform vec2 stand;
uniform vec2 controls = vec2(.043,-.53);
uniform vec2 cup = vec2(5.);
uniform vec2 pot = vec2(5.);
uniform vec2 lamp_base = vec2(5.);
uniform vec2 book = vec2(5.);
varying vec3 pt;
void vertex(){
	pt=VERTEX;
}

float contact(vec2 at,vec2 span) {
	vec2 s=(pt.xz-at)/span;
	return 1.-smoothstep(.32,1.,dot(s,s));
}

vec3 panel(vec2 uv, bool aux) {
	if(job==0) {
		// Unassigned seats cycle through three crops of the studio's skyline.
		int scene=person%3;
		vec2 p=vec2(.052,.074)+uv*vec2(.649,.79);
		if(scene==1) p=vec2(.312,.15)+uv*vec2(.664,.816);
		if(scene==2) p=vec2(.02,.108)+uv*vec2(.49,.618);
		if(aux) p=vec2(.055,.125)+uv*vec2(.201,.738);
		vec3 sky=texture(city,p).rgb;
		vec3 tint=scene==1?vec3(.65,.58,.77):vec3(.44,.65,.91);
		return sky*tint+vec3(.025,.043,.084);
	}
	// Crop the code, project board, deployment log or chart from the atlas.
	vec4 area=vec4(5.,5.,1074.,612.);
	vec3 tint=vec3(.22,.82,.72);
	if(job==2) {
		area=vec4(5.,654.,890.,554.);
		tint=vec3(.62,.55,.96);
	} else if(job==3) {
		area=vec4(1114.,240.,464.,316.);
		tint=vec3(.27,.87,.67);
	} else if(job==4) {
		area=vec4(271.,47.,772.,531.);
		tint=vec3(.29,.67,1.);
	} else if(person==1||person==6||person==10) {
		area=vec4(5.,654.,890.,554.);
	}
	if(aux) area=job==2?vec4(1108.,237.,470.,320.):vec4(4.,651.,469.,547.);
	vec3 c=texture(apps,(area.xy+uv*area.zw)/vec2(2048.,1280.)).rgb;
	if(job==1) c*=.72;
	if(job==4) c*=vec3(.71,1.05,1.22);
	if(uv.y>.954) c=mix(c,tint,.60);
	return c*1.26+vec3(.034,.057,.089);
}

void fragment() {
	int kind=int(COLOR.a*255.+.5);
	vec3 c=COLOR.rgb;
	vec3 emission=vec3(0.);
	float metal=0.;
	float rough=.68;
	float lamp=contact(pool,vec2(.52,.47));
	vec3 bounced=vec3(.24,.116,.046)*lamp*float(job>0);
	float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	if(kind==1) {
		rough=.33;
		metal=.41;
		c+=.048*fresnel;
	} else if(kind==2) {
		vec2 grain=vec2(pt.x*.62+float(person)*.18,(pt.z+.19)*3.72+pt.y*5.6);
		c*=texture(wood,grain).rgb;
		rough=.49;
		float ao=contact(stand,vec2(.243,.169));
		ao=max(ao,contact(controls,vec2(.48,.235)));
		ao=max(ao,contact(cup,vec2(.094)));
		ao=max(ao,contact(pot,vec2(.142)));
		ao=max(ao,contact(lamp_base,vec2(.145)));
		ao=max(ao,contact(book,vec2(.19,.13)));
		c*=1.-.71*ao;
		if(pt.y>.74) {
			emission+=c*bounced*1.56;
			if(job>0) emission+=vec3(.054,.089,.173)*contact(stand+vec2(0.,.20),vec2(.474,.272));
		}
	} else if(kind==3||kind==4) {
		c=vec3(.006,.008,.014);
		rough=.22;
		emission=panel(UV,kind==4)+vec3(.17,.20,.29)*fresnel;
		if(selected && (UV.y<.018||UV.y>.982||UV.x<.009||UV.x>.991)) {
			emission+=vec3(.88,.54,.19);
		}
		emission+=vec3(.11,.055,.018)*pow(1.-UV.x,3.)*(1.-UV.y);
	} else if(kind==5) {
		c*=texture(pages,UV).rgb;
		rough=.89;
	} else if(kind==6) {
		c=texture(apps,(vec2(1232.,663.)+UV*vec2(780.,312.))/vec2(2048.,1280.)).rgb;
		c*=1.-.52*step(.9,max(fract(UV.x*15.),fract(UV.y*6.)));
	} else if(kind==7) {
		emission=c*(1.23*float(job>0));
		c*=.06;
	} else if(kind==8) {
		if(selected) emission=vec3(1.,.636,.223);
		c*=.38;
		rough=.28;
		metal=.48;
	} else if(kind==9) {
		c*=1.-.61*contact(vec2(-.045,-.52),vec2(.26,.119))-.32*contact(vec2(.24,-.53),vec2(.068,.087));
		rough=.95;
	}
	if(pt.y>=.75&&kind!=2) emission+=c*bounced;
	ALBEDO=c;
	ROUGHNESS=rough;
	METALLIC=metal;
	EMISSION=emission;
}
"""

class Resources:
	var shader: Shader
	var forms := {}
	var meshes := {}

var _assets: Resources
var replacements := {}
var _finish := ShaderMaterial.new()
var _anchors := {}
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uv := PackedVector2Array()
var _triangles := PackedInt32Array()
var _frame := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()

func _path(slot: String) -> String:
	return replacements[slot] if replacements.get(slot,"") else Kit.path_for(slot)

func _replace(slot: String, anchor: Vector3) -> bool:
	var path := _path(slot)
	if not path:
		return false
	# Only venue-specific overrides need a direct model path.
	if not replacements.get(slot,""):
		Kit.mount(self,slot).position = anchor
	elif path!="none":
		Kit.mount(self,path,"root",slot).position = anchor
	return true

func setup(index: int, resources: Resources) -> void:
	_assets = resources
	if _assets.shader == null:
		_assets.shader = Shader.new()
		_assets.shader.code = FINISH_SHADER
	_finish.shader = _assets.shader
	_finish.set_shader_parameter("wood", WALNUT)
	_finish.set_shader_parameter("city",ScenePack.sky_texture())
	_finish.set_shader_parameter("pages", PAPER)
	_finish.set_shader_parameter("apps", SCREENS)
	_finish.set_shader_parameter("person", index)
	var profile := index%6
	var main_x: float = [.085,0.,.05,.083,-.04,0.][profile]
	var pool: Vector2 = [Vector2(5,5),Vector2(.56,-.73),Vector2(5,5),
		Vector2(.502,-.65),Vector2(-.46,-.73),Vector2(5,5)][profile]
	# Each station gets its own instances even if its baked geometry is cached.
	var table := _replace("office_desk", Vector3(0,0,-.71))
	var controls := _replace("office_controls", Vector3(0,.75,-.52))
	var computer := _replace("office_computer", Vector3(0,.75,-.71))
	var objects := _replace("office_objects", Vector3(0,.75,-.71))
	var blank := _path("office_computer")=="none"
	if _path("office_controls")=="none":
		_finish.set_shader_parameter("controls",Vector2(5,5))
	if not objects:
		_finish.set_shader_parameter("pool",pool)
	var stand := Vector2(0,-.914) if computer else Vector2(main_x,-.914)
	_finish.set_shader_parameter("stand", Vector2(5,5) if blank else stand)
	if not _assets.meshes.has(index):
		_rng.seed = 8304+index
		if not table:
			_table(index)
		if not controls:
			_peripherals(profile)
		if not computer:
			_equipment(index,profile,main_x)
		elif not blank:
			# Custom equipment still shows the selected agent's current job.
			_part(Form.PLANE,Vector3(0,1.125,-.948),Vector3(.75,.36,1.),0xffffff,Finish.SCREEN)
		if not objects:
			_objects(index,profile)
		_assets.meshes[index] = {"mesh":null if _vertices.is_empty() else _bake(), "anchors":_anchors}
	if _assets.meshes[index].mesh == null:
		return
	for key in _assets.meshes[index].anchors:
		_finish.set_shader_parameter(key,_assets.meshes[index].anchors[key])
	var model := MeshInstance3D.new()
	model.name = "Workstation"
	model.mesh = _assets.meshes[index].mesh
	model.material_override = _finish
	add_child(model)

func configure(job: String, selected: bool) -> void:
	_finish.set_shader_parameter("job",maxi(0,JOBS.find(job)))
	_finish.set_shader_parameter("selected",selected)

# Build a handful of reusable unit solids, then append transformed copies.
func _form(kind: int) -> Array:
	if _assets.forms.has(kind):
		return _assets.forms[kind]
	var source: PrimitiveMesh
	match kind:
		Form.BLOCK:
			source = BoxMesh.new()
		Form.PLANE:
			source = QuadMesh.new()
		Form.BALL,Form.LEAF:
			var sphere := SphereMesh.new()
			sphere.radial_segments = 10 if kind==Form.BALL else 6
			sphere.rings = 5 if kind==Form.BALL else 3
			source = sphere
		_:
			var turned := CylinderMesh.new()
			turned.height = 1.
			turned.radial_segments = 14
			turned.rings = 0
			if kind == Form.BELL:
				turned.top_radius = .222
			if kind == Form.POT:
				turned.bottom_radius = .381
			source = turned
	var data := source.get_mesh_arrays()
	if kind == Form.LEAF:
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		for i in points.size():
			points[i].z += .56*pow(points[i].y+.5,2.)
		data[Mesh.ARRAY_VERTEX] = points
	_assets.forms[kind] = data
	return data

func _part(kind: int, p: Vector3, size: Vector3, color: int, finish := Finish.MATTE, basis := Basis.IDENTITY) -> void:
	var geo := _form(kind)
	var first := _vertices.size()
	var pose := _frame*Transform3D(basis.scaled_local(size),p)
	var points: PackedVector3Array = geo[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = geo[Mesh.ARRAY_NORMAL]
	_vertices.append_array(pose*points)
	var inv := pose.basis.inverse().transposed()
	var value := Color.hex((color<<8)|finish)
	for n in normals:
		_normals.append((inv*n).normalized())
		_colors.append(value)
	_uv.append_array(geo[Mesh.ARRAY_TEX_UV])
	for i in geo[Mesh.ARRAY_INDEX]:
		_triangles.append(first+i)

func _bake() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_INDEX] = _triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_vertices.clear()
	_normals.clear()
	_colors.clear()
	_uv.clear()
	_triangles.clear()
	return mesh

func _box(p: Vector3, size: Vector3, color: int, finish := Finish.MATTE) -> void:
	_part(Form.BLOCK,p,size,color,finish)

func _rod(a: Vector3, b: Vector3, d: float, color: int) -> void:
	var basis := Basis(Quaternion(Vector3.UP,a.direction_to(b)))
	_part(Form.CYLINDER,(a+b)*.5,Vector3(d,a.distance_to(b),d),color,Finish.SATIN,basis)

func _top(p: Vector3, size: Vector2, color: int, kind: int) -> void:
	_part(Form.PLANE,p,Vector3(size.x,size.y,1),color,kind,Basis(Vector3.RIGHT,-PI/2.))

func _table(index: int) -> void:
	var wood: int = [0xf7f1e9,0xfffdff,0xc9b8a7,0xd8c9bb,0xe8e5ea,0xfff0d4][index%6]
	_box(Vector3(0,.726,-.71),Vector3(1.84,.048,.8),wood,Finish.TIMBER)
	_box(Vector3(0,.695,-.71),Vector3(1.839,.014,.799),BRASS,Finish.TRIM)
	_box(Vector3(0,.675,-.71),Vector3(1.795,.032,.748),INK,Finish.SATIN)
	_box(Vector3(0,.604,-.959),Vector3(1.59,.116,.119),IRON)
	for x in [-.784,.784]:
		_box(Vector3(x,.336,-.754),Vector3(.074,.639,.104),0x242530,Finish.SATIN)
		_box(Vector3(x,.619,-.721),Vector3(.092,.068,.663),INK,Finish.SATIN)
		_box(Vector3(x,.042,-.701),Vector3(.087,.054,.718),INK,Finish.SATIN)
		for z in [-.408,-.988]:
			_part(Form.CYLINDER,Vector3(x,.009,z),Vector3(.064,.018,.064),INK)
		_box(Vector3(x,.476,-.754),Vector3(.078,.017,.108),BRASS,Finish.SATIN)
	# Slim drawer with a recessed finger pull. The rest stays clear for the chair.
	var side := -1. if index%2==0 else 1.
	_box(Vector3(.572*side,.582,-.682),Vector3(.327,.151,.524),0xb29b88,Finish.TIMBER)
	_box(Vector3(.572*side,.603,-.417),Vector3(.146,.018,.011),INK,Finish.SATIN)

func _peripherals(profile: int) -> void:
	var fabric: int = [0x2e3540,0x7d6154,0x333332,0x413933,0x38474b,0x453c38][profile]
	_box(Vector3(.036,.753,-.525),Vector3(.68,.006,.344),fabric,Finish.FELT)
	_box(Vector3(-.045,.763,-.52),Vector3(.367,.014,.143),IRON if profile in [0,2] else SILVER,Finish.SATIN)
	_top(Vector3(-.045,.771,-.52),Vector2(.359,.135),INK,Finish.KEYS)
	_part(Form.BALL,Vector3(.24,.771,-.53),Vector3(.073,.039,.115),
		IVORY if profile in [1,3,4,5] else IRON,Finish.SATIN,Basis(Vector3.UP,-.135))
	_box(Vector3(.24,.79,-.549),Vector3(.008,.006,.023),INK)
	# A braided lead from the keyboard to the stand.
	var a := Vector3(-.102,.761,-.591)
	for i in range(1,6):
		var b := Vector3(-.102,.761,-.591).bezier_interpolate(Vector3(-.157,.764,-.804),
			Vector3(.032,.758,-.69),Vector3(.022,.759,-.879),i*.2)
		_rod(a,b,.005,INK)
		a = b

func _equipment(index: int, profile: int, main_x: float) -> void:
	var apple := profile in [1,3,4,5] or index>=10
	var metal := SILVER if apple else IRON
	var width: float = [.774,.829,.781,.793,.731,.91][profile]
	var center := Vector3(main_x,1.119,-.952)
	_box(center+Vector3(0,-.359,.042),Vector3(.283,.017,.182),metal,Finish.SATIN)
	_box(center+Vector3(0,-.219,-.029),Vector3(.103,.277,.039),metal,Finish.SATIN)
	_box(center+Vector3(0,-.061,-.038),Vector3(.195,.135,.079),metal,Finish.SATIN)
	_monitor(center,width,.394,metal,0.,false)
	match profile:
		0,3:
			_laptop(Vector3(-.564,.75,-.736),profile==3)
		2,4:
			var side := -1. if profile==2 else 1.
			var other := Vector3(.596*side,1.10,-.817)
			_box(Vector3(other.x,.76,-.829),Vector3(.184,.017,.188),metal,Finish.SATIN)
			_box(Vector3(other.x,.91,-.853),Vector3(.046,.281,.039),metal,Finish.SATIN)
			_monitor(other,.307,.463,metal,-side*.523,true)
		5:
			_box(Vector3(-.546,.778,-.757),Vector3(.197,.053,.197),SILVER,Finish.SATIN)
			_box(Vector3(-.608,.779,-.657),Vector3(.012,.005,.004),0xa4d6fa,Finish.LIGHT)
			_box(Vector3(-.513,.779,-.657),Vector3(.056,.004,.004),INK)
	if index>=6 and index<10:
		# Low-profile rack for the remote hosts.
		_box(Vector3(.535,.201,-.903),Vector3(.258,.374,.313),INK)
		for i in 4:
			_box(Vector3(.54,.073+.084*i,-.741),Vector3(.227,.068,.017),IRON,Finish.SATIN)
			_box(Vector3(.481,.073+.084*i,-.731),Vector3(.025,.011,.006),0x81d7dc,Finish.LIGHT)

func _monitor(at: Vector3, w: float, h: float, metal: int, yaw: float, secondary: bool) -> void:
	_frame = Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-.064),at)
	_box(Vector3(0,0,-.014),Vector3(w,h,.029),metal,Finish.SATIN)
	_box(Vector3(0,0,.002),Vector3(w-.003,h-.003,.009),INK)
	_box(Vector3(0,-h*.5+.009,.008),Vector3(w-.004,.017,.004),metal,Finish.SATIN)
	_part(Form.PLANE,Vector3(0,.005,.007),Vector3(w-.019,h-.032,1.),0xffffff,
		Finish.SECONDARY if secondary else Finish.SCREEN)
	_box(Vector3(0,.04,-.031),Vector3(w*.21,.013,.006),BRASS,Finish.TRIM)
	_box(Vector3(w*.435,-h*.5+.008,.011),Vector3(.022,.004,.002),0x91d9ce,Finish.LIGHT)
	_frame = Transform3D.IDENTITY

func _laptop(at: Vector3, mac: bool) -> void:
	var metal := 0x878b95 if mac else 0x24262b
	_frame = Transform3D(Basis(Vector3.UP,.324),at)
	_box(Vector3(0,.008,0),Vector3(.396,.016,.259),metal,Finish.SATIN)
	_top(Vector3(0,.017,-.042),Vector2(.342,.138),INK,Finish.KEYS)
	_box(Vector3(0,.017,.077),Vector3(.145,.001,.072),0x6e727b if mac else INK,Finish.SATIN)
	if not mac:
		_part(Form.BALL,Vector3(0,.021,-.051),Vector3.ONE*.013,0xc74535)
	_frame *= Transform3D(Basis(Vector3.RIGHT,-.277),Vector3(0,.014,-.124))
	_box(Vector3(0,.125,0),Vector3(.396,.252,.012),metal,Finish.SATIN)
	_part(Form.PLANE,Vector3(0,.127,.007),Vector3(.377,.228,1),0xffffff,Finish.SECONDARY)
	_frame = Transform3D.IDENTITY

func _objects(index: int, profile: int) -> void:
	var accent: int = [0x386077,0xb16d4a,0xac7036,0x3f535d,0x815f57,0x587c74][profile]
	match profile:
		0:
			_cup(.486,-.594,accent,true)
			_plant(Vector3(.749,.75,-.936),.88,IVORY)
			_notebook(.697,-.49,-.124)
			_stack(-.603,-.453,accent)
		1:
			_lamp(.742,true)
			_cup(-.442,-.679,IVORY,false)
			_plant(Vector3(-.737,.75,-.936),1.17,accent)
			_notebook(.601,-.535,.123)
			_stack(-.666,-.473,accent)
		2:
			_plant(Vector3(.746,.75,-.909),1.09,0x855435)
			_cup(-.493,-.495,accent,false)
			_stack(.631,-.527,accent)
			_speaker(.536)
		3:
			_lamp(.753,false)
			_cup(.518,-.817,accent,false)
			_notebook(.642,-.489,-.093)
			_stack(-.62,-.445,0x804626)
		4:
			_lamp(-.738,false)
			_cup(.561,-.508,accent,true)
			_notebook(-.586,-.559,.269)
			_speaker(-.545)
		5:
			_plant(Vector3(.712,.75,-.928),1.22,0xbe7d54)
			_cup(.468,-.719,accent,false)
			_notebook(-.567,-.477,.107)
			_stack(.697,-.489,0x633838)
	# A different stack of marked-up pages on otherwise similar remote desks.
	if index >= 6:
		for j in 3:
			_frame = Transform3D(Basis(Vector3.UP,.15*j),Vector3(.087*j-.146,.751,-.764))
			_box(Vector3(0,.001,0),Vector3(.074,.001,.073),[0xe4a058,0xe2c070,0x8cbab5][j])
		_frame = Transform3D.IDENTITY

func _stack(x: float, z: float, tint: int) -> void:
	_anchors.book = Vector2(x,z)
	for j in 2:
		_frame = Transform3D(Basis(Vector3.UP,_rng.randf_range(-.17,.17)),Vector3(x,.75+.036*j,z))
		_box(Vector3(0,.017,0),Vector3(.234,.034,.157),IVORY)
		var color := tint if j==1 else IRON
		_box(Vector3(0,.034,0),Vector3(.24,.004,.164),color)
		_box(Vector3(0,.018,.081),Vector3(.24,.036,.006),color)
		_box(Vector3(-.087,.018,.085),Vector3(.008,.031,.002),BRASS)
	_frame = Transform3D.IDENTITY

func _notebook(x: float, z: float, yaw: float) -> void:
	_anchors.book = Vector2(x,z)
	_frame = Transform3D(Basis(Vector3.UP,yaw),Vector3(x,.75,z))
	_box(Vector3(0,.004,0),Vector3(.298,.008,.206),0x4b3427)
	_box(Vector3(0,.012,0),Vector3(.291,.009,.199),IVORY)
	_top(Vector3(0,.017,0),Vector2(.29,.198),0xe6daca,Finish.PAPERWORK)
	_box(Vector3(0,.018,0),Vector3(.005,.002,.193),0x543929)
	_rod(Vector3(.038,.023,.069),Vector3(.117,.023,-.056),.008,INK)
	_frame = Transform3D.IDENTITY

func _speaker(x: float) -> void:
	_box(Vector3(x,.853,-.97),Vector3(.125,.202,.147),IRON,Finish.SATIN)
	for i in 2:
		var p := Vector3(x,.811+i*.097,-.898)
		_rod(p,p+Vector3.BACK*.012,.099 if i==0 else .051,INK)

func _cup(x: float, z: float, tint: int, tall: bool) -> void:
	_anchors.cup = Vector2(x,z)
	_frame = Transform3D(Basis(Vector3.UP,-.47),Vector3(x,.75,z))
	_part(Form.CYLINDER,Vector3(0,.003,0),Vector3(.129,.006,.129),0x543934)
	if tall:
		_part(Form.POT,Vector3(0,.084,0),Vector3(.101,.155,.101),IVORY)
		_part(Form.POT,Vector3(0,.086,0),Vector3(.107,.073,.107),tint)
		_part(Form.CYLINDER,Vector3(0,.167,0),Vector3(.105,.016,.105),INK)
	else:
		_part(Form.CYLINDER,Vector3(0,.064,0),Vector3(.105,.116,.105),tint,Finish.SATIN)
		_part(Form.CYLINDER,Vector3(0,.122,0),Vector3(.092,.003,.092),0x371c0e)
		for j in range(5):
			var a := Vector3(-.044,.063,0)+Vector3.UP.rotated(Vector3.BACK,j*PI/5)*.035
			var b := Vector3(-.044,.063,0)+Vector3.UP.rotated(Vector3.BACK,(j+1)*PI/5)*.035
			_rod(a,b,.013,tint)
	_frame = Transform3D.IDENTITY

func _plant(at: Vector3, s: float, color: int) -> void:
	_anchors.pot = Vector2(at.x,at.z)
	_part(Form.POT,at+Vector3.UP*.084*s,Vector3(.181,.168,.181)*s,color)
	_part(Form.CYLINDER,at+Vector3.UP*.171*s,Vector3(.19,.023,.19)*s,color)
	_part(Form.CYLINDER,at+Vector3.UP*.185*s,Vector3(.166,.004,.166)*s,0x352118)
	for i in range(15):
		var angle := i*2.399
		var tilt := _rng.randf_range(.03,1.07)
		var length := (.335-.176*tilt)*s
		var axis := Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,tilt)
		var middle := at + Vector3.UP*.164*s + axis*Vector3.UP*length*.47
		_part(Form.LEAF,middle,Vector3(.088*s,length,.054*s),
			[0x456d33,0x305a35,0x768a43,0x507541][i%4],Finish.MATTE,axis)

func _lamp(x: float, brass: bool) -> void:
	var metal := BRASS if brass else INK
	var base := Vector3(x,.75,-.887)
	_anchors.lamp_base = Vector2(base.x,base.z)
	_part(Form.CYLINDER,base+Vector3.UP*.013,Vector3(.206,.026,.206),metal,Finish.SATIN)
	var elbow := base + Vector3(.047*signf(x),.307,-.097)
	var top := base + Vector3(-.192*signf(x),.519,.099)
	if brass:
		_rod(base,base+Vector3.UP*.492,.018,metal)
		_rod(base+Vector3.UP*.492,top,.019,metal)
	else:
		for shift in [-.016,.016]:
			var d := Vector3(0,0,shift)
			_rod(base+d,elbow+d,.013,metal)
			_rod(elbow+d,top+d,.013,metal)
		_rod(elbow-Vector3.BACK*.038,elbow+Vector3.BACK*.038,.037,BRASS)
	_rod(top,top-Vector3.UP*.048,.051,metal)
	_frame = Transform3D(Basis(Vector3.BACK,-.303*signf(x))*Basis(Vector3.RIGHT,-.26),top)
	_part(Form.BELL,Vector3(0,-.096,0),Vector3(.209,.122,.209),metal,Finish.SATIN)
	_part(Form.CYLINDER,Vector3(0,-.16,0),Vector3(.204,.013,.204),0xffdd9b,Finish.LIGHT)
	_frame = Transform3D.IDENTITY

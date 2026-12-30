extends Node3D
## Local -Z is forward. All dimensions are in metres, relative to the soles.

const NAVY := Color("#272d34")
const DENIM := Color("#445058")
const SHOE := Color("#443a30")
const WEBBING := Color("#181e24")
const CANVAS := Color("#324743")
const TRIM := Color("#bd8752")
const LINEN := Color("#c0b8a7")
const HAIR := Color("#342923")
const THIGH := 0.41
const SHIN := 0.395
const HEEL := 0.108
const DIGIT_SPREAD := [0.4, -0.08, -0.23, -0.38]

var skin := Color("#bc876b")
var beard := true
var hips: Node3D
var chest: Node3D
var head: Node3D
var pack: Node3D
var shade: MeshInstance3D
var thighs: Array[Node3D] = []
var calves: Array[Node3D] = []
var shoes: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var wrists: Array[Node3D] = []
var fingers: Array[Array] = []
var fingertips: Array[Array] = []
var cloth := StandardMaterial3D.new()
var batch := SurfaceTool.new()
var jacket: Color
var shorts: bool
var running_top: bool
var trainers: bool
var backpack: bool
var fabric: Color
var cap: Color
var band: Color
var sock: Color
var shoe: Color
var shorts_color: Color
var time := 0.0
var phase := 0.0
var pace := 0.0
var jump := 0.0
var _biped := {}
var _grounded := true
var _landing := 0.0
var _hair := HAIR
var _robot := false
var _shell: Color
var _accent: Color
var _articulated := false
var _pose_joints: Dictionary[String, Node3D] = {}
var _stride_lift := 0.0


func build(config: Dictionary, look: Dictionary = {}) -> void:
	if hips != null:
		hips.queue_free()
		shade.queue_free()
		_pose_joints.clear()
		for bones in [thighs, calves, shoes, shoulders, elbows, wrists, fingers, fingertips]:
			bones.clear()
	# Visitors already have their own skin and beard, and no game settings.
	var game: Dictionary = config.get("game", {})
	var hero: Dictionary = game.get("hero", {})
	_biped = game.get("animation", {})
	_articulated = not game.get("motions", []).is_empty()
	_robot = hero.get("model", "human") == "robot"
	if config.has("game"):
		skin = Color.from_string(hero.get("skinColor", ""), Color("#bc876b"))
		beard = hero.get("beard", true)
	_hair = Color.from_string(hero.get("hairColor", ""), HAIR)
	_shell = Color.from_string(hero.get("coatColor", ""), Color("#d87932"))
	_accent = Color.from_string(hero.get("accentColor", ""), Color("#ffe0a1"))
	var width: float = hero.get("width", 1.0)
	scale = Vector3(width, hero.get("height", 1.0), width)
	var accessory: String = hero.get("accessory", "auto")
	jacket = Color.from_string(str(config.get("jacket", "")), Color("#a64c32"))
	shorts = look.get("shorts", false)
	backpack = look.get("backpack", true) if accessory == "auto" else accessory == "backpack"
	running_top = look.get("shirt", false)
	trainers = look.get("shoes", false)
	fabric = Color.from_string(look.get("shirtColor", ""), jacket)
	cap = Color.from_string(look.get("capColor", ""), NAVY)
	band = Color.from_string(look.get("bandColor", ""), TRIM)
	sock = Color.from_string(look.get("sockColor", ""), Color("#f3f0e7") if shorts else LINEN)
	shoe = Color.from_string(look.get("shoeColor", ""), Color("#eb5228") if trainers else SHOE)
	shorts_color = Color.from_string(look.get("shortsColor", ""), Color("#25384e"))
	cloth.vertex_color_use_as_albedo = true
	cloth.roughness = 0.48 if _robot else 0.86
	cloth.metallic = 0.18 if _robot else 0.0
	cloth.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	hips = _joint(self, "Hips", Vector3.UP * (THIGH + SHIN + HEEL))
	chest = _joint(hips, "Spine", Vector3(0, 0.045, 0))
	head = _joint(chest, "Head", Vector3(0, 0.622, -0.034))
	head.scale = Vector3.ONE * float(hero.get("headSize", 1.0))
	pack = _joint(chest, "Pack", Vector3(0, 0.275, 0.161))
	_contact()
	if _robot:
		_robot_body()
		_robot_head()
	else:
		_body()
		_face()
	if backpack:
		_rucksack()
	elif accessory == "scarf":
		_neck_scarf()
	for i in 2:
		_leg(i)
		_arm(i)
	if _articulated:
		_pose_joints = {"hips": hips, "chest": chest, "head": head}
		for i in 2:
			var side := "left" if i == 0 else "right"
			_pose_joints[side + "Shoulder"] = shoulders[i]
			_pose_joints[side + "Elbow"] = elbows[i]
			_pose_joints[side + "Wrist"] = wrists[i]
			_pose_joints[side + "Thigh"] = thighs[i]
			_pose_joints[side + "Knee"] = calves[i]
			_pose_joints[side + "Foot"] = shoes[i]
	animate(0.0, 0.0, true)


func _joint(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	parent.add_child(pivot)
	pivot.position = at
	return pivot


# Batch every rigid part once, including details, into a single draw surface.
func _begin() -> void:
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(cloth)


func _finish(parent: Node3D, proportion := Vector3.ONE) -> void:
	var part := MeshInstance3D.new()
	batch.generate_normals()
	batch.index()
	part.mesh = batch.commit()
	part.scale = proportion
	parent.add_child(part)
	batch.clear()


func _triangle(a: Vector3, b: Vector3, c: Vector3) -> void:
	batch.add_vertex(a)
	batch.add_vertex(b)
	batch.add_vertex(c)


# A tapered solid with bevelled shoulders and a polygonal cross section.
func _piece(tint: Color, at: Vector3, size: Vector3, sides := 8, top := 1.0,
		bevel := 0.16, tilt := 0.0) -> void:
	if sides >= 8:
		sides = 12
	batch.set_color(tint)
	var basis := Basis(Vector3.BACK, tilt)
	var lo := at - basis.y * size.y * 0.5
	var hi := at + basis.y * size.y * 0.5
	var outer := 0.5 / cos(PI / sides)
	var rings: Array[Vector3] = []
	for i in sides:
		var angle := (i + 0.5) * TAU / sides
		var offset := basis * Vector3(size.x * cos(angle), 0, size.z * sin(angle)) * outer
		rings.append(lo + offset * (1.0 - bevel))
		rings.append(lo.lerp(hi, bevel * 0.62) + offset)
		rings.append(lo.lerp(hi, 1.0 - bevel * 0.62) + offset * top)
		rings.append(hi + offset * (1.0 - bevel) * top)
	for i in sides:
		var a := i * 4
		var b := ((i + 1) % sides) * 4
		_triangle(lo, rings[b], rings[a])
		_triangle(hi, rings[a + 3], rings[b + 3])
		for j in 3:
			_triangle(rings[a + j], rings[b + j], rings[b + j + 1])
			_triangle(rings[a + j], rings[b + j + 1], rings[a + j + 1])


func _contact() -> void:
	var disk := CylinderMesh.new()
	disk.height = 0.001
	disk.top_radius = 0.37
	disk.bottom_radius = 0.37
	disk.radial_segments = 24
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color = Color(0.04, 0.07, 0.14, 0.26)
	disk.material = ink
	shade = MeshInstance3D.new()
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.mesh = disk
	shade.position.y = 0.012
	add_child(shade)


func _body() -> void:
	_begin()
	_piece(shorts_color if shorts else DENIM, Vector3(0, -0.017, 0), Vector3(0.321, 0.147, 0.211), 12, 0.94, 0.29)
	_finish(hips, Vector3(0.965, 1.12, 0.91))

	_begin()
	var top := fabric if running_top else jacket
	_piece(top, Vector3(0, 0.223, 0), Vector3(0.443, 0.514, 0.324), 8, 1.047, 0.147)
	_piece(top.darkened(0.24), Vector3(0, -0.023, 0), Vector3(0.445, 0.042, 0.332))
	_piece(skin, Vector3(0, 0.484, 0), Vector3(0.148, 0.128, 0.14))
	if running_top:
		_piece(top.darkened(0.32), Vector3(0, 0.482, 0), Vector3(0.219, 0.03, 0.214))
		# Twin reflective chevrons on the back and mesh side panels.
		for side in [-1.0, 1.0]:
			_piece(top.darkened(0.33), Vector3(side*0.201, 0.173, 0), Vector3(0.06, 0.368, 0.194))
			for stripe in 2:
				_piece(Color("#fff9e5"), Vector3(side*0.075, 0.335-stripe*0.061, 0.151),
					Vector3(0.177, 0.034, 0.041), 4, 1.0, 0.04, side*0.38)
	else:
		_piece(jacket.darkened(0.14), Vector3(0, 0.436, 0.03), Vector3(0.293, 0.126, 0.284), 10, 1.04, 0.28)
		_piece(LINEN, Vector3(0, 0.235, -0.166), Vector3(0.012, 0.426, 0.029), 4)
		_piece(TRIM, Vector3(0, 0.358, -0.19), Vector3(0.016, 0.04, 0.014), 4)
	for side in [-1.0, 1.0]:
		if not running_top:
			_piece(jacket.darkened(0.17), Vector3(side * 0.133, 0.092, -0.131), Vector3(0.011, 0.107, 0.021), 4, 1.0, 0.08, side * 0.41)
		_piece(top, Vector3(side * 0.15, 0.413, 0), Vector3(0.217, 0.119, 0.179), 12, 0.89, 0.29, -side * 0.29)
		if not backpack:
			continue
		_piece(WEBBING, Vector3(side * 0.139, 0.321, -0.134), Vector3(0.058, 0.343, 0.081), 8, 1.05, 0.09, -side * 0.041)
		_piece(WEBBING, Vector3(side * 0.142, 0.467, 0), Vector3(0.064, 0.064, 0.311), 10)
		_piece(WEBBING, Vector3(side * 0.191, 0.131, -0.057), Vector3(0.039, 0.113, 0.157), 8, 0.82, 0.18, side * 0.78)
		_piece(TRIM, Vector3(side * 0.134, 0.218, -0.176), Vector3(0.05, 0.016, 0.01), 4)
	_finish(chest, Vector3(0.89, 1.2, 0.85))


func _face() -> void:
	_begin()
	_piece(skin, Vector3(0, 0.14, -0.025), Vector3(0.293, 0.301, 0.319), 10, 1.13, 0.29)
	if beard:
		_piece(_hair.lightened(0.11), Vector3(0, 0.043, -0.049), Vector3(0.241, 0.133, 0.261), 12, 1.18, 0.25)
	_piece(_hair, Vector3(0, 0.154, 0.061), Vector3(0.356, 0.224, 0.282), 10, 0.98, 0.25)
	for side in [-1.0, 1.0]:
		_piece(_hair, Vector3(side * 0.149, 0.183, -0.07), Vector3(0.064, 0.143, 0.102))
		_piece(skin, Vector3(side * 0.169, 0.112, -0.038), Vector3(0.056, 0.081, 0.063))
		_piece(SHOE, Vector3(side * 0.066, 0.141, -0.18), Vector3(0.032, 0.016, 0.019))
		_piece(_hair, Vector3(side * 0.067, 0.183, -0.179), Vector3(0.078, 0.016, 0.021), 4, 1.0, 0.12, side * 0.09)
	_piece(skin.lightened(0.07), Vector3(0, 0.101, -0.185), Vector3(0.043, 0.068, 0.047))
	_piece(_hair, Vector3(0, 0.056, -0.195), Vector3(0.063, 0.009, 0.012))
	# Trail cap with contrast brim, woven emblem and rear adjuster.
	_piece(cap, Vector3(0, 0.321, 0.012), Vector3(0.404, 0.198, 0.419), 12, 0.79, 0.31)
	_piece(band, Vector3(0, 0.243, 0.01), Vector3(0.411, 0.047 if running_top else 0.009, 0.434), 12)
	_piece(cap, Vector3(0, 0.24, -0.187), Vector3(0.371, 0.04, 0.27), 12)
	_piece(LINEN, Vector3(0, 0.319, -0.173), Vector3(0.074, 0.074, 0.043), 4, 1.0, 0.08, PI / 4)
	_piece(TRIM, Vector3(0, 0.423, 0.012), Vector3(0.047, 0.025, 0.047))
	_piece(WEBBING, Vector3(0, 0.266, 0.213), Vector3(0.131, 0.054, 0.035), 4)
	_piece(LINEN, Vector3(0.041, 0.266, 0.232), Vector3(0.021, 0.047, 0.01), 4)
	_finish(head, Vector3(0.57, 0.61, 0.6))


func _neck_scarf() -> void:
	_begin()
	_piece(_accent.darkened(0.16), Vector3(0, 0.555, -0.007), Vector3(0.315, 0.076, 0.295), 12, 0.86)
	_piece(_accent, Vector3(0, 0.598, -0.018), Vector3(0.291, 0.067, 0.267), 12, 0.97, 0.25, -0.1)
	_piece(_accent, Vector3(0.079, 0.559, 0.122), Vector3(0.101, 0.085, 0.105), 8, 0.98, 0.17, 0.3)
	_finish(chest)
	# The two ends use the pack pivot to sway with the runner.
	_begin()
	for i in 2:
		var angle := 0.49 if i == 0 else -0.28
		var length := 0.28 if i == 0 else 0.185
		var seam := Vector3(0.079, 0.28, i * 0.028)
		var drop := Vector3.DOWN.rotated(Vector3.BACK, angle) * length
		_piece(_accent, seam + drop * 0.5, Vector3(0.075, length, 0.022), 4, 0.83, 0.05, angle)
		_piece(_accent.darkened(0.34), seam + drop * 0.88, Vector3(0.076, 0.022, 0.024), 4, 1.0, 0.05, angle)
	_finish(pack)


func _rucksack() -> void:
	_begin()
	# Padded back panel, zipped main compartment and leather base.
	_piece(WEBBING, Vector3(0, 0.017, 0.008), Vector3(0.302, 0.452, 0.188), 12, 0.95, 0.23)
	_piece(CANVAS, Vector3(0, 0.015, 0.071), Vector3(0.304, 0.456, 0.198), 12, 0.96, 0.23)
	_piece(SHOE, Vector3(0, -0.175, 0.07), Vector3(0.305, 0.086, 0.206))
	_piece(CANVAS.darkened(0.13), Vector3(0, -0.041, 0.148), Vector3(0.254, 0.226, 0.117), 12, 0.94)
	_piece(WEBBING, Vector3(0, 0.032, 0.196), Vector3(0.148, 0.008, 0.015), 4)
	_piece(TRIM, Vector3(0.055, 0.019, 0.204), Vector3(0.008, 0.035, 0.008), 4, 1.0, 0.06, 0.19)
	_piece(SHOE, Vector3(0, 0.123, 0.159), Vector3(0.085, 0.041, 0.019), 4)
	_piece(TRIM, Vector3(0, 0.123, 0.17), Vector3(0.038, 0.006, 0.005), 4)
	_piece(WEBBING, Vector3(0, 0.263, 0.046), Vector3(0.093, 0.013, 0.023), 4)
	for side in [-1.0, 1.0]:
		_piece(WEBBING, Vector3(side * 0.042, 0.245, 0.046), Vector3(0.014, 0.048, 0.023), 4)
		_piece(WEBBING, Vector3(side * 0.121, 0.024, 0.123), Vector3(0.022, 0.34, 0.028))
		_piece(CANVAS.darkened(0.28), Vector3(side * 0.137, -0.072, 0.058), Vector3(0.086, 0.175, 0.134))
		_piece(WEBBING, Vector3(side * 0.137, -0.009, 0.058), Vector3(0.091, 0.018, 0.14))
		_piece(WEBBING, Vector3(side * 0.126, 0.139, 0.013), Vector3(0.05, 0.241, 0.119), 8, 1.04, 0.08, side * 0.09)
	_finish(pack)


func _leg(i: int) -> void:
	var side := -1.0 if i == 0 else 1.0
	thighs.append(_joint(hips, "Thigh%d" % i, Vector3(0.091 * side, 0, 0)))
	calves.append(_joint(thighs[i], "Calf", Vector3.DOWN * THIGH))
	shoes.append(_joint(calves[i], "Shoe", Vector3.DOWN * SHIN))
	if _robot:
		_robot_leg(i, side)
		return
	_begin()
	if shorts:
		_piece(skin, Vector3(0, -0.242, 0), Vector3(0.136, 0.306, 0.149), 8, 1.23)
		_piece(shorts_color, Vector3(0, -0.085, 0), Vector3(0.197, 0.248, 0.202), 8, 0.94)
		_piece(shorts_color.lightened(0.17), Vector3(0, -0.193, 0), Vector3(0.201, 0.022, 0.206))
		_piece(Color("#f9f7e9"), Vector3(0.092*side, -0.106, 0), Vector3(0.018, 0.183, 0.031), 4)
	else:
		_piece(DENIM, Vector3(0, -0.181, 0), Vector3(0.155, 0.46, 0.168), 8, 1.207)
		_piece(NAVY, Vector3(0.078 * side, -0.182, 0), Vector3(0.027, 0.12, 0.117), 4)
		_piece(DENIM.lightened(0.05), Vector3(0, -0.294, 0), Vector3(0.171, 0.052, 0.185), 10, 1.0, 0.28, side * 0.12)
	_finish(thighs[i], Vector3(0.89, 1.16, 0.98))
	_begin()
	if shorts:
		_piece(skin, Vector3(0, -0.064, 0), Vector3(0.14, 0.18, 0.152), 8, 0.98)
		_piece(skin, Vector3(0, -0.157, 0), Vector3(0.092, 0.235, 0.099), 8, 1.58)
		_piece(sock, Vector3(0, -0.285, 0), Vector3(0.103, 0.169, 0.113), 8, 1.15)
		_piece(shorts_color, Vector3(0, -0.232, 0), Vector3(0.122, 0.021, 0.131))
	else:
		_piece(DENIM, Vector3(0, -0.117, 0), Vector3(0.129, 0.352, 0.14), 8, 1.21)
		_piece(NAVY, Vector3(0, -0.25, 0), Vector3(0.144, 0.056, 0.156))
		_piece(sock, Vector3(0, -0.307, 0), Vector3(0.098, 0.129, 0.106))
	_finish(calves[i], Vector3(0.88, 1.15, 0.92))
	_begin()
	_piece(shoe, Vector3(0, -0.027, -0.05), Vector3(0.163, 0.104, 0.31), 8, 0.89, 0.2)
	_piece(shoe, Vector3(0, 0.012, 0.018), Vector3(0.155, 0.101, 0.154))
	if trainers:
		_piece(Color.WHITE, Vector3(0, -0.069, -0.04), Vector3(0.184, 0.062, 0.346))
		_piece(NAVY, Vector3(0, -0.101, -0.04), Vector3(0.18, 0.014, 0.338))
		_piece(band, Vector3(0, 0.011, 0.098), Vector3(0.077, 0.088, 0.029), 4)
		for mark in 2:
			_piece(Color.WHITE, Vector3(side*0.077, -0.013, -0.07+mark*0.034), Vector3(0.009, 0.052, 0.017), 4)
	else:
		_piece(LINEN, Vector3(0, -0.084, -0.05), Vector3(0.17, 0.048, 0.317), 8)
		_piece(NAVY, Vector3(0, -0.005, 0.088), Vector3(0.111, 0.073, 0.028), 4)
	for lace in 3:
		_piece(LINEN, Vector3(0, 0.025, -0.115 + lace * 0.021), Vector3(0.1, 0.01, 0.008), 4)
	_finish(shoes[i], Vector3(0.78, 1.0, 0.96))


func _arm(i: int) -> void:
	var side := -1.0 if i == 0 else 1.0
	shoulders.append(_joint(chest, "Shoulder%d" % i, Vector3(side * 0.212, 0.432, 0)))
	elbows.append(_joint(shoulders[i], "Forearm", Vector3(0, -0.291, 0)))
	if _robot:
		_robot_arm(i, side)
		return
	_begin()
	if running_top:
		_piece(skin, Vector3(0, -0.149, 0), Vector3(0.119, 0.236, 0.126), 8, 1.19)
		_piece(fabric, Vector3(0, -0.025, 0), Vector3(0.151, 0.214, 0.17), 8, 1.1)
		_piece(band, Vector3(0, -0.117, 0), Vector3(0.158, 0.025, 0.175))
	else:
		_piece(jacket, Vector3(0, -0.092, 0), Vector3(0.135, 0.357, 0.158), 8, 1.21, 0.265)
		_piece(jacket.darkened(0.13), Vector3(0, -0.127, 0), Vector3(0.151, 0.008, 0.174))
		_piece(jacket.lightened(0.045), Vector3(0, -0.194, 0), Vector3(0.148, 0.043, 0.168), 10, 0.99, 0.25, side * 0.095)
	_finish(shoulders[i], Vector3(0.84, 1.195, 0.84))
	_begin()
	if running_top:
		_piece(skin, Vector3(0, -0.094, 0), Vector3(0.091, 0.261, 0.108), 8, 1.32)
		_piece(band, Vector3(0, -0.178, 0), Vector3(0.111, 0.06, 0.129))
	else:
		_piece(jacket, Vector3(0, -0.094, 0), Vector3(0.106, 0.263, 0.128), 8, 1.25)
		_piece(jacket.darkened(0.1), Vector3(0, -0.137, 0), Vector3(0.126, 0.047, 0.144), 10, 1.0, 0.22, -side * 0.075)
		_piece(jacket.darkened(0.32), Vector3(0, -0.208, 0), Vector3(0.114, 0.055, 0.141))
	if i == 0:
		_piece(WEBBING, Vector3(0, -0.219, 0), Vector3(0.119, 0.024, 0.147))
		_piece(NAVY, Vector3(-0.057, -0.22, 0), Vector3(0.026, 0.035, 0.052), 4)
	if _articulated:
		_finish(elbows[i], Vector3(0.84, 1.2, 0.84))
		_build_hand(i, side)
		return
	_piece(skin, Vector3(0, -0.264, 0), Vector3(0.075, 0.104, 0.107), 8, 1.06, 0.24)
	for finger in 4:
		var length := 0.069 - absf(1.0 - finger) * 0.009
		var at := Vector3(-side * 0.012, -0.29 - length * 0.5, -0.037 + 0.025 * finger)
		_piece(skin, at, Vector3(0.035, length, 0.024), 6, 1.1, 0.21, -side * 0.33)
	_piece(skin, Vector3(-side * 0.036, -0.275, -0.046), Vector3(0.051, 0.075, 0.049))
	_finish(elbows[i], Vector3(0.84, 1.2, 0.84))


# Both bipeds use the same joint lengths for foot contact, sign reach and gear.
func _robot_body() -> void:
	_begin()
	_piece(NAVY, Vector3.ZERO, Vector3(0.31, 0.16, 0.211), 8, 0.91, 0.24)
	_piece(shorts_color if shorts else _shell, Vector3(0, 0.03, 0), Vector3(0.345, 0.07, 0.22), 4)
	_finish(hips)
	_begin()
	var enamel := fabric if running_top else _shell
	_piece(WEBBING, Vector3(0, 0.3, 0), Vector3(0.154, 0.665, 0.15))
	for seam in 3:
		_piece(DENIM, Vector3(0, 0.06 + seam * 0.041, 0), Vector3(0.238, 0.026, 0.184))
	_piece(NAVY, Vector3(0, 0.313, 0), Vector3(0.348, 0.369, 0.28), 4, 1.12, 0.23)
	_piece(enamel, Vector3(0, 0.362, 0), Vector3(0.387, 0.352, 0.304), 4, 1.06, 0.22)
	_piece(_accent, Vector3(0, 0.253, 0), Vector3(0.398, 0.053, 0.31), 4)
	_piece(DENIM, Vector3(0, 0.572, 0), Vector3(0.166, 0.043, 0.166))
	for side: float in [-1.0, 1.0]:
		_piece(NAVY, Vector3(0, 0.381, 0.155 * side), Vector3(0.216, 0.13, 0.031), 4)
		for bar in 3:
			_piece(_accent, Vector3((bar - 1) * 0.058, 0.38, 0.172 * side), Vector3(0.041, 0.079, 0.012), 4)
		if backpack:
			_piece(WEBBING, Vector3(0.15 * side, 0.358, 0), Vector3(0.044, 0.369, 0.353), 4)
	_finish(chest)


func _robot_head() -> void:
	_begin()
	_piece(NAVY, Vector3(0, 0.14, 0), Vector3(0.412, 0.285, 0.32), 4, 1.0, 0.23)
	_piece(_shell, Vector3(0, 0.162, 0), Vector3(0.427, 0.276, 0.327), 4, 1.0, 0.245)
	_piece(_accent, Vector3(0, 0.148, -0.156), Vector3(0.372, 0.228, 0.054), 4, 1.0, 0.22)
	_piece(Color("#102537"), Vector3(0, 0.148, -0.177), Vector3(0.35, 0.205, 0.06), 4, 1.0, 0.22)
	# A recessed charge gauge and two ear drums also read from behind.
	_piece(NAVY, Vector3(0, 0.16, 0.164), Vector3(0.279, 0.088, 0.018), 4)
	for side: float in [-1.0, 1.0]:
		_piece(NAVY, Vector3(side * 0.216, 0.152, 0), Vector3(0.176, 0.055, 0.176), 12, 1.0, 0.12, PI / 2)
		_piece(_accent, Vector3(side * 0.244, 0.152, 0), Vector3(0.117, 0.012, 0.117), 12, 1.0, 0.1, PI / 2)
	_piece(cap, Vector3(0.092, 0.296, 0.045), Vector3(0.073, 0.045, 0.073))
	_piece(NAVY, Vector3(0.112, 0.363, 0.045), Vector3(0.018, 0.132, 0.018), 8, 1.0, 0.15, -0.31)
	_finish(head)
	var display := StandardMaterial3D.new()
	display.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	display.vertex_color_use_as_albedo = true
	_begin()
	batch.set_material(display)
	var led := Color("#86f9ff")
	for side: float in [-1.0, 1.0]:
		_piece(led, Vector3(side * 0.079, 0.169, -0.206), Vector3(0.044, 0.084, 0.019), 8, 1.0, 0.34)
		_piece(led, Vector3(side * 0.023, 0.093, -0.207), Vector3(0.052, 0.012, 0.009), 4, 1.0, 0.1, side * 0.26)
	for cell in 4:
		_piece(led, Vector3((cell - 1.5) * 0.062, 0.16, 0.176), Vector3(0.047, 0.044, 0.013), 4)
	_piece(led, Vector3(0.132, 0.425, 0.045), Vector3.ONE * 0.073, 8, 1.0, 0.36)
	_finish(head)


func _robot_leg(i: int, side: float) -> void:
	_begin()
	var plate := shorts_color if shorts else _shell
	_piece(WEBBING, Vector3(0, -0.202, 0), Vector3(0.092, THIGH, 0.092))
	_piece(plate, Vector3(0, -0.183, 0), Vector3(0.147, 0.268, 0.157), 4, 1.11, 0.19)
	_piece(_accent, Vector3(0, -0.252, 0), Vector3(0.156, 0.035, 0.165), 4)
	_finish(thighs[i])
	_begin()
	_piece(NAVY, Vector3.ZERO, Vector3(0.15, 0.156, 0.15), 12, 1.0, 0.17, PI / 2)
	_piece(_accent, Vector3(side * 0.078, 0, 0), Vector3(0.089, 0.015, 0.089), 12, 1.0, 0.12, PI / 2)
	_piece(WEBBING, Vector3(0, -0.198, 0), Vector3(0.085, SHIN, 0.085))
	_piece(_shell, Vector3(0, -0.195, 0), Vector3(0.137, 0.26, 0.148), 4, 1.1, 0.18)
	_piece(sock, Vector3(0, -0.287, 0), Vector3(0.143, 0.036, 0.155), 4)
	_finish(calves[i])
	_begin()
	_piece(shoe if trainers else plate, Vector3(0, -0.016, -0.04), Vector3(0.16, 0.135, 0.304), 4, 0.77, 0.24)
	_piece(_accent if trainers else NAVY, Vector3(0, -0.084, -0.05), Vector3(0.164, 0.048, 0.31), 4)
	_piece(band, Vector3(0, -0.026, 0.104), Vector3(0.098, 0.03, 0.019), 4)
	_finish(shoes[i])


func _robot_arm(i: int, side: float) -> void:
	_begin()
	_piece(WEBBING, Vector3(0, -0.143, 0), Vector3(0.084, 0.286, 0.084))
	_piece(fabric if running_top else _shell, Vector3(0, -0.052, 0), Vector3(0.158, 0.24, 0.185), 4, 1.08, 0.23)
	_piece(_accent, Vector3(0, -0.116, 0), Vector3(0.168, 0.033, 0.199), 4)
	_finish(shoulders[i])
	_begin()
	_piece(NAVY, Vector3.ZERO, Vector3(0.118, 0.133, 0.118), 12, 1.0, 0.11, PI / 2)
	_piece(_shell, Vector3(0, -0.148, 0), Vector3(0.116, 0.221, 0.134), 4, 1.09)
	_piece(band, Vector3(0, -0.222, 0), Vector3(0.126, 0.028, 0.144), 4)
	if _articulated:
		_finish(elbows[i])
		_build_hand(i, side)
		return
	_piece(NAVY, Vector3(0, -0.296, 0), Vector3(0.087, 0.134, 0.121))
	for finger in 3:
		_piece(_accent, Vector3(-side * 0.01, -0.367, (finger - 1) * 0.04), Vector3(0.059, 0.089, 0.032), 4, 1.0, 0.24, -side * 0.34)
	_finish(elbows[i])


# Keep a single forearm mesh for ordinary runners and visitors. Only runners
# with custom motions need separate pivots for the wrist, knuckles and tips.
func _build_hand(i: int, side: float) -> void:
	var wrist := _joint(elbows[i], "Wrist", Vector3.DOWN * (0.24 if _robot else 0.277))
	wrists.append(wrist)
	fingers.append([])
	fingertips.append([])
	_begin()
	if _robot:
		_piece(NAVY, Vector3.DOWN * 0.056, Vector3(0.087, 0.134, 0.121))
	else:
		_piece(skin, Vector3.DOWN * 0.039, Vector3(0.063, 0.116, 0.09), 8, 1.06, 0.24)
	_finish(wrist)
	if not _robot:
		_digit(i, "Thumb", Vector3(-side * 0.008, -0.018, -0.033), 0.079, 0.036)
	for j in (3 if _robot else 4):
		if _robot:
			_digit(i, "Grip%d" % j, Vector3(0, -0.101, (j - 1) * 0.04), 0.085, 0.035)
		else:
			var length := 0.086 - absf(1.0 - j) * 0.01
			_digit(i, "Finger%d" % j, Vector3(0, -0.083, (j - 1.5) * 0.021), length, 0.021)


func _digit(i: int, label: String, pivot: Vector3, length: float, width: float) -> void:
	var knuckle := _joint(wrists[i], label, pivot)
	var tip := _joint(knuckle, "Tip", Vector3.DOWN * length * 0.53)
	fingers[i].append(knuckle)
	fingertips[i].append(tip)
	for segment: Node3D in [knuckle, tip]:
		_begin()
		var depth := length * (0.53 if segment == knuckle else 0.47)
		_piece(_accent if _robot else skin, Vector3.DOWN * depth * 0.5,
			Vector3(width * 1.18, depth + 0.009, width), 4 if _robot else 6, 1.03, 0.22)
		_finish(segment)


# At rest the palms face inward, with the thumbs toward the front. A robot
# maps the index, middle and ring channels onto its three mechanical digits.
func _pose_fingers(i: int, curls: Array, spread: float, weight: float) -> void:
	var side := -1.0 if i == 0 else 1.0
	for j in fingers[i].size():
		var digit := j + 1 if _robot else j
		var curl := float(curls[digit]) if curls.size() == 5 else 0.0
		var base: Node3D = fingers[i][j]
		var tip: Node3D = fingertips[i][j]
		var bend: Vector3
		var end: Vector3
		if digit == 0:
			bend = Vector3(0.4 - 1.17 * curl + spread * 0.34, 0, -side * (0.07 + 0.62 * curl))
			end = Vector3(-curl * 0.85, 0, 0)
		else:
			var opening: float = DIGIT_SPREAD[digit - 1] * spread * (1.0 - curl)
			bend = Vector3(opening, 0, -side * 1.42 * curl)
			end = Vector3(0, 0, -side * 1.6 * curl)
		base.rotation = base.rotation.lerp(bend, weight)
		tip.rotation = tip.rotation.lerp(end, weight)


func _sole_y(i: int, posed := false) -> float:
	var foot := thighs[i].transform * calves[i].transform * shoes[i].transform
	if posed:
		foot = Transform3D(hips.basis, Vector3.ZERO) * foot
	var sole := minf((foot * Vector3(0, -HEEL, -0.192)).y, (foot * Vector3(0, -HEEL, 0.092)).y)
	if posed:
		# Allow the outside edge of a rolled foot or a bent knee to carry weight.
		var knee := hips.basis * (thighs[i].transform * calves[i].position)
		sole -= absf(foot.basis.x.y) * (0.082 if _robot else 0.065)
		sole = minf(sole, knee.y - 0.075)
	return sole


func animate(delta: float, speed: float, grounded: bool) -> void:
	time += delta
	pace = lerpf(pace, maxf(speed, 0.0), 1.0 - exp(-14.0 * delta))
	jump = move_toward(jump, 0.0 if grounded else 1.0, delta * 9.0)
	var walk := smoothstep(0.0, 3.5, pace)
	var run := smoothstep(4.6, 8.5, pace)
	var cadence := lerpf(_biped.get("walkCadence", 1.0), _biped.get("runCadence", 1.0), run)
	var extension: float = _biped.get("stride", 1.0)
	var arms: float = _biped.get("armSwing", 1.0)
	var lean: float = _biped.get("lean", 1.0)
	var bounce: float = _biped.get("bounce", 1.0)
	var idle: float = _biped.get("idle", 1.0)
	var tuck: float = _biped.get("jumpTuck", 1.0)
	# Compress on impact through the legs, so the stance foot stays planted.
	if grounded and not _grounded and jump > 0.5:
		_landing = 0.24
	_grounded = grounded
	_landing = maxf(_landing - delta, 0.0) if grounded else 0.0
	var compression := sin(PI * _landing / 0.24) * float(_biped.get("landing", 0.0))
	phase = fposmod(phase + TAU * delta * minf(2.6, pace / (2.37 + run * 0.85)) * cadence * (1.0 - jump), TAU)
	var stride := cos(phase) * walk * (1.0 - jump)
	var breath := sin(time * 2.2) * (1.0 - walk) * idle
	var lift := absf(stride)
	hips.position.x = sin(phase) * 0.019 * walk
	hips.rotation = Vector3(0, -stride * 0.11 + 0.057 * (1.0 - walk), 0)
	chest.position.y = 0.045 + 0.029 * (bounce - 1.0) * lift * (1.0 - run)
	chest.rotation = Vector3((-0.035 - 0.21 * run) * lean - 0.095 * jump + breath * 0.015 - 0.19 * compression,
		0.255 * stride - 0.046 * (1.0 - walk), 0.034 * stride + 0.012 * breath)
	head.rotation = Vector3((0.028 + 0.143 * run) * lean + 0.034 * jump,
		-0.115 * stride + sin(time * 0.89) * 0.118 * (1.0 - walk) * idle, -chest.rotation.z)
	pack.position.y = 0.275 + 0.012 * sin(phase * 2.0 - 0.8) * walk + 0.01 * breath
	pack.rotation.x = 0.06 * run * cos(phase * 2.0)
	var lowest := 0.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var lead := cos(phase) * -side
		var contact := sin(phase) * -side
		var swing := maxf(0.0, -contact)
		var reach := walk * (lead * (0.51 + 0.17 * run) + swing * (0.33 + 0.39 * run)) * extension
		var bend := 0.115 + walk * (0.1 + maxf(0.0, contact) * 0.145 + swing * (0.87 + 0.71 * run))
		var thigh := lerpf(0.057 + 0.075 * walk + reach + 0.45 * compression, (0.57 - 0.67 * side) * tuck, jump)
		var knee := lerpf(-bend - 0.9 * compression, (-1.0 - 0.33 * side) * tuck, jump)
		thighs[i].rotation = Vector3(thigh, 0, 0)
		calves[i].rotation = Vector3(knee, 0, 0)
		shoes[i].rotation = Vector3(-(thigh + knee) * 0.86 - 0.86 * swing * walk - 0.44 * jump, 0, 0)
		# Place the lower of the heel and toe on the ground during stance.
		lowest = minf(lowest, _sole_y(i))
		var arm := -lead * walk * (0.56 + 0.27 * run) * arms - 0.16 - run * 0.5
		shoulders[i].rotation = Vector3(lerpf(arm, side * 0.98, jump),
			-side * run * 0.095, side * (0.122 + 0.017 * breath + run * 0.068 + jump * 0.67))
		elbows[i].rotation = Vector3(lerpf(0.308 + walk * 0.222 + 0.79 * run - lead * walk * 0.135 * arms, 0.79, jump), 0, 0)
		if _articulated:
			wrists[i].rotation = Vector3.ZERO
			_pose_fingers(i, [], 0.0, 1.0)
	_stride_lift = 0.058 * run * pow(lift, 6) * bounce
	hips.position.y = lerpf(-lowest + _stride_lift, 0.916, jump)
	shade.visible = grounded


# The controller supplies local rotations in degrees after each fresh gait.
# Only the named joints are blended, leaving the rest of the stride intact.
func apply_pose(pose: Dictionary, weight: float) -> void:
	if not _articulated or weight <= 0.0:
		return
	weight = minf(1.0, weight)
	var plant := false
	for key in pose:
		if _pose_joints.has(key):
			var joint := _pose_joints[key]
			var target: Vector3 = pose[key]
			joint.quaternion = joint.quaternion.slerp(Quaternion.from_euler(target * (PI / 180.0)), weight)
			if key == "hips" or key.ends_with("Thigh") or key.ends_with("Knee") or key.ends_with("Foot"):
				plant = true
	if plant and jump < 1.0:
		# Custom leg bends change the sole's height. Adjust only the visual
		# pelvis to keep the stance foot planted without moving the body.
		var lowest := minf(_sole_y(0, true), _sole_y(1, true))
		hips.position.y = lerpf(maxf(0.12, -lowest) + _stride_lift, 0.916, jump)
	for i in 2:
		var side := "left" if i == 0 else "right"
		if pose.has(side + "Fingers") or pose.has(side + "Spread"):
			_pose_fingers(i, pose.get(side + "Fingers", []), pose.get(side + "Spread", 0.0), weight)


# Straighten the elbows toward the two painted palms while planted at the fence.
func touch_sign(weight: float) -> void:
	rotation.y = lerp_angle(rotation.y,0.0,weight)
	chest.rotation = chest.rotation.lerp(Vector3(-0.13,0,0),weight)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		shoulders[i].rotation = shoulders[i].rotation.lerp(Vector3(1.16,0,side*0.38),weight)
		elbows[i].rotation.x = lerpf(elbows[i].rotation.x,0.52,weight)

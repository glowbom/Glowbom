extends Node3D
## Unit-height coastal plants. Rocks use the width of the stone instead.
## One mesh per species, with a separate instance batch for each patch of land.

const PATCH := {"tree": 80, "rock": 64, "bush": 32, "grass": 32, "yellow": 32, "white": 32}
const RANGE_END := {"tree": 420, "rock": 275, "bush": 92, "grass": 42, "yellow": 55, "white": 55}
const UP := Vector3.UP
const BARK := Color("#554437")

var _random := RandomNumberGenerator.new()
var _patches := {}
var _surface := SurfaceTool.new()
var _grain := 0.0

func _init() -> void:
	_random.seed = 7639

func plant(kind: String, at: Vector3, size: float) -> void:
	var tile := Vector2i(floori(at.x / PATCH[kind]), floori(at.z / PATCH[kind]))
	if not _patches.has(kind):
		_patches[kind] = {}
	if not _patches[kind].has(tile):
		_patches[kind][tile] = []
	var scale_y := _random.randf_range(0.69, 1.19) if kind == "rock" else 1.0
	var shape := Vector3(_random.randf_range(0.86, 1.15), scale_y, _random.randf_range(0.74, 1.13))
	var basis := Basis(UP, _random.randf() * TAU).scaled_local(shape * size)
	_patches[kind][tile].append(Transform3D(basis, at))

func finish() -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.96
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var foliage: StandardMaterial3D = material.duplicate()
	foliage.albedo_texture = _mottle()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for kind: String in _patches:
		_random.seed = kind.hash()
		_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_grain = {"rock": 0.84, "tree": 4.6, "bush": 1.55}.get(kind, 0.0)
		_surface.set_material(foliage if _grain > 0.0 else material)
		match kind:
			"tree": _cypress()
			"rock": _mass(Vector3(0, 0.09, 0), Vector3(0.5, 0.44, 0.49), Color("#625e58"), 8)
			"bush": _scrub()
			"grass": _grass()
			"yellow", "white": _flowers(kind == "yellow")
		_surface.generate_normals()
		var mesh := _surface.commit()
		_surface.clear()
		for group: Array in _patches[kind].values():
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.use_colors = true
			batch.mesh = mesh
			batch.instance_count = group.size()
			for i in group.size():
				batch.set_instance_transform(i, group[i])
				var tint := Color.WHITE
				if kind == "grass":
					tint = Color("#b7e58e").lerp(Color("#ffe2c1"), _random.randf())
				elif kind == "bush":
					tint = Color("#b7eabf").lerp(Color("#ffe5ae"), _random.randf())
				batch.set_instance_color(i, tint.darkened(_random.randf_range(0.0, 0.24)))
			var patch := MultiMeshInstance3D.new()
			patch.multimesh = batch
			patch.visibility_range_end = RANGE_END[kind]
			patch.visibility_range_end_margin = 4
			if kind in ["white","yellow","grass","rock"]:
				patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(patch)
	_patches.clear()

# A small shared texture breaks up the large facets at eye level.
func _mottle() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 151
	noise.frequency = 0.13
	var image := noise.get_seamless_image(128, 128)
	image.convert(Image.FORMAT_RGBA8)
	var wash := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	wash.fill(Color(1, 1, 1, 0.55))
	image.blend_rect(wash, Rect2i(0, 0, 128, 128), Vector2i.ZERO)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_surface.set_color(color)
	var axis := (b - a).cross(c - a).abs().max_axis_index()
	for point: Vector3 in [a, b, c]:
		if _grain > 0.0:
			_surface.set_uv(Vector2(point[(axis + 1) % 3], point[(axis + 2) % 3]) * _grain)
		_surface.add_vertex(point)

func _radial(angle: float) -> Vector3:
	return Vector3(cos(angle), 0, sin(angle))

# Uneven two-tier outline, with lighter facets above and deep shade underneath.
func _mass(center: Vector3, radius: Vector3, tint: Color, sides: int) -> void:
	var top := center + radius * (UP + _radial(_random.randf() * TAU) * 0.32)
	var bottom := center - UP * radius.y
	var lower := PackedVector3Array()
	var upper := PackedVector3Array()
	for i in sides:
		var angle := TAU * (i + _random.randf_range(-0.16, 0.16)) / sides
		var edge := _radial(angle) * _random.randf_range(0.76, 1.17)
		lower.append(center + radius * (edge + UP * _random.randf_range(-0.58, -0.1)))
		upper.append(center + radius * (edge * _random.randf_range(0.49, 1.07) + UP * _random.randf_range(0.16, 0.81)))
	for i in sides:
		var j := (i + 1) % sides
		var color := tint.darkened(_random.randf_range(0.0, 0.16))
		_triangle(bottom, lower[j], lower[i], color.darkened(0.38))
		_triangle(lower[i], lower[j], upper[i], color.darkened(0.16))
		_triangle(upper[i], lower[j], upper[j], color)
		_triangle(top, upper[i], upper[j], color.lightened(0.035))

func _branch(a: Vector3, b: Vector3, base: float, tip: float, color: Color, sides := 5) -> void:
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else UP).normalized()
	var v := u.cross(axis)
	var p := u
	for i in sides:
		var angle := TAU * (i + 1) / sides
		var q := u * cos(angle) + v * sin(angle)
		_triangle(a + p*base, a + q*base, b + p*tip, color)
		_triangle(b + p*tip, a + q*base, b + q*tip, color)
		p = q

# Windswept Monterey cypresses fork low and spread out in flattened layers.
func _cypress() -> void:
	var bend := Vector3(-0.043, 0.21, 0.015)
	var fork := Vector3(0.078, 0.52, -0.02)
	var leader := Vector3(0.14, 0.88, 0)
	_branch(UP * -0.19, bend, 0.064, 0.045, BARK, 7)
	_branch(bend - UP*0.03, fork, 0.048, 0.027, BARK, 7)
	_branch(fork - UP*0.03, leader, 0.032, 0.014, BARK)
	for i in 10:
		var direction := _radial(i * 2.4)
		var joint := bend.lerp(fork, i / 5.0) if i < 5 else fork.lerp(leader, (i - 5) / 6.0)
		var elbow := joint + direction * _random.randf_range(0.09, 0.21) + UP * 0.112
		var end := elbow + Vector3(0.074, 0.097, 0) + direction * (0.143 - i * 0.009)
		_branch(joint, elbow, 0.024, 0.015, BARK)
		_branch(elbow - direction*0.015, end, 0.016, 0.008, BARK)
		var green := Color("#384f40").lerp(Color("#667847"), _random.randf() * 0.65)
		_mass(end, Vector3(0.212, 0.088, 0.18), green, 7)
		for k in 4:
			var edge := end + _radial(k * PI/2 + i) * 0.133 + UP * _random.randf_range(-0.047, 0.045)
			_mass(edge, Vector3(0.131, 0.058, 0.104), green.lightened(0.025 * k), 5)
	_mass(leader, Vector3(0.32, 0.12, 0.205), Color("#51673f"), 8)

func _scrub() -> void:
	_mass(UP * 0.37, Vector3(0.7, 0.63, 0.62), Color("#7c8848"), 7)
	for i in 6:
		var direction := _radial(i * TAU/6)
		var center := direction * 0.48 + UP * _random.randf_range(0.18, 0.47)
		var leaves := Color("#596238").lerp(Color("#a2a665"), _random.randf())
		_mass(center, Vector3(0.39, 0.41, 0.37), leaves, 5)
		for k in 7:
			var radial := _radial(k * 2.4)
			var root := center + radial * 0.23
			var extent := (radial + direction) * 0.16 + UP * _random.randf_range(0.21, 0.56)
			var side := radial.cross(UP) * 0.037
			var tip := root + extent
			_triangle(root - side, root + side, tip, leaves)
			_triangle(root + extent * 0.36, tip - side, tip + side, leaves.lightened(0.06))
			_triangle(root + extent * 0.4 - side, tip + side, tip - extent * 0.28 - side * 1.75, leaves.lightened(0.1))

func _grass() -> void:
	for i in 22:
		var radial := _radial(i * 2.4)
		var root := radial * _random.randf_range(0.0, 0.46) - UP * 0.15
		var height := _random.randf_range(0.43, 1.0)
		var bend := root + radial * 0.15 + UP * (height * 0.78)
		var tip := root + radial * (1.02 - height * 0.75) + UP * (height + 0.15)
		var width := radial.cross(UP) * _random.randf_range(0.014, 0.036)
		var tint := Color("#948942").lerp(Color("#e9d493"), _random.randf())
		_triangle(root - width, root + width, bend - width * 0.6, tint.darkened(0.24))
		_triangle(root + width, bend + width * 0.6, bend - width * 0.6, tint)
		_triangle(bend - width * 0.6, bend + width * 0.6, tip, tint.lightened(0.08))

func _flowers(yellow: bool) -> void:
	var stem := Color("#79833f")
	var bloom := Color("#ffdf32") if yellow else Color("#fff9d9")
	for i in 4:
		var radial := _radial(i * 2.4)
		var base := radial * 0.09 - UP * 0.13
		var top := radial * (0.09 + 0.071 * i) + UP * (0.94 - 0.102 * i)
		_branch(base, top, 0.013, 0.007, stem, 3)
		for k in 5:
			var direction := _radial(k * 2.4)
			var root := base.lerp(top, 0.16 + k * 0.11)
			var width := direction.cross(UP) * 0.028
			_triangle(root - width, root + width, root + direction*0.143 + UP*0.091, stem)
		for j in 5:
			var center := top + _radial(j * TAU/5) * 0.049 + UP * _random.randf_range(0.01, 0.059)
			var width := _radial(j * TAU/5).cross(UP) * 0.051
			_triangle(top - UP*0.055, center + width, center - width, bloom.darkened(0.14))
			_triangle(top + UP*0.045, center - width, center + width, bloom)

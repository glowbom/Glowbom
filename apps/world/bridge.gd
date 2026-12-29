extends Node3D
## The east sidewalk runs north along -Z. Both tower legs have a walkable bypass.

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const DECK := 22.0
const STEEL := Color("#a32e26")
const LIP := Color("#b63830")
const RED := Color("#862625")
const SHADE := Color("#692520")
const RECESS := Color("#4b211f")
const PIER := Color("#958974")
const CURB := Color("#b5a892")
const WHITE := Color("#eae4d1")
const YELLOW := Color("#cc942e")
const IRON := Color("#555458")
# Alpha identifies each finish in the shared material.
const PAVING := Color("#d3c9b7", 0.70)
const ROAD := Color("#96918d", 0.85)
const BULB := Color("#ffcb79", 0.40)
const HANDRAIL := Color("#942c28", 0.25)
const WIRE := Color("#942d22", 0.10)
const SIDES := [-1.0, 1.0]

var solids: Array[Transform3D] = []
var colors := PackedColorArray()
var cube := BoxMesh.new()
var rod := CylinderMesh.new()
var rails := StaticBody3D.new()
var finish := ShaderMaterial.new()
var fence := ShaderMaterial.new()

func build(config: Dictionary) -> void:
	add_child(rails)
	var shader := Shader.new()
	shader.code = PAINT
	finish.shader = shader
	finish.set_shader_parameter("grain", get_parent().get_parent().weathering)
	finish.set_shader_parameter("wet", config.time == "rain")
	fence.shader = Shader.new()
	fence.shader.code = FENCE
	cube.material = finish
	rod.material = finish
	rod.top_radius = 1
	rod.bottom_radius = 1
	rod.height = 1
	rod.radial_segments = 8
	rod.rings = 0
	rod.cap_top = false
	rod.cap_bottom = false

	_supports()
	_batch(cube)
	for side: float in SIDES:
		_tower(140 * side)
		_batch(cube)
		_suspension(side)
		_batch(rod)
	_deck()
	_batch(cube)
	_sidewalk()
	_batch(cube)
	# Omit small pickets at long range, one section at a time.
	for station in range(-300, 300, 50):
		_fine_rails(station)
		_batch(cube, 125)
	_lighting()
	_batch(rod)

# Mesh primitives are shared by all the steelwork, including the angled beams.
func _batch(mesh: Mesh, far := 0.0) -> void:
	var data := MultiMesh.new()
	data.mesh = mesh
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_colors = true
	data.instance_count = solids.size()
	for i in solids.size():
		data.set_instance_transform(i, solids[i])
		data.set_instance_color(i, colors[i])
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = data
	batch.visibility_range_end = far
	add_child(batch)
	solids.clear()
	colors.clear()

func _box(p: Vector3, size: Vector3, color: Color, axes := Basis.IDENTITY) -> void:
	solids.append(Transform3D(axes * Basis.from_scale(size), p))
	colors.append(color)

func _beam(a: Vector3, b: Vector3, width: float, depth: float, color: Color) -> void:
	var along := a.direction_to(b)
	var across := (Y if absf(along.y) < 0.99 else X).cross(along).normalized()
	_box((a + b) * 0.5, Vector3(width, depth, a.distance_to(b)), color,
		Basis(across, along.cross(across), along))

func _pipe(a: Vector3, b: Vector3, radius: float, color: Color) -> void:
	var up := a.direction_to(b)
	var axis := (Z if absf(up.z) < 0.99 else Y).cross(up).normalized()
	_box((a + b) * 0.5, Vector3(radius, a.distance_to(b), radius), color,
		Basis(axis, up, axis.cross(up)))

func _solid(p: Vector3, size: Vector3, angle := 0.0) -> void:
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	collider.position = p
	collider.rotation.y = angle
	rails.add_child(collider)

func _tower(z: float) -> void:
	var base := Z * z
	_box(base, Vector3(21, 3.8, 8), PIER)
	_box(base + Y * 2.08, Vector3(20.4, 0.4, 7.6), CURB)
	_box(base + Y * 2.49, Vector3(19.5, 0.46, 7.3), PIER)
	for side: float in SIDES:
		var foot := base + X * (side * 7.5)
		_box(foot + Y * 3.1, Vector3(4.9, 0.86, 5.7), CURB)
		_box(foot + Y * 3.67, Vector3(4.3, 0.34, 5.2), SHADE)
		_solid(foot + Y * 26, Vector3(3.54, 10, 4.6))
		# Narrow the stepped shafts and recess their broad faces.
		var limits := [3.8, 22, 35, 45.5, 54.5, 63.5]
		for level in 5:
			var y: float = limits[level]
			var h: float = limits[level + 1] - y
			var step := maxi(0, level - 1)
			var half := 1.66 - step * 0.195
			var depth := 2.1 - step * 0.18
			var p := foot + Vector3(-side * 0.28 * step, y + h * 0.5, 0)
			_box(p, Vector3(half * 2, h, depth * 2), STEEL)
			for face: float in SIDES:
				_box(p + X * (face * half), Vector3(0.09, h, depth), RED)
				for edge: float in SIDES:
					var seam := p + Vector3(edge * (half - 0.13), 0, face * depth)
					_box(seam, Vector3(0.41, h, 0.34), RED)
					_box(seam + Z * (face * 0.19), Vector3(0.28, h, 0.07), LIP)
					_box(p + Vector3(edge * half, 0, face * depth * 0.59),
						Vector3(0.17, h, 0.17), LIP)
					for strip in 2:
						_box(p + Vector3(edge * half * (0.21 + strip * 0.3), 0, face * depth),
							Vector3(0.054, h, 0.12), RED)
			_box(p + Y * (h * 0.5 - 0.15), Vector3(half * 2 + 0.36, 0.18, depth * 2 + 0.54), RED)
		var saddle := foot + Vector3(-0.84 * side, 63.67, 0)
		_box(saddle, Vector3(2.4, 0.4, 3.8), STEEL)
		_box(saddle + Y * 0.37, Vector3(0.95, 0.46, 1.5), RED)
		_box(saddle + Y * 0.79, Vector3(0.23, 0.45, 0.26), BULB)
		_beam(base + Vector3(6.45 * side, 5.5, 0), base + Vector3(-6.45 * side, 17.8, 0),
			1.36, 1.25, RED)
		var vent := foot + Vector3(0, 24.25, 2.4 * side)
		_box(vent, Vector3(1.7, 1.35, 0.08), RECESS)
		for i in 8:
			_box(vent + Vector3(0, i * 0.15 - 0.53, 0.056 * side), Vector3(1.6, 0.06, 0.05), RED)
		_sign(foot + Vector3(0, 25.8, 2.45), "SPEED\nLIMIT\n45", 1.44, 1.9)
	for i in 4:
		var p: Vector3 = base + Y * [34.4, 44.8, 53.8, 62.0][i]
		var span := 11.82 - i * 0.17
		_box(p, Vector3(span, 2.68, 2.63), RED)
		for edge: float in SIDES:
			_box(p + Y * 1.34 * edge, Vector3(span, 0.21, 3.08), LIP)
			_box(p + Z * 1.33 * edge, Vector3(span, 2.18, 0.12), STEEL)
			# The curved corners of the openings have a stepped steel lining.
			for j in 6:
				var a := PI * 0.5 * j / 6
				var b := PI * 0.5 * (j + 1) / 6
				var corner := p + Vector3(edge * (span * 0.5 - 1.51), -2.9, 0)
				var start := corner + Vector3(1.51 * edge * cos(a), 1.51 * sin(a), 0)
				var end := corner + Vector3(1.51 * edge * cos(b), 1.51 * sin(b), 0)
				_beam(start, end, 2.97, 0.25, RED)
				var h := 1.5 - 1.51 * sin(a)
				_box(start + Y * h * 0.5, Vector3(0.37, h, 2.75), STEEL)
			for j in range(-5, 6):
				var rib := p + Vector3(j * 0.94, -1.0, edge * 1.42)
				_box(rib, Vector3(0.14, 0.41, 0.22), RED)
				if i == 1 or i == 2:
					_box(rib + Y, Vector3(0.11, 2.31, 0.16), LIP)

func _cable(side: float, z: float) -> Vector3:
	var distance := absf(z)
	var x := 9.75 - 3.09 * pow(distance / 140.0, 2)
	var y := 26.3 + 37.35 * pow(z / 140.0, 2)
	if distance > 140:
		var t := (distance - 140) / 62.0
		y = 63.65 - 38 * (1.18 * t - 0.18 * t * t)
		x = lerpf(6.66, 10.73, t)
	return Vector3(side * x, y, z)

func _suspension(side: float) -> void:
	for i in range(-40, 40):
		var a := _cable(side, i * 5.0)
		var b := _cable(side, (i + 1) * 5.0)
		var direction := a.direction_to(b)
		_pipe(a - direction * 0.05, b + direction * 0.05, 0.25, STEEL)
		_pipe(a - direction * 0.18, a + direction * 0.18, 0.316, RED)
		_pipe(a + Y * 0.64, b + Y * 0.64, 0.027, SHADE)
		_pipe(a, a + Y * 0.65, 0.032, RED)
		if absf(absf(a.z) - 140) <= 10 or absf(a.z) >= 200:
			continue
		# Each hanger is a pair, slightly splayed out to the deck.
		for strand: float in SIDES:
			var foot := Vector3(9.65 * side, DECK - 0.43, a.z + 0.14 * strand)
			_pipe(foot, a + Z * 0.14 * strand, 0.069, WIRE)
			_pipe(foot, foot + Y * 0.89, 0.092, RED)
			_pipe(foot + Y * 2.66, foot + Y * 2.79, 0.088, SHADE)
	for end: float in SIDES:
		_pipe(_cable(side, 200 * end), _cable(side, 202 * end), 0.25, STEEL)

func _supports() -> void:
	for side: float in SIDES:
		for end: float in SIDES:
			var p := Vector3(6.9 * side, 10.2, 202 * end)
			_box(p, Vector3(4.4, 21.4, 5.1), PIER)
			_box(p + Y * 8.2, Vector3(5, 0.79, 6.0), CURB)
			# The anchorage shoulders sit outside both sidewalks.
			var anchor := Vector3(11.16 * side, 22.0, 202 * end)
			_box(anchor, Vector3(3.1, 11.5, 5.8), PIER)
			_box(anchor + Vector3(-1.46 * side, -4.38, 0), Vector3(6.92, 2.65, 5.87), PIER)
			_box(anchor + Vector3(-1.36 * side, -13.94, 0), Vector3(4.16, 16.67, 5.7), PIER)
			_box(anchor + Vector3(-1.36 * side, -21.71, 0), Vector3(4.94, 2.78, 6.01), CURB)
			_box(anchor + Vector3(-1.36 * side, -6.13, 0), Vector3(4.55, 0.75, 5.98), CURB)
			_box(anchor + X * side * 1.83 - Y * 1.24, Vector3(1.55, 9.6, 5.5), CURB)
			_box(anchor + Y * 5.81, Vector3(3.33, 0.29, 6.0), CURB)
			_box(anchor - Y * 4.75, Vector3(4.0, 1.25, 6.11), PIER)
			_box(p - Y * 7.6, Vector3(5.13, 8.45, 5.84), PIER)
		var abutment := Vector3(6.4 * side, 10.3, 244)
		_box(abutment, Vector3(4, 21.5, 5), PIER)
		_box(abutment + Y * 8.8, Vector3(4.4, 1.1, 5.5), CURB)
		# Fort Point sits beneath the open steel arch between the concrete piers.
		for i in 24:
			var a := _arch(side, i)
			var b := _arch(side, i + 1)
			_beam(a, b, 0.58, 0.5, RED)
			_beam(a + Y * 1.8, b + Y * 1.8, 0.55, 0.45, STEEL)
			_beam(a, b + Y * 1.8, 0.25, 0.19, RED)
			_beam(a + Y * 1.8, b, 0.25, 0.19, RED)
			if i % 2 == 0:
				_beam(a, Vector3(a.x, 20.3, a.z), 0.32, 0.32, SHADE)
				if side > 0:
					_beam(a, a - X * 13.6, 0.3, 0.32, RED)
		for station in [-264.0, -234.0, 265.0]:
			var foot := Vector3(6.86 * side, 0, station)
			for edge: float in SIDES:
				_box(foot + Vector3(0, 10.1, edge * 2.1), Vector3(0.83, 20.2, 0.83), RED)
				for j in 4:
					_beam(foot + Vector3(0, j * 5, edge * 2.1),
						foot + Vector3(0, j * 5 + 5, -edge * 2.1), 0.28, 0.26, STEEL)
				_beam(foot + Z * edge * 2.1,
					foot + Vector3(-13.72 * side, 20.1, edge * 2.1), 0.46, 0.44, RED)

func _arch(side: float, i: int) -> Vector3:
	var t := (i - 12) / 12.0
	return Vector3(6.8 * side, 2.1 + 13.45 * sqrt(1.0 - t * t), 223.0 + 21.0 * t)

func _deck() -> void:
	_solid(Vector3(0, 21.6, 0), Vector3(18.87, 0.8, 600))
	_box(Vector3(0, 21.36, 0), Vector3(19, 0.7, 600), ROAD)
	_box(Vector3(0, 21.98, 0), Vector3(0.37, 0.56, 600), IRON)
	for side: float in SIDES:
		_box(Vector3(0.201 * side, 21.89, 0), Vector3(0.06, 0.35, 600), YELLOW)
		_box(Vector3(5.12 * side, 21.713, 0), Vector3(0.09, 0.01, 600), WHITE)
		_box(Vector3(5.45 * side, 21.86, 0), Vector3(0.26, 0.44, 600), SHADE)
		_box(Vector3(7.5 * side, 21.84, 0), Vector3(3.96, 0.32, 600), PAVING)
		_box(Vector3(9.49 * side, 21.69, 0), Vector3(0.39, 0.6, 600), RED)
		_box(Vector3(8.88 * side, 18.79, 0), Vector3(0.42, 0.42, 600), STEEL)
		_box(Vector3(8.88 * side, 20.96, 0), Vector3(0.47, 0.45, 600), RED)
		for i in range(-75, 75):
			var start := Vector3(8.88 * side, 18.79, i * 4.0)
			var end := start + Z * 4.0
			_beam(start if i % 2 else start + Y * 2.31, end + Y * 2.31 if i % 2 else end,
				0.24, 0.24, STEEL)
			_beam(start, start + Y * 2.49, 0.22, 0.21, SHADE)
			if i % 2 == 0:
				_box(Vector3(2.72 * side, 21.711, i * 4 + 2), Vector3(0.12, 0.012, 2.76), WHITE)
				_box(Vector3(9.48 * side, 21.36, i * 4), Vector3(0.75, 0.33, 0.54), RED)
			if side > 0 and i % 3 == 0:
				_box(Vector3(0, 18.78, i * 4), Vector3(17.7, 0.25, 0.31), RED)
				_box(Vector3(0, 21.72, i * 4), Vector3(10.06, 0.014, 0.057), IRON)
	for tower: float in [-140.0, 140.0]:
		_solid(Vector3(11.4, 21.6, tower), Vector3(4.25, 0.8, 20))
		for edge: float in SIDES:
			_box(Vector3(7.5, 22.014, tower + edge * 11.3), Vector3(3.65, 0.02, 0.65), YELLOW)
			_beam(Vector3(8.78, 18.78, tower + edge * 3), Vector3(13.11, 21.54, tower + edge * 4),
				0.39, 0.39, RED)
			# Extend the east sidewalk around the tower in three mitered pieces.
			var a := Vector3(9.38, DECK - 0.005, tower + edge * 10)
			var b := Vector3(13.28, a.y, tower + edge * 4)
			var c := Vector3(a.x, a.y, b.z)
			_apron(a, b, c)
			_beam(a - Y * 0.27, b - Y * 0.27, 0.21, 0.51, RED)
		_box(Vector3(11.33, 21.79, tower), Vector3(3.9, 0.41, 8), PAVING)
		_box(Vector3(13.28, 21.69, tower), Vector3(0.2, 0.6, 8), RED)

func _apron(a: Vector3, b: Vector3, c: Vector3) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(finish)
	surface.set_color(PAVING)
	surface.set_normal(Y)
	surface.add_vertex(a)
	surface.add_vertex(b if b.z > a.z else c)
	surface.add_vertex(c if b.z > a.z else b)
	var wedge := MeshInstance3D.new()
	wedge.mesh = surface.commit()
	add_child(wedge)

func _rail_x(z: float) -> float:
	return 9.4 + clampf((10 - absf(absf(z) - 140)) / 6.0, 0, 1) * 3.8

func _sidewalk() -> void:
	for side: float in SIDES:
		for z in range(-280, 281, 20):
			if absi(z) == 140 or absi(z) == 200:
				continue
			var lamp := Vector3(7.635 * side, DECK + 4.14, z)
			_box(lamp, Vector3(0.72, 0.33, 0.48), RED)
			_box(lamp - Y * 0.215, Vector3(0.66, 0.11, 0.43), BULB)
			if side > 0:
				var post := Vector3(9.015, DECK, z)
				# Numbered plates and blue wayfinding decals on the east sidewalk.
				_sign(post + Vector3(0, 1.72, 0.106), str(75 + z/5), 0.205, 0.21)
				_box(post + Y*0.54, Vector3(0.35,0.49,0.35), RED)
				_box(post + Vector3(0,0.54,0.184), Vector3(0.25,0.29,0.02), WHITE)
				_box(post + Vector3(0,0.58,0.201), Vector3(0.137,0.137,0.01),
					Color("#325388"), Basis(Z,PI*0.25))
				_box(post + Vector3(0,0.436,0.201), Vector3(0.18,0.018,0.01), IRON)
				for dx: float in SIDES:
					_box(post + Vector3(dx*0.147,0.09,0.127), Vector3(0.049,0.17,0.049), LIP)
	var points := [-300, -150, -144, -136, -130, 130, 136, 144, 150, 300]
	for i in points.size() - 1:
		var a := Vector3(_rail_x(points[i]), DECK, points[i])
		var b := Vector3(_rail_x(points[i + 1]), DECK, points[i + 1])
		var mid := (a + b) * 0.5
		var angle := atan2(b.x - a.x, b.z - a.z)
		for offset: float in [-3.8, 0.0]:
			var p := a + X * offset
			var q := b + X * offset
			_solid(mid + Vector3(offset, 0.68, 0), Vector3(0.16, 1.37, a.distance_to(b) + 0.1), angle)
			var outer := offset == 0
			var h := 1.28 if outer else 1.12
			_beam(p + Y * 0.095, q + Y * 0.095, 0.12, 0.15, RED if outer else CURB)
			_beam(p + Y * h, q + Y * h, 0.145, 0.11, HANDRAIL if outer else RED)
			var count := ceili(p.distance_to(q) / 2.5)
			for j in count:
				var post := p.lerp(q, float(j) / count)
				_box(post + Y * h / 2, Vector3(0.136, h, 0.115), RED, Basis(Y, angle))
				if outer:
					_box(post + Y * h, Vector3(0.182, 0.172, 0.16), RED, Basis(Y, angle))
			if not outer:
				for height: float in [0.36, 0.58, 0.80, 1.01]:
					_beam(p + Y * height, q + Y * height, 0.012, 0.012, IRON)
	# West sidewalk seen across the road.
	for x: float in [-9.4, -5.6]:
		_box(Vector3(x, 23.18, 0), Vector3(0.16, 0.15, 600), LIP)
		_box(Vector3(x, 22.16, 0), Vector3(0.14, 0.2, 600), RED)
		for i in range(-100, 100):
			_box(Vector3(x, 22.6, i * 3), Vector3(0.19, 1.23, 0.19), RED)
	for end: float in SIDES:
		var length := 86.0 if end > 0 else 118.0
		var middle := (300.0 - length / 2) * end
		var net := MeshInstance3D.new()
		var plane := QuadMesh.new()
		plane.size = Vector2(length, 2.68)
		plane.material = fence
		net.mesh = plane
		net.position = Vector3(9.17, 23.34, middle)
		net.rotation.y = -PI / 2
		net.visibility_range_end = length * 0.5 + 35
		net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(net)
		_box(Vector3(9.17, 24.69, middle), Vector3(0.053, 0.057, length), IRON)
		for i in range(0, int(length), 3):
			_box(Vector3(9.17, 23.34, (300.0 - i) * end), Vector3(0.056, 2.7, 0.057), IRON)
		for z in [289, 268, 247, 226]:
			_box(Vector3(7.5, 22.012, z * end), Vector3(0.084, 0.017, 20), WHITE)
			for lane: float in SIDES:
				var p := Vector3(7.5 + 0.91 * lane, 22.018, z * end)
				_box(p, Vector3(0.12, 0.015, 1.26), WHITE)
				for side: float in SIDES:
					_beam(p - Z * 0.62, p + Vector3(side * 0.32, 0, -0.18), 0.12, 0.015, WHITE)
	# Service grates and utility covers set into the pale concrete.
	for z in range(-292, 300, 10):
		if absf(absf(z) - 140.0) < 10:
			continue
		var p := Vector3(7.75, 22.01, z)
		_box(p, Vector3(0.84, 0.016, 0.91), IRON)
		for side: float in SIDES:
			_box(p + Vector3(side * 0.32, 0.013, 0), Vector3(0.044, 0.014, 0.094), CURB)
	for z in [-272.0, -269.6, -267.2]:
		var p := Vector3(8.76, DECK, z)
		_box(p + Y * 0.04, Vector3(0.41, 0.083, 0.41), IRON)
		for j in 6:
			var width := 0.29 - j * 0.045
			_box(p + Y * (0.129 + j * 0.104), Vector3(width, 0.114, width),
				WHITE if j == 2 or j == 4 else Color("#e75b21"))

func _fine_rails(station: float) -> void:
	for i in 300:
		var z := station + (i + 0.5) / 6.0
		_box(Vector3(_rail_x(z), 22.67, z), Vector3(0.081, 1.13, 0.066), RED)
		_box(Vector3(-9.4, 22.67, z), Vector3(0.074, 1.13, 0.066), RED)

func _lighting() -> void:
	for side: float in SIDES:
		for z in range(-280, 281, 20):
			if absi(z) == 140 or absi(z) == 200:
				continue
			var p := Vector3(9.015 * side, DECK, z)
			_pipe(p, p + Y * 0.48, 0.169, RED)
			_pipe(p + Y * 0.48, p + Y * 3.66, 0.094, STEEL)
			for h: float in [3.31, 3.66]:
				var start := p + Y * h
				for i in range(1, 7):
					var angle := PI * 0.5 * i / 6.0
					var next := p + Vector3(-side * 0.76 * (1.0 - cos(angle)), h + 0.68 * sin(angle), 0)
					_pipe(start, next, 0.051, RED)
					start = next
				_pipe(start, start - X * side * 0.44, 0.052, STEEL)
			if side > 0 and absi(z) % 80 == 40:
				_sign(p + Vector3(0, 2.25, 0.13), "SPEED\nLIMIT\n15", 0.52, 0.74)
		for tower: float in [-140, 140]:
			var p := Vector3(13.06, DECK, tower + 3.89 * side)
			_pipe(p, p + Y * 2.51, 0.078, RED)
			_pipe(p + Y * 2.51, p + Y * 2.68, 0.225, RED)
			_pipe(p + Y * 2.68, p + Y * 2.8, 0.20, BULB)

func _sign(p: Vector3, message: String, w: float, h: float) -> void:
	var plate := QuadMesh.new()
	plate.size = Vector2(w, h)
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = WHITE
	enamel.cull_mode = BaseMaterial3D.CULL_DISABLED
	plate.material = enamel
	var panel := MeshInstance3D.new()
	panel.mesh = plate
	panel.position = p
	panel.visibility_range_end = 68
	add_child(panel)
	var label := Label3D.new()
	label.text = message
	label.font_size = 48
	label.outline_size = 0
	label.pixel_size = h / (218.0 if message.contains("\n") else 78.0)
	label.modulate = Color("#281f1a")
	label.position = p + Z * 0.018
	label.double_sided = false
	label.visibility_range_end = 47
	add_child(label)

const FENCE := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	// Diamond wire netting on the approaches.
	vec2 links = abs(fract(vec2(p.z+p.y*0.69,p.z-p.y*0.69)*10.0)-0.5);
	float fade = 1.0-smoothstep(5.0,22.0,length(VERTEX));
	if (min(links.x,links.y)>0.033*fade) discard;
	ALBEDO = vec3(0.32,0.31,0.29);
}
"""

const PAINT := """
shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform bool wet;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 color = COLOR.rgb;
	float kind = COLOR.a;
	vec2 plane = abs(n.y) > 0.7 ? p.xz : vec2(abs(n.x) > 0.65 ? p.z : p.x,p.y);
	float broad = texture(grain, plane * 0.12).r - 0.5;
	float fine = texture(grain, plane * 2.5).r - 0.5;
	float dist = length(VERTEX);
	float close = 1.0 - smoothstep(12.0,42.0,dist);
	float rough = 0.71;
	if (kind > 0.92) {
		color *= 0.95 + broad * 0.15 + fine * 0.14;
		if (wet && p.y > 24.0 && color.r > color.g * 2.0) {
			float fade = 1.0-smoothstep(2.8,3.5,abs(abs(p.z)-140.0));
			EMISSION = color*0.55*fade;
		}
	} else if (kind > 0.61) {
		float road = step(0.8, kind);
		float seam = abs(fract(p.z/3.75 + 0.5)-0.5) * 3.75;
		float edge = min(abs(p.x-5.6),abs(p.x-9.4));
		float joint = 1.0-smoothstep(0.005,0.022,seam);
		float track = abs(abs(fract((p.x-0.2)/2.55)-0.5)-0.24);
		color *= 0.97 + broad*0.22 + fine*0.33 - 0.47*joint*close;
		color *= 1.0 - 0.17*road*(1.0-smoothstep(0.03,0.12,track+0.05*broad));
		color *= 0.74 + 0.26*smoothstep(0.0,0.47,edge);
		rough = 0.94;
		if (wet) {
			color *= 0.58;
			rough = 0.19 + fine*0.12;
			// Project the nearest hooked lamp into the wet pavement.
			vec3 eye = INV_VIEW_MATRIX[3].xyz;
			vec3 hit = eye + (p-eye) * (1.0+4.0/max(0.1,eye.y-p.y));
			float station = round(hit.z/20.0)*20.0;
			vec2 d = vec2(abs(hit.x)-7.635,hit.z-station)+vec2(broad,fine)*1.2;
			float light = exp(-dot(d,d)*0.66) * (1.0-smoothstep(10.0,37.0,dist));
			if (abs(station)!=140.0 && abs(station)!=200.0 && abs(station)<=280.0)
				EMISSION = vec3(0.72,0.38,0.17)*light;
		}
	} else if (kind > 0.32) {
		EMISSION = vec3(1.0,0.67,0.29)*(wet ? 2.35 : 0.32);
	} else if (kind > 0.17) {
		// Rivets along the inside of the top flange.
		vec2 d = vec2(abs(fract(p.z*6.0)-0.5)-0.17,(p.y-23.27)*6.0);
		float bolt = (1.0-smoothstep(0.065,0.105,length(d)))*close;
		color *= 1.0 + bolt*clamp(-d.y*9.0-0.25,-0.51,0.37);
		rough = 0.45;
	} else {
		color *= 0.95 + close*0.11*sin((p.y + p.z*2.5)*81.0);
	}
	ALBEDO = color * (0.88 + n.y*0.12);
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
"""


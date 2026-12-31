extends RefCounted
## Details along the Korylovos switchbacks. The caller sets the local frame
## at ground level with +Z facing the road. All geometry joins its mesh batch.

const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const WOOD := Color("#906745")
const POSTS := Color("#755338")
const ROOF := Color("#554239")
const STONE := Color("#d2bd9e")

static func shelter(r) -> void:
	# The three shelters have a low hexagonal roof and a fringe of short
	# boards cut into shallow arches. Leave the bay facing the road open.
	r._tube(Vector3.ZERO, 2.01, 2.01, 0.18, STONE, 6)
	r._tube(UP * 0.18, 1.96, 1.96, 0.065, WOOD, 6)
	var peak := UP * 3.5
	for i in 6:
		var outward := Z.rotated(UP, i * TAU / 6)
		var across := UP.cross(outward)
		var left := outward.rotated(UP, -PI / 6)
		var right := outward.rotated(UP, PI / 6)
		var post := left * 1.84
		r._tube(post + UP * 0.245, 0.082, 0.07, 2.73, POSTS, 8)
		r._tube(post + UP * 0.245, 0.09, 0.09, 0.105, Color("#515250"), 8)
		var a := left * 2.2 + UP * 2.99
		var b := right * 2.2 + UP * 2.99
		r._face(a, b, peak, peak, ROOF.lightened(0.035 * (i % 2)))
		r._face(b, a, peak, peak, ROOF.darkened(0.35))
		r._beam(a, peak, 0.056, ROOF.lightened(0.08))
		r._beam(a, b, 0.07, ROOF, 0.118)
		r._beam(post + UP * 2.88, right * 1.84 + UP * 2.88, 0.135, POSTS, 0.16)
		var edge := outward * 1.594
		for j in 15:
			var p := edge + across * ((j - 7) * 0.111)
			var drop := 0.31 + maxf(0.0, absf(j - 7) - 4) * 0.096
			r._beam(p + UP * 2.83, p + UP * (2.83 - drop), 0.078, WOOD.darkened(0.07 * (j % 3)))
			if i != 0:
				r._beam(p + UP * 0.28, p + UP * 1.21, 0.074, WOOD.darkened(0.14))
		if i == 0:
			continue
		for h: float in [0.42, 1.11]:
			var rail := edge + UP * h - outward * 0.064
			r._beam(rail - across * 0.89, rail + across * 0.89, 0.084, POSTS)
		if i in [2, 3, 4]:
			for j in 4:
				var seat := edge - outward * (0.16 + 0.11 * j) + UP * 0.68
				var span := across * (0.78 - 0.063 * j)
				r._beam(seat - span, seat + span, 0.1, WOOD.lightened(0.09), 0.06)
			for side: float in [-0.47, 0.47]:
				var foot := edge - outward * 0.32 + across * side
				r._beam(foot + UP * 0.25, foot + UP * 0.65, 0.11, POSTS)

static func fountain(r) -> void:
	var brick := Color(Color("#a55a47"), 0.2)
	var marble := Color("#ebddcd")
	r._box(UP * 0.455, Vector3(1.45, 0.91, 0.37), brick)
	# Arched brick coping over a pale inset. Close the backside as the
	# runner sees the drinking fountain from both directions.
	var center := UP * 0.91
	var a := center + X * 0.53
	for i in 12:
		var b := center + X.rotated(Z, (i + 1) * PI / 12) * 0.53
		var front := Z * 0.185
		r._face(a + front, a - front, b - front, b + front, brick.darkened((i % 3) * 0.06))
		r._face(center + front, a + front, b + front, b + front, brick)
		r._face(center - front, b - front, a - front, a - front, brick)
		a = b
	r._round_door(Z * 0.19, 0.432, 0.9, marble)
	var spout := Color("#956733")
	r._beam(UP * 0.91 + Z * 0.185, UP * 0.91 + Z * 0.42, 0.06, spout)
	r._tube(UP * 0.82 + Z * 0.42, 0.049, 0.038, 0.13, spout, 8)
	r._box(Vector3(0, 0.105, 0.63), Vector3(0.87, 0.21, 0.9), marble)
	r._box(Vector3(0, 0.215, 0.63), Vector3(0.7, 0.018, 0.74), Color("#627d78"))
	for side: float in [-0.385, 0.385]:
		r._box(Vector3(side, 0.29, 0.63), Vector3(0.098, 0.16, 0.9), marble)
	for z: float in [0.23, 1.03]:
		r._box(Vector3(0, 0.29, z), Vector3(0.672, 0.16, 0.1), marble)

static func shrine(r) -> void:
	# Small stone wayside chapel with an icon niche and red belfry.
	var blocks := Color(STONE, 0.2)
	var shadow := Color("#342722")
	r._box(UP * 0.48, Vector3(0.55, 0.96, 0.53), blocks)
	r._round_door(UP * 0.09 + Z * 0.27, 0.13, 0.37, Color("#7a8779"))
	r._box(UP * 0.98, Vector3(0.85, 0.095, 0.8), STONE.lightened(0.13))
	r._box(UP * 1.333, Vector3(0.69, 0.62, 0.65), blocks.lightened(0.09))
	r._round_door(Vector3(0, 1.04, 0.331), 0.11, 0.39, shadow)
	r._box(Vector3(0, 1.43, 0.35), Vector3(0.25, 0.036, 0.05), POSTS)
	for side: float in [-1.0, 1.0]:
		r._tile(Vector3(side * 0.35, 1.39, 0), -Z * 0.045 * side, UP * 0.116, shadow)
		var end := Z * 0.325 * side + UP * 1.64
		r._face(end - X * 0.345 * side, end + X * 0.345 * side, end + UP * 0.21, end + UP * 0.21, blocks)
		r._box(Vector3(side * 0.2, 1.73, 0), Vector3(0.476, 0.056, 0.77),
			STONE.darkened(0.28), Basis(Z, -side * 0.54))
		for z: float in [-0.06, 0.06]:
			r._box(Vector3(side * 0.06, 1.93, z), Vector3(0.049, 0.19, 0.049), Color("#b95436"))
	r._tube(UP * 2.02, 0.21, 0.0, 0.11, Color("#ce7131"), 4)

static func cross_monument(r) -> void:
	var white := Color("#fffdf6")
	r._box(UP * 0.17, Vector3(2, 0.34, 1.84), Color("#ede7da"))
	r._box(UP * 0.47, Vector3(1.26, 0.26, 1.22), white)
	r._box(UP * 5.2, Vector3(0.55, 9.2, 0.48), white)
	r._box(UP * 7.35, Vector3(6.25, 0.5, 0.47), white)

static func flowers(r) -> void:
	# Golden angle spacing keeps the daisies irregular without consuming
	# the map renderer's seeded random sequence.
	for i in 25:
		var angle := i * 2.4
		var spread := sqrt((i + 0.5) / 25.0)
		var base := Vector3(1.1 * cos(angle), 0, 0.38 * sin(angle)) * spread
		var length := 0.28 + 0.16 * (0.5 + 0.5 * sin(i * 1.77))
		var top := base + UP * length
		var leaf := Color("#60853a").lightened(0.032 * (i % 4))
		r._beam(base, top, 0.013, leaf)
		for j in 4:
			var dir := Z.rotated(UP, angle + j * 2.4)
			var side := UP.cross(dir) * 0.045
			var p := base + UP * (length * (0.07 + j * 0.14))
			var mid := p + dir * 0.082 + UP * 0.065
			r._fabric(p, mid - side, p + dir * 0.157 + UP * 0.09, mid + side, leaf)
		var pink := Color("#da5085").lerp(Color("#ffc7f4"), (i % 5) * 0.25)
		var tilt := Basis(X, 0.42 + 0.35 * sin(i * 0.64))
		for j in 10:
			var petal := tilt * Z.rotated(UP, angle + j * TAU / 10)
			var side := tilt.y.cross(petal) * 0.023
			var tip := top + petal * 0.086 + tilt.y * 0.021
			r._fabric(top, tip - side, tip + side, tip + side, pink)
		r._tube(top, 0.032, 0.021, 0.029, Color("#ffc748"), 7)

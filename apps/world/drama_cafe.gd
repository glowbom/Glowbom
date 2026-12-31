extends Node3D
## The green corner café between the springs and Eleftherias Square.
## The building joins the street mesh. Only the person inside moves.

const X := Vector3.RIGHT
const UP := Vector3.UP
const Z := Vector3.BACK
const OLIVE := Color("#718456")
const GREEN := Color("#175745")
const IVORY := Color("#fff3d4")
const BRASS := Color("#cc9c62")
const IRON := Color("#232729")
const GLASS := Color("#455859")
const SIDES := [-1.0, 1.0]

var _barista := preload("res://walker.gd").new()
var _time := 0.0


func build(r, animate: bool) -> void:
	transform = r._frame
	r._masonry(-Z*0.75,Vector3(9,4.98,5.5),OLIVE)
	r._box(Vector3(0,3.75,2.75),Vector3(9,2.46,1.5),OLIVE)
	r._box(UP*4.99,Vector3(9,0.14,7),IVORY)
	r._box(UP*4.82,Vector3(9,0.09,7.09),OLIVE.lightened(0.27))
	r._roof(UP*5.1,4.5,3.5,0.72,Color("#974838"))
	for side: float in SIDES:
		r._box(Vector3(side*3.24,1.26,2.75),Vector3(2.52,2.52,1.5),OLIVE)
		var window := Vector3(side*3.24,1.3,3.51)
		var transom := window+UP*2.55
		r._tile(transom,X*0.9,UP*0.48,IVORY)
		r._tile(transom+Z*0.013,X*0.85,UP*0.43,Color("#6f827e"))
		r._tile(transom+Z*0.024,X*0.019,UP*0.43,IVORY)
		r._tile(window,X*0.9,UP*1.21,IVORY)
		r._tile(window+Z*0.012,X*0.84,UP*1.15,GLASS)
		r._tile(window+Z*0.025,X*0.02,UP*1.15,IRON)
		r._tile(window+Z*0.025+UP*0.72,X*0.84,UP*0.02,IRON)
		for i in 3:
			var pane := Vector3(side*4.51,1.5,2.23*(i-1))
			r._tile(pane,-Z*side*0.93,UP*1.04,GREEN)
			r._tile(pane+X*side*0.012,-Z*side*0.86,UP*0.97,GLASS)
		_table(r,Vector3(side*3.18,0,4.03))
	_counter(r)
	_awning(r)
	add_child(_barista)
	_barista.beard = false
	_barista.build({"jacket":"#dfaa62"},{"backpack":false,"capColor":"#244a3a"})
	_barista.position = Vector3(0.08,0,3.03)
	_barista.rotation.y = PI
	_greet(0.0,0.0)
	set_process(animate)


func _awning(r) -> void:
	r._box(Vector3(0,3.77,3.55),Vector3(2.54,0.84,0.11),BRASS)
	r._box(Vector3(0,3.77,3.61),Vector3(2.44,0.74,0.05),GREEN)
	r._caption("ΚΑΦΕ",Vector3(0,3.77,3.65),2.1,IVORY)
	for i in 45:
		var x := (i-22)*0.2
		var cloth := GREEN if i%2 == 0 else IVORY
		r._box(Vector3(x,2.99,4.1),Vector3(0.2,0.062,1.31),cloth,Basis(X,0.265))
		r._box(Vector3(x,2.69,4.72),Vector3(0.2,0.27,0.054),cloth)
	for x: float in [-4.33,-2.17,2.17,4.33]:
		r._beam(Vector3(x,2.14,3.5),Vector3(x,2.77,4.68),0.045,IRON)


func _counter(r) -> void:
	r._tile(Vector3(0,1.42,2.01),X*2.0,UP*1.15,Color("#382c26"))
	r._box(Vector3(0,0.48,3.28),Vector3(3.96,1.0,0.44),GREEN)
	r._box(Vector3(0,1.01,3.41),Vector3(4.05,0.08,0.54),BRASS)
	for i in 19:
		r._box(Vector3((i-9)*0.21,0.49,3.513),Vector3(0.029,0.94,0.035),OLIVE)
	for side: float in SIDES:
		for y: float in [1.22,1.72]:
			r._box(Vector3(side*1.27,y,2.13),Vector3(1.31,0.035,0.27),BRASS)
			for i in 5:
				var cup := Vector3(side*(0.81+i*0.23),y+0.017,2.15)
				r._tube(cup,0.043,0.065,0.12,IVORY if i%2 == 0 else OLIVE,8)
		var lamp := Vector3(side*1.29,2.19,3.09)
		r._tube(lamp,0.017,0.017,0.34,IRON,6)
		r._tube(lamp,0.168,0.058,0.108,BRASS)
		r._tube(lamp-UP*0.064,0.04,0.076,0.068,r.LIGHT)
		r._tube(Vector3(side*0.87,1.05,3.5),0.044,0.065,0.13,IVORY)
		r._tube(Vector3(side*0.87,1.18,3.5),0.069,0.065,0.018,IRON)


func _table(r, p: Vector3) -> void:
	r._box(p+UP*1.025,Vector3(0.74,0.052,0.62),IRON)
	for side: float in SIDES:
		for depth: float in SIDES:
			r._box(p+Vector3(side*0.319,0.46,depth*0.263),Vector3(0.036,1.09,0.036),IRON)
		var stool := p+X*side*0.637
		r._tube(stool+UP*0.684,0.19,0.19,0.046,OLIVE,12)
		for j in 3:
			var leg := X.rotated(UP,TAU*j/3)
			r._beam(stool+leg*0.165-UP*0.06,stool+leg*0.118+UP*0.69,0.029,IRON)


func _greet(turn: float, wave: float) -> void:
	_barista.head.rotation = Vector3(0.105,turn,0.04)
	_barista.shoulders[0].rotation = Vector3(0.21,0,-0.12)
	_barista.elbows[0].rotation.x = 1.29
	_barista.shoulders[1].rotation = Vector3(0.15,0,1.32)
	# Turn the palm out toward the street, then swing from the elbow.
	_barista.elbows[1].basis = Basis(Z,1.7+wave)*Basis(UP,-PI/2)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var eye := to_local(camera.global_position) - _barista.position
	_barista.visible = eye.length_squared() < 42*42 and eye.z > 0
	if not _barista.visible:
		return
	_time += delta
	var wave := sin(_time*9.4) * smoothstep(-0.8,0.1,sin(_time*2.1))
	_greet(clampf(atan2(eye.x,eye.z),-0.82,0.82),wave*0.37)

extends Node3D
## The training floor has its own world. Both the actor and equipment sample
## the saved workday clock, including after a skip or a mid-workout reload.
const Founder := preload("res://founder.gd")
const Routine := preload("res://routine.gd")
const Kit := preload("res://model_kit.gd")
const MovingParts := preload("res://moving_parts.gd")

var camera := Camera3D.new()
var motion := true
var _room: TrainingFloor
var _founder: Founder
var _routine := Routine.new()
var _progress := 0.
var _yaw := 0.
var _pitch := 0.
var _zoom := 1.
var _alternate := false

# Reuse the office's material batches, sunlight, plants and city panorama.
# Build a dedicated strength floor instead of mounting the office furniture.
class TrainingFloor extends "res://work_floor.gd":
	const RUBBER := Color("151a21")
	const STEEL := Color("adbac3")
	const TEAL := Color("16605e")
	var mat_yaw := PI

	func _ready() -> void:
		settings = Rules.room("shared")
		_rng.seed = 2429
		_contact.shader = preload("res://art/contact.gdshader")
		_light()
		sky.shader = preload("res://art/day_sky.gdshader")
		ScenePack.configure_sky(sky)
		_floor()
		_glazing()
		_free_weights(Vector3(-2.44,0,-2.26))
		_rack(Vector3(2.33,0,-1.85))
		_planter(Vector3(-4.32,0,-2.33))
		_planter(Vector3(4.44,0,-2.58))
		_mat()
		_bake()

	func _glazing() -> void:
		for side: float in [-1.,1.]:
			for i in 3:
				var x := side*(1.32+i*2.46)
				_box(Vector3(x,2.23,-3.49),Vector3(.075,4.46,.147),INK)
				_box(Vector3(x-side*.036,2.23,-3.41),Vector3(.013,4.46,.02),BRASS)
			_box(Vector3(6.32*side,2.23,2.2),Vector3(.12,4.46,11.5),INK)
		_box(Vector3(0,.11,-3.49),Vector3(12.7,.22,.23),INK)
		_strip(Vector3(0,.172,-3.365),Vector3(12.7,.018,.02))
		_box(Vector3(0,3.44,-3.49),Vector3(12.7,.086,.123),INK)
		# Walnut slats, an illuminated nameplate and a recessed linear light.
		var sign := Vector3(-2.55,1.91,-3.34)
		_box(sign,Vector3(2.47,4.2,.101),INK)
		for i in 25:
			_box(sign+Vector3((i-12)*.097,0,.075),Vector3(.073,4.2,.069),Color("8b5434").lightened(.11*_rng.randf()))
		_box(sign+Vector3(0,0,.12),Vector3(2.38,.49,.045),Color("102d30"))
		_strip(sign+Vector3(0,-.248,.131),Vector3(2.36,.01,.024))
		caption(self,brand.to_upper(),sign+Vector3(0,.015,.158),.37,2.16,Color("ffdda0"))
		_glow(sign+Vector3(0,.48,.64))
		_glow(Vector3(2.65,2.9,1.24))
		var fill := OmniLight3D.new()
		fill.position = Vector3(-1.44,2.52,1.85)
		fill.omni_range = 3.81
		fill.light_color = Color("ffe2cf")
		fill.light_energy = 3.2
		add_child(fill)

	func _bar(at: Vector3, radius: float, length: float, tint: Color) -> void:
		_part("cylinder",at,Vector3(2.*radius,length,2.*radius),tint,Basis(Vector3.BACK,PI*.5))

	func _dumbbell(at: Vector3, radius: float) -> void:
		_bar(at,.017,.25,STEEL)
		for side: float in [-1.,1.]:
			var end := at+Vector3.RIGHT*side*.105
			_bar(end,radius,.072,RUBBER)
			_bar(end,radius*1.014,.012,BRASS)
			_bar(end,.032,.079,STEEL)

	func _free_weights(base: Vector3) -> void:
		shade(self,base,3.4,1.92)
		for side: float in [-1.,1.]:
			_box(base+Vector3(side,.42,0),Vector3(.07,.84,.117),INK)
			_box(base+Vector3(side,.036,0),Vector3(.078,.072,.68),METAL)
		for row in 3:
			var ledge := base+Vector3(0,.222+.302*row,.17-.147*row)
			var radius := .112-.018*row
			_box(ledge,Vector3(2.08,.052,.32),INK)
			_box(ledge+Vector3(0,0,.159),Vector3(2.08,.015,.012),STEEL)
			for i in 6:
				_dumbbell(ledge+Vector3((i-2.5)*.325,radius+.026,0),radius)

	func _rack(base: Vector3) -> void:
		_box(base,Vector3(2.52,.023,2.55),RUBBER)
		var bar := base+Vector3(0,1.45,-.132)
		_bar(bar,.019,2.21,STEEL)
		for side: float in [-1.,1.]:
			var post := base+Vector3(.61*side,0,-.22)
			_box(post+Vector3.UP*1.18,Vector3(.09,2.36,.09),INK)
			_box(post+Vector3(0,.052,.16),Vector3(.109,.08,1.89),INK)
			_box(post+Vector3(0,1.398,.07),Vector3(.107,.063,.178),BRASS)
			for i in 19:
				_box(post+Vector3(0,.39+.1*i,.046),Vector3(.024,.023,.004),Color("07090b"))
			var collar := bar+Vector3.RIGHT*side*.762
			_bar(collar,.034,.502,STEEL)
			for i in 3:
				var plate := collar+Vector3.RIGHT*side*.064*i
				_bar(plate,.219,.061,TEAL if i==1 else RUBBER)
				_bar(plate,.178,.065,INK)
				_bar(plate,.051,.069,STEEL)
		_bar(base+Vector3(0,2.31,-.22),.027,1.37,STEEL)
		# Flat bench with stitched leather pads and a T-foot at each end.
		for z in [-.34,.78]:
			_box(base+Vector3(0,.195,z),Vector3(.074,.39,.083),METAL)
			_box(base+Vector3(0,.05,z),Vector3(.52,.068,.092),INK)
		_box(base+Vector3(0,.353,.24),Vector3(.186,.059,1.41),INK)
		_part("cushion",base+Vector3(0,.419,.046),Vector3(.33,.092,1.04),LEATHER)
		_part("cushion",base+Vector3(0,.419,.775),Vector3(.33,.092,.384),LEATHER)
		shade(self,base+Vector3(0,.014,.2),1.19,2.34)

	func _mat() -> void:
		if Kit.has_model("gym"):
			# Rotate the model and the actor together to face the camera.
			Kit.mount(self,"gym").rotation.y = mat_yaw
			return
		_box(Vector3.UP*.008,Vector3(2.06,.016,1.04),TEAL)
		for side: float in [-1.,1.]:
			_box(Vector3(0,.018,.484*side),Vector3(1.984,.003,.011),BRASS)
			_box(Vector3(.991*side,.018,0),Vector3(.011,.003,.973),BRASS)
		shade(self,Vector3.UP*.016,1.29,.68)
		var bottle := Vector3(-1.175,0,.31)
		_round(bottle+Vector3.UP*.119,.047,.238,TEAL)
		_round(bottle+Vector3.UP*.24,.049,.03,BRASS)
		_round(bottle+Vector3.UP*.273,.029,.036,INK)
		_dumbbell(Vector3(1.25,.085,.164),.085)
		_dumbbell(Vector3(1.25,.085,.385),.085)

func _ready() -> void:
	add_child(camera)
	camera.near = .037
	camera.far = 48.
	camera.current = true
	get_viewport().size_changed.connect(_frame)
	var grade := ColorRect.new()
	var film := ShaderMaterial.new()
	film.shader = preload("res://art/film.gdshader")
	film.set_shader_parameter("menu",.09)
	grade.material = film
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grade)
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_frame)

func configure(day: int, founder: String, settings: Dictionary) -> void:
	if _room:
		_room.free()
	_room = TrainingFloor.new()
	_room.brand = settings.name
	# Show the front of the founder for jumping jacks. Frame bar moves
	# from the side so supports never cover the face or the wrists.
	var clip := Kit.Motion.clip("founder.exercise",day-1)
	var yaw := absf(wrapf(float(clip.get("yaw",0.)),-180.,180.))
	if yaw>=60.:
		_room.mat_yaw = 0.
	elif Kit.has_model("gym"):
		_room.mat_yaw = -2.18
	add_child(_room)
	for item: Dictionary in settings.objects:
		var prop := Kit.mount(_room,item.model)
		prop.transform = Kit._pose(item,Kit._vec(item.get("scale",[1,1,1])))
	_routine.workout = day-1
	_founder = Founder.new()
	_founder.name = "Founder"
	_founder.set_meta("name",founder)
	_room.add_child(_founder)
	_founder._seat.hide()
	# Align the loft's exercise origin with this floor's central mat.
	_founder.rotation.y = _room.mat_yaw
	_founder.position = -(_founder.basis*Routine.MAT)
	reset()
	seek(17.,0.)

func seek(hour: float, progress: float) -> void:
	if not _room:
		return
	_room.set_hour(hour)
	_progress = clampf(progress,0.,1.)
	# A visit begins and ends at the mat. Omit the walk to the loft desk.
	var phase := lerpf(.254,.746,_progress)
	_routine.sample("exercise",phase)
	_founder.pose_day(_routine)
	var pace: float = Kit.Config.section("gameplay").schedule.pace
	MovingParts.update(self,hour*60./pace,"exercise",phase)
	_frame()

func orbit(delta: Vector2) -> void:
	var fraction := delta/get_viewport().get_visible_rect().size
	_yaw = clampf(_yaw-1.9*fraction.x,-.86,.86)
	_pitch = clampf(_pitch+fraction.y,-.23,.36)
	_frame()

func zoom(amount: float) -> void:
	_zoom = clampf(_zoom+amount,.65,1.48)
	_frame()

func reset() -> void:
	_alternate = false
	_center()

func next_camera() -> void:
	_alternate = not _alternate
	_center()

func _center() -> void:
	_zoom = 1.
	_yaw = 0.
	_pitch = 0.
	_frame()

func _frame() -> void:
	if not _room:
		return
	var aspect := maxf(.4,get_viewport().get_visible_rect().size.aspect())
	var center := _founder.transform*_routine.origin+Vector3.UP*1.06
	var height := 3.36
	if _routine.custom_exercise:
		var lift: Vector3 = _routine.pose.get("hips",Vector3.ZERO)
		center.y += .14+clampf(lift.y*.42,-.42,.64)*_routine.weight
		height = 3.81
	var slide := .13*(_progress-.5) if motion else 0.
	var pan := (-.69 if _alternate else .06)+slide+_yaw
	var tilt := (.35 if _alternate else .151)+_pitch
	var axis := Basis(Vector3.UP,pan)*Basis(Vector3.RIGHT,-tilt)
	camera.fov = 43.
	var distance := .5*_zoom*maxf(2.24/aspect,height)/tan(deg_to_rad(camera.fov*.5))
	camera.transform = Transform3D(axis,center+axis.z*distance)

extends Node3D
## The encounter clock belongs to the overlay. Each shot can be sampled
## at any fraction without changing a company, the calendar or a deal.
const Office := preload("res://work_space.gd")
const Cafe := preload("res://cafe_space.gd")
const Stage := preload("res://encounter_stage.gd")
const Config := preload("res://custom_config.gd")
const Locations := preload("res://locations.gd")
const KINDS := ["office","visit","check","coffee","lunch","video","podcast","salon","hackathon"]
var camera: Camera3D
var _office: Office
var _cafe: Cafe
var _stage: Stage
var _kind: String
var _hour: float
var _p := 0.

func _exit_tree() -> void:
	if get_viewport().size_changed.is_connected(_resize):
		get_viewport().size_changed.disconnect(_resize)

func _resize() -> void:
	if camera:
		pose(_p)

static func _person(id: int, label: String, look: int) -> Dictionary:
	return {"id":id,"name":label,"look":posmod(look,4),"city":Locations.current()}

func build(kind: String, data: Dictionary) -> void:
	for old in get_children():
		old.free()
	_office = null
	_cafe = null
	_stage = null
	camera = null
	_kind = kind
	_hour = data.hour
	var guest := _person(0,data.get("guest","Founder"),data.get("look",0))
	match kind:
		"coffee","lunch":
			_cafe = Cafe.new()
			add_child(_cafe)
			_cafe.configure(data.day,data.host,guest,kind=="coffee",Config.section("office").journey.cafe)
			_cafe._guest.set_meta("name",guest.name)
			camera = _cafe.camera
		"podcast","salon","hackathon":
			_stage = Stage.new()
			add_child(_stage)
			_stage.arrange(kind,data)
			camera = _stage.camera
		_:
			_office = Office.new()
			add_child(_office)
			var guests := [] if kind=="office" else [guest]
			for staff: Dictionary in data.get("staff",[]):
				if guests.size()>=4 or kind=="video":
					break
				guests.append(_person(guests.size(),staff.name,staff.look))
			var mode := "call" if kind=="video" else ("work" if kind=="office" else "meeting")
			_office.configure("home" if kind=="video" else "hq",data.brand,guests,mode,
				-1 if kind=="office" else 0,data.host,data.day,null,data.get("logo"))
			for i in _office._team.size():
				_office._team[i].set_meta("name",guests[i].name)
			_office.set_process(false)
			_office.set_hour(_hour)
			camera = _office.camera
	# Reframe after any nested office or terrace camera responds to a resize.
	if get_viewport().size_changed.is_connected(_resize):
		get_viewport().size_changed.disconnect(_resize)
	get_viewport().size_changed.connect(_resize)
	pose(0.)

func pose(t: float) -> void:
	_p = clampf(t,0.,1.)
	var pan := smoothstep(0.,1.,_p)
	var push := sin(PI*_p)
	if _stage:
		_stage.sample(_p)
	elif _cafe:
		var coffee := _kind=="coffee"
		_cafe.seek(_hour,_p)
		_cafe._yaw = lerpf(-.63,.19,pan)
		_cafe._tilt = .035 if coffee else .222-.141*pan
		_cafe._zoom = (.976 if coffee else 1.06)-.14*push
		_cafe._frame()
	elif _office:
		_office._time = _p*6.
		_office._process(0.)
		match _kind:
			"office":
				_office._yaw = lerpf(-.19,.245,pan)
				_office._pitch = .032-.072*pan
				_office._zoom = 1.06-.15*pan
			"video":
				_office._yaw = lerpf(-.091,.011,pan)
				_office._pitch = .044-.078*pan
				_office._zoom = 1.-.102*push
			"check":
				_shake()
				_office._yaw = lerpf(-.07,.447,pan)
				_office._zoom = 1.01-.195*push
			"visit":
				_office._yaw = lerpf(-.267,.56,pan)
				_office._zoom = 1.18-.24*push
		_office._frame()

# Move in from the two conversation marks. Both wrists track the same
# moving point in room space while the elbow solvers stay in rig space.
func _shake() -> void:
	var guest := _office._team[0]
	var founder := _office._founder
	var routine := _office._routine
	var center := _office._room.meeting
	var step := smoothstep(.08,.33,_p)*(1.-smoothstep(.72,.95,_p))
	var grip := smoothstep(.09,.38,_p)*(1.-smoothstep(.68,.93,_p))
	var stride := 1.-absf(2.*step-1.)
	var mark := lerpf(.63,.471,step)
	var fist := center+Vector3(0,1.179+.045*sin((_p-.39)*TAU*5.),0)
	routine.origin = founder.transform.affine_inverse()*(center-Vector3.RIGHT*mark)
	routine.yaw = -PI*.5-founder.rotation.y
	routine.walk = stride
	routine.stride = _p*TAU*2.
	var rig := Transform3D(Basis(Vector3.UP,-PI*.5),center-Vector3.RIGHT*mark)
	routine.pose = {
		"head":Vector3(9.-6.*sin(_p*PI*4.),1.,0.),
		"hand_r":Vector3(.21,.943,-.122).lerp(rig.affine_inverse()*(fist+Vector3(-.062,0,.022)),grip),
		"hand_r_rotation":Vector3(-33.*(1.-grip),0.,-82.)
	}
	founder.pose_day(routine)
	var other := Transform3D(Basis(Vector3.UP,PI*.5),center+Vector3.RIGHT*mark)
	guest.meeting_pose(guest.transform.affine_inverse()*other,1.,stride,routine.stride,0.,0.)
	guest.animate(_p*6.,"idle",true)
	var wrist := guest._arms[5].position.lerp(other.affine_inverse()*(fist+Vector3(.062,0,-.022)),grip)
	Stage.hand(guest,1,wrist,Vector3(-.71*(1.-grip),.1,-1.44))

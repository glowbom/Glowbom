extends RefCounted
## One seekable timeline for the founder, the room and the camera. Distances
## are metres from the workstation. No animation depends on the previous pose.
const Motion := preload("res://motion.gd")
const BED := Vector3(-2.01,0,1.96)
const MAT := Vector3(1.83,0,1.01)
const CAFE := Vector3(2.107,0,2.417)
const PLATE := Vector3(.477,.799,0)

var origin := Vector3.ZERO
var yaw := 0.
var rise := 0.
var away := 0.
var stride := 0.
var walk := 0.
var reach := 0.
var lift := 0.
var bite := 0.
var eaten := false
var spread := 0.
var hop := 0.
var rest := 0.
var recline := 0.
var breath := 0.
var frame := 0.
var close := 0.
var travel := 0.
var paths := {}
var pose := {}
var weight := 0.
var workout := 0
var custom_exercise := false
var _anchor := MAT

func _init() -> void:
	for key in ["sleep","lunch","exercise"]:
		var path := Curve3D.new()
		path.bake_interval = .02
		var side := -1. if key=="sleep" else 1.
		path.add_point(Vector3.ZERO,Vector3.ZERO,Vector3(.38*side,0,.006))
		path.add_point(Vector3(.816*side,0,.203),Vector3(-.254*side,0,-.166),Vector3(.332*side,0,.22))
		match key:
			"sleep": path.add_point(Vector3(-1.198,0,BED.z),Vector3(-.125,0,-.72))
			"lunch": path.add_point(CAFE+Vector3(-.32,0,-.17),Vector3(-.258,0,-.784))
			"exercise": path.add_point(MAT,Vector3(-.41,0,-.41))
		paths[key] = path

func plate_position() -> Vector3:
	# Both wrists track the center. Present the near edge to the lips.
	return CAFE+PLATE+Vector3(-.066*lift+.033*bite,.141*lift+.146*bite,0.)

# The origin follows the tines, first on the dish and then at the lips.
# Both the utensil and the hand use this transform, including when seeking.
func fork_pose() -> Transform3D:
	var tip := plate_position()+Vector3(-.016-.056*bite,.022-.009*bite,.038-.034*bite)
	var angle := Vector3(.34-.54*lift+.77*bite,-.56+1.64*bite,0.)
	return Transform3D(Basis.from_euler(angle),tip)

func sample(activity: String, progress: float) -> void:
	var p := clampf(progress,0.,1.)
	var bed := activity in ["sleep","arrive"]
	var lunch := activity=="lunch"
	var reverse := activity=="arrive" if bed else p>.5
	var t := (.81*(1.-p) if reverse else p) if bed else minf(p,1.-p)
	var start := .12 if bed else .096
	var finish := .384 if bed else (.305 if lunch else .239)
	var u := clampf((t-start)/(finish-start),0.,1.)
	travel = .59*u+.41*smoothstep(0.,1.,u)
	away = smoothstep(.001,start,t)
	frame = smoothstep(0.,start+.098,t)
	close = smoothstep(finish-.093,finish+.082,t)
	var sit := smoothstep(finish-.014,finish+.088,t) if bed or lunch else 0.
	rise = away*(1.-sit)
	var source := Motion.clip("founder."+activity,workout)
	custom_exercise = activity=="exercise" and not source.is_empty()
	var heading := -.34
	if activity=="exercise":
		var a: Array = source.get("anchor",[MAT.x,MAT.y,MAT.z])
		var end := Vector3(a[0],a[1],a[2])
		heading = deg_to_rad(source.get("yaw",0.)) if custom_exercise else heading
		if end!=_anchor:
			_anchor = end
			paths.exercise.set_point_position(2,end)
	var route: Curve3D = paths["sleep" if bed else activity]
	var length := route.get_baked_length()
	var d := length*travel
	origin = route.sample_baked(d)
	var facing := route.sample_baked(minf(d+.14,length))-route.sample_baked(maxf(0.,d-.14))
	walk = smoothstep(0.,.21,d)*smoothstep(0.,.21,length-d)
	stride = (2.*length-d if reverse else d)*5.62
	yaw = atan2(-facing.x,-facing.z)
	if reverse:
		yaw += PI
	yaw = lerp_angle(0.,yaw,smoothstep(start*.45,start+.015,t))
	yaw = lerp_angle(yaw,-PI*.5 if bed or lunch else heading,smoothstep(finish-.061,finish+.028,t))

	# Sit at the edge, swing both legs onto the mattress, then lie back.
	rest = smoothstep(.445,.67,t) if bed else 0.
	recline = smoothstep(.586,.81,t) if bed else 0.
	if bed:
		origin = origin.lerp(BED+Vector3(.461,0.,0.),sit).lerp(BED,rest)
		yaw = lerp_angle(yaw,0.,rest)
	if lunch:
		origin = origin.lerp(CAFE,sit)
	reach = smoothstep(.362,.417,t) if lunch else 0.
	lift = smoothstep(.404,.444,t) if lunch else 0.
	bite = smoothstep(.441,.487,t) if lunch else 0.
	eaten = lunch and p>=.5

	# Three jumping jacks. The feet land at the open and closed poses.
	var reps := TAU*3.*clampf((p-.254)/.492,0.,1.) if activity=="exercise" and not custom_exercise else 0.
	spread = .5-.5*cos(reps)
	hop = sin(reps)*sin(reps)
	# The last breath of the night matches the first waking frame.
	var phase := 1.-.81*p if activity=="arrive" else p
	breath = sin(phase*TAU*3.)*away

	# A workout only replaces the time at the mat. The approach, return
	# and reaching the desk remain continuous for any clip length.
	pose = {}
	weight = 0.
	if custom_exercise and t>=.24:
		weight = smoothstep(.24,.278,t)
		pose = Motion.sample(source,clampf((p-.26)/.48,0.,1.))
	elif source and not custom_exercise:
		pose = Motion.sample(source,p)
		weight = away
	if walk>0.:
		var gait := Motion.clip("founder.walk")
		if gait:
			pose = Motion.sample(gait,fposmod(stride/TAU,1.))
			weight = walk

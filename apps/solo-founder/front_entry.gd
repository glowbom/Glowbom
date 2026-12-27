extends RefCounted
## Clock-driven front-door route. The office morning shares the sleep and
## wake poses with the loft, then takes a different path at the bedside.
const Door := preload("res://front_door.gd")
const Map := preload("res://loft_map.gd")
const Routine := preload("res://routine.gd")
const Motion := preload("res://motion.gd")
const BEDSIDE := Vector3(-1.01,0,1.96)
const UP := .41
var outbound := Curve3D.new()
var inbound := Curve3D.new()

func _init() -> void:
	var floor := Map.new()
	for curve in [outbound,inbound]:
		curve.bake_interval = .015
		var start := BEDSIDE if curve==outbound else floor.desk_exit()
		curve.add_point(start)
		var route := floor.route(start,Door.APPROACH)
		# Packs predating the exit sometimes cover an endpoint. Keep the
		# sequence playable even if furniture obstructs the normal aisle.
		if not route:
			route.append(Door.APPROACH)
		for point in route:
			curve.add_point(point)
		curve.add_point(Door.THRESHOLD)

func sample(r: Routine, leaving: bool, p: float) -> float:
	if leaving and p<UP:
		var wake := p/UP
		r.sample("arrive",wake*.64)
		# Rise straight up from the edge, facing the open aisle.
		var stand := smoothstep(.70,1.,wake)
		r.origin = r.origin.lerp(BEDSIDE,stand)
		r.yaw = lerp_angle(r.yaw,-PI*.5,stand)
		r.rise = maxf(r.rise,stand)
		r.walk *= 1.-stand
		r.weight *= 1.-stand
		return 0.
	var path := outbound if leaving else inbound
	var length := path.get_baked_length()
	var t := clampf((p-UP)/(1.-UP),0.,1.) if leaving else 1.-clampf(p/.81,0.,1.)
	var d := t*length
	var gap := length-d
	# Reset any previous meal, sleep or custom workout pose before sampling.
	r.sample("arrive",1.)
	r.origin = path.sample_baked(d)
	var direction := path.sample_baked(minf(length,d+.29))-path.sample_baked(maxf(0.,d-.29))
	if not leaving:
		direction = -direction
	r.yaw = atan2(-direction.x,-direction.z)
	r.stride = (d if leaving else gap)*5.62
	r.walk = smoothstep(0.,.16,d)*smoothstep(0.,.08,gap)
	r.rise = 1.
	r.away = 1.
	if leaving:
		r.yaw = lerp_angle(-PI*.5,r.yaw,smoothstep(0.,.33,d))
	else:
		r.yaw = lerp_angle(r.yaw,0.,smoothstep(.70,.84,p))
		r.rise = 1.-smoothstep(.81,.97,p)
		r.away = 1.-smoothstep(.86,1.,p)
		r.origin *= r.rise
	var gait := Motion.clip("founder.walk")
	if gait:
		r.pose = Motion.sample(gait,fposmod(r.stride/TAU,1.))
		r.weight = r.walk
	if leaving and gap<.98:
		# The lever is on the right when leaving. Release it as the door swings.
		var reach := smoothstep(.98,.6,gap)*smoothstep(.27,.51,gap)
		if reach>0.:
			r.pose = {"hand_r":Vector3(.34,1.07,-.42),"hand_r_rotation":Vector3(-70.,0.,-57.)}
			r.weight = reach
	return 1.-smoothstep(.04,.62,gap) if leaving else 1.-smoothstep(.41,1.15,gap)

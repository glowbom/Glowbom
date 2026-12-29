extends "res://terrain.gd"

# Vista Point, the pedestrian underpass, and the climb to Battery Spencer.
const GALVANIZED := Color("#878984")
const CONCRETE := Color("#aba18f")
const GREEN_SIGN := Color("#1b5548")
var _wire := SurfaceTool.new()

func _marin() -> void:
	_at(0, 0)
	_wire.begin(Mesh.PRIMITIVE_TRIANGLES)
	_vista_point()
	_underpass()
	_west_lot()
	_cypress_trail()
	_conzelman()
	_battery()
	_finish_wire()

func _vista_point() -> void:
	# Highway guide signs and lamps, viewed from the northbound sidewalk.
	for x: float in [-5.7, 5.7]:
		_tube(Vector3(x,21.8,-308),0.18,0.14,7.82,GALVANIZED)
		_box(Vector3(x,22.16,-308),Vector3(0.73,0.62,0.73),CONCRETE)
	for h: float in [27.55,29.39]:
		_box(Vector3(0,h,-308),Vector3(11.7,0.14,0.23),GALVANIZED)
	for i in 11:
		var a := Vector3(i-5.5,27.6,-308)
		_beam(a,a+Vector3(1,1.73,0),0.074,GALVANIZED)
		_beam(a+UP*1.73,a+X,0.074,GALVANIZED)
	for i in 2:
		var sign_center := Vector3(-1.25+i*4.7,28.46,-307.79)
		var width := 5.2 if i == 0 else 4.05
		_box(sign_center,Vector3(width,1.95,0.12),WHITE)
		_box(sign_center+Z*0.066,Vector3(width-0.11,1.84,0.03),GREEN_SIGN)
		_sign("Alexander Ave" if i == 0 else "Vista Point",sign_center+UP*0.32+Z*0.088,0.0072,WHITE)
		var arrow := sign_center-UP*0.39+Z*0.095
		if i == 0:
			_sign("1/4 MILE",arrow+X*0.55,0.0052,WHITE)
			arrow -= X*1.16
		var dir := Vector3.DOWN if i == 0 else (UP+X).normalized()
		_beam(arrow-dir*0.26,arrow+dir*0.27,0.087,WHITE,0.01)
		for side: float in [-1,1]:
			_beam(arrow+dir*0.28,arrow+Vector3(-dir.y,dir.x,0)*0.24*side,0.084,WHITE,0.01)
			var light := sign_center + Vector3(width*0.32*side,-1.07,0.29)
			_box(light,Vector3(0.62,0.12,0.45),METAL)
			_box(light+UP*0.065,Vector3(0.52,0.021,0.32),Color(1,0.96,0.78,0.6))

	_box(Vector3(22,20.95,-305.6),Vector3(25,2,7.1),PAVING)
	_box(Vector3(31.61,20.91,-295.1),Vector3(13.18,2,18.6),ROAD)
	for i in 7:
		_box(Vector3(32.79,21.922,-301.2+i*2.43),Vector3(5.38,0.016,0.087),WHITE)
	_box(Vector3(5.59,22.34,-304.2),Vector3(0.23,0.76,8.42),CONCRETE)
	_mesh_fence(Vector3(5.59,22.66,-300),Vector3(5.59,22.66,-308.5),1.07)
	_mesh_fence(Vector3(9.35,22,-300),Vector3(9.35,22,-304.9),1.85)
	_box(Vector3(16.8,22.43,-304.91),Vector3(13.84,1.12,0.48),METAL)
	_box(Vector3(16.8,23.02,-304.91),Vector3(13.89,0.13,0.57),CONCRETE)
	for i in 5:
		var p := Vector3(12.8+i*2.86,21.35,-301.6)
		flora.plant("tree",p,_rng.randf_range(6.2,9.4))
		flora.plant("bush",p+Z*0.68,2.1)
	_bench(Vector3(25.69,21.92,-298.9),PI/2)
	_board(Vector3(30.46,21.92,-288.6),-PI/2,"Marin Headlands",2.5)

func _underpass() -> void:
	# Deep steel crossbeams under the bridge deck and a screened walkway.
	var center := Vector3(0,15,-286)
	var girder := Color("#533c31")
	_box(center+UP*3.39,Vector3(21.6,0.21,3.88),METAL)
	_wall(center+UP*3.37,Vector3(21.6,0.24,3.88))
	_box(center-UP*0.28,Vector3(22,0.35,3.85),girder)
	for i in 9:
		var p := center + X*(i*2.7-10.8)
		_box(p+UP*3.18,Vector3(0.12,0.22,3.79),girder)
		_box(p+UP*0.008,Vector3(0.023,0.014,3.6),METAL)
		if i%2 == 1:
			_box(p+UP*3.08,Vector3(0.35,0.11,1.3),METAL)
			_box(p+UP*3.01,Vector3(0.27,0.043,1.2),Color(1,0.96,0.84,0.6))
	for side: float in [-1,1]:
		var start := center + Vector3(-10.8,0,1.795*side)
		_mesh_fence(start,start+X*21.6,3.22)
		_box(start+Vector3(10.8,1.11,0),Vector3(21.65,0.13,0.15),girder)
		_box(start+Vector3(10.8,2.95,0),Vector3(21.65,0.4,0.19),girder)
		for i in 8:
			var base := start+X*i*2.7+Z*side*0.14
			_beam(base,base+Vector3(2.7,3.21,0),0.135,girder)
			_beam(base+X*2.7,base+UP*3.21,0.135,girder)
			_box(base+UP*1.55,Vector3(0.14,3.33,0.18),girder)
		for end: float in [-1,1]:
			var foot := center+Vector3(end*11,0,side*1.91)
			_mesh_fence(foot,foot+Vector3(end*13.9,6.95,0),2.05)
			for k in 7:
				var p := foot+Vector3(end*(2*k+0.6),k-0.44,side*0.76)
				flora.plant("bush",p,_rng.randf_range(1.15,2.33))
	_box(center+Vector3(10.8,3.02,0),Vector3(0.21,0.33,3.86),GALVANIZED)
	_sign_over_pass()

func _sign_over_pass() -> void:
	_at(10.97,-286,PI/2)
	_box(UP*18.04,Vector3(2.83,0.47,0.11),GREEN_SIGN)
	_sign("Marin Headlands",UP*18.04+Z*0.062,0.003,WHITE)
	_at(0,0)

func _west_lot() -> void:
	_box(Vector3(-39,20.94,-293.72),Vector3(29.9,2,20.41),ROAD)
	for i in 8:
		for z: float in [-291.0,-300.7]:
			var p := Vector3(-26.73-i*2.54,21.956,z)
			_box(p,Vector3(0.09,0.015,5.03),WHITE)
			if i < 7:
				_box(p+Vector3(-1.27,0.046,1.99 if z>-295 else -1.99),Vector3(1.62,0.13,0.2),CONCRETE)
	_mesh_fence(Vector3(-25,22,-284.14),Vector3(-37,22,-284.14),1.46)
	_mesh_fence(Vector3(-25,22,-287.86),Vector3(-27.2,22,-287.86),1.46)
	_box(Vector3(-33.4,22.012,-286),Vector3(16.8,0.018,0.087),WHITE)
	for i in 5:
		_box(Vector3(-47.38-i*0.67,22.009,-289),Vector3(0.38,0.016,3.25),WHITE)
	for i in 16:
		var p := Vector3(-26.1-i*1.37,21.22,-283.68+_rng.randf_range(-0.4,0.4))
		flora.plant("bush",p,_rng.randf_range(1.19,2.19))
		if i > 8 and i%3 == 0:
			flora.plant("tree",p+Z*0.83,8.8)
	# Small timber hut at the crossing, under the grove.
	var hut := Vector3(-49.84,21.94,-285.54)
	_box(hut+UP*1.12,Vector3(2.81,2.26,2.17),Color("#634e40"))
	_box(hut+UP*2.3,Vector3(3.14,0.18,2.48),IRON)
	_box(hut+Vector3(0.34,1.04,-1.09),Vector3(0.95,2.08,0.07),Color("#383735"))
	_box(hut+Vector3(-0.61,1.38,-1.09),Vector3(0.71,0.98,0.06),PAVING)
	_box(hut+Vector3(1.41,1.43,0),Vector3(0.042,0.88,0.71),Color("#cb5221"))
	_at(hut.x+1.44,hut.z,PI/2)
	_sign("10\nMPH",UP*(hut.y+1.43),0.0036,IRON)
	_at(0,0)
	_board(Vector3(-52.33,22,-291.18),PI/2,"Battery Spencer",2.74)

func _cypress_trail() -> void:
	for s in trail.sections:
		if s.kind != "dirt" or s.a.x < -58.5 or s.a.z > -272:
			continue
		var p: Vector3 = s.a
		var q: Vector3 = s.b
		var side := _right(s)
		for k in 3:
			var at := p.lerp(q,k/3.0)
			for dir: float in [-1,1]:
				if p.x == -51 and dir < 0:
					continue # The hut occupies this side of the crossing.
				var position_on_slope := at+side*dir*_rng.randf_range(2.96,4.65)-UP*0.73
				flora.plant("tree",position_on_slope,_rng.randf_range(7.57,11.84))
			if p.z >= -282:
				_beam(at-side*1.15,at+side*1.15,0.156,WOOD,0.106)
		if p.z >= -282:
			_beam(p+side*2.27,q+side*2.27,0.38,IRON)
	# Twin wires follow the utility poles above the switchbacks.
	var poles := [Vector3(-60,28,-272),Vector3(-73,32,-264),Vector3(-89,35,-261),Vector3(-107,38,-260)]
	for i in poles.size():
		var p: Vector3 = poles[i]
		_tube(p-UP*7,0.149,0.105,13.84,IRON,7)
		_box(p+UP*6.48,Vector3(0.15,0.12,2.38),WOOD)
		for side: float in [-1,1]:
			var end := p+UP*6.74+Z*side*1.05
			_tube(end-UP*0.23,0.086,0.064,0.26,GALVANIZED,6)
			if i == 0:
				continue
			var last: Vector3 = end+poles[i-1]-p
			var center := (last+end)*0.5-UP*0.46
			_beam(last,center,0.018,METAL)
			_beam(center,end,0.018,METAL)

func _conzelman() -> void:
	# Short pullout set into the bank above the road.
	_box(Vector3(-107.25,35.95,-225.48),Vector3(17.4,2,9.6),ROAD)
	for i in 6:
		var p := Vector3(-101.46-2.49*i,36.968,-223.66)
		_box(p,Vector3(0.073,0.015,4.81),WHITE)
		if i < 5:
			_box(p+Vector3(-1.24,0.054,1.94),Vector3(1.56,0.13,0.21),CONCRETE)
	_bench(Vector3(-100.2,36.95,-224.27),PI/2)
	_board(Vector3(-103.21,36.95,-221.05),PI,"Battery Spencer",2.7)
	for i in 22:
		var p := Vector3(-99.3-0.81*i,36.3,-220.64)
		flora.plant("bush",p,_rng.randf_range(0.84,1.62))

func _battery() -> void:
	# Low concrete roof and weathered fence to the right of the final climb.
	var base := Vector3(-98.7,41.73,-198.3)
	_box(base-UP*3.9,Vector3(7.39,7.77,6.48),CONCRETE.darkened(0.2))
	_box(base,Vector3(7.92,0.42,7.06),CONCRETE)
	_box(base+Vector3(-0.12,-1.24,-3.27),Vector3(1.59,2.13,0.09),METAL)
	_box(base+Vector3(3.74,-0.69,0),Vector3(0.16,0.48,4.68),Color("#2d2d29"))
	_mesh_fence(base+Vector3(-3.31,0.21,2.87),base+Vector3(3.46,0.21,2.87),1.03)
	_mesh_fence(base+Vector3(3.46,0.21,2.87),base+Vector3(3.46,0.21,-2.87),1.03)
	_mesh_fence(Vector3(-98.02,39.52,-214.51),Vector3(-97.6,40.32,-207.51),0.79)
	_mesh_fence(Vector3(-97.6,40.32,-207.51),Vector3(-94.97,41.66,-201.24),0.79)
	# Keep the center of the terrace open for the view across both towers.
	for i in 112:
		var angle := _rng.randf_range(-0.75,0.38) if i%2 else _rng.randf_range(1.51,2.09)
		var radius := _rng.randf_range(2.9,4.25)
		var p := trail.VIEW + Vector3(cos(angle),0,sin(angle))*radius
		flora.plant("grass",p-UP*0.14,_rng.randf_range(0.37,0.82))
		if i%3 == 0:
			flora.plant("yellow",p-UP*0.13,_rng.randf_range(0.64,1.15))
		if i%7 == 0:
			flora.plant("bush",p-UP*0.28,_rng.randf_range(0.52,0.93))

# Each panel has real posts and rails. A single surface supplies the fine links.
func _mesh_fence(a: Vector3, b: Vector3, h: float) -> void:
	var length := a.distance_to(b)
	var n := ceili(length / 2.73)
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		_box(p+UP*(h/2-0.11),Vector3(0.071,h+0.32,0.071),GALVANIZED)
	for height: float in [0.068,h]:
		_beam(a+UP*height,b+UP*height,0.052,GALVANIZED)
	for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
		_wire.set_uv(corner*Vector2(length,h))
		_wire.add_vertex(a.lerp(b,corner.x)+UP*corner.y*h)

func _finish_wire() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	vec2 weave = vec2(UV.x + UV.y*0.74, UV.x - UV.y*0.74) * 6.5;
	vec2 strand = abs(fract(weave)-0.5);
	float fade = 1.0 - smoothstep(9.0, 21.0, length(VERTEX));
	if (min(strand.x, strand.y) > 0.036*fade) discard;
	ALBEDO = vec3(0.26, 0.27, 0.25);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	_wire.set_material(material)
	var panels := MeshInstance3D.new()
	panels.mesh = _wire.commit()
	panels.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panels)
	_wire.clear()

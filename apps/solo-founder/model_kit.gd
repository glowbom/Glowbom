extends RefCounted
## Data-only model assembly. Each joint is a real 3D transform. A cached
## template shares geometry across desks, crew and meetings within one pack.
const Config := preload("res://custom_config.gd")

static func path_for(slot: String) -> String:
	if slot.begins_with("models/"):
		return slot
	return Config.section("scene").get("models",{}).get(slot,"")

static func has_model(slot: String) -> bool:
	return path_for(slot) != ""

static func _vec(values: Array) -> Vector3:
	return Vector3(values[0],values[1],values[2])

static func _pose(item: Dictionary, scale: Vector3) -> Transform3D:
	var angles := _vec(item.get("rotation",[0,0,0]))*(PI/180.)
	return Transform3D(Basis.from_euler(angles)*Basis.from_scale(scale),_vec(item.position))

static func _mesh(part: Dictionary) -> Mesh:
	match part.shape:
		"box":
			return BoxMesh.new()
		"sphere":
			var ball := SphereMesh.new()
			ball.radial_segments = 24
			ball.rings = 14
			return ball
		"capsule":
			var pill := CapsuleMesh.new()
			pill.radial_segments = 20
			pill.rings = 6
			return pill
		"cone","cylinder":
			var rod := CylinderMesh.new()
			rod.height = 1.
			rod.radial_segments = 24
			rod.top_radius = 0. if part.shape=="cone" else .5*part.get("top",1.)
			return rod
	# Polygon parts are normalized to the same local unit box as the solids.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in part.triangles:
		var a := _vec(part.vertices[int(face[0])])
		var b := _vec(part.vertices[int(face[1])])
		var c := _vec(part.vertices[int(face[2])])
		var normal := (c-a).cross(b-a).normalized()
		for id in face:
			var point := _vec(part.vertices[int(id)])
			var uv: Array = part.uv[int(id)] if part.has("uv") else [point.x+.5,.5-point.y]
			tool.set_uv(Vector2(uv[0],uv[1]))
			tool.set_normal(normal)
			tool.add_vertex(point)
	return tool.commit()

static func _finish(part: Dictionary) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	var tint: String = part.color
	if tint.begins_with("$"):
		tint = Config.section("scene").founder[tint.substr(1)]
	material.albedo_color = Color(tint)
	material.roughness = part.get("roughness",.68)
	material.metallic = part.get("metallic",0.)
	if part.has("texture"):
		material.albedo_texture = Config.image(part.texture)
	if part.get("emission",0.) > 0.:
		material.emission_enabled = true
		material.emission = Color(tint)
		material.emission_energy_multiplier = part.emission
	if part.shape=="mesh":
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

static func _compile(path: String, joint: String) -> Array:
	var groups := {}
	var primitives := {}
	for part: Dictionary in Config.model(path).parts:
		if part.get("joint","root") != joint:
			continue
		var kind: String = part.shape
		var key := [kind,part.get("top",1.),part.color,part.get("texture",""),
			part.get("metallic",0.),part.get("roughness",.68),part.get("emission",0.)]
		if kind == "mesh":
			key.append(groups.size())
		if not groups.has(key):
			var geometry := [kind,part.get("top",1.)]
			if kind == "mesh" or not primitives.has(geometry):
				primitives[geometry] = _mesh(part)
			groups[key] = {"mesh":primitives[geometry],"finish":_finish(part),"poses":[]}
		var dimensions := _vec(part.size)
		# Godot capsules default to one metre wide and two metres tall.
		if kind=="capsule":
			dimensions.y *= .5
		groups[key].poses.append(_pose(part,dimensions))
	for group: Dictionary in groups.values():
		if group.poses.size()>1:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = group.mesh
			batch.instance_count = group.poses.size()
			for index in batch.instance_count:
				batch.set_instance_transform(index,group.poses[index])
			group.batch = batch
	return groups.values()

static func mount(parent: Node3D, slot: String, joint := "root") -> Node3D:
	var pivot := Node3D.new()
	var path := path_for(slot)
	pivot.name = slot.get_file().get_basename()+"_"+joint
	parent.add_child(pivot)
	if path in ["","none"]:
		return pivot
	var cache := Config.model_cache()
	var key := path+"#"+joint
	if not cache.has(key):
		cache[key] = _compile(path,joint)
	for group: Dictionary in cache[key]:
		var item: GeometryInstance3D
		if group.has("batch"):
			var batch := MultiMeshInstance3D.new()
			batch.multimesh = group.batch
			item = batch
		else:
			var single := MeshInstance3D.new()
			single.mesh = group.mesh
			single.transform = group.poses[0]
			item = single
		item.material_override = group.finish
		pivot.add_child(item)
	return pivot

static func decorate(parent: Node3D, room: String) -> void:
	for item in Config.section("scene").get("objects",[]):
		if item.room == room:
			var instance := mount(parent,item.model)
			instance.transform = _pose(item,_vec(item.get("scale",[1,1,1])))

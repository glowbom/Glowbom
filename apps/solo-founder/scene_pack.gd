extends RefCounted
## Scene data is merged and validated before a new studio is instantiated.
const Config := preload("res://custom_config.gd")
const Locations := preload("res://locations.gd")
const PANORAMAS := {
	"sf": "res://art/bay.png",
	"drama": "res://art/drama.png",
	"brazil": "res://art/camboriu.png",
}
# These sky shaders need a full texture for the sampler. Cut out just the
# requested strip and share it across the loft, office, vehicles and calls.
const CITY_SHEETS := {
	"nyc":["res://art/atlantic.png",0],"london":["res://art/atlantic.png",1],"stockholm":["res://art/atlantic.png",2],
	"tokyo":["res://art/pacific.png",0],"singapore":["res://art/pacific.png",1],"sydney":["res://art/pacific.png",2],
}
const CELL := .125
const COUNTS := [6,4,2]
const PROPS := ["room","shape","position","size","color","yaw","roughness","metallic"]

static func scene() -> Dictionary:
	return Config.section("scene")

static func sky_texture() -> Texture2D:
	# Load just the active panorama. ZIP paths are only keys into decoded
	# image data, never passed to the engine's resource loader.
	var picture := Config.image(Locations.sky_path())
	if picture:
		return picture
	return panorama(Locations.current())

static func panorama(id: String) -> Texture2D:
	if id in PANORAMAS:
		return load(PANORAMAS[id])
	var tree := Engine.get_main_loop()
	var cache: Dictionary = tree.get_meta(&"solo_founder_skylines",{})
	if cache.has(id):
		var active: Texture2D = cache[id].get_ref()
		if active:
			return active
	var source: Array = CITY_SHEETS[id]
	var sheet: Texture2D = load(source[0])
	var height := floori(sheet.get_height()/3.)
	var frame := sheet.get_image().get_region(Rect2i(0,source[1]*height+4,sheet.get_width(),height-8))
	frame.generate_mipmaps()
	var texture := ImageTexture.create_from_image(frame)
	cache[id] = weakref(texture)
	tree.set_meta(&"solo_founder_skylines",cache)
	return texture

static func configure_sky(material: ShaderMaterial) -> void:
	var sky := sky_texture()
	material.set_shader_parameter("city",sky)
	var strip := Locations.current() in CITY_SHEETS and not Locations.sky_path()
	material.set_shader_parameter("panorama_aspect",sky.get_size().aspect() if strip else 1.10/.437)
	material.set_shader_parameter("framing",Locations.framing())

static func pose(row: Array, height := 0.) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,deg_to_rad(row[2])),Vector3(row[0],height,row[1]))

static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(value) and value>=low and value<=high

static func _color(value: Variant) -> bool:
	return value is String and value.length()==7 and value.begins_with("#") and Color.html_is_valid(value)

static func _triple(value: Variant, x: Vector2, y: Vector2, z: Vector2) -> bool:
	return value is Array and value.size()==3 and _number(value[0],x.x,x.y) \
		and _number(value[1],y.x,y.y) and _number(value[2],z.x,z.y)

static func validate(data: Dictionary, images: Dictionary) -> String:
	if not data.get("sky") is String or (data.sky!="" and not images.get(data.sky) is Texture2D):
		return "scene.sky must be empty or the exact path of an included image."
	if not data.get("founder") is Dictionary or not _color(data.founder.get("hoodie")) or not _color(data.founder.get("jeans")):
		return "Use #RRGGBB for the founder's hoodie and jeans."
	if not data.get("lighting") is Dictionary:
		return "Missing scene.lighting."
	for room in ["studio","office"]:
		var light: Variant = data.lighting.get(room)
		if not light is Dictionary or not _color(light.get("ambient")) or not _color(light.get("sun")) or not _number(light.get("energy"),.25,2.):
			return "lighting.%s needs #RRGGBB ambient and sun colors and energy from 0.25 to 2."%room
	if not data.get("desk") is Dictionary:
		return "Missing scene.desk."
	for item in Config.defaults("scene").desk:
		if not _triple(data.desk.get(item),Vector2(-1.4,1.4),Vector2(-1.24,-.42),Vector2(-360,360)):
			return "desk.%s needs [x, z, yaw] on the desktop. See SCENE.txt for bounds."%item
	if not data.get("palms") is Array or data.palms.size()>6:
		return "Use an array of up to 6 palms."
	for palm in data.palms:
		if not _triple(palm,Vector2(-2.54,3.15),Vector2(-1.55,3.27),Vector2(.4,2.4)):
			return "Each palm needs [x, z, height] in the studio. See SCENE.txt for bounds."
	for key in ["offices","portrait_offices"]:
		var plans: Variant = data.get(key)
		if not plans is Array or plans.size()!=3:
			return "%s needs three layouts, with 6, 4 and 2 desks."%key
		for group in 3:
			var issue := _layout_error(plans[group],group,key=="portrait_offices")
			if issue:
				return "%s[%d] %s"%[key,group,issue]
	if not data.get("props") is Array or data.props.size()>32:
		return "Use an array of up to 32 props."
	for i in data.props.size():
		var issue := _prop_error(data.props[i])
		if issue:
			return "props[%d] %s"%[i,issue]
	return ""

static func _prop_error(prop: Variant) -> String:
	if not prop is Dictionary:
		return "must be an object."
	for key in prop:
		if key not in PROPS:
			return "has an unknown property '%s'."%key
	if prop.get("room") not in ["studio","office"] or prop.get("shape") not in ["box","cylinder","sphere"]:
		return "needs a studio or office room and a box, cylinder or sphere shape."
	var studio: bool = prop.room=="studio"
	var x := Vector2(-2.75,3.45) if studio else Vector2(-6.5,6.5)
	var y := Vector2(0,3.2 if studio else 5.)
	var z := Vector2(-1.85,3.52) if studio else Vector2(-5.1,7.8)
	if not _triple(prop.get("position"),x,y,z) or not _number(prop.get("yaw",0),-360,360):
		return "needs a position inside the room and yaw between -360 and 360 degrees."
	var span := Vector2(.005,2.)
	if not _triple(prop.get("size"),span,span,span):
		return "needs three dimensions between 0.005 and 2 metres."
	if not _color(prop.get("color")) or not _number(prop.get("roughness",.65),0,1) or not _number(prop.get("metallic",0),0,1):
		return "needs a #RRGGBB color, with roughness and metallic from 0 to 1."
	return ""

static func add_props(parent: Node3D, room: String) -> void:
	preload("res://model_kit.gd").decorate(parent,room)
	var props: Array = scene().props
	for i in props.size():
		var spec: Dictionary = props[i]
		if spec.room!=room:
			continue
		var mesh: PrimitiveMesh
		match spec.shape:
			"box": mesh = BoxMesh.new()
			"sphere":
				var sphere := SphereMesh.new()
				sphere.rings = 12
				sphere.radial_segments = 24
				mesh = sphere
			"cylinder":
				var cylinder := CylinderMesh.new()
				cylinder.radial_segments = 24
				cylinder.height = 1.
				mesh = cylinder
		var finish := StandardMaterial3D.new()
		finish.albedo_color = Color(spec.color)
		finish.roughness = spec.get("roughness",.65)
		finish.metallic = spec.get("metallic",0.)
		mesh.material = finish
		var item := MeshInstance3D.new()
		item.name = "Prop%d"%i
		item.mesh = mesh
		item.position = Vector3(spec.position[0],spec.position[1],spec.position[2])
		item.rotation_degrees.y = spec.get("yaw",0)
		item.scale = Vector3(spec.size[0],spec.size[1],spec.size[2])
		parent.add_child(item)

static func meeting_point(group: int, mobile: bool) -> Vector3:
	if mobile:
		return Vector3(0.,0.,.84)
	return [Vector3(-.58,0.,-.05),Vector3(0.,0.,-.05),Vector3(0.,0.,1.17)][group]

static func _layout_error(plan: Variant, group: int, mobile: bool) -> String:
	if not plan is Array or plan.size()!=COUNTS[group]:
		return "needs %d desks in seat order."%COUNTS[group]
	var width := 2.7 if mobile else 4.25
	var outlines: Array[PackedVector2Array] = []
	for row in plan:
		if not _triple(row,Vector2(-width,width),Vector2(-2.55,3.25),Vector2(-360,360)):
			return "needs [x, z, yaw] for each desk. See SCENE.txt for bounds."
		# Check the desk and chair as one footprint, rotating around the chair.
		var bounds := PackedVector2Array([Vector2(-.93,-1.12),Vector2(.93,-1.12),Vector2(.93,-.30),
			Vector2(.36,-.30),Vector2(.36,.36),Vector2(-.36,.36),Vector2(-.36,-.30),Vector2(-.93,-.30)])
		bounds = Transform2D(-deg_to_rad(row[2]),Vector2(row[0],row[1]))*bounds
		for other in outlines:
			if not Geometry2D.intersect_polygons(other,bounds).is_empty():
				return "has overlapping desks or chairs."
		outlines.append(bounds)
	var grid := walking_map(plan)
	for side in [-1.,1.]:
		var goal: Vector3 = meeting_point(group,mobile)+Vector3.RIGHT*side*.622
		var target := cell(goal)
		if grid.is_point_solid(target) or grid.get_id_path(cell(Vector3(side*.61,0.,6.1)),target).is_empty():
			return "blocks a meeting spot. Keep the middle aisle clear."
		for row in plan:
			var start := pose(row).origin
			if start.distance_to(goal)<.68 or grid.get_id_path(cell(start),target).is_empty():
				return "needs a clear path from every seat to the meeting area."
	return ""

static func cell(point: Vector3) -> Vector2i:
	return Vector2i((Vector2(point.x,point.z)/CELL).round())

# Only changed layouts need generated routes. Prefer a clear aisle over walking
# near a chair. Leave each seat reachable as the first/last step of its route.
static func walking_map(plan: Array) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.cell_size = Vector2.ONE*CELL
	grid.region = Rect2i(-48,-28,97,81)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for row in plan:
		var station := pose(row)
		var inverse := station.affine_inverse()
		var center := cell(station.origin)
		for x in range(-14,15):
			for z in range(-14,15):
				var id := center+Vector2i(x,z)
				if not grid.is_in_boundsv(id):
					continue
				var p := inverse*Vector3(id.x*CELL,0.,id.y*CELL)
				if absf(p.x)<1.13 and absf(p.z+.71)<.59:
					grid.set_point_solid(id)
				elif p.length_squared()<.21:
					grid.set_point_weight_scale(id,8.)
	return grid

extends RefCounted
## One floor plan for keyboard movement and click-to-walk. Recreate after
## applying a room pack. Coordinates are studio metres on the XZ plane.
const Config := preload("res://custom_config.gd")
const Kit := preload("res://model_kit.gd")
const Routine := preload("res://routine.gd")
const STEP := .05
const CLEARANCE := .18

var _grid := AStarGrid2D.new()
var _blocks: Array[AABB] = []

func _init() -> void:
	# Inside the walls and window sills, allowing room for the founder.
	_grid.region = Rect2i(-51,-31,116,99)
	_grid.cell_size = Vector2.ONE*STEP
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	_slot("desk",Vector3(0,0,-.83),Vector2(3.05,1.06))
	_slot("chair",Vector3(0,0,.49),Vector2(.67,.55))
	_slot("servers",Vector3(1.897,0,-.953),Vector2(.52,.70))
	_slot("bookcase",Vector3(-2.204,0,-1.321),Vector2(.90,.52))
	_slot("bed",Routine.BED,Vector2(1.41,2.31))
	_slot("nightstand",Vector3(-.915,0,2.932),Vector2(.53,.56))
	if not _slot("cafe",Routine.CAFE,Vector2(.43,.43)):
		_block(Routine.CAFE+Vector3(.665,0,0),Vector2(.97,.97))
	if not _slot("gym",Routine.MAT):
		_block(Vector3(2.964,0,.878),Vector2(.26,.46))
		_block(Vector3(3.141,0,1.321),Vector2(.09,.09))
	_slot("walls",Vector3.ZERO)
	_slot("floor",Vector3.ZERO)
	var scene := Config.section("scene")
	for tree in scene.palms:
		_slot("palm",Vector3(tree[0],0,tree[1]),Vector2(.48,.48),tree[2])
	for item in scene.objects:
		if item.room == "studio":
			_model(item.model,Kit._pose(item,Kit._vec(item.get("scale",[1,1,1]))))
	for prop in scene.props:
		if prop.room == "studio":
			var basis := Basis(Vector3.UP,deg_to_rad(prop.get("yaw",0)))
			_part(Transform3D(basis,Kit._vec(prop.position)),Kit._vec(prop.size))

func _slot(slot: String, at: Vector3, size := Vector2.ZERO, scale := 1.) -> bool:
	var path := Kit.path_for(slot)
	if path == "":
		if size != Vector2.ZERO:
			_block(at,size)
		return false
	if path != "none":
		_model(path,Transform3D(Basis.from_scale(Vector3.ONE*scale),at))
	return true

func _model(path: String, placement: Transform3D) -> void:
	for part in Config.model(path).get("parts",[]):
		if part.get("joint","root") == "root":
			_part(placement*Kit._pose(part,Vector3.ONE),Kit._vec(part.size))

func _part(pose: Transform3D, size: Vector3) -> void:
	# Individual rest-pose bounds leave room to walk under a pull-up bar
	# and across mats. A single bound for the whole station would not.
	var box := pose*AABB(-size*.5,size)
	if box.end.y > .10 and box.position.y < 1.82:
		_block(box.get_center(),Vector2(box.size.x,box.size.z))

func _block(at: Vector3, size: Vector2) -> void:
	var center := Vector2(at.x,at.z)
	var half := size*.5+Vector2.ONE*CLEARANCE
	var low := Vector2i(((center-half)/STEP).ceil())
	var high := Vector2i(((center+half)/STEP).floor())
	var rect := Rect2i(low,high-low+Vector2i.ONE).intersection(_grid.region)
	if rect.has_area():
		_grid.fill_solid_region(rect)
		# Preserve exact outer cell edges for line-of-sight shortcuts.
		_blocks.append(AABB(Vector3(rect.position.x-.5,-1,rect.position.y-.5)*STEP,
			Vector3(rect.size.x,2,rect.size.y)*STEP))

func _cell(pos: Vector3) -> Vector2i:
	return Vector2i((Vector2(pos.x,pos.z)/STEP).round())

func can_stand(pos: Vector3) -> bool:
	var id := _cell(pos)
	return _grid.is_in_boundsv(id) and not _grid.is_point_solid(id)

# An oversized ZIP chair or prop can cover the normal standing point.
# Find the closest usable exit while keeping the seated pose at the desk.
func desk_exit() -> Vector3:
	if can_stand(Vector3.ZERO):
		return Vector3.ZERO
	var best := Vector3.ZERO
	var distance := INF
	for z in range(_grid.region.position.y,_grid.region.end.y):
		for x in range(_grid.region.position.x,_grid.region.end.x):
			var point := Vector3(x,0,z)*STEP
			if point.length_squared()<distance and can_stand(point):
				best = point
				distance = best.length_squared()
	return best

func move(from: Vector3, offset: Vector3) -> Vector3:
	# Subdivide long frames to prevent tunnelling. Independent axes let
	# the player slide along a wall when pressing two direction keys.
	var count := maxi(1,ceili(maxf(absf(offset.x),absf(offset.z))/STEP))
	var dx := Vector3(offset.x/count,0,0)
	var dz := Vector3(0,0,offset.z/count)
	for i in count:
		if can_stand(from+dx):
			from += dx
		if can_stand(from+dz):
			from += dz
	return from

func _clear(from: Vector3, to: Vector3) -> bool:
	for box in _blocks:
		if box.intersects_segment(from,to) != null:
			return false
	return true

func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var result := PackedVector3Array()
	if from.is_equal_approx(to) or not can_stand(from) or not can_stand(to):
		return result
	if _clear(from,to):
		result.append(to)
		return result
	var path := _grid.get_point_path(_cell(from),_cell(to))
	if path.is_empty():
		return result
	# Skip visible grid points so open stretches feel like a single stride.
	var last := from
	for point in path:
		var next := Vector3(point.x,0,point.y)
		if last != from and not _clear(from,next):
			result.append(last)
			from = last
		last = next
	if last != from and not _clear(from,to):
		result.append(last)
	result.append(to)
	return result

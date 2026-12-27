extends "res://loft_map.gd"
## Preview and in-game walking use the same floor plan. During validation
## "library" is the incoming ZIP catalog, which is still separate from play.
const Scene := preload("res://scene_pack.gd")
const RADIUS := 1.24

static func point(row: Array) -> Vector3:
	return Vector3(row[0],0,row[1])

static func stations(settings: Dictionary, count: int) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for row in settings.desks[count-1]:
		result.append(Scene.pose(row))
	return result

static func lunch_seat(settings: Dictionary, index: int, count: int) -> Transform3D:
	var angle := PI*.5+PI*index/maxi(1,count) if index>=0 else -PI*.5
	var basis := Basis(Vector3.UP,angle)
	return Transform3D(basis,point(settings.table)+basis.z*RADIUS)

static func targets(settings: Dictionary, owner: Transform3D) -> Dictionary:
	return {"desk":owner.origin,"team":point(settings.team_stop),
		"lunch":lunch_seat(settings,-1,0).origin+point(settings.lunch_exit)}

func _asset(library: Dictionary, path: String, pose: Transform3D) -> void:
	if path=="none":
		return
	var asset: Dictionary = library[path] if library else Config.model(path)
	for part in asset.parts:
		_obstacle(pose*Kit._pose(part,Vector3.ONE),Kit._vec(part.size))

func _obstacle(pose: Transform3D, size: Vector3) -> void:
	# Axis-aligned bounds around a rotated desktop can cover its own seat.
	# Thin slices keep the aisle open for built-in and imported furniture.
	var along_x := size.x>=size.z
	var axis := Vector3.RIGHT if along_x else Vector3.BACK
	var column := pose.basis*axis
	if minf(absf(column.x),absf(column.z))<.005:
		_part(pose,size)
		return
	var length := size.dot(axis)
	var count := clampi(ceili(length*column.length()/.13),1,16)
	var strip := size-axis*(length-length/count)
	for i in count:
		var at := pose.translated_local(axis*length*((i+.5)/count-.5))
		_part(at,strip)

func arrange(desks: Array[Transform3D], settings: Dictionary, scene: Dictionary, library := {}) -> void:
	_blocks.clear()
	_grid.clear()
	_grid.region = Rect2i(-68,-55,137,189)
	_grid.update()
	var path: String = settings.models.office_desk if settings.models.office_desk else scene.models.office_desk
	for i in desks.size():
		var desk := desks[i]
		if path:
			_asset(library,path,desk.translated_local(Vector3(0,0,-.71)))
		else:
			_obstacle(desk.translated_local(Vector3(0,.72,-.71)),Vector3(1.848,.06,.8))
		if i==0:
			_obstacle(desk.translated_local(Vector3(0,.4,.49)),Vector3(.43,.6,.31))
		else:
			_block(desk.origin,Vector2(.68,.68))
	for prop in scene.props:
		if prop.room=="office":
			var basis := Basis(Vector3.UP,deg_to_rad(prop.get("yaw",0)))
			_obstacle(Transform3D(basis,Kit._vec(prop.position)),Kit._vec(prop.size))
	for item in scene.objects+settings.objects:
		if item.get("room","office")=="office":
			_asset(library,item.model,Kit._pose(item,Kit._vec(item.get("scale",[1,1,1]))))
	_block(point(settings.table),Vector2(1.94,1.94))
	_block(lunch_seat(settings,-1,0).origin,Vector2(.42,.42))
	for i in desks.size()-1:
		_block(lunch_seat(settings,i,desks.size()-1).origin,Vector2(.48,.48))
	if settings.show_decor:
		for side in [-1.,1.]:
			_block(Vector3(side*3.19,0,-2.79),Vector2(.57,.57))

func reachable(start: Vector3, target: Vector3) -> bool:
	return can_stand(start) and can_stand(target) and not _grid.get_id_path(_cell(start),_cell(target)).is_empty()

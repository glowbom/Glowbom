extends SceneTree
## Exercise real camera projection, hit testing, and the scaled portrait buttons.
const Company := preload("res://company.gd")
const Team := preload("res://team.gd")
const Office := preload("res://agent_office.gd")
const View := preload("res://team_view.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ",reason)

func _run() -> void:
	var sim := Company.new()
	var feed := SubViewport.new()
	feed.own_world_3d = true
	root.add_child(feed)
	var office := Office.new()
	feed.add_child(office)
	office.camera.make_current()
	var picked: Array[String] = []
	for size in [Vector2(1440,900),Vector2(980,520),Vector2(650,688),Vector2(375,812)]:
		feed.size = Vector2i(size * 2)
		for ids in Team.MEMBERS:
			office.configure(sim.jobs,ids[0],false)
			var view := View.new()
			view.size = size
			root.add_child(view)
			view.command.connect(func(action: String): picked.append(action))
			view.open(sim,office,feed.get_texture(),ids[0])
			var occupied: Array[Rect2] = []
			for i in ids:
				var who: String = Team.NAMES[i]
				var badge: Button = view._badges[i]
				var rect := badge.get_rect()
				_check(badge.visible and rect.position.y>=view._top and rect.end.y<=size.y-view._bottom,who+" visible "+str(size))
				_check(Team.PORTRAITS[i].resource_path.get_file()==who+".png","Portrait for "+who)
				for other in occupied:
					_check(not rect.intersects(other),who+" overlap "+str(size))
				occupied.append(rect)
				badge.pressed.emit()
				_check(picked.pop_back()=="seat%d"%i,who+" dispatch")
				var desk: Node3D = office._stations[i]
				var screen := office.camera.unproject_position(desk.to_global(Vector3(0,1.13,-.12)))
				_check(office.pick(screen)==i,who+" desk hit test "+str(size))
			var before := office.anchor(ids[0])
			office.orbit(Vector2(100,35))
			office.zoom(-.12)
			_check(not office.anchor(ids[0]).is_equal_approx(before),"Move camera")
			office.reset()
			_check(office.anchor(ids[0]).is_equal_approx(before),"Reset camera")
			view.free()
	feed.free()
	if not errors:
		print("Passed portrait mapping, all 12 desks, hit tests, orbit and reset at four screen sizes.")
	quit(1 if errors else 0)

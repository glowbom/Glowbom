extends SceneTree
## Exercise camera projection, hit testing, portrait buttons and meetings.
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

func _meetings(office: Office, jobs: Array) -> void:
	var finished: Array[float] = []
	office.meeting_changed.connect(func(): finished.append(office.meeting_phase))
	# A local pair, a visiting first speaker, and a visiting second speaker.
	for scenario in [[0,[0,1],true],[6,[10,6],true],[11,[11,0],false]]:
		var host: int = scenario[0]
		var pair: Array = scenario[1]
		var motion: bool = scenario[2]
		var visiting := Team.room(pair[0])!=Team.room(pair[1])
		office.configure(jobs,host,motion)
		var camera := office.camera.transform
		var person: Node3D = office._people[host]
		office.meet(pair)
		_check(office.meeting_pair==pair and office.is_processing(),"Start meeting "+str(pair))
		_check(is_instance_valid(office._visitor)==visiting,"Spawn only visiting speakers")
		office.animate(2.)
		var approach: Vector3 = person._body.global_position
		office.configure(jobs,Team.MEMBERS[Team.room(host)][0],motion)
		office.animate(5.)
		_check(is_equal_approx(office.meeting_phase,.5),"Reconfigure preserves conversation time")
		var walked := approach.distance_to(person._body.global_position)>.1
		_check(walked==motion,"Walk or hold still")
		_check(person.meeting_head().y>1.7,"Stand up to talk")
		_check(person._body.position.length()>.8 and person._chair.position.length()<.6,"Leave chair at desk")
		for i in pair:
			_check(Rect2(0,0,1,1).has_point(office.meeting_anchor(i)),"Onscreen speaker "+Team.NAMES[i])
		office.animate(7.)
		_check(office.meeting_pair.is_empty() and not office._visitor,"Meeting ends and visitor leaves")
		_check(office.camera.transform.is_equal_approx(camera),"Restore office camera")
		for i in Team.MEMBERS[Team.room(host)]:
			_check(office._people[i]._body.transform==Transform3D.IDENTITY,"Back at desk "+Team.NAMES[i])
	_check(finished==[1.,1.,1.],"One completion signal per meeting")

	office.meet([11,6])
	office.end_meeting()
	_check(not office.is_processing() and not office._visitor,"Skip stops reduced-motion playback")
	office.display_only = true
	office.configure(jobs,0,false)
	office.meet([0,1])
	_check(office.meeting_pair.is_empty(),"No monitor playback with motion off")
	office.configure(jobs,0,true)
	office.meet([0,11])
	office.animate(.18)
	_check(not office.is_processing() and office.meeting_pair==[0,11] and office.meeting_phase>0.,"Studio drives monitor updates")
	office.display_only = false
	_check(office.meeting_pair.is_empty() and not office._visitor,"Changing views cancels playback")
	office.configure(jobs,0,true)
	office.meet([0,1])
	office.animate(5.)
	office.configure(jobs,6,true)
	_check(office.meeting_pair.is_empty() and office._people[0]._body.position==Vector3.ZERO,"Switching rooms returns speakers")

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
			var occupied: Array[Rect2] = [view.get_node("zoom_in").get_rect(),view.get_node("zoom_out").get_rect()]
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
	_meetings(office,sim.jobs)
	feed.free()
	if not errors:
		print("Passed four office layouts, 12 desk and portrait checks, camera controls and meeting playback.")
	quit(1 if errors else 0)

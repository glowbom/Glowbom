extends SceneTree
## Exercise the same quotes and commands as the desktop and phone menus.
const Company := preload("res://company.gd")
const View := preload("res://workplace_view.gd")
var failures := 0
var sim := Company.new()
var commands := []

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL ",message)

func _open(tab: String, size := Vector2(1440,900)) -> View:
	var view := View.new()
	view.size = size
	root.add_child(view)
	view.open(sim,tab)
	view.command.connect(func(id: String): commands.append(id))
	return view

func _press(view: View, id: String) -> void:
	var action := view.find_child(id,true,false) as Button
	_check(action!=null and not action.disabled,"Action available "+id)
	if action:
		action.pressed.emit()
		_check(commands.pop_back()==id,"Route "+id)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	sim.setup("Ivy","Track")
	sim.clock.elapsed = 120.
	var view := _open("team")
	_press(view,"agents")
	_press(view,"people_tab_hire")
	view.free()
	view = _open("hire")
	var cash := sim.cash
	_press(view,"people_do_hire_0")
	_check(sim.cash==cash and sim.work_info().staff.is_empty(),"Hiring control only emits a command")
	view.free()
	_check(sim.work_action("hire_0"),"Hire first employee")
	view = _open("team")
	_press(view,"people_do_call_0")
	var agenda: String = sim.work_info().staff[0].agenda
	_check(view.find_children("*","Label",true,false).any(func(l): return l.text.contains(agenda)),"Meeting agenda")
	_check(view.find_child("people_do_meet_0",true,false).disabled,"No physical meeting at home")
	_press(view,"people_tab_release_0")
	_check(not view.find_child("people_do_fire_0",true,false),"Team tab requires confirmation for dismissal")
	view.free()
	view = _open("release_0")
	_press(view,"people_do_fire_0")
	_press(view,"people_tab_team")
	view.free()
	view = _open("space")
	_press(view,"people_do_policy_hybrid")
	_press(view,"people_do_shared_0")
	_press(view,"people_do_private_1")
	view.free()
	_check(sim.work_action("private_1") and sim.work_action("hire_1"),"Open a suite for three")
	for size in [Vector2(375,580),Vector2(390,844),Vector2(800,474),Vector2(1440,900)]:
		for tab in ["space","team","hire","release_0"]:
			view = _open(tab,size)
			await process_frame
			await process_frame
			var frame := View.frame(size)
			_check(Rect2(Vector2.ZERO,size).encloses(frame) and frame.get_area()<size.x*size.y*.7,"Leave room for the scene")
			for b: Button in view.find_children("*","Button",true,false):
				var r := b.get_global_rect()
				_check(r.position.x>=frame.position.x and r.end.x<=frame.end.x and r.size.y>=44,"Usable control "+b.name+" "+str(size))
			if tab=="team":
				_press(view,"people_do_meet_1")
			view.free()
	sim.clock.elapsed = 600.
	view = _open("space",Vector2(375,580))
	var reason: String = sim.work_info().blocked.policy_remote
	_check(view.find_child("people_do_policy_remote",true,false).disabled,"Policy locked after work hours")
	_check(view.find_children("*","Label",true,false).filter(func(l): return l.text==reason).size()==1,"Explain the lock once without hover")
	view.free()
	if not failures:
		print("Passed hiring, meetings, work policies, office choices, dismissals and compact team layouts.")
	quit(1 if failures else 0)

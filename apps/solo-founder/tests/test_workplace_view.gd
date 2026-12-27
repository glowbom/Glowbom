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

func _profile(view: View, person: Dictionary) -> void:
	var face := view.find_child("portrait_%d"%person.id,true,false) as TextureRect
	_check(face!=null and face.texture!=null and face.accessibility_name==person.name,"Candidate photo "+person.name)
	var impact := view.find_child("impact_%d"%person.id,true,false)
	_check(impact!=null,"Show product impact for "+person.name)
	if impact:
		var parts := PackedStringArray()
		for row in impact.get_children():
			parts.append(row.text)
		_check(" · ".join(parts)==person.impact,"Impact follows the simulation")
	for key in person.skills:
		var cell := view.find_child("skill_%d_%s"%[person.id,key],true,false)
		_check(cell!=null,"Skill "+key)
		if cell:
			var labels := cell.find_children("*","Label",true,false)
			_check(labels.size()==2 and labels[1].text==str(person.skills[key]),"Show numeric rating for "+key)
			var fill := cell.find_children("*","ColorRect",true,false).back() as ColorRect
			_check(is_equal_approx(fill.anchor_right,person.skills[key]/100.),"Draw rating for "+key)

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
	_press(view,"metrics")
	for candidate in sim.work_info().candidates:
		_profile(view,candidate)
	_press(view,"people_do_hire_0")
	_check(sim.cash==cash and sim.work_info().staff.is_empty(),"Hiring control only emits a command")
	view.free()
	_check(sim.work_action("hire_0"),"Hire first employee")
	view = _open("team")
	_press(view,"metrics")
	_profile(view,sim.work_info().staff[0])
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
			if tab in ["hire","team"]:
				var photos := view.find_children("portrait_*","TextureRect",true,false)
				_check(photos.size()==2,"Show both candidates or staff")
				for photo: TextureRect in photos:
					_check(photo.size.x>=60 and photo.size.x==photo.size.y,"Keep portraits square on "+str(size))
				for cell: Control in view.find_children("skill_*","VBoxContainer",true,false):
					var labels := cell.find_children("*","Label",true,false)
					for l: Label in labels:
						var width := l.get_theme_font("font").get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.get_theme_font_size("font_size")).x
						_check(width<=l.size.x+1,"%s visible at %s"%[l.text,size])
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

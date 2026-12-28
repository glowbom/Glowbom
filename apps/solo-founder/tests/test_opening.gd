extends SceneTree
## Keep all eight ideas visible while secondary setup choices share one sheet.
const Opening := preload("res://opening.gd")
const Startups := preload("res://startups.gd")
const EXTRA := ["policy","ideas","profile","locations","requests"]
var failures := 0
var action := ""

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		printerr("FAIL ",reason)
		failures += 1

func _run() -> void:
	for extent in [Vector2(1440,900),Vector2(800,474),Vector2(390,844),Vector2(375,580)]:
		for selected in ["earth","model","rides"]:
			var view := Opening.new()
			view.size = extent
			view.command.connect(func(id): action = id)
			root.add_child(view)
			view.choose(["Alex","Our company"],selected,Startups.PITCHES)
			await process_frame
			var visible := []
			for id in Startups.lineup(selected)+["start","setup","back"]:
				var b := view.find_child(id,true,false) as Button
				var box := b.get_global_rect()
				_check(b.is_visible_in_tree() and box.size.y>=44 and Rect2(Vector2.ZERO,extent).encloses(box),"Visible "+id)
				for prior in visible:
					_check(not box.intersects(prior),"Separate hit targets "+id)
				visible.append(box)
			var prompt: String = Startups.card(selected).first_action
			_check(view.find_children("*","Label",true,false).any(func(l): return l.is_visible_in_tree() and prompt in l.text),"Selected venture explains the first sketch")
			for id in EXTRA:
				_check(not view.find_child(id,true,false).is_visible_in_tree(),"Defer "+id)
			view.company_field.text = "Renamed"
			view.find_child("setup",true,false).pressed.emit()
			await process_frame
			_check(not view.company_field.is_visible_in_tree() and not view.find_child("start",true,false).is_visible_in_tree(),"Hide competing controls")
			for id in EXTRA:
				var option := view.find_child(id,true,false) as Button
				_check(option.is_visible_in_tree(),"Setup exposes "+id)
				action = ""
				option.pressed.emit()
				_check(action==id,"Preserve "+id)
			var key := InputEventKey.new()
			key.keycode = KEY_ESCAPE
			key.pressed = true
			root.push_input(key,true)
			_check(view.company_field.is_visible_in_tree() and view.company_field.text=="Renamed","Esc returns with names intact")
			view.free()
	if not failures:
		print("Passed startup cards, setup sheet, first step, shortcuts and preserved names.")
	quit(int(failures>0))

extends SceneTree
## Check the actual investment decisions at narrow and wide sizes.
const Company := preload("res://company.gd")
const View := preload("res://career_view.gd")
const Fixture := preload("res://tests/test_fund_operations.gd")
var failures := 0
var selected := ""

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _screen(s: Company, tab: String, buttons: Array, extent: Vector2) -> void:
	var view := View.new()
	view.size = extent
	root.add_child(view)
	view.command.connect(func(id): selected = id)
	view.open(s,tab,false)
	await process_frame
	await process_frame
	var scroll := view.find_children("*","ScrollContainer",true,false)[0] as ScrollContainer
	var panel := scroll.get_parent() as Panel
	_check(Rect2(Vector2.ZERO,extent).encloses(panel.get_rect()),"Visible fund panel")
	for item: Button in view.find_children("*","Button",true,false):
		var rect := item.get_global_rect()
		_check(rect.position.x>=panel.position.x and rect.end.x<=panel.get_rect().end.x+1. and rect.size.y>=42.,"Bounds "+str(item.name)+" "+str(extent))
	for key: String in buttons:
		var control := view.find_child(key,true,false) as Button
		_check(control!=null and not control.disabled,"Available "+key)
		if control:
			selected = ""
			control.pressed.emit()
			_check(selected==key,"Route "+key)
	view.free()

func _run() -> void:
	var sample := Fixture.new()
	var s := sample._sale()
	sample.free()
	for size in [Vector2(375,580),Vector2(800,474),Vector2(1120,720)]:
		await _screen(s,"fund",["tab_confirm_fund","tab_confirm_independent","tab_public"],size)
		await _screen(s,"confirm_independent",["career_independent"],size)
		await _screen(s,"calls",["career_ask","career_video","career_coffee","career_lunch"],size)
	_check(s.career_action("fund") and s.career_action("office"),"Fund office")
	for size in [Vector2(375,580),Vector2(1120,720)]:
		await _screen(s,"fund",["career_staff_0","career_tour","career_staff_1","career_staff_2","tab_confirm_close_office"],size)
		await _screen(s,"calls",["career_visit","career_fund_deal"],size)
	_check(s.career_action("staff_0") and s.career_action("visit"),"Meet with analyst")
	await _screen(s,"calls",["career_angel","career_fund_deal"],Vector2(1120,720))
	_check(s.career_action("fund_deal"),"Invest")
	for i in 3:
		s.career_action("advance")
	for size in [Vector2(375,580),Vector2(1120,720)]:
		await _screen(s,"fund",["career_dismiss_0","career_tour"],size)
	if not failures:
		print("Passed responsive investment, founder meeting, office, hiring and distribution controls.")
	quit(int(failures>0))

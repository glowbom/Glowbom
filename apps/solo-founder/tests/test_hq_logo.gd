extends SceneTree
## No office or player save is needed to exercise the sign editor.
const Logo := preload("res://hq_logo.gd")
const ACCENT := Color("5ae6c3")
var failures := 0
var result := []
var cancelled := false

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _mouse(point: Vector2, pressed: bool) -> void:
	var move := InputEventMouseMotion.new()
	move.position = point
	root.push_input(move,true)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.position = point
	root.push_input(click,true)

func _run() -> void:
	var line := [[1,4,128,252,128],[0,128,24]]
	_check(Logo.valid([]) and Logo.valid(JSON.parse_string(JSON.stringify(line))),"Accept default and round trip")
	for bad in [false,{},[null],[[]],[[1,2]],[[0,1,2,3]],[[4,1,2]],[[0,256,255]],[[0,"1",2]],[[0,1.1,3]],[[0,2,INF]]]:
		_check(not Logo.valid(bad),"Reject malformed logo")
	var points := []
	points.resize(Logo.SAMPLES*2+1)
	points.fill(0)
	var many := []
	many.resize(Logo.LIMIT)
	many.fill(points)
	_check(Logo.valid(many),"Accept the last sample of the last stroke")
	_check(not Logo.valid(many+[points]) and not Logo.valid([points+[0,0]]),"Enforce drawing limits")
	var mark := Logo.texture("Court Call",[],ACCENT)
	var dot := Logo.texture("Court Call",line,ACCENT)
	var pack := Image.create_empty(48,24,false,Image.FORMAT_RGBA8)
	pack.fill(Color.WHITE)
	var original := ImageTexture.create_from_image(pack)
	var custom := Logo.texture("Court Call",[],ACCENT,original)
	for t in [dot,mark,custom]:
		_check(t.get_size()==Vector2(512,512),"Square texture")
	if DisplayServer.get_name()!="headless":
		var art := mark.get_image()
		_check(art.get_pixel(0,0).a==0 and art.get_pixel(28,250).a>0 and art.get_pixel(200,260).a==0,"Monogram cutout")
		var image := dot.get_image()
		_check(image.get_pixel(256,48).g>.7 and image.get_pixel(256,256).r>.9,"Dot and line")
		_check(custom.get_image().get_used_rect()==Rect2i(0,128,512,256),"Letterbox uploaded logo")
	root.size = Vector2i(1024,700)
	var holder := Control.new()
	root.add_child(holder)
	holder.size = Vector2(800,474)
	var editor := Logo.new()
	holder.add_child(editor)
	editor.configure("Court Call",[],ACCENT,Color("102536"),null)
	editor.accepted.connect(func(value: Array): result = value)
	editor.cancelled.connect(func(): cancelled = true)
	await process_frame
	for extent in [Vector2(375,580),Vector2(800,474)]:
		holder.size = extent
		await process_frame
		var outer := Rect2(Vector2.ZERO,extent)
		for b: Button in editor.find_children("*","Button",true,false):
			_check(outer.encloses(b.get_global_rect()),"Visible "+str(b.name))
		var bounds := editor._pad.get_global_rect()
		_check(outer.encloses(bounds),"Visible drawing area")
		var swatch: Vector2 = editor.find_child("logo_pen_1",true,false).get_global_rect().get_center()
		_mouse(swatch,true)
		_mouse(swatch,false)
		_mouse(bounds.get_center(),true)
		_mouse(bounds.end-Vector2.ONE,false)
		_check(editor._strokes.size()==1 and editor._strokes[0][0]==1,"Mouse and selected color")
		var touch := InputEventScreenTouch.new()
		touch.index = 1
		touch.pressed = true
		touch.position = bounds.get_center()
		root.push_input(touch,true)
		touch.pressed = false
		root.push_input(touch,true)
		_check(editor._strokes.size()==2,"Touch dot")
		editor.find_child("logo_undo",true,false).pressed.emit()
		editor.find_child("logo_save",true,false).pressed.emit()
		editor.find_child("logo_reset",true,false).pressed.emit()
		_check(editor._strokes.is_empty() and result.size()==1 and Logo.valid(result),"Save copy unaffected by reset")
	editor.find_child("logo_cancel",true,false).pressed.emit()
	_check(cancelled,"Cancel")
	holder.queue_free()
	await process_frame
	if not failures:
		print("Passed HQ logo drawing, reset, responsive layout and stroke validation.")
	quit(int(failures>0))

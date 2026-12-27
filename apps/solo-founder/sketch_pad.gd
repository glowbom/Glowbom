extends Control
## The sheet stores gesture history, independent of display scale and DPI.
signal changed(strokes: Array)
const Design := preload("res://design.gd")
const Startups := preload("res://startups.gd")
const BLUE := Color("23549a")
var FACE: Font:
	get: return preload("res://ui_skin.gd").current().body
var strokes: Array = []
var _points := PackedVector2Array()
var _redo := []
var _undo := []
var _pressed := false
var erase := false
var guide := false
var version := 1
var track := "bakery"

func _ready() -> void:
	size = Vector2(320,480)
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP
	mouse_default_cursor_shape = CURSOR_CROSS
	accessibility_name = "Draw the controls for "+Startups.TITLES[track]

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("faf5e6"))
	for y in range(10,480,20):
		for x in range(10,320,20):
			draw_circle(Vector2(x,y),1.,Color("d5c9b5"),true,-1,true)
	if guide:
		var brief := Design.brief(version,track)
		var faint := Color("486dac57")
		var cards := [Rect2(33,32,253,100),Rect2(33,155,253,86)]
		if track=="language":
			cards = [Rect2(26,43,268,112),Rect2(26,168,268,86)]
		elif track!="bakery":
			# Reserve room for the phone header and two legible comparisons.
			cards = [Rect2(26,33,268,108),Rect2(26,153,268,104)]
		for r in cards:
			if r.position.y>100 and brief.needs.count("card")<2:
				break
			var corners := [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
			for i in 4:
				draw_dashed_line(corners[i],corners[(i+1)%4],faint,2.,6.)
		if "save" in brief.needs:
			var check := PackedVector2Array([Vector2(186,259),Vector2(216,288),Vector2(280,244)])
			if track!="bakery":
				check = PackedVector2Array([Vector2(26,391),Vector2(51,441),Vector2(119,349)])
				if brief.hand<0:
					for i in check.size():
						check[i].x += 175.
			draw_polyline(check,faint,3.,true)
		if "time" in brief.needs:
			var y := 319 if track=="bakery" else (299 if track=="language" else 294)
			draw_dashed_line(Vector2(22,y),Vector2(298,y),faint,2.,7.)
		var center := Vector2(160+brief.hand*67,397)
		if track!="bakery" and "save" in brief.needs and brief.hand==0:
			center.x = 205.
		for i in 22:
			draw_arc(center,48,i*TAU/22.,(i+.59)*TAU/22.,6,faint,2.,true)
	for s in strokes:
		_ink(Design.points(s))
	_ink(_points)
	if not strokes and not _pressed and not guide:
		draw_string(FACE,Vector2(0,221),"Draw here",HORIZONTAL_ALIGNMENT_CENTER,320,24,Color("9d9385"))
		draw_string(FACE,Vector2(0,249),"One stroke per shape",HORIZONTAL_ALIGNMENT_CENTER,320,16,Color("a69f93"))

func _ink(path: PackedVector2Array) -> void:
	if path.size()>=2:
		draw_polyline(path,BLUE,3.5,true)
		draw_circle(path[0],1.8,BLUE)
		draw_circle(path[-1],1.8,BLUE)

func _set_data(value: Array) -> void:
	strokes = value
	queue_redraw()
	changed.emit(strokes)

func edit(value: Array) -> void:
	_undo.append(strokes)
	if _undo.size()>40:
		_undo.pop_front()
	_redo.clear()
	_set_data(value)

func undo() -> void:
	if _undo:
		_redo.append(strokes)
		_set_data(_undo.pop_back())
	elif strokes:
		_redo.append(strokes)
		_set_data(strokes.slice(0,-1))

func redo() -> void:
	if _redo:
		_undo.append(strokes)
		_set_data(_redo.pop_back())

func _erase_at(p: Vector2) -> void:
	var nearest := 23.
	var selected := -1
	for i in strokes.size():
		var path := Design.points(strokes[i])
		for j in range(1,path.size()):
			var d := Geometry2D.get_closest_point_to_segment(p,path[j-1],path[j]).distance_to(p)
			if d<nearest:
				nearest = d
				selected = i
	if selected>=0:
		var copy := strokes.duplicate()
		copy.remove_at(selected)
		edit(copy)

func _sample(pos: Vector2) -> void:
	var point := pos.clamp(Vector2.ZERO,size).round()
	if not _points or _points[-1].distance_to(point)>=2.:
		_points.append(point)
	if _points.size()>256:
		var reduced := PackedVector2Array()
		for i in range(0,_points.size(),2):
			reduced.append(_points[i])
		_points = reduced
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _pressed:
		_sample(event.position)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			if erase:
				_erase_at(event.position)
			elif strokes.size()<32:
				_pressed = true
				_points.clear()
				_sample(event.position)
		elif _pressed:
			_pressed = false
			_sample(event.position)
			var stroke := []
			for point in _points:
				stroke.append(int(point.x))
				stroke.append(int(point.y))
			_points.clear()
			if stroke.size()>=4:
				edit(strokes+[stroke])
			queue_redraw()

extends Control
## Frame the actual route using the same coastlines and regional coordinates
## as the company map. Keep the Pacific continuous for trips across ±180°.
const Atlas := preload("res://office_map.gd")
const UiSkin := preload("res://ui_skin.gd")
var origin: Dictionary
var arrival: Dictionary
var progress := 0.
var _center: Vector2
var _scale: float
var _start: Vector2
var _end: Vector2
var _control: Vector2
var _marker := Control.new()

func configure(a: Dictionary, b: Dictionary) -> void:
	origin = a
	arrival = b
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	_marker.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_marker)
	_marker.draw.connect(_aircraft)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var a := Vector2(origin.lon,-origin.lat)
	var b := Vector2(arrival.lon,-arrival.lat)
	b.x = a.x+wrapf(b.x-a.x,-180.,180.)
	_center = (a+b)*.5
	var span := (b-a).abs().max(Vector2(38,22))
	_scale = minf(size.x*.68/span.x,size.y*.55/span.y)
	_start = _project(a.x,-a.y)
	_end = _project(b.x,-b.y)
	var lift := minf(_start.distance_to(_end)*.38,size.y*.4)
	_control = (_start+_end)*.5-Vector2(0,lift)
	_marker.size = size
	queue_redraw()
	_marker.queue_redraw()

func _project(lon: float, lat: float) -> Vector2:
	return size*Vector2(.5,.54)+(Vector2(lon,-lat)-_center)*_scale

func _path(t: float) -> Vector2:
	return _start.lerp(_control,t).lerp(_control.lerp(_end,t),t)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Atlas.SEA)
	if _scale<=0.:
		return
	for offset in [-360,0,360]:
		for land in Atlas.LAND:
			var points := PackedVector2Array()
			for i in range(0,land.size(),2):
				points.append(_project(land[i]+offset,land[i+1]))
			draw_colored_polygon(points,Color("213e51"))
			points.append(points[0])
			draw_polyline(points,Atlas.COAST,1.,true)
		for i in range(0,Atlas.LIGHTS.size(),2):
			var p := _project(Atlas.LIGHTS[i]+offset,Atlas.LIGHTS[i+1])
			draw_circle(p,2.,Color("ffc07620"))
			draw_circle(p,.85,Color("ffdfa090"))
		for i in 5:
			draw_circle(_project(-159.5+i*1.04+offset,22.-i*.61),maxf(1.,_scale*.31),Atlas.COAST)
	for i in range(-540,541,15):
		var x := _project(i,0).x
		draw_line(Vector2(x,0),Vector2(x,size.y),Color("91c7df21"))
	for i in range(-90,91,15):
		var y := _project(0,i).y
		draw_line(Vector2(0,y),Vector2(size.x,y),Color("91c7df21"))
	for i in range(0,42,2):
		draw_line(_path(i/42.),_path((i+1)/42.),Color("edfaff95"),1.6,true)
	var palette: Dictionary = UiSkin.current().colors
	_pin(_start,origin.short,palette.positive,_start.y<_end.y-20.)
	_pin(_end,arrival.short,palette.accent,_start.distance_to(_end)<120. or _end.y<_start.y-20.)

func _pin(at: Vector2, text: String, color: Color, above: bool) -> void:
	draw_circle(at,15.,Color(color,.16),true,-1,true)
	draw_circle(at,7.,Atlas.SEA,true,-1,true)
	draw_circle(at,5.,color,true,-1,true)
	var font: Font = UiSkin.current().body
	var fs := 15 if size.x>430 else 13
	var w := minf(size.x*.47,18.+font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)
	var pos := Vector2(at.x-w*.5,at.y+(-38. if above else 13.)).clamp(Vector2(4,4),size-Vector2(w+4,27)).round()
	draw_rect(Rect2(pos,Vector2(w,23)),Color("071421ec"))
	draw_string(font,pos+Vector2(4,17),text,HORIZONTAL_ALIGNMENT_CENTER,w-8.,fs,color)

func seek(t: float) -> void:
	progress = t
	_marker.queue_redraw()

func _aircraft() -> void:
	var trail := PackedVector2Array()
	for i in 41:
		trail.append(_path(progress*i/40.))
	var color: Color = UiSkin.current().colors.positive
	if progress>.001:
		_marker.draw_polyline(trail,Color(color,.22),7.,true)
		_marker.draw_polyline(trail,color,2.,true)
	var point := _path(progress)
	var angle := (_path(progress+.005)-_path(progress-.005)).angle()
	_marker.draw_set_transform(point,angle,Vector2.ONE)
	_marker.draw_circle(Vector2.ZERO,19.,Color("05152280"),true,-1,true)
	var shape := PackedVector2Array([Vector2(16,0),Vector2(12,2),Vector2(4,2),Vector2(-4,14),
		Vector2(-7,14),Vector2(-3,2),Vector2(-11,1.5),Vector2(-14,5),Vector2(-16,5),
		Vector2(-14,0),Vector2(-16,-5),Vector2(-14,-5),Vector2(-11,-1.5),Vector2(-3,-2),
		Vector2(-7,-14),Vector2(-4,-14),Vector2(4,-2),Vector2(12,-2)])
	_marker.draw_colored_polygon(shape,Color.WHITE)

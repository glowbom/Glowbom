extends Control
## Schematic atlas. Coastlines and office pins share the same projection,
## so changing coordinates in a pack moves both the pin and the route.
signal selected(id: String)
const UiSkin := preload("res://ui_skin.gd")

# Hand-drawn coastlines, in longitude / latitude pairs. Split islands and
# peninsulas so small details are still visible on phone screens.
const LAND := [
	[-169,65,-157,71,-140,69,-126,70,-118,68,-103,69,-92,72,-83,69,-90,63,-95,62,
	-94,56,-81,51,-77,56,-78,62,-71,60,-66,58,-63,59,-55,52,-65,49,-61,45,
	-68,45,-70,42,-74,40,-76,35,-81,31,-80,25,-83,27,-84,30,-89,29,-95,29,
	-97,25,-97,21,-92,18,-90,21,-87,21,-88,17,-83,15,-83,10,-78,8,-80,7,
	-84,9,-87,12,-93,15,-99,17,-105,20,-110,27,-112,31,-114,31,-110,23,-114,27,
	-117,32,-122,37,-124,43,-123,48,-130,54,-135,58,-143,60,-151,59,-157,56,
	-166,54,-159,58,-164,59,-166,62,-161,64],
	[-78,8,-73,11,-70,10,-66,11,-61,10,-52,4,-50,0,-44,-2,-35,-6,-38,-13,-40,-19,
	-46,-24,-49,-27,-53,-33,-58,-35,-57,-38,-62,-40,-65,-45,-68,-49,-66,-55,-73,-54,
	-76,-47,-74,-42,-73,-36,-70,-27,-71,-19,-77,-13,-81,-5,-79,1],
	[-73,78,-59,82,-34,83,-16,80,-22,76,-19,71,-31,66,-42,60,-51,64,-52,69,-62,76],
	[-80,73,-86,75,-83,78,-74,77,-67,72,-61,67,-65,63,-75,67],
	[-127,73,-119,77,-111,75,-105,78,-97,75,-103,71,-112,72,-115,70],
	[-83,23,-76,21,-74,20,-79,20],[-74,19,-70,20,-68,18,-73,18],
	[-23,66,-15,66,-13,64,-21,63],[-6,58,-3,59,-1,54,1,52,0,51,-5,50,-3,53],
	[-10,52,-10,54,-7,55,-6,53,-7,52],
	[-9,36,-9,43,-2,44,-5,48,1,49,5,52,9,54,11,57,13,54,21,55,25,59,30,60,
	24,60,22,65,18,62,18,59,14,56,11,60,7,58,5,62,14,67,24,71,33,70,41,67,35,65,
	42,64,45,68,59,69,66,68,70,73,73,69,84,73,100,77,112,73,125,74,136,71,149,72,
	159,69,170,70,179,66,172,64,165,60,163,55,157,50,155,57,161,60,151,59,141,58,
	137,54,141,50,137,44,130,42,129,36,126,34,125,39,121,40,122,36,119,35,122,31,
	120,26,114,22,107,21,106,17,109,12,105,9,101,13,100,7,104,1,101,3,98,9,98,16,
	95,16,91,22,88,22,82,17,80,10,77,8,74,14,72,21,68,23,66,25,57,25,54,27,49,30,
	51,26,55,25,57,23,60,22,57,18,52,16,44,12,40,20,35,28,34,32,36,36,30,36,26,39,
	31,41,36,41,41,42,37,45,32,44,30,46,27,44,28,41,23,40,24,36,21,38,19,42,14,45,
	13,43,17,40,16,38,11,43,8,44,4,43,3,41,-1,38,-5,36],
	[-17,15,-16,23,-10,30,-5,36,10,37,12,33,19,31,24,32,32,31,36,23,
	44,11,51,12,49,6,42,-2,40,-10,41,-14,35,-20,35,-25,29,-33,19,-35,
	15,-28,12,-18,14,-10,9,-4,10,3,6,5,0,5,-7,4,-13,8],
	[44,-16,50,-12,49,-19,45,-26,43,-23],
	[113,-22,117,-19,122,-17,127,-14,129,-15,132,-11,137,-12,139,-17,142,-11,
	147,-19,153,-27,151,-33,146,-39,140,-37,138,-33,135,-35,131,-32,124,-33,116,-35],
	[151,-38,148,-43,145,-40],[166,-46,173,-40,174,-41,170,-46],
	[173,-34,179,-38,176,-41,174,-39],
	[95,6,104,1,106,-6,101,-3],[106,-6,116,-8,114,-9,106,-8],
	[109,1,118,7,117,0,114,-4,110,-3],[120,18,123,16,125,7,121,11],
	[133,-1,142,-3,151,-6,147,-9,139,-7],[130,32,137,35,141,41,141,36,134,32],
	[140,44,142,45,146,44,143,42],[80,9,82,7,81,5,80,6],
]
const SEA := Color("0a1928")
const COAST := Color("597f92")
# Dim lights on the continents give the active office lights scale.
const LIGHTS := [
	-123,49,-122,47,-118,34,-117,33,-112,33,-105,40,-97,33,-95,30,-99,19,
	-87,42,-83,42,-79,44,-74,41,-71,42,-77,39,-81,27,-84,34,
	-74,5,-77,-12,-70,-33,-58,-34,-46,-23,-43,-22,-48,-16,
	-4,40,2,41,0,51,2,49,4,51,6,51,8,48,10,54,13,52,16,48,19,47,9,45,
	12,42,21,52,24,60,30,50,38,56,29,41,36,34,31,30,44,33,51,36,
	-8,32,-17,15,4,7,15,-4,37,-1,28,-26,19,-34,
	67,25,73,19,78,29,77,13,88,23,90,24,101,4,106,11,103,31,115,23,
	116,40,121,31,127,37,135,35,140,36,121,15,108,-7,116,-32,145,-37,151,-33,
]
var _cities: Array
var _focus := ""
var _hover := ""
var _pins := {}
var _tags := {}

func _ready() -> void:
	clip_contents = true
	mouse_exited.connect(_highlight.bind(""))
	resized.connect(_layout)
	_layout()

func configure(cities: Array, focused: String) -> void:
	_cities = cities
	_focus = focused
	_layout()

func _project(lon: float, lat: float) -> Vector2:
	var x := lon*(.79+.21*cos(deg_to_rad(lat)))
	return Vector2(.5+x/376.,(91.-lat)/164.)*size

func _layout() -> void:
	_pins.clear()
	_tags.clear()
	queue_redraw()
	if size.x<32 or size.y<32:
		return
	var font: Font = UiSkin.current().body
	var small := size.x<490 or size.y<245
	var compact := small or _cities.size()>5
	for city in _cities:
		var p := _project(city.lon,city.lat)
		_pins[city.id] = p.clamp(Vector2(12,12),size-Vector2(12,12))
	# Prioritize the selected label in dense regions. The city grid remains a
	# full-size tap target even when two custom coordinates are identical.
	var ordered := _cities.duplicate()
	ordered.sort_custom(func(a,b): return _priority(a)>_priority(b))
	for city in ordered:
		if small and _cities.size()>5 and _priority(city)==0:
			continue
		var p: Vector2 = _pins[city.id]
		var title := str(city.get("short",str(city.title).get_slice(",",0)))
		var status := "%d hired"%city.staff if city.staff else ("Open" if city.open else "No office")
		if city.get("venue","")=="hq":
			status = "HQ   ·   "+status
		if city.here:
			status = "You   ·   "+status
		var fs := UiSkin.fitted(font,13 if small else 15 if compact else 16,21.)
		var w := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
		var limit := size.x*.46-18.
		if w>limit:
			var n := title.length()
			while n>1 and w>limit:
				n -= 1
				w = font.get_string_size(title.left(n)+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
			title = title.left(n)+"…"
		if not compact:
			w = maxf(w,font.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x)
		var box := Vector2(minf(w+18.,size.x*.46),24 if compact else 46)
		var offset := 14. if compact else 21.
		var bounds := _place_tag(p,box,offset)
		if bounds.has_area():
			_tags[city.id] = {"bounds":bounds, "title":title, "status":status, "fs":fs, "compact":compact}

func _priority(city: Dictionary) -> int:
	return 3 if city.id==_focus else 2 if city.here else int(city.open)

func _place_tag(pin: Vector2, box: Vector2, gap: float) -> Rect2:
	# Try all eight directions, then a second ring with a leader line.
	var side := Vector2.UP if pin.y<size.y*.5 else Vector2.DOWN
	var directions := [side,-side,Vector2.RIGHT,Vector2.LEFT,Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]
	for offset: float in [gap,gap+box.y+4.]:
		for direction: Vector2 in directions:
			var center := pin+direction*(box*.5+Vector2.ONE*offset)
			var pos := (center-box*.5).clamp(Vector2(5,5),size-box-Vector2(5,5))
			var rect := Rect2(pos.round(),box)
			if _tags.values().any(func(t): return t.bounds.grow(3.).intersects(rect)):
				continue
			if _pins.values().any(func(pt): return rect.grow(10.).has_point(pt)):
				continue
			return rect
	return Rect2()

func _hit(point: Vector2) -> String:
	var found := ""
	var nearest := 23.
	for id in _pins:
		if _tags.has(id) and _tags[id].bounds.has_point(point):
			return id
		var distance := point.distance_to(_pins[id])
		if distance<nearest:
			nearest = distance
			found = id
	return found

func _get_tooltip(at_position: Vector2) -> String:
	var id := _hit(at_position)
	for city in _cities:
		if city.id==id:
			return str(city.title)+"   ·   "+_tags[id].status if _tags.has(id) else str(city.title)
	return ""

func _highlight(id: String) -> void:
	if _hover!=id:
		_hover = id
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if id else CURSOR_ARROW
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	# One selection per tap, even on platforms that mirror touch to mouse.
	if event.device==InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion:
		_highlight(_hit(event.position))
	elif event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT):
		var id := _hit(event.position)
		if id and event.pressed:
			accept_event()
			selected.emit(id)

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO,size)
	if _pins.is_empty():
		return
	var south := Color("08121c")
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]),
		PackedColorArray([SEA,Color("132a41"),south,south]))
	for land in LAND:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for i in range(0,land.size(),2):
			var p := _project(land[i],land[i+1])
			points.append(p)
			colors.append(Color("325669").lerp(Color("122938"),p.y/size.y))
		draw_polygon(points,colors)
		points.append(points[0])
		draw_polyline(points,COAST,1.,true)
	for lon in range(-150,180,30):
		var line := PackedVector2Array()
		for lat in range(-75,96,5):
			line.append(_project(lon,lat))
		draw_polyline(line,Color("91c7df24"),1.,true)
	for lat in range(-60,90,30):
		var y := _project(0,lat).y
		draw_line(Vector2(0,y),Vector2(size.x,y),Color("91c7df45" if lat==0 else "91c7df24"))
	if size.x>=490:
		for i in range(0,LIGHTS.size(),2):
			var p := _project(LIGHTS[i],LIGHTS[i+1])
			draw_circle(p,2.6,Color("ffc07616"),true,-1.,true)
			draw_circle(p,.9,Color("ffdfa078"),true,-1.,true)
		_compass()
	var palette: Dictionary = UiSkin.current().colors
	for home in _cities:
		if home.here:
			for city in _cities:
				if city.here or not (city.open or city.id==_focus or city.id==_hover):
					continue
				var a: Vector2 = _pins[home.id]
				var b: Vector2 = _pins[city.id]
				var ink: Color = palette.positive if city.open else palette.accent
				if absf(home.lon-city.lon)>180.:
					# Mirror the Pacific crossing at the edges of the chart.
					var wrap := Vector2.RIGHT*size.x*signf(b.x-a.x)
					_route(a,b-wrap,ink,city.open)
					_route(a+wrap,b,ink,city.open)
				else:
					_route(a,b,ink,city.open)
	for id in _tags:
		var rect: Rect2 = _tags[id].bounds
		var pin: Vector2 = _pins[id]
		draw_line(pin,pin.clamp(rect.position,rect.end),Color("abc4d599"),1.,true)
	for priority in 4:
		for city in _cities:
			if _priority(city)!=priority:
				continue
			var tint: Color = palette.accent if city.here else (palette.positive if city.open else Color("c6d7e2"))
			_marker(city,_pins[city.id],tint)
	draw_rect(bounds,Color("ffffff35"),false,2.)

func _compass() -> void:
	var p := Vector2(37,size.y-36)
	draw_circle(p,16.,Color("6f91a860"),false,1.,true)
	for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
		draw_line(p+axis*13.,p+axis*19.,Color("7393a9"))
	var tip := p+Vector2.UP*12.
	draw_colored_polygon(PackedVector2Array([tip,p+Vector2(-6,9),p]),Color("c2d5e2"))
	draw_colored_polygon(PackedVector2Array([tip,p+Vector2(6,9),p]),Color("6c95aa"))
	draw_string(UiSkin.current().body,p+Vector2(-14,-20),"N",HORIZONTAL_ALIGNMENT_CENTER,28,12,Color("a5c0d6"))

func _route(a: Vector2, b: Vector2, ink: Color, connected: bool) -> void:
	if a.distance_to(b)<20.:
		return
	var lift := minf(a.distance_to(b)*.38,size.y*.35)
	if absf(a.y-b.y)<size.y*.17:
		lift = minf(lift,size.y*.16)
	var control := (a+b)*.5-Vector2(0,lift)
	if control.y<0.:
		control.y += 2.*lift
	var curve := PackedVector2Array()
	for i in 41:
		var t := i/40.
		curve.append(a.lerp(control,t).lerp(control.lerp(b,t),t))
	if connected:
		draw_polyline(curve,Color(ink,.12),6.,true)
		draw_polyline(curve,Color(ink,.85),1.7,true)
		if a.distance_to(b)>95.:
			var p := curve[20]
			var line := curve[19].direction_to(curve[21])
			draw_colored_polygon(PackedVector2Array([p+line*7.,p-line*4.+line.orthogonal()*4.,
				p-line*2.,p-line*4.-line.orthogonal()*4.]),ink)
	else:
		for i in range(0,40,2):
			draw_line(curve[i],curve[i+1],Color(ink,.75),1.3,true)

func _marker(city: Dictionary, p: Vector2, ink: Color) -> void:
	var active: bool = city.id==_focus or city.id==_hover
	var radius := 7. if size.x>=490 else 4.5
	var accent: Color = UiSkin.current().colors.accent
	var outline := accent if active else ink
	draw_circle(p,radius*2.6,Color(outline,.11),true,-1,true)
	draw_circle(p,radius*1.7,Color(outline,.2),true,-1,true)
	if active:
		draw_circle(p,radius*1.7,outline,false,1.4,true)
	draw_circle(p,radius+2.,SEA,true,-1,true)
	draw_circle(p,radius,ink,true,-1,true)
	if city.here:
		draw_circle(p,3.,SEA,true,-1,true)
	elif not city.open:
		for axis in [Vector2.UP,Vector2.RIGHT]:
			draw_line(p-axis*radius*.6,p+axis*radius*.6,SEA,1.7)
	if not _tags.has(city.id):
		return
	var tag: Dictionary = _tags[city.id]
	var rect: Rect2 = tag.bounds
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(5)
	box.bg_color = Color("172635" if active else "08121f")
	box.border_color = Color(outline,1. if active else .46)
	box.set_border_width_all(1)
	draw_style_box(box,rect)
	var font: Font = UiSkin.current().body
	var center := rect.position+Vector2(8,17 if tag.compact else 20)
	draw_string(font,center,tag.title,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x-16.,tag.fs,outline if active else Color("fff9ec"))
	if not tag.compact:
		draw_string(font,center+Vector2(0,17),tag.status,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x-16.,13,ink)

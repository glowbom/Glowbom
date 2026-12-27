extends SceneTree
## The world map reads ZIP-supplied positions and responds to actual city
## markers and their labels, even after a viewport resize.
const Atlas := preload("res://office_map.gd")
var failed := false
var visits: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL ",why)

func _run() -> void:
	var cities := [
		{"id":"sf","title":"San Francisco, CA","lat":37.8,"lon":-122.4,"open":true,"staff":2,"here":true},
		{"id":"drama","title":"Drama, Greece","lat":41.1,"lon":24.2,"open":false,"staff":0,"here":false},
		{"id":"brazil","title":"Balneário Camboriú, Brazil","lat":-27.,"lon":-48.6,"open":true,"staff":1,"here":false},
	]
	var map := Atlas.new()
	map.configure(cities,"brazil")
	map.selected.connect(func(id): visits.append(id))
	root.add_child(map)
	for bounds in [Vector2(660,390),Vector2(320,180)]:
		map.size = bounds
		_check(map._tags.size()==cities.size(),"City labels on "+str(bounds))
		var rects := []
		for city in cities:
			if not map._tags.has(city.id):
				continue
			var tag: Rect2 = map._tags[city.id].bounds
			_check(Rect2(Vector2.ZERO,bounds).encloses(tag),"Label on screen for "+city.id)
			for other in rects:
				_check(not tag.intersects(other),"Separate labels")
			rects.append(tag)
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			click.position = map._pins[city.id]
			map._gui_input(click)
			click.pressed = false
			map._gui_input(click)
			var tap := InputEventScreenTouch.new()
			tap.pressed = true
			tap.position = tag.get_center()
			map._gui_input(tap)
			_check(visits==[city.id,city.id],"Pointer and touch select "+city.id)
			visits.clear()
		_check(map._hit(Vector2.ZERO)=="","Do not select when pressing open water")
	var pin: Vector2 = map._pins.sf
	cities[0].lat = -36.
	cities[0].lon = 145.
	cities[0].title = "South Bay, Australia"
	map.configure(cities,"sf")
	_check(pin!=map._pins.sf and map._tags.sf.title=="South Bay","Update the position and name together")
	map.free()
	if not failed:
		print("Passed office map resizing, city labels, mouse and touch selection and custom coordinates.")
	quit(int(failed))

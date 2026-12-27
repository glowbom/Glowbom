extends Control
## The phone draws and tests the same 320 × 480 coordinates as the paper,
## independent of the editor scale. Feedback stays local to this preview.
signal feedback(text: String)

var FACE: Font:
	get: return preload("res://ui_skin.gd").current().body
var TITLE: Font:
	get: return preload("res://ui_skin.gd").current().display
const SHEET := Rect2(0, 0, 320, 480)

var _parts: Array[Dictionary] = []
var _selected := -1
var _sliding := -1

func _init() -> void:
	size = SHEET.size
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _picture(paths: String) -> Texture2D:
	var image := Image.new()
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="240" height="200" viewBox="0 0 120 100" fill="white" stroke-linejoin="round" stroke-linecap="round">%s</svg>' % paths
	image.load_svg_from_string(svg)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func configure(parts: Array, _version: int) -> void:
	_parts.clear()
	_selected = -1
	_sliding = -1
	var item := 0
	# Small controls drawn over a card stay reachable regardless of stroke order.
	for kind in ["card", "time", "order", "save"]:
		for part in parts:
			if part.kind != kind:
				continue
			var hit: Rect2 = part.rect.abs()
			var box := _bounds(kind,hit).intersection(SHEET)
			if box.size.x < 3. or box.size.y < 3.:
				continue
			_parts.append({"kind": kind, "rect": box, "hit": hit.merge(box), "item": item})
			if kind == "card":
				_selected = 0
				item += 1
	queue_redraw()

func _bounds(_kind: String, box: Rect2) -> Rect2:
	return box

func _panel(box: Rect2, tint: Color, radius: float, edge := Color.TRANSPARENT, line := 1) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(roundi(minf(radius, minf(box.size.x, box.size.y)*.5)))
	if edge.a > 0.:
		style.border_color = edge
		style.set_border_width_all(line)
	draw_style_box(style, box)

func _label(text: String, box: Rect2, font: Font, pixels: int, tint: Color, center := false) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	pixels = mini(pixels, floori(pixels * minf(box.size.x / w, box.size.y / font.get_height(pixels))))
	if pixels < 8:
		return
	var pos := box.position + Vector2(0, (box.size.y - font.get_height(pixels))*.5 + font.get_ascent(pixels))
	draw_string(font, pos.round(), text, HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT, box.size.x, pixels, tint)

func _tick(p: Vector2, radius: float, tint: Color) -> void:
	draw_polyline([p+Vector2(-.48,0)*radius, p+Vector2(-.13,.36)*radius, p+Vector2(.51,-.37)*radius], tint, maxf(1., radius*.19), true)

func _press(pos: Vector2) -> void:
	for i in range(_parts.size()-1,-1,-1):
		var part := _parts[i]
		var box: Rect2 = part.rect
		if not part.hit.has_point(pos):
			continue
		if part.kind == "order" and pos.distance_to(box.get_center()) > minf(box.size.x,box.size.y)*.5:
			continue
		if part.kind == "time":
			_sliding = i
			_slide(pos.x)
			return
		_activate(part)
		queue_redraw()
		return

func _activate(_part: Dictionary) -> void:
	pass

func _slide(_x: float) -> void:
	pass

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_sliding = -1
		if event.pressed:
			_press(event.position)
		accept_event()
	elif event is InputEventMouseMotion and _sliding >= 0 and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_slide(event.position.x)
		accept_event()

extends "res://controls.gd"
## The destination or booking has already been saved. Finishing this shot
## simply reveals it, including after a resize, fast-forward or reload.
const Space := preload("res://flight_space.gd")
const Route := preload("res://flight_map.gd")
const Config := preload("res://custom_config.gd")
var jet := Space.new()
var route := Route.new()
var _feed := SubViewport.new()
var _image := TextureRect.new()
var _panel := ColorRect.new()
var _title: Label
var _from: Label
var _purpose: Label
var _skip: Button
var _progress: ColorRect
var _amount := 0.
var _seconds := 0.

static func stop(id: String) -> Dictionary:
	if id=="hawaii":
		return Config.section("office").flight.retreat
	return Config.section("workplace").regions[id]

func configure(company: String, origin: String, destination: String, logo: Texture2D) -> void:
	name = "Flight"
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var settings: Dictionary = Config.section("office").flight
	_seconds = settings.seconds
	var a := stop(origin)
	var b := stop(destination)
	_feed.own_world_3d = true
	_feed.msaa_3d = Viewport.MSAA_2X
	add_child(_feed)
	_feed.add_child(jet)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.texture = _feed.get_texture()
	_image.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_image)
	_panel.color = surface("panel","080f18")
	_panel.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_panel)
	add_child(route)
	route.configure(a,b)
	var purpose := "TEAM RETREAT" if destination=="hawaii" else ("RETURN FLIGHT" if origin=="hawaii" else "BUSINESS TRIP")
	_purpose = label(self,purpose,Rect2(0,0,240,26),15,AMBER)
	_title = label(self,b.short,Rect2(0,0,330,64),46,PAPER,true)
	_from = label(self,"From "+a.short,Rect2(0,0,260,26),19,MUTED)
	_skip = button(self,"skip_flight",Rect2(0,0,118,44),"Skip flight","",false,true)
	_skip.tooltip_text = "Skip flight   ·   Space / Esc"
	_progress = block(self,Rect2(),MINT)
	resized.connect(_layout)
	_layout()
	jet.build(company,Color(settings.color),logo)
	seek(0.)

func _layout() -> void:
	var portrait := size.x<620. and size.y>size.x
	var h := floorf(size.y*.53) if portrait else floorf(minf(size.y*.62,size.y-136.))
	var w := size.x if portrait else clampf(size.x*.36,232.,500.)
	_image.size = Vector2(size.x,h)
	_feed.size = Vector2i(_image.size).max(Vector2i(2,2))
	_panel.position = Vector2(0,h)
	_panel.size = Vector2(size.x,size.y-h)
	route.position = Vector2(0,h) if portrait else Vector2(w,h)
	route.size = Vector2(size.x,size.y-h-117.) if portrait else Vector2(size.x-w,size.y-h)
	var short := portrait or size.y-h<202.
	var pad := 19. if short else 34.
	var y := size.y-105. if portrait else (h+size.y)*.5-(50. if short else 86.)
	_purpose.position = Vector2(pad,y)
	var available := w-2.*pad
	_title.position = Vector2(pad,y+23.)
	_title.size = Vector2(available,44. if short else 64.)
	var px := 31 if short else 46
	while px>16 and DISPLAY.get_string_size(_title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>available:
		px -= 1
	_title.add_theme_font_size_override("font_size",px)
	_from.position = Vector2(pad,y+(70. if short else 88.))
	_from.size.x = available
	_skip.position = Vector2(size.x-134.,16.) if short else Vector2(pad,y+132.)
	_progress.position = Vector2(0,h-3.)
	_progress.size = Vector2(size.x*_amount,3.)

func seek(t: float) -> void:
	_amount = clampf(t,0.,1.)
	jet.pose(_amount)
	route.seek(smoothstep(0.,1.,_amount))
	_progress.size.x = size.x*_amount

func advance(delta: float) -> bool:
	seek(_amount+delta/_seconds)
	return _amount>=1.

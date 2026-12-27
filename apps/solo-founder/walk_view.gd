extends "res://controls.gd"
## Only buttons intercept input. The room remains tappable through the hints.
const Controls := preload("res://controls.gd")
const Config := preload("res://custom_config.gd")
const PLACES := {
	"go_desk":"Desk", "go_exercise":"Gym", "go_lunch":"Lunch",
	"go_restroom":"Restroom", "go_bed":"Bed", "wander":"Wander"
}

var _clock: Button
var _time: Label
var _pause: Control
var _resume: TextureRect
var _go: Button
var _arrow: TextureRect
var _menu: Panel
var _wander: Label
var _action: Button
var _prompt: Label
var _notice: Panel
var _status: Label
var _small: bool
var _hint: String
var _bottom: float
var _center: float
var _space: float

func open(founder_name := "", office := false) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_small = size.x < 750.
	var pad := 12. if _small else 24.
	var leave_width := 134. if _small else 150.
	var right := size.x-pad
	_bottom = size.y-pad-50.
	if founder_name.is_empty():
		founder_name = Config.section("profile").founder
	var name_width := clampf(FACE.get_string_size(founder_name,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+28.,62.,minf(190.,right-pad-leave_width-108.))
	_clock = button(self,"clock",Rect2(pad,pad,name_width+98,46))
	label(_clock,founder_name,Rect2(14,0,name_width-24,46),17)
	block(_clock,Rect2(name_width,12,1,22),LINE)
	_time = label(_clock,"",Rect2(name_width+12,0,54,46),19,AMBER)
	_pause = Control.new()
	_pause.mouse_filter = MOUSE_FILTER_IGNORE
	_clock.add_child(_pause)
	for x in [73,80]:
		block(_pause,Rect2(name_width+x,17,3,12),PAPER)
	_resume = icon(_clock,"play",Vector2(name_width+78,23),14,MINT)
	var leave := button(self,"leave_walk",Rect2(right-leave_width,pad,leave_width,46))
	leave.accessibility_name = "Back to desk"
	icon(leave,"back",Vector2(22,23),19,AMBER)
	label(leave,"Back to desk",Rect2(40,0,leave_width-44,46),16 if _small else 17)
	icon_button(self,"zoom_in",right-46,pad+54,"new","Zoom in")
	icon_button(self,"zoom_out",right-46,pad+106,"time","Zoom out")
	icon_button(self,"reset",right-46,pad+158,"reset","Reset camera")
	_destinations(pad,office)
	_context(pad)
	sync("","","")

func _destinations(pad: float, office: bool) -> void:
	# Handle the chooser locally so opening it never sends a game command.
	var nav := Controls.new()
	nav.mouse_filter = MOUSE_FILTER_IGNORE
	nav.position = Vector2(pad,_bottom)
	nav.size = Vector2(106,50)
	add_child(nav)
	_go = nav.button(nav,"go_to",Rect2(Vector2.ZERO,nav.size))
	_go.accessibility_name = "Go to"
	icon(_go,"pin",Vector2(20,25),19,AMBER)
	label(_go,"Go to",Rect2(36,0,47,50),17)
	_arrow = icon(_go,"next",Vector2(88,25),14,MUTED)
	_arrow.pivot_offset = _arrow.size*.5
	_menu = Panel.new()
	_menu.name = "Destinations"
	var places := {"go_desk":"Desk","go_lunch":"Lunch","go_team":"Team","wander":"Wander"} if office else PLACES
	_menu.size = Vector2(185,places.size()*44+12)
	_menu.position.y = -_menu.size.y-8
	_menu.add_theme_stylebox_override("panel",style(PANEL,5,LINE))
	nav.add_child(_menu)
	var y := 6.
	for id in places:
		var choice := nav.button(_menu,id,Rect2(6,y,173,44))
		choice.add_theme_stylebox_override("normal",style(Color.TRANSPARENT))
		choice.accessibility_name = places[id]
		var title := label(choice,places[id],Rect2(12,0,136,44),17)
		if id=="wander":
			_wander = title
			_wander.add_theme_color_override("font_color",MINT)
			block(_menu,Rect2(15,y,155,1),LINE)
		icon(choice,"next",Vector2(152,22),15,MUTED)
		y += 44
	nav.command.connect(func(id: String):
		_toggle_menu(id=="go_to" and not _menu.visible)
		if id!="go_to":
			command.emit(id))
	_toggle_menu(false)

func set_wandering(on: bool) -> void:
	var title := "Stop wandering" if on else "Wander"
	if _wander.text != title:
		_wander.text = title
		_wander.get_parent().accessibility_name = title

func _toggle_menu(show_menu: bool) -> void:
	_menu.visible = show_menu
	_arrow.rotation = PI*.5 if show_menu else -PI*.5
	set_process_input(show_menu)
	if _small and _action:
		_context_visibility()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_menu(false)
		get_viewport().set_input_as_handled()
	elif (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		var point: Vector2 = _go.get_parent().make_input_local(event).position
		if not _menu.get_rect().has_point(point) and not _go.get_rect().has_point(point):
			_toggle_menu(false)

func _context(pad: float) -> void:
	_hint = "Tap the floor to walk" if _small else "Use WASD or tap the floor to walk"
	_space = minf(328.,size.x-2.*pad-_go.size.x-10.)
	_center = (size.x+_go.size.x+10.)*.5 if _small else size.x*.5
	_action = button(self,"interact",Rect2(0,_bottom,180,50),"","",true)
	var key := Panel.new()
	key.mouse_filter = MOUSE_FILTER_IGNORE
	key.position = Vector2(12,11)
	key.size = Vector2(28,28)
	key.add_theme_stylebox_override("panel",style(INK,4))
	_action.add_child(key)
	label(key,"E",Rect2(0,0,28,28),16,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	_prompt = label(_action,"",Rect2(44,0,120,50),18,INK,false,HORIZONTAL_ALIGNMENT_CENTER)
	_notice = Panel.new()
	_notice.mouse_filter = MOUSE_FILTER_IGNORE
	_notice.add_theme_stylebox_override("panel",style(surface("panel","090e15d9"),4,LINE))
	add_child(_notice)
	_status = label(_notice,"",Rect2(),16,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)

func _context_visibility() -> void:
	_action.visible = not _prompt.text.is_empty()
	_notice.visible = not (_small and _menu.visible and _action.visible)

func sync(time: String, prompt: String, status: String) -> void:
	var paused := status=="Paused"
	if _time.text!=time or _resume.visible!=paused:
		_time.text = time
		_resume.visible = paused
		_pause.visible = not paused
		_clock.tooltip_text = "Resume time" if paused else "Pause time"
		_clock.accessibility_name = time+" · "+_clock.tooltip_text
	# The founder often starts within reach of the desk. Keep movement
	# discoverable alongside the very first interaction.
	var notice := status if status else _hint
	if _prompt.text==prompt and _status.text==notice:
		return
	_prompt.text = prompt
	_action.accessibility_name = prompt+" (E)"
	_action.size.x = clampf(FACE.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+80.,156.,_space)
	_action.position.x = roundf(_center-_action.size.x*.5)
	_prompt.size.x = _action.size.x-54.
	_status.text = notice
	_status.add_theme_color_override("font_color",AMBER if paused else (MINT if status else PAPER))
	var width := FACE.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+24.
	_notice.size = Vector2(minf(_space,width),36 if prompt else 44)
	_notice.position = Vector2(roundf(_center-_notice.size.x*.5),_bottom-43 if prompt else _bottom+3)
	_status.size = _notice.size
	_context_visibility()

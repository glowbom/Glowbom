extends "res://controls.gd"
## The animation follows the saved sleep clock. No tween or UI event pays
## bills, so resuming in bed, fast-forwarding and resizing all agree.
const Config := preload("res://custom_config.gd")
const Story := preload("res://story_pack.gd")
var _black: ColorRect
var _beat: Control
var _shift: Panel

func open(sim: RefCounted, motion: bool) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_black = block(self,Rect2(Vector2.ZERO,size),Color.BLACK)
	var values := Story.context(sim.founder,sim.name)
	values.day = "%02d"%(sim.week+1)
	var text: Dictionary = Config.section("story").night
	var title := Story.render(text.morning,values)
	var sub := Story.render(text.subtitle,values).to_upper()
	_beat = Control.new()
	_beat.mouse_filter = MOUSE_FILTER_IGNORE
	_beat.size = size
	_black.add_child(_beat)
	var mid := size.y*.5
	var px := clampi(floori((size.x-52.)*100./maxf(1.,DISPLAY.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,100).x)),20,104)
	label(_beat,title,Rect2(22,mid-px*.9,size.x-44,px*1.45),px,PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	block(_beat,Rect2(size.x*.5-23,mid+px*.61,46,3),AMBER)
	label(_beat,sub,Rect2(15,mid+px*.61+12,size.x-30,41),16,AMBER,false,HORIZONTAL_ALIGNMENT_CENTER)
	for child in _beat.get_children():
		child.set_meta("ui_group","morning")
	# An informational shot during the walk to bed. Settlement belongs to
	# Company.rest(), even if the player skips or reloads during this shot.
	var jobs := PackedStringArray()
	for id in ["contract","sales","hosting"]:
		if sim.jobs.count(id):
			var role: String = {"sales":"Growth","hosting":"Operations"}.get(id,id.capitalize())
			jobs.append("%s × %d"%[role,sim.jobs.count(id)])
	if jobs:
		_shift = Panel.new()
		_shift.size = Vector2(minf(400.,size.x-28.),63.)
		_shift.position = Vector2((size.x-_shift.size.x)*.5,size.y-151.)
		_shift.add_theme_stylebox_override("panel",style(PANEL,5,LINE))
		_shift.set_meta("ui_group","shift")
		add_child(_shift)
		label(_shift,"AI NIGHT SHIFT",Rect2(4,5,_shift.size.x-8,22),14,AMBER,false,HORIZONTAL_ALIGNMENT_CENTER)
		label(_shift,"    /    ".join(jobs),Rect2(4,25,_shift.size.x-8,31),16,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	var skip := button(self,"skip_time",Rect2((size.x-194)*.5,size.y-75,194,47),"Skip night","next",false,true)
	skip.tooltip_text = "Wake at 07:00 (T)"
	sync(sim.clock.progress,motion)

func sync(progress: float, motion: bool) -> void:
	_black.modulate.a = smoothstep(.57,.73,progress) if motion else float(progress>=.65)
	if _shift:
		_shift.modulate.a = 1.-_black.modulate.a
	_beat.modulate.a = smoothstep(.68,.78,progress) if motion else 1.

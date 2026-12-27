extends "res://controls.gd"
## The animation follows the saved sleep clock. No tween or UI event pays
## bills, so resuming in bed, fast-forwarding and resizing all agree.
const Config := preload("res://custom_config.gd")
const Story := preload("res://story_pack.gd")
var _black: ColorRect
var _beat: Control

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
	var skip := button(self,"skip_time",Rect2((size.x-194)*.5,size.y-75,194,47),"Skip night","next",false,true)
	skip.tooltip_text = "Wake at 07:00 (T)"
	sync(sim.clock.progress,motion)

func sync(progress: float, motion: bool) -> void:
	_black.modulate.a = smoothstep(.57,.73,progress) if motion else float(progress>=.65)
	_beat.modulate.a = smoothstep(.68,.78,progress) if motion else 1.

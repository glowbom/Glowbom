extends "res://controls.gd"
## Sample an already-booked meeting. This view owns no money or save state.
const Config := preload("res://custom_config.gd")
const Space := preload("res://encounter_space.gd")
const Logo := preload("res://hq_logo.gd")
var stage := Space.new()
var _feed := SubViewport.new()
var _image := TextureRect.new()
var _panel := ColorRect.new()
var _skip: Button
var _progress: ColorRect
var _title: Label
var _line: Label
var _speaker: Label
var _script := []
var _seconds := 0.
var _amount := 0.
var _beat := -1
var _created := Engine.get_frames_drawn()

static func scene_for(choice: String) -> String:
	if choice in ["visit","coffee","lunch","video","podcast","salon","hackathon"]:
		return choice
	if choice in ["angel","fund_deal"]:
		return "check"
	if choice in ["office","tour"] or choice.begins_with("staff_"):
		return "office"
	return ""

func configure(sim, choice: String, before: Dictionary, result: Dictionary) -> void:
	name = "Encounter"
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var settings := Config.section("appearances")
	_seconds = settings.seconds
	var d: Dictionary = sim.career_info()
	var kind := scene_for(choice)
	var brand: String = d.fund_name if d.fund_size else (sim.name if sim.status=="playing" else sim.founder)
	var deal: Dictionary = before.get("deal",{})
	var guest: String = deal.get("founder","")
	var title: String = settings.meetings.get(kind,"")
	var data := {"host":sim.founder,"brand":brand,"guest":guest,"look":posmod(guest.hash(),4),
		"staff":d.staff,"day":d.day,"hour":13. if kind=="lunch" else 10.5,"accent":Color(settings.accent)}
	if result:
		var event: Dictionary = settings.events[kind]
		title = event.title
		data.merge({"guest":event.guest,"look":event.look,"objects":event.objects,"title":title},true)
		var audience := "%s %s"%[number(result.attending),"listeners" if kind=="podcast" else "guests"]
		_script = [[event.guest,event.question],[sim.founder,event.answers[result.angle]],
			[title,"%s   /   %s   /   +%s"%[audience,sim.appearances.counted(result.leads,"introduction"),
				sim.appearances.counted(result.gained,"follower")]]]
	elif kind=="office":
		data.logo = Logo.texture(brand,[],data.accent)
		_script = [[brand,"Independent fund" if d.independent else "Fund with outside partners"]]
		for staff in d.staff:
			_script.append([staff.name,staff.role+"    /    "+money(staff.cost)+" a day"])
		if not d.staff:
			_script.append([sim.founder,"I can hire a team here and invite founders to pitch in person."])
		_script.append([brand,money(d.fund)+" to invest    /    "+money(d.upkeep)+" a day for the office and team"])
	elif kind=="check":
		var personal := choice=="angel"
		var amount: int = before.check if personal else before.ticket
		data.brand = sim.founder if personal else d.fund_name
		data.logo = Logo.texture(data.brand,[],data.accent)
		_script = [[guest,deal.pitch],[sim.founder,"I'm investing "+money(amount)+" in "+deal.name+"."],
			["Personal check" if personal else d.fund_name,"Results in %d day%s. The whole investment is at risk."%[deal.hold,"" if deal.hold==1 else "s"]]]
	else:
		if kind=="visit":
			data.logo = Logo.texture(brand,[],data.accent)
		_script = [[guest,deal.pitch],[sim.founder,deal.question],[guest,d.deal.answer]]
	_feed.own_world_3d = true
	_feed.msaa_3d = Viewport.MSAA_2X
	add_child(_feed)
	_feed.add_child(stage)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.mouse_filter = MOUSE_FILTER_IGNORE
	_image.texture = _feed.get_texture()
	add_child(_image)
	_panel.color = surface("panel","080f18")
	_panel.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_panel)
	_title = label(self,title,Rect2(0,0,300,26),16,MUTED)
	_speaker = label(self,"",Rect2(0,0,300,32),21,AMBER,true)
	_line = label(self,"",Rect2(),22)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_skip = button(self,"skip_encounter",Rect2(0,0,99,43),"Skip","",false,true)
	_skip.tooltip_text = "Skip   ·   Space / Esc"
	_progress = block(self,Rect2(),MINT)
	_layout()
	stage.build(kind,data)
	seek(0.)
	resized.connect(_layout)

func _layout() -> void:
	var narrow := size.x<570.
	var pad := 18. if narrow else maxf(28.,(size.x-980.)*.5)
	var h := floorf(maxf(size.y*.46,size.y-clampf(size.y*.25,150.,202.)-(50. if narrow else 0.)))
	_image.size = Vector2(size.x,h)
	_feed.size = Vector2i(_image.size).max(Vector2i(2,2))
	_panel.position = Vector2(0,h)
	_panel.size = Vector2(size.x,size.y-h)
	_progress.position = Vector2(0,h-3.)
	_progress.size = Vector2(size.x*_amount,3.)
	var y := h+maxf(12.,(size.y-h-130.)*.45)
	_title.position = Vector2(pad,y)
	_title.size.x = size.x-2.*pad-110.
	_speaker.position = Vector2(pad,y+25.)
	_speaker.size.x = size.x-2.*pad-110.
	_line.position = Vector2(pad,y+65.)
	_line.size = Vector2(size.x-2.*pad,size.y-y-71.)
	_skip.position = Vector2(size.x-pad-99.,y+7.)
	_fit()

func _fit() -> void:
	var px := 18 if size.x<570 else 23
	while px>13 and FACE.get_multiline_string_size(_line.text,HORIZONTAL_ALIGNMENT_LEFT,_line.size.x,px).y>_line.size.y-3:
		px -= 1
	_line.add_theme_font_size_override("font_size",px)

func seek(t: float) -> void:
	_amount = clampf(t,0.,1.)
	stage.pose(_amount)
	_progress.size.x = size.x*_amount
	var index := mini(_script.size()-1,floori(_amount*_script.size()))
	if _beat!=index:
		_beat = index
		_speaker.text = _script[index][0]
		_line.text = _script[index][1]
		_fit()

func dismiss() -> void:
	hide()
	# A double tap can skip before the first draw. Let the renderer finish
	# creating its offscreen targets before releasing them on that frame.
	if Engine.get_frames_drawn()==_created and DisplayServer.get_name()!="headless":
		_feed.render_target_update_mode = SubViewport.UPDATE_ONCE
		RenderingServer.frame_post_draw.connect(queue_free,CONNECT_ONE_SHOT)
	else:
		queue_free()

func advance(delta: float) -> bool:
	seek(_amount+delta/_seconds)
	return _amount>=1.

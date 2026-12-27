extends "res://controls.gd"
## This playhead drives only the preview actor and props, never the company.
const Motion := preload("res://motion.gd")
const Config := preload("res://custom_config.gd")
const Team := preload("res://team.gd")
const Rules := preload("res://motion_rules.gd")
var studio: Node3D
var _jobs: Array
var _seat: int
var _office := TextureRect.new()
var items: Array
var index := 0
var playing := true
var progress := 0.
var _title: Label
var _bar: HSlider
var _toggle: Button

static func list() -> Array:
	var result := []
	var doc := Motion.data()
	for event in ["exercise","walk","arrive","lunch","sleep","idle","work","pitch","build","scale","won","lost"]:
		var names: Variant = doc.bindings.get("founder."+event,[])
		var candidates: Array = names if names is Array else [names]
		for i in candidates.size():
			var name: String = candidates[i]
			result.append({"name":name,"event":event,"index":i,"office":false,"seconds":doc.clips[name].get("seconds",2.)})
	for key: String in doc.bindings:
		if key.begins_with("founder."):
			continue
		var parts := key.split(".")
		var actor := Team.IDS.find(parts[1]) if parts.size()==3 else 0
		var name: String = doc.bindings[key]
		result.append({"name":name,"event":parts[-1],"index":actor,"office":true,"seconds":doc.clips[name].get("seconds",2.)})
	for track in doc.objects:
		var trigger: String = track.get("event","always")
		for room in Rules.rooms(Config.section("scene"),track.target):
			if room=="studio" and trigger=="meeting" or room=="office" and trigger not in ["always","idle","meeting"]:
				continue
			result.append({"name":track.clip,"event":"idle" if trigger=="always" else trigger,
				"index":0,"office":room=="office","seconds":doc.clips[track.clip].get("seconds",2.)})
	return result

func open(world: Node3D, jobs: Array, seat: int) -> void:
	studio = world
	_jobs = jobs
	_seat = seat
	_office.texture = studio.feed.get_texture()
	_office.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_office.size = size
	_office.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_office)
	mouse_filter = MOUSE_FILTER_IGNORE
	zoom_buttons(self,Vector2(size.x-62,20))
	items = list()
	var w := minf(488.,size.x-24.)
	var x := (size.x-w)*.5
	var y := size.y-102.
	var panel := block(self,Rect2(x,y,w,90),Color("080e17f2"))
	panel.mouse_filter = MOUSE_FILTER_STOP
	_toggle = button(panel,"toggle",Rect2(8,7,64,42),"Pause","",false,true)
	_title = label(panel,"",Rect2(84,7,w-224,42),16,PAPER)
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button(panel,"next",Rect2(w-131,7,47,42),"","next",false,true).tooltip_text = "Next motion (N)"
	button(panel,"back",Rect2(w-78,7,70,42),"Done","",true,true)
	# Space and arrows always control playback, including after clicking Next.
	for child in panel.get_children():
		if child is Button:
			child.focus_mode = Control.FOCUS_NONE
	_bar = HSlider.new()
	_bar.position = Vector2(15,48)
	_bar.size = Vector2(w-30,34)
	_bar.max_value = 1.
	_bar.step = .001
	_bar.focus_mode = Control.FOCUS_NONE
	_bar.accessibility_name = "Animation timeline"
	_bar.value_changed.connect(seek)
	panel.add_child(_bar)
	command.connect(handle)
	_select()

func handle(id: String) -> void:
	if id=="next":
		index = (index+1)%items.size()
		_select()
	elif id=="toggle":
		_play(not playing)

func _select() -> void:
	studio.reset()
	var item: Dictionary = items[index]
	_title.text = item.name.capitalize()
	_title.tooltip_text = "%d / %d    %s"%[index+1,items.size(),item.event]
	progress = .24 if item.event=="exercise" else 0.
	_office.visible = item.office
	if item.office:
		# Use temporary jobs so a pack can be checked before anyone is hired.
		var jobs := _jobs.duplicate()
		var actor: int = item.index
		var pair: bool = item.event in ["walk","meeting"]
		var members: Array = Team.MEMBERS[Team.room(actor)]
		var partner: int = members[1] if actor==members[0] else members[0]
		jobs[actor] = "idle" if pair else item.event
		if pair:
			jobs[partner] = "idle"
		studio.agents.end_meeting()
		studio.show_agents(true,jobs,actor)
		studio.agents.frame(size,12,110)
		if pair:
			studio.agents.meet([actor,partner])
			progress = .31 if item.event=="meeting" else .12
		studio.agents.set_process(false)
	elif studio.visiting:
		studio.show_agents(false,_jobs,_seat)
	_play(true)
	_sample()

func _play(enabled: bool) -> void:
	playing = enabled
	(_toggle.get_child(0) as Label).text = "Pause" if enabled else "Play"
	_toggle.accessibility_name = "Pause animation" if enabled else "Play animation"

func seek(value: float) -> void:
	_play(false)
	progress = clampf(value,0.,1.)
	_sample()

func _process(delta: float) -> void:
	if not playing or items.is_empty():
		return
	var item: Dictionary = items[index]
	var seconds: float = item.seconds
	if not item.office:
		seconds = {"exercise":8.,"lunch":8.,"sleep":8.,"arrive":6.,"walk":6.}.get(item.event,item.seconds)
	elif item.event in ["walk","meeting"]:
		seconds = studio.agents.MEETING_DURATION
	progress = fposmod(progress+minf(delta,.15)/seconds,1.)
	_sample()

func _sample() -> void:
	_bar.set_value_no_signal(progress)
	var item: Dictionary = items[index]
	if item.office:
		var duration: float = studio.agents.MEETING_DURATION if item.event in ["walk","meeting"] else item.seconds
		studio.agents.preview(progress*duration,progress)
		return
	var event: String = "arrive" if item.event=="walk" else item.event
	var hours := {"exercise":17.5,"lunch":12.5,"sleep":22.5,"arrive":8.}
	studio._routine.workout = item.index
	studio._task = "idle" if hours.has(event) else event
	studio.preview_time = progress*float(item.seconds)
	studio.set_day(hours.get(event,14.),event,progress,true)

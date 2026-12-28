extends "res://controls.gd"
## Keep the studio interactive while the clock moves. The changing labels and
## hands are updated in place so a tick never interrupts a click or orbit.
const Company := preload("res://company.gd")
const Clock := preload("res://day_clock.gd")
const ACTIVITIES := ["Rise & shine", "At the desk", "Lunch", "Deep work", "Workout", "Evening", "Asleep"]
const COMPACT_SIZE := Vector2(124,154)
var _time: Label
var _phase: Label
var _play: Label
var _speed: Label
var _skip: Label
var _users: Label
var _face: Control
var _fill: ColorRect
var _remaining: Label
var _percent: Label
var _sim: Company
var _compact := false
var _focused := false
var _place := ""
var _agenda := ""
var _last := -1
var _leg := {}
var _chat: Array = []
var _speaker := ""

func open(sim: Company, compact: bool, workplace := {}, focused := false) -> void:
	_sim = sim
	_compact = compact
	_focused = focused
	_leg = sim.journey()
	if _leg:
		_place = _leg.label
		if _leg.key=="coffee":
			for person in workplace.get("staff",[]):
				if person.id==sim.task.person:
					_chat = Company.Config.section("office").journey.coffee[person.duty]
					_speaker = person.name
	elif sim.task.get("id")=="mentor":
		_place = "Office hours"
	elif sim.task.get("id") in ["call","meet"]:
		_place = "Video call" if sim.task.id=="call" else "In person"
		for colleague in workplace.get("staff",[]):
			if colleague.id==sim.task.person:
				_agenda = colleague.agenda
	elif workplace.get("at_office",false) and sim.clock.phase in [1,3]:
		match workplace.venue:
			"hq": _place = "HQ" if compact else "Headquarters"
			"shared": _place = "Coworking"
			_: _place = "Office" if compact else "Private office"
	elif workplace.get("at_office",false) and sim.clock.phase==5:
		_place = "Home"
	mouse_filter = MOUSE_FILTER_IGNORE
	var width := size.x
	if focused:
		# A single row keeps time visible while leaving the centre of the room free.
		var cw := 84. if compact else 152.
		var gap := 6. if compact else 8.
		var clock := button(self,"clock",Rect2(0,0,cw,size.y))
		clock.tooltip_text = "Pause or resume (Space)"
		var x := 8 if compact else 53
		if not compact:
			_face = Control.new()
			_face.position = Vector2(27,size.y*.5)
			_face.mouse_filter = MOUSE_FILTER_IGNORE
			clock.add_child(_face)
			_face.draw.connect(_dial)
		_time = label(clock,"",Rect2(x,2,cw-x-21,26),18 if compact else 20)
		_phase = label(clock,"",Rect2(x,25,cw-x-3,21),13,AMBER)
		_play = label(clock,"",Rect2(cw-29,3,28,25),13,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
		var speed_w := 44. if compact else 50.
		_speed = _key("speed",Rect2(cw+gap,0,speed_w,size.y),"Change clock speed")
		var skip_x := cw+2*gap+speed_w
		_skip = _key("skip_time",Rect2(skip_x,0,width-skip_x,size.y),"Go to the next activity (T)")
		if compact:
			icon(_skip.get_parent(),"next",Vector2((width-skip_x)*.5,size.y*.5),20,PAPER)
	elif compact:
		# Anchor a fixed-width group to the edge, even on tall tablet windows.
		var clock := button(self,"clock",Rect2(0,0,width,50))
		clock.tooltip_text = "Pause or resume (Space)"
		_time = label(clock,"",Rect2(10,1,78,27),21)
		_phase = label(clock,"",Rect2(10,25,80,21),13,AMBER)
		_play = label(clock,"",Rect2(width-41,0,40,50),16,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
		_speed = _key("speed",Rect2(0,56,42,44),"Change clock speed")
		_skip = _key("skip_time",Rect2(48,56,width-48,44),"Go to the next activity (T)")
	else:
		var back := Panel.new()
		back.size = Vector2(width,141)
		back.add_theme_stylebox_override("panel",style(surface("panel","090e15ef"),5,LINE))
		add_child(back)
		_face = Control.new()
		_face.position = Vector2(33,32)
		_face.mouse_filter = MOUSE_FILTER_IGNORE
		back.add_child(_face)
		_face.draw.connect(_dial)
		_time = label(back,"",Rect2(65,3,width-115,34),26)
		_phase = label(back,"",Rect2(65,33,width-115,25),16,AMBER)
		_play = _key("clock",Rect2(width-45,9,38,44),"Pause or resume time (Space)")
		_speed = _key("speed",Rect2(6,64,40,37),"Switch between normal and fast speed")
		_skip = _key("skip_time",Rect2(51,64,width-57,37),"Go to the next activity (T)")
		_users = label(back,"",Rect2(6,103,width-12,35),16,MINT,false,HORIZONTAL_ALIGNMENT_CENTER)
	var data := sim.funding_info()
	var career := sim.career_info()
	var title := "Investors"
	match data.state:
		"pending": title = "Investor intro" if data.inbound else "In review · %dd"%data.days
		"offer": title = "Offer · %dd left"%data.days
		"cooldown": title = data.title
		"closed": title = "Ownership"
	var alert: bool = data.state=="offer" or (data.inbound and data.state=="pending")
	var target := "investors"
	if career.is_public:
		target = "career"
		title = "Public company"
	elif career.offer:
		target = "career"
		title = "Buyout · %dd"%career.offer.days
		alert = true
	elif sim.accelerator.busy:
		var cohort := sim.program_info()
		target = "programs"
		alert = cohort.state in ["offer","active"]
		title = {"pending":"Applied","offer":"Admitted","active":"Demo Day"}[cohort.state]+" · %dd"%cohort.days
		if cohort.can_demo:
			title = "Demo ready"
	if not alert and career.lp.invite:
		target = "career"
		alert = true
		title = "LP invite · %dd"%career.lp.invite.days
	var investor: Button
	if focused:
		if not alert:
			sync()
			return
		investor = button(self,target,Rect2(width-174,size.y+9,174,44),title,"talk",true,true)
	elif compact:
		investor = button(self,target,Rect2(0,106,width,48),"","",alert,true)
		var tag := ("Offer · %dd"%data.days if data.state=="offer" else "New intro") if alert else "Investors"
		if target!="investors":
			tag = title
		label(investor,tag,Rect2(0,2,width,23),15,INK if alert else PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
		_users = label(investor,"",Rect2(0,22,width,22),13,INK if alert else MINT,false,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		investor = button(self,target,Rect2(0,148,width,43),title,"work",alert,true)
	investor.tooltip_text = "Career & exits (V)   /   Investor inbox (F)" if target=="career" else "Investor inbox, product metrics and ownership (F)"
	if target=="programs":
		investor.tooltip_text = "Accelerators (G)   /   Investor inbox (F)"
		investor.accessibility_name = title
	sync()

# Occupy the space left by the action tiles, keeping the scene unobstructed.
func show_task(parent: Control, pad: float) -> void:
	var w := minf(474.,parent.size.x-2.*pad)
	var panel := Panel.new()
	panel.name = "TaskProgress"
	panel.set_meta("ui_group","progress")
	panel.size = Vector2(w,108 if _chat else 84)
	panel.position = Vector2((parent.size.x-w)*.5,parent.size.y-pad-panel.size.y)
	panel.add_theme_stylebox_override("panel",style(surface("panel","090e15ef"),5,LINE))
	parent.add_child(panel)
	var id: String = _sim.task.id
	var finish := _sim.clock.finish_time(id,_sim.task.start,_sim.task_hours())
	var glyph: String = {"build":"pen","meet":"talk","call":"desk","mentor":"guide","activity":"play","gathering":"team"}.get(id,id)
	glyph = {"pitch":"growth","scale":"expand"}.get(id,glyph)
	icon(panel,glyph,Vector2(31,36),24,AMBER)
	label(panel,_sim.task_title(),Rect2(57,6,w-136,32),19)
	_percent = label(panel,"",Rect2(w-78,7,60,29),18,MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	if not _chat:
		label(panel,"Due "+finish,Rect2(w-121,37,103,24),15,MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	_remaining = label(panel,"",Rect2(57,37,w-178,24),15,MUTED)
	if _chat:
		_remaining.size = Vector2(w-78,45)
		_remaining.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_remaining.add_theme_color_override("font_color",PAPER)
		_remaining.add_theme_font_size_override("font_size",14)
	var track := block(panel,Rect2(18,panel.size.y-16,w-36,5),LINE)
	_fill = block(track,Rect2(0,0,0,5),MINT)
	_sync_task()

func _sync_task() -> void:
	var end := _sim.task_end()
	var progress := clampf(inverse_lerp(_sim.task.start,end,_sim.clock.elapsed),0.,1.)
	var left := ceili(end-_sim.clock.elapsed)
	_fill.size.x = _fill.get_parent().size.x*progress
	_percent.text = "%d%%"%floori(progress*100)
	var duration := "%dh %02dm"%[floori(left / 60.),left%60] if left>=60 else "%dm"%left
	_remaining.text = duration+" left" if not _sim.clock.paused else "Paused · "+duration
	if _chat:
		var answer: bool = _sim.journey().progress>=.5
		_remaining.text = (_speaker if answer else "You")+"   ·   "+_chat[int(answer)]
	elif _leg.get("scene") in ["gathering","allhands"]:
		_remaining.text = "Release planning" if _sim.task.event.agenda=="launch" else "Customer care"
	elif _leg.get("scene") in ["transit","car"] and not _sim.clock.paused:
		_remaining.text = _leg.direction+" by "+preload("res://office_day.gd").time(_leg.end)
	elif _agenda and not _sim.clock.paused:
		_remaining.text = _agenda

func _key(id: String, rect: Rect2, tip: String) -> Label:
	var b := button(self,id,rect)
	b.tooltip_text = tip
	b.accessibility_name = tip
	return label(b,"",Rect2(Vector2.ZERO,rect.size),15 if _compact else 17,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)

func sync() -> void:
	var c := _sim.clock
	if _fill:
		_sync_task()
	var minute := 420+floori(c.elapsed)
	if minute == _last:
		return
	_last = minute
	_time.text = "%02d:%02d" % [floori(minute / 60.0), minute%60]
	var bedtime := c.elapsed == Clock.BEDTIME
	_phase.text = "Bedtime" if bedtime else (_place if _place else ACTIVITIES[c.phase])
	if c.paused:
		_phase.text = "Paused"
	if _focused and not c.paused and not bedtime:
		_phase.text = "Day %02d"%_sim.week
	_play.text = "Go" if c.paused or bedtime else "II"
	_play.get_parent().accessibility_name = "Resume time" if c.paused else ("End day" if bedtime else "Pause time")
	_speed.text = "%d×"%c.schedule.fast if c.fast else "1×"
	_skip.text = "End day" if bedtime else Clock.NEXT[c.phase]
	if _leg:
		_skip.text = _leg.next
		_skip.get_parent().tooltip_text = _leg.hint
	if _sim.task and not (_leg.get("key","") in ["to_cafe","coffee"] and _sim.task.get("session",{}).get("coffee",false)):
		_skip.text = "Finish" if _compact else "Finish task"
		_skip.get_parent().tooltip_text = "Jump to the end of this task (T)"
	elif _compact and _skip.text in ["Leave home","Leave café"]:
		_skip.text = "Leave"
	elif _compact and _skip.text == "Back to work":
		_skip.text = "Desk"
	_skip.get_parent().accessibility_name = _skip.text
	if _face:
		_face.queue_redraw()
	if _focused:
		if _compact:
			_skip.get_parent().tooltip_text = _skip.text+" (T)"
			_skip.text = ""
		return
	if _sim.product:
		var gain := _sim.live_signups()
		_users.text = "+%s today" % number(gain)
		if not _compact:
			_users.text = "%s active    /    +%s today" % [number(_sim.metrics().users),number(gain)]
	else:
		_users.text = "Focus  +%d%%" % c.focus

func _dial() -> void:
	var hour := _sim.clock.hour
	_face.draw_arc(Vector2.ZERO,22,0,TAU,48,LINE,1.4,true)
	for i in 12:
		var ray := Vector2.UP.rotated(TAU*i/12.0)
		_face.draw_line(ray*17,ray*20,PAPER if i%3==0 else MUTED,1.4,true)
	_face.draw_line(Vector2.ZERO,Vector2.UP.rotated(hour*TAU/12.0)*10,AMBER,3.0,true)
	_face.draw_line(Vector2.ZERO,Vector2.UP.rotated(hour*TAU)*15,PAPER,1.8,true)
	_face.draw_circle(Vector2.ZERO,2.2,AMBER)

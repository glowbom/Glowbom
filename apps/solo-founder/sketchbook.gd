extends "res://controls.gd"
## Paper and its working preview share coordinates. Neither the prototypes
## nor user tests send input outside the game.
const Design := preload("res://design.gd")
const Company := preload("res://company.gd")
const Hypothesis := preload("res://hypothesis.gd")
const Phone := preload("res://sketch_phone.gd")
const Bakery := preload("res://prototype.gd")
const Flashcards := preload("res://flashcards.gd")
const VenturePhone := preload("res://venture_phone.gd")
const FrontierPhone := preload("res://frontier_phone.gd")
const Startups := preload("res://startups.gd")
const RESULTS := {
	"ping":"pings sent", "rides":"rides matched",
	"bakery":"orders completed", "language":"lessons finished", "inbox":"replies sent",
	"orbit":"alerts sent", "robots":"robots dispatched", "clips":"clips exported",
}
const TRY_ACTION := {
	"ping":"Check who’s free, then tap Ping",
	"rides":"Check the match, then tap Request",
	"inbox":"Tap Draft to check the reply, then Send",
	"orbit":"Scan for heat. Check confidence before Alert",
	"robots":"Check the route, then tap Dispatch",
	"clips":"Tap Cut to preview the AI pick, then Export",
}
signal ink_changed
var sim: Company
var pad := preload("res://sketch_pad.gd").new()
var prototype: Phone
var _language := false
var _idea := ""
var _target := -1
var _stage := Control.new()
var _testing := false
var _small := false
var _spec: Dictionary
var _report: Dictionary
var _checks := {}
var _status: Label
var _feedback: Label
var _tools := {}
var _summary: Label
var _is_live := false
var _version := 1
var motion := true
var _map := Control.new()
var _map_button: Button
var _reveal := 0.
var _replay: Tween
var _last_test := -1
var _gain := 0

# The editor and the Demo Day presentation run the same interactive app.
static func make_phone(track: String, moving: bool) -> Phone:
	if track in Startups.NEW_IDS:
		var preview := FrontierPhone.new()
		preview.track = track
		preview.motion = moving
		return preview
	if track in TRY_ACTION:
		var app := VenturePhone.new()
		app.track = track
		app.motion = moving
		return app
	return Flashcards.new() if track=="language" else Bakery.new()

func open(company: Company, live := false) -> void:
	sim = company
	_is_live = live
	_version = sim.product + (0 if live else 1)
	_language = sim.track == "language"
	_idea = sim.ideas[sim.track]
	if _idea and not live:
		_target = Hypothesis.group(_idea)
	_spec = Design.brief(_version,sim.track)
	_testing = live
	pad.track = sim.track
	prototype = make_phone(sim.track,motion)
	add_child(_stage)
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(pad)
	add_child(prototype)
	prototype.add_child(_map)
	_map.size = Vector2(320,480)
	_map.mouse_filter = MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_taps)
	pad.version = _version
	pad.strokes = sim.published if live else sim.drafts
	pad.changed.connect(_changed)
	prototype.feedback.connect(_response)
	command.connect(handle)
	layout()

func _changed(strokes: Array) -> void:
	sim.drafts = strokes
	ink_changed.emit()
	_update_ink()

func _response(message: String) -> void:
	if _map.visible:
		_show_taps(false)
	if _feedback:
		_feedback.text = message
		_feedback.add_theme_color_override("font_color",MINT)

func _draw_taps() -> void:
	for i in mini(floori(_reveal),_report.taps.size()):
		var tap: Dictionary = _report.taps[i]
		var p: Vector2 = tap.at.clamp(Vector2(5,5),Vector2(315,475))
		if tap.hit:
			_map.draw_circle(p,3.7,Color("fffbefbd"))
			_map.draw_circle(p,2.6,Color("09705a"))
		else:
			_map.draw_circle(p,6.,Color("aa2d22"))
			for sign_ in [-1.,1.]:
				var v := Vector2(2.5,2.5*sign_)
				_map.draw_line(p-v,p+v,Color.WHITE,1.6,true)

func _show_taps(on: bool) -> void:
	if _replay:
		_replay.kill()
	_map.visible = on
	if not _map_button:
		return
	_map_button.get_child(0).text = "Try app" if on else "Tap map"
	var cohort: String = Hypothesis.AUDIENCE[sim.track][1]
	_feedback.text = cohort+"   ·   Dots hit, crosses missed" if on else _hint()
	_feedback.add_theme_color_override("font_color",PAPER)
	_reveal = _report.taps.size()
	if on and motion:
		_replay = create_tween()
		_replay.tween_method(func(n: float):
			_reveal = n
			_map.queue_redraw(), 0.,_reveal,1.35)
	_map.queue_redraw()

func _hint() -> String:
	if _language and _report.counts.card:
		return "Tap Reveal. Flip back to practice sooner" if _report.counts.order else "Tap a card to flip it"
	if sim.track=="bakery" and _report.counts.card:
		return "Tap a pastry for the shortest wait"
	if sim.track in Startups.NEW_IDS and _report.counts.card and _report.counts.order:
		return FrontierPhone.demo(sim.track).hint
	if sim.track in TRY_ACTION and _report.counts.card and _report.counts.order:
		return TRY_ACTION[sim.track]
	return "Tap the app to try it"

func _pilot_goal() -> String:
	return "%s    ·    %d/25 earns %s" % [Hypothesis.AUDIENCE[sim.track][_target],Company.economy.pilot_score,money(Company.PILOT_FEE)]

func _update_ink() -> void:
	_report = Design.evaluate(pad.strokes,_version,sim.track)
	prototype.configure(_report.parts,_version)
	if _feedback:
		_feedback.text = _hint() if _report.parts else "Your app will appear here"
		_feedback.add_theme_color_override("font_color",MUTED)
	for key in _checks:
		var target: int = _spec.needs.count(key)
		var n := mini(target,_report.counts[key])
		var l: Label = _checks[key]
		l.text = "%d / %d"%[n,target]
		l.add_theme_color_override("font_color",MINT if target==n else MUTED)
	if _status:
		var hint: String = _report.note
		if _report.score>0:
			hint = "Ready to test "+Startups.TITLES[sim.track]
		elif pad.strokes and (not _report.parts or _report.parts[-1].last!=pad.strokes.size()-1):
			hint = "Shape not recognized. Try one clear stroke."
		if pad.strokes.size()>=32:
			hint = "Page full. Erase a stroke to continue."
		if pad.erase:
			hint = "Tap a stroke to erase it"
		_status.text = hint
	if _summary:
		var names := PackedStringArray()
		for key in _spec.names:
			if _spec.needs.has(key):
				var mark: String = "2 boxes" if _spec.needs.count(key)==2 else Design.MARKS[key]
				if _small:
					mark = mark.replace("Horizontal line","Line").replace("Check mark","Check")
				if key=="order" and _spec.hand!=0:
					mark += " left" if _spec.hand<0 else " right"
				names.append(mark)
		_summary.text = "  ·  ".join(names)
		if _target>=0 and not _small:
			_summary.text += "     /     "+_pilot_goal()
	if _tools:
		for key in ["pen","erase","trace"]:
			var active: bool = (key=="pen" and not pad.erase) or (key=="erase" and pad.erase) or (key=="trace" and pad.guide)
			var fill := surface("pressed","4a3620") if active else surface("button","10151bca")
			_tools[key].add_theme_stylebox_override("normal",style(fill,4,AMBER if active else LINE))

func handle(id: String) -> void:
	match id:
		"taps":
			_show_taps(not _map.visible)
		"test":
			if _is_live:
				command.emit("back")
			elif _testing:
				if _report.score>=Company.economy.minimum_score and not sim.launch_plan(_report.score).disabled:
					command.emit("publish")
				else:
					handle("revise")
			else:
				_gain = _report.score-_last_test if _last_test>=0 else 0
				_last_test = _report.score
				_testing = true
				layout()
		"revise":
			_testing = false
			layout()
		"leave":
			if _testing and not _is_live:
				handle("revise")
			else:
				command.emit("back")
		"undo": pad.undo()
		"redo": pad.redo()
		"copy": pad.edit(sim.published.duplicate(true))
		"clear": pad.edit([])
		"pen","erase","trace":
			if id=="trace":
				pad.guide = not pad.guide
			else:
				pad.erase = id=="erase"
				pad.mouse_default_cursor_shape = CURSOR_POINTING_HAND if pad.erase else CURSOR_CROSS
			pad.queue_redraw()
			_update_ink()

func _panel(rect: Rect2, tint: Color, corner: int, border := Color.TRANSPARENT) -> Panel:
	var p := Panel.new()
	p.size = rect.size
	p.position = rect.position
	p.add_theme_stylebox_override("panel",style(tint,corner,border))
	_stage.add_child(p)
	return p

func _text(text: String, rect: Rect2, px: int, color := PAPER, center := false) -> Label:
	var l := label(_stage,text,rect,px,color,false,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing",2)
	return l

func _draw_pad(x: float, y: float, s: float) -> void:
	var w := 320.*s
	var h := 480.*s
	pad.position = Vector2(x,y)
	pad.scale = Vector2.ONE*s
	_panel(Rect2(x-9,y-8,w+20,h+20),Color("996043"),9)
	_panel(Rect2(x-6,y-6,w+12,h+13),Color("f8edcf"),7)
	for i in 16:
		var sy := y+(.5+i)*h/16.
		_panel(Rect2(x-14,sy-2,14,5),Color("afa79a"),2,INK)
	var actions := ["pen","undo","redo","erase","trace","clear"]
	if sim.published:
		actions.insert(5,"copy")
	var bar := maxf(w,278.)
	var dx := x+(w-bar)*.5
	var tw := (bar+5.)/actions.size()
	var tips := {"pen":"Draw","undo":"Undo","redo":"Redo","erase":"Erase a stroke","trace":"Show a drawing guide","copy":"Copy live layout","clear":"Clear page"}
	for i in actions.size():
		var id: String = actions[i]
		var b := button(_stage,id,Rect2(dx+i*tw,y+h+22,tw-5,41),"",id)
		b.tooltip_text = tips[id]
		b.accessibility_name = tips[id]
		_tools[id] = b
	_status = _text("",Rect2(dx-4,y+h+65,bar+8,43),15,AMBER,true)

func _phone(x: float, y: float, s: float) -> void:
	var w := 320.*s
	var h := 480.*s
	_panel(Rect2(x-10,y-34,w+20,h+68),Color("0a0c10"),22,Color("918d88"))
	_panel(Rect2(x+w*.38,y-18,w*.24,4),Color("292d32"),2)
	_panel(Rect2(x+w*.35,y+h+15,w*.3,4),PAPER,2)
	prototype.position = Vector2(x,y)
	prototype.size = Vector2(320,480)
	prototype.scale = Vector2.ONE*s
	_feedback = _text("",Rect2(x-15,y+h+38,w+30,45),15,MUTED,true)

func _brief(x: float, y: float, w: float, h: float) -> void:
	var small := h<490
	var category: String = Startups.TITLES[sim.track].to_upper()
	label(_stage,"%s   /   VERSION %02d"%[category,_version],Rect2(x,y,w,23),13 if w<265 else 15,AMBER)
	var title: String = _spec.title.to_upper()
	var title_size := mini(34 if small else 39,floori(39.*w/DISPLAY.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,39).x))
	label(_stage,title,Rect2(x,y+22,w,56),title_size,PAPER,true)
	_text("“"+_spec.request+"”",Rect2(x,y+78,w,90),17 if small or w<270 else 19)
	var dy := y+174.
	var row_h := minf(51.,(h-(271. if _target>=0 else 236.))*.25)
	for key in _spec.names:
		var target: int = _spec.needs.count(key)
		if target<1:
			continue
		block(_stage,Rect2(x,dy,w,1),LINE)
		icon(_stage,key,Vector2(x+14,dy+row_h*.5),23,AMBER)
		var mark: String = Design.MARKS[key]
		if w<300:
			mark = mark.replace("Horizontal line","Line").replace("Check mark","Check")
		var explain := "%s / %s"%[mark,_spec.names[key]]
		label(_stage,explain,Rect2(x+36,dy,w-83,row_h),13 if w<250 else (14 if w<300 else 15))
		_checks[key] = label(_stage,"",Rect2(x+w-62,dy,62,row_h),16,MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
		dy+=row_h
	var help := "Draw each shape in one stroke. Use the guide below the paper if you need a hint."
	if sim.published:
		help = "Copy your live layout with the two pages below. Erase or add strokes to improve it."
	if _target>=0:
		label(_stage,_pilot_goal(),Rect2(x,dy+3,w,25),14 if w<262 else 15,MINT)
		var space := y+h-dy-85.
		if space>17.:
			_text(_idea,Rect2(x,dy+29,w,minf(space,105.)),15,MUTED)
	elif y+h-dy>136:
		_text(help,Rect2(x,dy+8,w,78),16,MUTED)
	button(_stage,"test",Rect2(x,y+h-50,w,50),"Test with 100 users","play",true,true)

func _result(x: float, y: float, w: float, h: float) -> void:
	var compact := h<438.
	var score: int = _report.score
	var plan := sim.launch_plan(score) if not _is_live else {}
	var tone := MINT if score>=Company.economy.minimum_score else AMBER
	var result := "%d / 100"%score
	if _is_live:
		result = "%d / 100"%sim.rating
	var small_type := compact or w<337.
	label(_stage,result,Rect2(x,y,w*.58,50),29 if small_type else 40,tone,true)
	var change: String = FrontierPhone.demo(sim.track).result if sim.track in Startups.NEW_IDS else RESULTS[sim.track]
	var noun := change.get_slice(" ",0)
	if _gain>0:
		change = "%d more %s"%[_gain,noun]
	elif _gain<0:
		change = "%d fewer %s"%[-_gain,noun]
	var groups: Array = Hypothesis.AUDIENCE[sim.track]
	if _target>=0 and h<=320.:
		change = "%s    %d/25\nGoal    %d/25" % [groups[_target],_report.group[_target],Company.economy.pilot_score]
	label(_stage,change,Rect2(x+w*.50,y+3,w*.5,42),14 if small_type else 15,AMBER if _target>=0 and h<=320. else MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var row_h := clampf((h-229.)*.25,18.,46.)
	var top := y+(56. if h>320. else 46.)
	if h>320:
		for i in 4:
			var cy := top+row_h*(i+.5)
			label(_stage,groups[i],Rect2(x,cy-12,108,24),15,AMBER if i==_target else PAPER)
			var span := w-171
			block(_stage,Rect2(x+109,cy-3,span,6),LINE)
			block(_stage,Rect2(x+109,cy-3,span*_report.group[i]/25.,6),tone)
			if i==_target:
				block(_stage,Rect2(x+108+span*.8,cy-7,3,14),AMBER)
			label(_stage,"%d/25"%_report.group[i],Rect2(x+w-53,cy-11,53,22),15,AMBER if i==_target else MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
		top+=4*row_h
	var bottom := y+h
	if _is_live:
		button(_stage,"leave",Rect2(x,bottom-47,w,47),"Back to studio","back",true,true)
		bottom-=54
	elif plan.disabled:
		button(_stage,"revise",Rect2(x,bottom-47,w,47),"Keep drawing","pen",true,true)
		bottom-=52
		_text(plan.disabled,Rect2(x,bottom-36,w,34),15,AMBER)
		bottom-=36
	else:
		var balance: int = sim.cash+plan.net
		var caption := "Launch v%d"%_version if balance>0 else "Close company"
		button(_stage,"revise",Rect2(x,bottom-47,w*.36,47),"Redraw","",false,true)
		button(_stage,"publish",Rect2(x+w*.36+9,bottom-47,w*.64-9,47),caption,"",true,true)
		bottom-=52
		var impact := "%dh  ·  +%s %s  ·  %s left"%[sim.clock.hours("build"),number(plan.added),sim.unit(plan.added),money(maxi(0,balance))]
		if balance<=0:
			impact = "Out of cash. Launching will close your business."
		var impact_h := 44.
		var bonuses := PackedStringArray()
		var grant: int = plan.get("grant",{}).get("cash",0)
		if grant>0:
			bonuses.append("+%s grant" % money(grant))
		if plan.pilot:
			bonuses.append("+%s pilot" % money(plan.pilot))
		elif _target>=0 and h>320:
			bonuses.append("Pilot needs %d/25 in "%Company.economy.pilot_score+groups[_target])
		if sim.points>0:
			bonuses.append("Team saves %s" % money(sim.savings()))
		if bonuses:
			impact += "\n"+"   ·   ".join(bonuses)
			impact_h = 61. if (w<337 or bonuses.size()>2) and h>320. else 48.
		_text(impact,Rect2(x,bottom-impact_h,w,impact_h),15 if bonuses else 16,MINT if balance>0 else DANGER)
		bottom-=impact_h
	_text(_report.note,Rect2(x,top,w,maxf(28,bottom-top)),16 if compact else 19)

func layout() -> void:
	for child in _stage.get_children():
		_stage.remove_child(child)
		child.queue_free()
	_tools.clear()
	_checks.clear()
	_status = null
	_feedback = null
	_summary = null
	_map_button = null
	_stage.size = size
	var w := size.x
	var h := size.y
	_small = w<615.
	var two_cols := w<944. or h<594.
	var tablet := not _small and two_cols and h>=594.
	pad.visible = not _testing
	prototype.visible = _testing or tablet or not two_cols
	var wash := block(_stage,Rect2(Vector2.ZERO,size),Color("080c12e9") if _small else Color("080c12d9"))
	wash.mouse_filter = MOUSE_FILTER_STOP
	var pad_x := 16. if _small else w*.043
	icon_button(_stage,"leave",pad_x,16,"back","Return")
	var title := "Live app" if _is_live else ("Customer test" if _testing else "Sketchbook")
	if _testing and not _is_live:
		if _language:
			title = "Learner test"
		elif sim.track in TRY_ACTION or sim.track in Startups.NEW_IDS:
			title = Startups.TITLES[sim.track]
	label(_stage,title.to_upper(),Rect2(pad_x+61,12,w-164,52),26,PAPER,true)
	_report = Design.evaluate(pad.strokes,_version,sim.track)
	if _testing and _report.taps and not _is_live:
		_map_button = button(_stage,"taps",Rect2(w-pad_x-98,17,98,43),"Tap map","",false,true)
	else:
		label(_stage,"V%02d"%_version if _small else "DAY %02d     /     %s"%[sim.week,sim.name],Rect2(w*.54,21,w*.46-pad_x,36),16,AMBER,false,HORIZONTAL_ALIGNMENT_RIGHT)
	if _small:
		if _testing:
			var s := minf((h-399.)/480.,(w-54.)/320.)
			s = maxf(.35,minf(s,.96))
			_phone((w-320.*s)*.5,106,s)
			var dy := 106+480*s+80
			_result(20,dy,w-40,h-dy-13)
		else:
			var brief_title := "%s  ·  %s"%[Startups.TITLES[sim.track],_spec.title]
			label(_stage,brief_title,Rect2(10,66,w-20,33),17 if w<390 else 20,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
			_summary = label(_stage,"",Rect2(7,97,w-14,24),15,AMBER,false,HORIZONTAL_ALIGNMENT_CENTER)
			var goal_h := 25. if _target>=0 else 0.
			if goal_h:
				label(_stage,_pilot_goal(),Rect2(7,120,w-14,24),15,MINT,false,HORIZONTAL_ALIGNMENT_CENTER)
				if h>=760:
					var note: String = _spec.request if _idea==Startups.PITCHES[sim.track] else _idea
					_text(note,Rect2(20,145,w-40,57),14,MUTED,true)
					goal_h += 59.
			elif h>=715:
				_text(_spec.request,Rect2(20,122,w-40,57),14,MUTED,true)
				goal_h += 54.
			var s := minf((w-46.)/320.,(h-303.-goal_h)/480.)
			_draw_pad((w-s*320.)*.5,140+goal_h,maxf(.39,s))
			button(_stage,"test",Rect2(19,h-57,w-38,45),"Test with 100 users","play",true,true)
	elif _testing:
		var s := minf(1.21,minf((h-204.)/480.,(w*.41-50.)/320.))
		var total := minf(991.,w*.91)
		var x := (w-total)*.5
		_phone(x+total*.24-s*160,(h-s*480.)*.5+9,s)
		var ph := minf(520,h-111)
		_result(x+total*.54,(h-ph)*.5+25,total*.45,ph)
	elif tablet:
		_text("“"+_spec.request+"”",Rect2(22,63,w-44,44),17,PAPER,true)
		_summary = label(_stage,"",Rect2(7,105,w-14,27),14 if _target>=0 and w<705 else 16,AMBER,false,HORIZONTAL_ALIGNMENT_CENTER)
		var s := minf((w*.5-58.)/320.,(h-299.)/480.)
		var py := (h-480.*s)*.5+26
		var x1 := w*.252-s*160
		var x2 := w*.749-s*160
		_draw_pad(x1,py,s)
		_phone(x2,py,s)
		var foot := py+480.*s+47
		button(_stage,"test",Rect2(x2,foot,s*320.,45),"Test with 100 users","",true,true)
		_feedback.position.y = foot+44
		_feedback.size.y = 27
	elif two_cols:
		var s := minf(1.1,minf((w*.5-35.)/320.,(h-197.)/480.))
		var ph := minf(555.,h-104)
		_brief(w*.04,(h-ph)*.5+29,w*.427,ph)
		_draw_pad(w*.737-s*160.,(h-480.*s)*.5-13,s)
	else:
		var span := minf(w*.921,1378.)
		var x := (w-span)*.5
		var col := minf(span*.264,337.)
		var s := minf(1.23,minf((h-232.)/480.,(span-col-123.)/640.))
		var py := (h-480.*s)*.5-1
		var mid := x+col+(span-col)*.262
		var right := x+col+(span-col)*.766
		_brief(x,maxf(82.,py-13),col,minf(h-104.,480.*s+81.))
		label(_stage,"DRAW",Rect2(mid-s*160,py-56,192,35),16,AMBER)
		if py<140.:
			label(_stage,"LIVE PREVIEW",Rect2(right-s*160,py-68,195,24),14,MINT)
		else:
			label(_stage,"LIVE PREVIEW",Rect2(right-s*160,py-84,195,35),16,MINT)
		_draw_pad(mid-s*160,py,s)
		_phone(right-s*160,py,s)
	_update_ink()
	_show_taps(_map_button!=null and _report.group[1]<25)
	preload("res://ui_layout.gd").apply(self,"live" if _is_live else "build")

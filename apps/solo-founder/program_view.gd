extends "res://controls.gd"
## A program is a decision for the company. Previewing a program or reading
## a lesson never advances the clock or signs a financing agreement.
const Company := preload("res://company.gd")
const Sketchbook := preload("res://sketchbook.gd")
var _width: float
var _body := VBoxContainer.new()

func open(sim: Company, detail := -1, motion := true) -> void:
	var data := sim.program_info()
	var current: Dictionary = data.current
	var demo: bool = data.state=="active" and detail==3
	var studying: bool = data.state=="active" and detail>=0 and not demo
	var comparing: bool = data.state in ["ready","declined","expired","rejected"]
	var item: Dictionary = data.programs[detail] if comparing and detail>=0 else current
	var accent := AMBER if comparing and detail<0 else Color(item.color)
	var title := "Accelerators" if comparing and detail<0 else item.name as String
	var wide_demo := demo and size.x>=780.
	var width := minf(size.x-24.,884. if wide_demo else 556.)
	var height := minf(size.y-24.,465. if studying else (635. if detail>=0 and not demo else 706.))
	if demo and not wide_demo:
		height = minf(size.y-24.,844.)
	var x := .055*size.x if size.x>960 and not demo else (size.x-width)*.5
	var pad := 18. if width<420 else 26.
	var panel := Panel.new()
	block(self,Rect2(Vector2.ZERO,size),Color("03070e7a")).mouse_filter = MOUSE_FILTER_STOP
	panel.set_meta("ui_group","panel")
	panel.position = Vector2(x,(size.y-height)*.5).round()
	panel.size = Vector2(width,height)
	panel.add_theme_stylebox_override("panel",style(surface("panel","0b121cfb"),7,LINE))
	add_child(panel)
	block(panel,Rect2(0,0,98,3),accent)
	label(panel,"SOLO FOUNDER     /     DAY %02d"%sim.week,Rect2(pad,14,width-pad-70,21),14,accent)
	var room := width-pad-74.
	var font_size := clampi(floori(room*29./DISPLAY.get_string_size(title.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,29).x),15,29)
	label(panel,title.to_upper(),Rect2(pad,35,room,41),font_size,PAPER,true)
	icon_button(panel,"back",width-62,21,"back" if detail>=0 else "close","Back")
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(pad,85)
	var column := width*.53 if wide_demo else width-pad*2
	scroll.size = Vector2(column+9,height-101)
	if demo and not wide_demo:
		scroll.size.y -= 61.
		button(panel,"program_demo",Rect2(pad,height-64,column,48),"Present to angels","next",true,true)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation",11)
	scroll.add_child(_body)
	_width = column-7.
	if comparing:
		if detail<0:
			_directory(data)
		else:
			_details(item,sim)
	elif data.state=="pending":
		paragraph(_body,"DECISION    /    DAY %02d"%(sim.week+data.days),15,accent)
		_terms(item)
		paragraph(_body,item.criteria,20)
		_progress(sim,item)
		paragraph(_body,"You have until the review to hit these targets. A pivot withdraws your application.",17,MUTED)
		_action("back","Keep building","build",true)
	elif data.state=="offer":
		_offer(data,sim)
	elif demo:
		_present(sim,panel,wide_demo,motion)
	elif studying:
		_lesson(data.topics[detail])
	elif data.state=="active":
		_cohort(data,sim.week)
	else:
		paragraph(_body,"GRADUATED" if data.state=="graduated" else "PROGRAM ENDED",16,accent)
		_terms(item)
		paragraph(_body,data.news,19)
		paragraph(_body,"%d sessions completed   /   One program per venture"%data.sessions,16,MUTED)
	if detail<0:
		if data.album:
			_action("program_album","Acceptance photos","camera")
		_action("inbox","Investor inbox","work")

func _action(id: String, title: String, glyph: String, primary := false) -> Button:
	var b := button(_body,id,Rect2(0,0,_width,48),title,glyph,primary,true)
	b.custom_minimum_size.y = 48
	return b

func _line() -> void:
	block(_body,Rect2(),LINE).custom_minimum_size.y = 1

func _directory(data: Dictionary) -> void:
	if data.news:
		paragraph(_body,data.news,17,AMBER)
	else:
		paragraph(_body,"Choose one program before your first angel round. Hit its targets by review day to earn an offer.",17)
	for item: Dictionary in data.programs:
		var terms := "%s    /    %d%%    /    %d days"%[money(item.cash),item.equity,item.duration]
		var b := button(_body,"program_detail_%d"%item.id,Rect2(0,0,_width,84))
		b.custom_minimum_size.y = 84
		b.accessibility_name = item.name+". "+terms
		b.tooltip_text = item.criteria
		var ink := Color(item.color)
		var at := 72. if _width>=400. else 51.
		var mark := Control.new()
		mark.position = Vector2(at*.5,42)
		mark.mouse_filter = MOUSE_FILTER_IGNORE
		mark.scale = Vector2.ONE*(1. if _width>=400. else .77)
		b.add_child(mark)
		mark.draw.connect(preload("res://program_badge.gd").draw_badge.bind(mark,item.id,ink))
		label(b,item.name,Rect2(at,10,_width-at-27,32),21 if _width>=400 else 18)
		label(b,terms,Rect2(at,42,_width-at-22,28),16,ink)
		icon(b,"next",Vector2(_width-12,42),17,MUTED)
	paragraph(_body,"Fictional programs   /   Cash for equity   /   In-game terms",14,MUTED)

func _terms(item: Dictionary) -> void:
	_line()
	paragraph(_body,"%s  for  %d%% equity"%[money(item.cash),item.equity],25,MINT)
	paragraph(_body,"%d days in the program   /   %d-night review"%[item.duration,item.review],16,MUTED)
	_line()

func _progress(sim: Company, item: Dictionary) -> void:
	var snapshot := "v%d   /   %s paying   /   %d score"%[sim.product,number(sim.customers),sim.rating]
	if item.id==3:
		var working := sim.jobs.size()-sim.jobs.count("vacant")-sim.jobs.count("idle")
		var hires: int = sim.work_info().staff.size()
		snapshot = "%d AI %s   /   %d %s   /   %s"%[working,"job" if working==1 else "jobs",hires,"hire" if hires==1 else "hires","v%d"%sim.product if sim.product else "Prelaunch"]
	elif item.id==2:
		snapshot = "Prior investor return" if sim.funding.repeat_founder else "Release score   /   %d"%sim.rating
	paragraph(_body,("On track   ·   " if item.qualified else "Today   ·   ")+snapshot,16,MINT if item.qualified else AMBER)

func _details(item: Dictionary, sim: Company) -> void:
	paragraph(_body,item.description,19)
	_terms(item)
	paragraph(_body,"REVIEW    /    DAY %02d"%(sim.week+item.review),15,Color(item.color))
	paragraph(_body,item.criteria,18)
	_progress(sim,item)
	paragraph(_body,"While you apply or attend, angel pitches are on hold. You decide whether to sell shares after the review.",16,MUTED)
	if item.blocked:
		paragraph(_body,item.blocked,17,AMBER)
	else:
		_action("program_apply_%d"%item.id,"Send application","next",true)
	_action("back","All programs","back")

func _offer(data: Dictionary, sim: Company) -> void:
	var item: Dictionary = data.current
	paragraph(_body,"YOU’RE IN    /    REPLY BY DAY %02d"%(sim.week+data.days-1),16,Color(item.color))
	_terms(item)
	paragraph(_body,"Your stake    %.1f%%   →   %.1f%%"%[sim.funding.founder,data.after],21)
	paragraph(_body,"Company cash    %s   →   %s"%[money(sim.cash),money(sim.cash+item.cash)],17)
	paragraph(_body,"Joining sells shares immediately. Attend two sessions and launch for an investor introduction. The deal stands even if you miss Demo Day.",16,MUTED)
	if data.can_accept:
		_action("program_accept","Join for %d%% equity"%item.equity,"check",true)
	elif data.can_decline:
		paragraph(_body,data.news,16,AMBER)
	else:
		paragraph(_body,"Finish your current task to reply.",16,AMBER)
	if data.can_decline:
		_action("program_decline","Decline offer","close")

func _cohort(data: Dictionary, day: int) -> void:
	paragraph(_body,"OFFICE HOURS    /    %d OF 3    /    UNTIL DAY %02d"%[data.sessions,day+data.days-1],15,Color(data.current.color))
	var hint := "Choose a one-hour session. You can attend one per day."
	if data.sessions==3:
		hint = "All three sessions complete. Review any lesson below."
	elif data.mentor_today:
		hint = "Come back tomorrow for another session." if data.days>1 else "You’ve completed today’s session."
	paragraph(_body,hint,16,MUTED)
	for topic: Dictionary in data.topics:
		var b := button(_body,"program_detail_%d"%topic.id,Rect2(0,0,_width,67))
		b.custom_minimum_size.y = 67
		var text: String = topic.blocked if topic.done else topic.effect
		b.accessibility_name = topic.title+". "+text
		icon(b,"check" if topic.done else "guide",Vector2(27,33),20,MINT if topic.done else AMBER)
		label(b,topic.title,Rect2(52,6,_width-70,29),18)
		label(b,text,Rect2(52,33,_width-70,25),15,MUTED if topic.done else MINT)
	_line()
	if data.can_demo:
		paragraph(_body,"You’re ready for Demo Day. Try the live app and review your pitch.",16)
		_action("program_rehearse","Preview Demo Day","play",true)
	else:
		paragraph(_body,data.demo_hint,17,AMBER)
		if data.days==1:
			paragraph(_body,"The cohort ends tonight.",16,DANGER)

func _lesson(topic: Dictionary) -> void:
	paragraph(_body,"OFFICE HOURS    /    1 HOUR",15,AMBER)
	paragraph(_body,topic.title,24)
	paragraph(_body,topic.lesson,19)
	_line()
	if topic.blocked:
		paragraph(_body,topic.blocked,17,MUTED)
	else:
		paragraph(_body,topic.effect,19,MINT)
		_action("program_mentor_%d"%topic.id,"Call mentor","talk",true)
	_action("back","Back to cohort","back")

func _present(sim: Company, panel: Panel, wide: bool, motion: bool) -> void:
	var pitch: String = sim.ideas[sim.track] if sim.ideas[sim.track] else Sketchbook.Startups.PITCHES[sim.track]
	paragraph(_body,"DEMO DAY    /    VERSION %02d"%sim.product,15,AMBER)
	paragraph(_body,sim.name,29)
	paragraph(_body,pitch,19)
	_line()
	paragraph(_body,"%s paying %s   ·   %s per day"%[number(sim.customers),sim.unit(sim.customers),money(sim.customers*Company.SHOP_FEE)],18,MINT)
	paragraph(_body,"%d of 100 testers finished the task."%sim.rating,16,MUTED)
	var usage := sim.metrics()
	if usage.retention>=0:
		paragraph(_body,"%d%% return after 7 days   ·   %d%% DAU/WAU"%[usage.retention,usage.stickiness],16,MUTED)
	paragraph(_body,"Presenting ends office hours. Angels review your company tomorrow and may offer funding.",16,MUTED)
	var stage := Control.new()
	stage.name = "DemoPhone"
	if wide:
		panel.add_child(stage)
		stage.position = Vector2(_width+64,85)
		stage.size = panel.size-stage.position-Vector2(24,16)
	else:
		_body.add_child(stage)
		stage.custom_minimum_size.y = 344
		stage.size = Vector2(_width,344)
	var scale_factor := minf(1.,minf((stage.size.y-104)/480.,(stage.size.x-24)/320.))
	var screen := Vector2(320,480)*scale_factor
	var at := Vector2((stage.size.x-screen.x)*.5,(stage.size.y-54.-screen.y)*.5).round()
	var shell := Panel.new()
	shell.position = at-Vector2(10,22)
	shell.size = screen+Vector2(20,44)
	shell.add_theme_stylebox_override("panel",style(Color("090c10"),18,Color("627080")))
	stage.add_child(shell)
	block(stage,Rect2(at.x+screen.x*.38,at.y-12,screen.x*.24,4),LINE)
	block(stage,Rect2(at.x+screen.x*.32,at.y+screen.y+9,screen.x*.36,3),PAPER)
	var phone := Sketchbook.make_phone(sim.track,motion)
	stage.add_child(phone)
	phone.position = at
	phone.scale = Vector2.ONE*scale_factor
	phone.configure(Sketchbook.Design.evaluate(sim.published,sim.product,sim.track).parts,sim.product)
	var feedback := label(stage,"Tap your app to rehearse",Rect2(0,stage.size.y-52,stage.size.x,52),16,MINT,false,HORIZONTAL_ALIGNMENT_CENTER)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phone.feedback.connect(func(message: String): feedback.text = message)
	if wide:
		_action("program_demo","Present to angels","next",true)
		_action("back","Return to cohort","back")

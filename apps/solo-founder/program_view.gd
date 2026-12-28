extends "res://controls.gd"
## A program is a decision for the company. Previewing a program or reading
## a lesson never advances the clock or signs a financing agreement.
const Company := preload("res://company.gd")
const Sketchbook := preload("res://sketchbook.gd")
const DEADLINE := -2
var _width: float
var _body: VBoxContainer
var _round: String

func open(sim: Company, detail := -1, motion := true) -> void:
	var data := sim.program_info()
	if detail==DEADLINE:
		_deadline(data,sim.accelerator.sleep_warning(sim))
		return
	_round = Company.Funding.STAGES[0]
	var current: Dictionary = data.current
	var demo: bool = data.state=="active" and detail==data.topics.size() and data.can_demo
	if data.state=="active" and not demo and detail>=data.topics.size():
		detail = -1
	var studying: bool = data.state=="active" and detail>=0 and not demo
	var comparing: bool = data.state in ["ready","declined","expired","rejected"]
	if comparing and detail>=data.programs.size():
		detail = -1
	var item: Dictionary = data.programs[detail] if comparing and detail>=0 else current
	var accent := AMBER if comparing and detail<0 else Color(item.color)
	var title := "Accelerators" if comparing and detail<0 else item.name as String
	var showcase := demo and sim.product>0 and not sim.published.is_empty()
	var wide_demo := showcase and size.x>=780.
	var gap := clampf(size.y*.2,110.,170.) if demo and size.x<=1120. and size.y>=540. else 0.
	var width := minf(size.x-24.,884. if wide_demo else 556.)
	var height := minf(size.y-24.,465. if studying else (635. if detail>=0 and not demo else 706.))
	if demo and not wide_demo:
		height = minf(size.y-24.,844.)
	height = minf(height,size.y-gap-24.)
	var x := .055*size.x if size.x>960. and gap==0. else (size.x-width)*.5
	var pad := 18. if width<420 else 26.
	var panel := Panel.new()
	if demo:
		var stage := preload("res://demo_stage.gd").new()
		stage.size = size
		add_child(stage)
		stage.open(sim,x+width,gap)
	else:
		block(self,Rect2(Vector2.ZERO,size),Color("03070e7a")).mouse_filter = MOUSE_FILTER_STOP
	panel.set_meta("ui_group","panel")
	panel.position = Vector2(x,gap+(size.y-gap-height)*.5).round()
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
		button(panel,"program_demo",Rect2(pad,height-64,column,48),_present_label(item),"next",true,true)
	elif data.state=="offer" and data.can_decline:
		scroll.size.y -= 61.
		var area := Rect2(pad,height-64,column,48)
		if data.can_accept:
			var decline := minf(170.,column*.34)
			button(panel,"program_decline",Rect2(pad,height-64,decline,48),"Decline","",false,true)
			area.position.x += decline+8.
			area.size.x -= decline+8.
			button(panel,"program_accept",area,"Join for %d%% equity"%item.equity,"",true,true)
		else:
			button(panel,"program_decline",area,"Decline offer","close",false,true)
	elif data.state=="active" and detail<0 and data.can_demo:
		scroll.size.y -= 61.
		button(panel,"program_rehearse",Rect2(pad,height-64,column,48),"Preview Demo Day","play",true,true)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	_body = VBoxContainer.new()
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
		_present(sim,panel,wide_demo,motion,item,showcase)
	elif studying:
		_lesson(data.topics[detail])
	elif data.state=="active":
		_cohort(data,sim)
	else:
		paragraph(_body,"Demo Day complete" if data.state=="graduated" else "Program ended",25,accent)
		paragraph(_body,data.news,19)
		if data.state=="graduated" and not sim.appearances.reason(sim,"demo_day"):
			_action("compose_demo_day","Share your Demo Day pitch","talk",true)
		_line()
		paragraph(_body,"%d sessions completed   /   One program per venture"%data.sessions,16,MUTED)
		paragraph(_body,"%s invested for %d%% equity"%[money(item.cash),item.equity],16,MUTED)
	if detail<0:
		if data.album:
			_action("program_album","Acceptance photos","camera")
		_action("inbox","Investor inbox","work")

func _deadline(data: Dictionary, warning: String) -> void:
	var content := panel_frame("Before you sleep",361.)
	paragraph(content,data.current.name,20,AMBER)
	paragraph(content,warning,18)
	var review := "Review offer" if data.state=="offer" else "Review Demo Day"
	row(content,"program_review_deadline",review,"next",true)
	row(content,"program_skip_deadline","Sleep anyway","time")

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
		paragraph(_body,"Choose one program before your %s round. Hit its targets by review day to earn an offer."%_round,17)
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
		mark.draw.connect(preload("res://program_badge.gd").draw_badge.bind(mark,item.badge,ink))
		label(b,item.name,Rect2(at,10,_width-at-27,32),21 if _width>=400 else 18)
		label(b,terms,Rect2(at,42,_width-at-22,28),16,ink)
		icon(b,"next",Vector2(_width-12,42),17,MUTED)
	paragraph(_body,"Fictional programs   /   Cash for equity   /   In-game terms",14,MUTED)

func _terms(item: Dictionary) -> void:
	_line()
	paragraph(_body,"%s  for  %d%% equity"%[money(item.cash),item.equity],25,MINT)
	paragraph(_body,"%d days   /   %d-night review   /   %d day%s to decide"%[item.duration,item.review,item.offer_days,"s" if item.offer_days!=1 else ""],16,MUTED)
	_line()

func _progress(sim: Company, item: Dictionary) -> void:
	var snapshot := "v%d   /   %s paying   /   %d score"%[sim.product,number(sim.customers),sim.rating]
	if item.solo or item.requirements.any(func(path): return path.has("staff") or path.has("agents") or path.has("assigned")):
		var working := sim.jobs.size()-sim.jobs.count("vacant")-sim.jobs.count("idle")
		var hires: int = sim.offices.headcount()
		snapshot = "%d AI %s   /   %d %s   /   %s"%[working,"job" if working==1 else "jobs",hires,"hire" if hires==1 else "hires","v%d"%sim.product if sim.product else "Prelaunch"]
	elif item.requirements.any(func(path): return path.has("repeat")):
		snapshot = "Prior investor return" if sim.funding.repeat_founder else "Release score   /   %d"%sim.rating
	paragraph(_body,("On track   ·   " if item.qualified else "Today   ·   ")+snapshot,16,MINT if item.qualified else AMBER)

func _details(item: Dictionary, sim: Company) -> void:
	paragraph(_body,item.description,19)
	_terms(item)
	paragraph(_body,"REVIEW    /    DAY %02d"%(sim.week+item.review),15,Color(item.color))
	paragraph(_body,item.criteria,18)
	_progress(sim,item)
	paragraph(_body,"Demo Day   /   "+item.demo_goal,16,MUTED)
	paragraph(_body,item.demo_reward,16,MINT)
	paragraph(_body,"While you apply or attend, %s pitches are on hold. You decide whether to sell shares after the review."%_round,16,MUTED)
	if item.blocked:
		paragraph(_body,item.blocked,17,AMBER)
	else:
		_action("program_apply_%d"%item.id,"Send application","next",true)
	_action("back","All programs","back")

func _offer(data: Dictionary, sim: Company) -> void:
	var item: Dictionary = data.current
	var invite := Control.new()
	invite.custom_minimum_size.y = 70.
	_body.add_child(invite)
	var mark := Control.new()
	mark.position = Vector2(29,35)
	invite.add_child(mark)
	mark.draw.connect(preload("res://program_badge.gd").draw_badge.bind(mark,item.badge,Color(item.color)))
	label(invite,"You’re in!",Rect2(69,0,_width-69,42),34,Color(item.color),true)
	var deadline := "Expires tonight" if data.days==1 else "Reply by the end of day %02d"%(sim.week+data.days-1)
	label(invite,deadline,Rect2(69,41,_width-69,27),16,DANGER if data.days==1 else PAPER)
	_line()
	paragraph(_body,"%s for %d%% equity"%[money(item.cash),item.equity],25,MINT)
	paragraph(_body,"Your stake    %.1f%%  to  %.1f%%"%[sim.funding.founder,data.after],21)
	paragraph(_body,"Company cash    %s  to  %s"%[money(sim.cash),money(sim.cash+item.cash)],17)
	paragraph(_body,"Joining sells shares immediately. The deal stands even if you miss Demo Day.",16,MUTED)
	_line()
	paragraph(_body,"DEMO DAY    /    %d DAYS TO PREPARE"%item.duration,15,Color(item.color))
	paragraph(_body,item.demo_goal,17)
	paragraph(_body,item.demo_reward,16,MINT)
	if not data.can_decline:
		paragraph(_body,"Finish your current task to reply.",16,AMBER)
	elif not data.can_accept:
		paragraph(_body,data.news,16,AMBER)

func _target(text: String, value: int, required: int) -> void:
	if not required:
		return
	var line := Control.new()
	line.custom_minimum_size.y = 23.
	_body.add_child(line)
	var met := value>=required
	var count := "%s / %s"%[number(value),number(required)] if value<=required else number(value)+" achieved"
	var ink := MINT if met else AMBER
	icon(line,"check" if met else "time",Vector2(11,11),18,ink)
	var space := maxf(102.,FACE.get_string_size(count,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+6.)
	label(line,text,Rect2(31,0,_width-31-space,23),16,PAPER)
	label(line,count,Rect2(_width-space,0,space,23),16,ink,false,HORIZONTAL_ALIGNMENT_RIGHT)

func _cohort(data: Dictionary, sim: Company) -> void:
	var demo: Dictionary = data.current.demo
	var deadline := "ENDS TONIGHT" if data.days==1 else "PRESENT BY DAY %02d"%(sim.week+data.days-1)
	paragraph(_body,"DEMO DAY    /    "+deadline,15,DANGER if data.days==1 else Color(data.current.color))
	if data.can_demo:
		paragraph(_body,"You’re ready to present",23,MINT)
	elif data.due_today>data.current.sessions_per_day-data.sessions_today:
		paragraph(_body,"Too few sessions remain to qualify. You can still learn from the mentors.",17,AMBER)
	elif data.due_today:
		paragraph(_body,"Complete %d more session%s today to stay on track."%[data.due_today,"s" if data.due_today!=1 else ""],17,AMBER)
	else:
		paragraph(_body,data.demo_hint,17,AMBER)
	if demo.earliest_day>1:
		_target("Program day",sim.week-data.photo.day+1,demo.earliest_day)
	_target("Mentor sessions",data.sessions,demo.sessions)
	_target("Live version",sim.product,demo.version)
	_target("Paying customers",sim.customers,demo.customers)
	_target("Release score",sim.rating,demo.score)
	paragraph(_body,"Reward   ·   "+data.current.demo_reward,16,MINT)
	if not sim.appearances.reason(sim,"acceptance"):
		_action("compose_acceptance","Announce your acceptance","talk")
	_line()
	paragraph(_body,"OFFICE HOURS",15,Color(data.current.color))
	var hint := "%d of %d sessions used today."%[data.sessions_today,data.current.sessions_per_day]
	if data.current.sessions_per_day==1:
		hint = "You can take one lesson each day."
	if data.sessions==data.topics.size():
		hint = "All sessions complete. Review any lesson below."
	elif data.sessions_today>=data.current.sessions_per_day:
		hint = "Come back tomorrow for another session." if data.days>1 else "You’ve completed today’s sessions."
	paragraph(_body,hint,16,MUTED)
	for topic: Dictionary in data.topics:
		var b := button(_body,"program_detail_%d"%topic.id,Rect2(0,0,_width,67))
		b.custom_minimum_size.y = 67
		var text: String = topic.blocked if topic.done else "%dh  /  %s"%[topic.hours,topic.effect]
		b.accessibility_name = topic.title+". "+text
		icon(b,"check" if topic.done else "guide",Vector2(27,33),20,MINT if topic.done else AMBER)
		label(b,topic.title,Rect2(52,6,_width-70,29),18)
		label(b,text,Rect2(52,33,_width-70,25),15,MUTED if topic.done else MINT)

func _lesson(topic: Dictionary) -> void:
	paragraph(_body,"OFFICE HOURS    /    %d HOUR%s"%[topic.hours,"S" if topic.hours!=1 else ""],15,AMBER)
	paragraph(_body,topic.title,24)
	paragraph(_body,topic.mentor.name+"    /    "+topic.mentor.role,16,MINT)
	paragraph(_body,topic.lesson,19)
	_line()
	if topic.blocked:
		paragraph(_body,topic.blocked,17,MUTED)
	else:
		paragraph(_body,topic.effect,19,MINT)
		_action("program_mentor_%d"%topic.id,"Call mentor","talk",true)
	_action("back","Back to cohort","back")

func _present_label(item: Dictionary) -> String:
	return "Present · "+_round if item.demo.introduction else "Present and graduate"

func _present(sim: Company, panel: Panel, wide: bool, motion: bool, item: Dictionary, showcase: bool) -> void:
	var pitch: String = sim.ideas[sim.track] if sim.ideas[sim.track] else Sketchbook.Startups.PITCHES[sim.track]
	paragraph(_body,"DEMO DAY    /    VERSION %02d"%sim.product if sim.product else "DEMO DAY    /    PITCH",15,AMBER)
	paragraph(_body,sim.name,29)
	paragraph(_body,pitch,19)
	_line()
	var usage := sim.metrics()
	if sim.product:
		paragraph(_body,"%s paying %s   ·   %s per day"%[number(sim.customers),sim.unit(sim.customers),money(usage.revenue)],18,MINT)
		paragraph(_body,"%d of 100 testers finished the task."%sim.rating,16,MUTED)
	if usage.retention>=0:
		paragraph(_body,"%d%% return after 7 days   ·   %d%% DAU/WAU"%[usage.retention,usage.stickiness],16,MUTED)
	paragraph(_body,item.demo_reward,17,MINT)
	var decision := "Investors review your %s pitch tomorrow and may offer funding." if item.demo.introduction else "You can still send a %s pitch separately."
	paragraph(_body,"Presenting ends office hours. "+(decision%_round),16,MUTED)
	if not showcase:
		return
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
		_action("program_demo",_present_label(item),"next",true)
		_action("back","Return to cohort","back")

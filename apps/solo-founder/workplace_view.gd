extends "res://controls.gd"
## The simulation quotes each decision, including payroll and seats already
## committed today. The menu never changes a contract itself.
const Company := preload("res://company.gd")
const Portraits := preload("res://candidate_portraits.gd")
const POLICY := {"remote":"Remote","hybrid":"Hybrid","office":"In person"}
const TABS := {"team":"Team","hire":"Hire","space":"Space","world":"World"}
const SKILLS := {"engineering":"Engineering","design":"Design","growth":"Growth","success":"Customer success"}
const CONTRIBUTIONS := {
	"engineering":"Helps users finish their first task and return on day seven.",
	"design":"Helps new users finish their first task.",
	"growth":"Helps people who tried the product pay for it and upgrade.",
	"success":"Helps people return on day seven and upgrade their accounts.",
}
var card: Panel
var _data: Dictionary

# Leave the office in view beside the menu or above it on a phone.
static func frame(view: Vector2) -> Rect2:
	if view.x<750:
		var h := roundf(minf(view.y*.68,740.))
		return Rect2(10,roundf(view.y-h-10),roundf(view.x-20),h)
	var height := minf(view.y-32.,764.)
	return Rect2(20,roundf((view.y-height)*.5),roundf(minf(view.x*.49,452.)),height)

func open(sim: Company, tab: String) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_data = sim.work_info()
	var bounds := frame(size)
	var width := bounds.size.x
	var pad := 14. if width<420 else 20.
	var inner := width-2*pad
	card = Panel.new()
	card.set_meta("ui_group","panel")
	card.position = bounds.position
	card.size = bounds.size
	card.add_theme_stylebox_override("panel",style(surface("panel","0a1019fa"),6,LINE))
	add_child(card)
	block(card,Rect2(0,0,86,3),AMBER)
	var minute := 7*60+floori(sim.clock.elapsed)
	var date := "DAY %02d    /    %02d:%02d    /    %s"%[sim.week,floori(minute/60.),minute%60,POLICY[_data.policy].to_upper()]
	var available := inner-52.
	if tab in ["hire","team"]:
		var w := 98. if inner>=370 else 78.
		available -= w+8.
		var metrics := button(card,"metrics",Rect2(pad+available+8,13,w,44),"Metrics","",false,true)
		metrics.accessibility_name = "Product metrics"
		metrics.tooltip_text = "Product metrics   ·   See activation, paid conversion and retention"
	label(card,date,Rect2(pad,8,available,21),13,AMBER)
	label(card,_data.place.to_upper() if tab in ["team","hire"] else "PEOPLE & SPACE",Rect2(pad,26,available,36),25,PAPER,true)
	icon_button(card,"back",width-pad-46,12,"close","Back to work")
	_stat(pad,inner*.42,"CASH",sim.cash,MINT)
	_stat(pad+inner*.42,inner*.32,"PAYROLL TODAY",_data.payroll,PAPER)
	_stat(pad+inner*.74,inner*.26,"RENT TODAY",_data.rent,PAPER)
	var at := 119.
	if not tab.begins_with("release_"):
		var bar := _line(card)
		bar.position = Vector2(pad,at)
		bar.size.x = inner
		for key: String in TABS:
			var text: String = TABS[key]
			if key=="team": text += " · %d"%_data.staff.size()
			if key=="space" and inner>=394.: text = "Workspace"
			_choice(bar,"people_tab_"+key,text,"",tab==key)
		at+=55.
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(pad,at)
	scroll.size = Vector2(inner+8.,bounds.size.y-at-12.)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	card.add_child(scroll)
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = inner-5.
	body.size_flags_horizontal = SIZE_SHRINK_BEGIN
	body.add_theme_constant_override("separation",9)
	scroll.add_child(body)
	match tab:
		"team": _team(body,sim)
		"hire": _hire(body)
		"space": _space(body,sim)
		_:
			if tab.begins_with("leave_"):
				_leave(body,tab.trim_prefix("leave_"))
			else:
				_release(body,tab.trim_prefix("release_").to_int())

func _stat(x: float, w: float, title: String, amount: int, color: Color) -> void:
	label(card,title,Rect2(x,65,w-3,19),12,MUTED)
	var limit := FACE.get_string_size(money(amount),HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
	var pixels := clampi(floori(21.*(w-6)/limit),12,21)
	label(card,money(amount),Rect2(x,83,w-4,28),pixels,color)

func _line(v: Control) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",6)
	v.add_child(line)
	return line

func _divider(v: Control) -> void:
	block(v,Rect2(),LINE).custom_minimum_size.y = 1.

func _choice(parent: Control, id: String, text: String, detail := "", active := false, primary := false) -> Button:
	var key := id.trim_prefix("people_do_")
	var reason: String = _data.blocked.get(key,"")
	var height := 60 if detail else 44
	var b := button(parent,id,Rect2(0,0,100,height),"","",primary)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size.y = height
	b.accessibility_name = (text+" "+detail).strip_edges()
	b.tooltip_text = reason if reason else b.accessibility_name
	if active:
		b.disabled = id.begins_with("people_do_")
		b.add_theme_stylebox_override("disabled" if b.disabled else "normal",style(surface("pressed","302618"),4,AMBER))
	elif reason:
		b.disabled = true
		b.add_theme_stylebox_override("disabled",style(skin.colors.button,4,LINE))
		b.modulate.a = .6
	var tint := INK if primary else (AMBER if active else PAPER)
	var caption := label(b,text,Rect2(4,3,92,28 if detail else 38),16,tint,false,HORIZONTAL_ALIGNMENT_CENTER)
	caption.anchor_right = 1.
	caption.offset_right = -4.
	if detail:
		var note := label(b,detail,Rect2(4,30,92,24),14,INK if primary else MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		note.anchor_right = 1.
		note.offset_right = -4.
	return b

func _portrait(parent: Control, p: Dictionary) -> void:
	var face := TextureRect.new()
	face.name = "portrait_%d"%p.id
	face.accessibility_name = p.name
	face.custom_minimum_size = Vector2.ONE*64.
	face.size_flags_vertical = SIZE_SHRINK_CENTER
	face.mouse_filter = MOUSE_FILTER_IGNORE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.texture = Portraits.texture(p)
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://art/avatar.gdshader")
	shader.set_shader_parameter("rim",MINT if p.matching else LINE)
	face.material = shader
	parent.add_child(face)

func _skills(v: Control, p: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",20)
	grid.add_theme_constant_override("v_separation",7)
	v.add_child(grid)
	var best: int = p.skills.values().max()
	for key: String in SKILLS:
		var rating: int = p.skills[key]
		var tint := AMBER if rating==best and rating>0 else PAPER
		var column := VBoxContainer.new()
		column.name = "skill_%d_%s"%[p.id,key]
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		column.tooltip_text = CONTRIBUTIONS[key]
		column.add_theme_constant_override("separation",3)
		grid.add_child(column)
		var header := _line(column)
		var title := label(header,SKILLS[key],Rect2(),15,MUTED)
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		var score := label(header,str(rating),Rect2(),16,tint)
		score.clip_text = false
		score.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		score.accessibility_name = "%s, %d out of 100. %s"%[SKILLS[key],rating,CONTRIBUTIONS[key]]
		var track := block(column,Rect2(),LINE)
		track.custom_minimum_size.y = 4.
		var progress := block(track,Rect2(),AMBER if rating==best else MUTED)
		progress.anchor_right = rating/100.
		progress.anchor_bottom = 1.

func _impact(v: Control, p: Dictionary) -> void:
	# Keep the number, unit and metric together when the panel gets narrow.
	var grid := GridContainer.new()
	grid.name = "impact_%d"%p.id
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",20)
	grid.add_theme_constant_override("v_separation",1)
	v.add_child(grid)
	for part in p.impact.split(" · "):
		var text := paragraph(grid,part,15,MINT if part.begins_with("+") else MUTED)
		text.size_flags_horizontal = SIZE_EXPAND_FILL

func _person(v: Control, p: Dictionary) -> void:
	var profile := _line(v)
	profile.add_theme_constant_override("separation",12)
	_portrait(profile,p)
	var person := VBoxContainer.new()
	person.size_flags_horizontal = SIZE_EXPAND_FILL
	person.add_theme_constant_override("separation",2)
	profile.add_child(person)
	paragraph(person,p.name+"  ·  "+p.role,19)
	var policy: String = POLICY[p.preference]
	var fit := "Best fit · "+policy if p.matching else "Prefers "+policy.to_lower()
	paragraph(person,"%s/day   ·   %s"%[money(p.salary),fit],15,MUTED)
	paragraph(person,p.effect,16,MINT if p.matching else PAPER)
	if p.hired:
		var more := icon_button(profile,"people_tab_release_%d"%p.id,0,0,"settings","Manage "+p.name)
		more.custom_minimum_size = Vector2(46,46)
		more.size_flags_vertical = SIZE_SHRINK_CENTER
	_skills(v,p)
	_impact(v,p)

func _team(v: Control, sim: Company) -> void:
	var config := preload("res://custom_config.gd").section("workplace")
	var hours := "%02d:00–%02d:00"%[sim.clock.schedule.work_start,sim.clock.schedule.work_end]
	if sim.gatherings.news:
		paragraph(v,sim.gatherings.news,16,MINT)
	elif _data.news:
		paragraph(v,_data.news,16,MINT)
	if _data.at_office and sim.clock.elapsed<sim.clock.STARTS[2]:
		var venue: String = Company.Config.section("office").journey.cafe.name
		paragraph(v,"%02d:00   /   OFFICE LUNCH"%sim.clock.schedule.lunch_start,14,AMBER)
		var options := _line(v)
		_choice(options,"people_do_lunch_office","Team table","",_data.lunch=="office")
		var outside := _choice(options,"people_do_lunch_terrace","Eat outside","",_data.lunch=="terrace")
		if _data.lunch_conflict:
			outside.disabled = true
			outside.tooltip_text = "A meeting overlaps lunch."
		else:
			outside.tooltip_text = "Lunch at "+venue+" on office days"
	if not _data.blocked.hq and _data.staff:
		_choice(v,"people_tab_space","Open your own headquarters","Your team is ready for a permanent home",false,true)
	if not _data.staff:
		paragraph(v,"Hire in "+_data.place,22)
		paragraph(v,"People work %s. Meet by video from home or share an office and meet in person."%hours,16,MUTED)
		_choice(v,"people_tab_hire","Browse candidates","",false,true)
		_choice(v,"people_tab_space","Choose a workspace",_data.schedule)
	else:
		var here: String = _data.brand if _data.at_office else "Remote"
		paragraph(v,here.to_upper()+"  /  "+_data.schedule,15,AMBER)
		hours += "  ·  %d/%d meetings  ·  Call %dh  ·  Meet %dh"%[_data.sessions,config.meetings_per_day,sim.clock.hours("call"),sim.clock.hours("meet")]
		paragraph(v,"Meet again tomorrow." if _data.met else hours,15,MUTED)
		for p: Dictionary in _data.staff:
			_divider(v)
			_person(v,p)
			if _data.met: continue
			var call := "call_%d"%p.id
			var agenda: String = p.get("agenda","")
			paragraph(v,(agenda if agenda else "Meeting")+"   ·   "+p.meeting,16)
			var physical := "meet_%d"%p.id
			if _data.blocked[call] and _data.blocked[physical]:
				paragraph(v,_data.blocked[call],15,MUTED)
				continue
			var line := _line(v)
			_choice(line,"people_do_"+call,"Video call")
			var extra: bool = p.in_person!=p.meeting
			var meet := _choice(line,"people_do_meet_%d"%p.id,"In person +%d"%config.in_person_points if extra else "In person","",false,_data.at_office)
			if not meet.disabled: meet.tooltip_text = p.in_person
			if _data.at_office and not _data.blocked[physical]:
				var cafe: String = Company.Config.section("office").journey.cafe.name
				var coffee := _choice(v,"people_do_coffee_%d"%p.id,"Coffee at "+cafe,
					"%dh including travel   ·   "%sim.clock.hours("meet")+p.in_person)
				coffee.tooltip_text = "Use today’s in-person meeting at "+cafe
	_divider(v)
	var assigned := sim.jobs.size()-sim.jobs.count("vacant")-sim.jobs.count("idle")
	if _data.headcount:
		_choice(v,"people_tab_events","Company events",sim.gatherings._milestone(sim) if sim.gatherings._milestone(sim) else "All-hands, rooftop toasts and retreats")
	paragraph(v,"OVERNIGHT    /    %d AI ASSIGNED"%assigned,14,AMBER)
	var plan: String = _data.agents if assigned else "Assign an agent to keep working while you sleep."
	paragraph(v,plan if plan else "Agents are on standby until there’s demand.",16,MUTED)
	_choice(v,"agents","Open agent office")

func _hire(v: Control) -> void:
	if _data.staff.size()==_data.candidates.size():
		paragraph(v,"Everyone is on your team.",19)
		_choice(v,"people_tab_team","Manage team")
		return
	paragraph(v,"Skills out of 100    ·    pp = percentage points",15,MUTED)
	for p: Dictionary in _data.candidates:
		if p.hired: continue
		_divider(v)
		_person(v,p)
		var id := "hire_%d"%p.id
		if _data.blocked[id]:
			paragraph(v,"%s fee   ·   %s"%[money(p.fee),_data.blocked[id]],16,AMBER)
		else:
			var quote: Dictionary = _data.quotes[id]
			var hire := _choice(v,"people_do_"+id,"Hire for "+money(p.fee),"Payroll + rent today   ·   "+money(quote.total))
			hire.accessibility_name = p.name+"   ·   "+hire.accessibility_name

func _headquarters(v: Control, sim: Company, warnings: Array[String]) -> void:
	var current: bool = _data.venue=="hq"
	var hq: Dictionary = _data.hq
	var room: Dictionary = Company.Config.section("office").hq
	var line := _line(v)
	var bg := block(line,Rect2(),Color(room.panel_color))
	bg.custom_minimum_size = Vector2(60,60)
	var logo := TextureRect.new()
	logo.texture = preload("res://hq_logo.gd").company_mark(sim)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.position = Vector2(5,5)
	logo.size = Vector2(50,50)
	bg.add_child(logo)
	_choice(line,"people_logo","Edit logo" if sim.logo else "Draw logo")
	if not current:
		_choice(line,"people_do_hq","Open HQ",money(hq.setup)+" setup",false,not _data.blocked.hq)
	var amount: int = _data.rate if current else int(hq.rent)
	var bonus := "   ·   +%d project point%s per staffed office day"%[hq.points,"" if hq.points==1 else "s"] if hq.points else ""
	paragraph(v,money(amount)+"/day   ·   5 seats"+bonus,15,MINT)
	if not current and _data.blocked.hq:
		if _data.blocked.hq not in warnings:
			paragraph(v,_data.blocked.hq,15,MUTED)
			warnings.append(_data.blocked.hq)
	elif not current:
		paragraph(v,"Opening replaces this city’s lease. Today’s payroll and rent will be "+money(_data.quotes.hq.total)+".",15,MUTED)
	else:
		paragraph(v,"Your company name and logo are on the wall." if room.show_sign else "Your pack hides the HQ sign.",15,MUTED)

func _leave(v: Control, choice: String) -> void:
	paragraph(v,"Leave your headquarters?",22)
	var target := "Remote work" if choice=="policy_remote" else "A different rental"
	paragraph(v,target+" ends your HQ lease. Today’s rent is still due. You keep your logo, but opening another HQ costs "+money(_data.hq.setup)+".",17,MUTED)
	_choice(v,"people_do_"+choice,"Leave headquarters")
	_choice(v,"people_tab_space","Keep headquarters","",false,true)

func _space(v: Control, sim: Company) -> void:
	paragraph(v,"%s    /    %d of %d offices"%[_data.place.to_upper(),sim.offices.open_count(),sim.offices.limit()],15,MINT)
	var perk := sim.workforce.office_perk()
	if perk:
		paragraph(v,perk+" per staffed office day after launch.",16,MUTED)
	paragraph(v,"WORK POLICY    /    "+_data.schedule,15,AMBER)
	var policies := _line(v)
	var warnings: Array[String] = []
	for key: String in POLICY:
		_choice(policies,"people_do_policy_"+key,POLICY[key],"",_data.policy==key)
		var reason: String = _data.blocked["policy_"+key]
		if _data.policy!=key and reason and reason not in warnings:
			warnings.append(reason)
			paragraph(v,reason,15,AMBER)
	paragraph(v,"NEXT OFFICE DAY" if _data.departed else "OFFICE COMMUTE",14,AMBER)
	var rides := _line(v)
	_choice(rides,"people_do_transport_tram","Take the tram","",_data.transport=="tram")
	_choice(rides,"people_do_transport_car","Drive a car","",_data.transport=="car")
	_divider(v)
	paragraph(v,"HEADQUARTERS    /    "+_data.place.to_upper(),15,AMBER)
	_headquarters(v,sim,warnings)
	_divider(v)
	paragraph(v,"COWORKING",15,AMBER)
	if _data.venue=="home":
		var first: Dictionary = _data.brands[0]
		paragraph(v,"Hybrid and in-person teams start at %s for %s per office day. Choosing a space below starts an in-person team."%[first.name,money(first.desks)],16,MUTED)
	else:
		paragraph(v,"Remote frees this office slot and keeps your team. Today’s rent is still due.",16,MUTED)
	paragraph(v,"Desks include you and your team. Private offices bill every day.",15,MUTED)
	for i in _data.brands.size():
		var brand: Dictionary = _data.brands[i]
		_divider(v)
		paragraph(v,brand.name,20)
		var line := _line(v)
		var current: bool = i==_data.brand_index
		var shared := "shared_%d"%i
		var suite := "private_%d"%i
		_choice(line,"people_do_"+shared,"Shared desks",money(brand.desks)+"/office day",current and _data.venue=="shared")
		_choice(line,"people_do_"+suite,"Private office","%s/day · %d seats"%[money(brand.suite),brand.capacity],current and _data.venue=="private")
		for id in [shared,suite]:
			var reason: String = _data.blocked[id]
			if reason and reason not in warnings and not (current and id.begins_with(_data.venue)):
				paragraph(v,reason,15,AMBER)
				warnings.append(reason)

func _release(v: Control, id: int) -> void:
	for p: Dictionary in _data.staff:
		if p.id!=id: continue
		paragraph(v,"End employment with %s?"%p.name,22)
		paragraph(v,"Today’s pay and rent are already committed. Hiring again costs "+money(p.fee)+".",17,MUTED)
		var fire := "fire_%d"%id
		if _data.blocked[fire]:
			paragraph(v,_data.blocked[fire],16,AMBER)
		else:
			_choice(v,"people_do_"+fire,"End employment")
	_choice(v,"people_tab_team","Back to team","",false,true)

extends "res://controls.gd"
## A single page in People. On narrow screens the map stays in view
## while the selected city's details or the event list scroll below it.
const Company := preload("res://company.gd")
const Atlas := preload("res://office_map.gd")
const Portraits := preload("res://candidate_portraits.gd")
const POLICY := {"remote":"Remote","hybrid":"Hybrid","office":"In person"}
var card := Panel.new()
var _phone := false

func _bar(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",7)
	parent.add_child(row)
	return row

func _button(parent: Control, id: String, caption: String, note := "", primary := false, selected := false) -> Button:
	var h := 58 if note else 44
	var b := button(parent,id,Rect2(0,0,120,h),"","",primary)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size.y = h
	b.accessibility_name = caption+" "+note
	if selected:
		b.add_theme_stylebox_override("normal",style(MINT.darkened(.87),5,MINT))
	var color := INK if primary else (MINT if selected else PAPER)
	var text := label(b,caption,Rect2(4,0,112,35 if note else h),15 if _phone else 17,color,false,HORIZONTAL_ALIGNMENT_CENTER)
	text.anchor_right = 1.
	text.offset_right = -4.
	if note:
		var line := label(b,note,Rect2(4,29,112,24),14,INK if primary else MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		line.anchor_right = 1.
		line.offset_right = -4.
	return b

func _rule(v: Control) -> void:
	block(v,Rect2(),LINE).custom_minimum_size.y = 1.

func _face(v: Control, guest: Dictionary) -> void:
	var face := TextureRect.new()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.custom_minimum_size = Vector2(34,34)
	face.texture = Portraits.texture(guest)
	face.accessibility_name = guest.name
	face.mouse_filter = MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://art/avatar.gdshader")
	paint.set_shader_parameter("rim",LINE)
	face.material = paint
	v.add_child(face)

func open(sim: Company, focus: String, tab: String) -> void:
	_phone = size.x<750
	var dim := block(self,Rect2(Vector2.ZERO,size),Color("03070cb3"))
	dim.mouse_filter = MOUSE_FILTER_STOP
	var padding := 12 if _phone else 22
	card.size = (size-Vector2.ONE*(16 if _phone else 36)).min(Vector2(1190,700))
	card.position = ((size-card.size)*.5).round()
	card.set_meta("ui_group","panel")
	card.add_theme_stylebox_override("panel",style(surface("panel","0a1019fc"),8,LINE))
	add_child(card)
	block(card,Rect2(0,0,76,3),AMBER)
	var w := card.size.x-2.*padding
	var nav_width := 166. if _phone else 278.
	var nav := _bar(card)
	nav.position = Vector2(padding+w-nav_width-54,14.)
	nav.size.x = nav_width
	_button(nav,"people_tab_world","Offices","",false,tab=="world")
	_button(nav,"people_tab_events","Events","",false,tab!="world")
	icon_button(card,"back",padding+w-46,13,"close","Back to People")
	label(card,"WORLD" if _phone else "COMPANY MAP",Rect2(padding,9,w-nav_width-60.,52),25 if _phone else 30,PAPER,true)
	var cities := sim.offices.overview(sim)
	var opened := 0
	var chosen: Dictionary
	for city: Dictionary in cities:
		opened += int(city.open)
		if city.id==focus:
			chosen = city
	var n := sim.offices.headcount()
	var info := "%d office%s   ·   %d hired   ·   %s cash"%[opened,"" if opened==1 else "s",n,money(sim.cash)]
	if not _phone:
		info = "%s   /   %s   /   %s payroll + rent today"%[sim.name,info,money(sim.offices.cost(sim.week))]
	label(card,info,Rect2(padding,64,w,26),15,MINT)
	# A compact map and its own set of selectors stay above the fold.
	var body := card.size.y-102.-padding
	var map_width := w if _phone else floorf((w-24.)*.61)
	var map_height := clampf(body*.39,175.,286.) if _phone else body-58.
	var map := Atlas.new()
	map.name = "OfficeMap"
	map.position = Vector2(padding,98.)
	map.size = Vector2(map_width,map_height)
	card.add_child(map)
	map.configure(cities,focus)
	map.selected.connect(func(id: String): command.emit("people_city_"+id))
	var cities_row := _bar(card)
	cities_row.position = Vector2(padding,106.+map_height)
	cities_row.size.x = map_width
	for city: Dictionary in cities:
		var place: String = city.short
		if _phone and place=="San Francisco":
			place = "SF"
		_button(cities_row,"people_city_"+city.id,place,"",false,focus==city.id and tab=="world")
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.position = Vector2(padding,164.+map_height) if _phone else Vector2(padding+map_width+24,98.)
	scroll.size = Vector2(padding+w-scroll.position.x,card.size.y-padding-scroll.position.y)
	card.add_child(scroll)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = scroll.size.x-12.
	v.add_theme_constant_override("separation",10)
	scroll.add_child(v)
	if tab=="world":
		_location(v,sim,chosen)
	elif tab=="events":
		_events(v,sim)
	else:
		_agenda(v,sim,tab.trim_prefix("event_"))

func _location(v: Control, sim: Company, city: Dictionary) -> void:
	var place := "YOU ARE HERE" if city.here else "BRANCH OFFICE" if city.open else "EXPANSION"
	paragraph(v,place+"    /    "+POLICY[city.policy].to_upper(),14,AMBER)
	paragraph(v,city.title,24)
	if city.bonus:
		paragraph(v,"Local candidates get +%d %s skill."%[city.bonus,city.skill],16,MINT)
	if city.venue=="hq":
		paragraph(v,sim.name+"  ·  Headquarters",17,MINT)
	elif city.open:
		paragraph(v,"%s  ·  %s"%[city.brand,"Private office" if city.venue=="private" else "Shared desks"],17)
	if city.open or city.staff or city.payroll or city.rent:
		paragraph(v,"%d/%d hired    ·    %s wages    ·    %s rent today"%[city.staff,city.limit,money(city.payroll),money(city.rent)],16,MUTED)
	if not city.open:
		paragraph(v,"%s reserves a desk for you and each local hire. Other offices stay open."%city.space,16,MUTED)
		if city.blocked:
			paragraph(v,city.blocked,15,AMBER)
		else:
			_button(v,"people_do_open_"+city.id,"Open office",money(city.price)+" per office day",true)
	if sim.can_visit() or city.here:
		if city.open or city.here or city.staff:
			var actions := _bar(v)
			_button(actions,"people_visit_"+city.id,"Team" if city.here else "Visit")
			if city.staff<city.limit:
				_button(actions,"people_recruit_"+city.id,"Hire here" if city.here else "Visit & hire","",city.open)
		else:
			_button(v,"people_visit_"+city.id,"Visit without renting")
	else:
		paragraph(v,"Finish your meeting or event before traveling.",16,AMBER)
	if city.guests:
		_rule(v)
		for guest: Dictionary in city.guests:
			var line := _bar(v)
			_face(line,guest)
			var title := paragraph(line,guest.name+"   ·   "+guest.role,16)
			title.size_flags_horizontal = SIZE_EXPAND_FILL
	if sim.gatherings._milestone(sim) and sim.offices.headcount()>0:
		_button(v,"people_tab_events","Plan a celebration",sim.gatherings._milestone(sim))

func _events(v: Control, sim: Company) -> void:
	paragraph(v,"Bring everyone together",23)
	if sim.gatherings.news:
		paragraph(v,sim.gatherings.news,16,MINT)
	elif sim.gatherings.remaining:
		paragraph(v,sim.gatherings.benefit(),16,MINT)
	for kind in Company.Gatherings.KINDS:
		var offer := sim.gatherings.offer(sim,kind)
		var details := "%s    ·    %dh    ·    %s"%[offer.occasion,offer.hours,money(offer.cost) if offer.cost else "Free"]
		_rule(v)
		var b := _button(v,"people_event_"+kind,offer.title,details,false,not offer.blocked)
		if offer.blocked:
			b.disabled = true
			b.modulate.a = .72
			paragraph(v,offer.blocked,15,MUTED)
	paragraph(v,"Choose an event, then pick a goal. Everyone joins from across the company.",15,MUTED)

func _agenda(v: Control, sim: Company, kind: String) -> void:
	var item := sim.gatherings.offer(sim,kind)
	paragraph(v,item.occasion.to_upper(),14,AMBER)
	paragraph(v,item.title,25)
	paragraph(v,"%d attending including you   ·   %dh   ·   %s total"%[sim.offices.headcount()+1,item.hours,money(item.cost)],17)
	var text: String = {"allhands":"Connect the teams by video.","bar":"Celebrate at the rooftop bar in "+sim.workforce.rules.regions[sim.offices.city].short+".","hawaii":"Bring the whole team to the beach in "+Company.Config.section("office").flight.retreat.short+"."}[kind]
	paragraph(v,text+" Choose a focus to start now. You pay when you book.",16,MUTED)
	_rule(v)
	for agenda in Company.Gatherings.AGENDAS:
		var reason := sim.gatherings.reason(sim,item,agenda)
		var title := "Plan the next launch" if agenda=="launch" else "Keep customers coming back"
		var benefit := "+%d project points"%item.points if agenda=="launch" else "+%d pp D7 retention for %d day%s"%[item.retention,item.days,"s" if item.days!=1 else ""]
		var button_id: String = "people_do_event_"+kind+"_"+agenda
		var b := _button(v,button_id,title,reason if reason else benefit,false,not reason)
		if reason:
			b.disabled = true
			b.modulate.a = .70
	_button(v,"people_tab_events","Back to events")

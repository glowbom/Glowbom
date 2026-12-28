extends RefCounted
## The dock suggests a move. Only Company can quote or start it.
const Company := preload("res://company.gd")
const Config := preload("res://custom_config.gd")
const DayHUD := preload("res://day_hud.gd")
const MENUS := ["tasks","goals","opportunity","project","company","crew","funding_menu","view_tools"]
const ICONS := {"build":"pen","pitch":"growth","scale":"expand","work":"work"}

static func focused(settings: Dictionary) -> bool:
	match settings.get("hud","auto"):
		"expanded": return false
		"focused": return true
	# Old ZIPs can target individual buttons on the expanded rails. Keep
	# their controls and geometry when the author hasn't chosen a layout.
	var original := Config.defaults("ui")
	return settings.bar.items.is_empty() and settings.bar.mode=="cards" and settings.bar.width==100 \
		and settings.bar.align=="center" and settings.pause_order==original.pause_order \
		and not settings.buttons and not settings.rules.any(func(r): return r.get("screen","studio") in ["studio","pause"])

static func recommend(sim: Company, plans: Array) -> Dictionary:
	if not plans:
		return {}
	var draw: Dictionary = plans[0]
	var growth: Dictionary = plans[1]
	var expand: Dictionary = plans[2]
	var contract: Dictionary = plans[3]
	var next := draw
	if sim.product and not sim.drafts:
		if not growth.disabled:
			next = growth
			# An on-demand customer can cost more than reserving an entire batch.
			if growth.net<0 and not expand.disabled and expand.net>growth.net \
					and sim._next_capacity(sim.product)>=sim.customers+growth.added:
				next = expand
		elif sim.customers>=sim.capacity and not expand.disabled:
			next = expand
	var spend := sim._launch_cost(sim.points) if next==draw else maxi(0,-next.net)
	if spend>0 and spend>=sim.cash:
		if not contract.disabled:
			return contract
		return draw
	return next

static func _tile(ui, id: String, box: Rect2, title: String, glyph: String, note := "", primary := false) -> Button:
	var b: Button = ui.button(ui,id,box,"","",primary)
	b.set_meta("ui_group","bar")
	b.accessibility_name = title+(". "+note if note else "")
	b.tooltip_text = b.accessibility_name
	var small := box.size.x<148
	var fg: Color = ui.INK if primary else ui.PAPER
	var w := box.size.x
	var h := box.size.y
	var x := 44. if w>=155. else 6.
	# On a phone, spend the icon's width on the actual quote if needed.
	if primary and (ui.FACE.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>w-50. \
			or ui.FACE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>w-50.):
		x = 6.
	var stacked := small and not primary
	if stacked:
		ui.icon(b,glyph,Vector2(w*.5,18),19,fg)
	elif x>6:
		ui.icon(b,glyph,Vector2(23,h*.5),22,fg)
	var align := HORIZONTAL_ALIGNMENT_CENTER if x==6 else HORIZONTAL_ALIGNMENT_LEFT
	var px := 15 if stacked else (18 if small else 20)
	var text_width := w-x-6.
	while px>13 and ui.FACE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>text_width:
		px -= 1
	var y := 28. if stacked else (5. if note else 0.)
	ui.label(b,title,Rect2(x,y,text_width,28 if note or stacked else h),px,fg,false,align)
	if note and not stacked:
		ui.label(b,note,Rect2(x,31,text_width,h-35),14,fg if primary else ui.MUTED,false,align)
	return b

# The founder keeps these accounts on a pivot or exit. The company’s
# customer count and the clock’s estimate of new trials are independent.
static func followers(ui, sim: Company, box: Rect2) -> void:
	var audience := sim.publicity.info(sim.career.day)
	var total: int = audience.total_followers
	var count: String = ui.number(total)
	var caption := "All followers" if audience.company_followers else "Followers"
	var b: Button = ui.button(ui,"followers",box)
	b.set_meta("ui_action","audience")
	b.set_meta("ui_group","header")
	b.accessibility_name = "%s followers   /   You %s   ·   Company %s"%[count,ui.number(audience.founder_followers),ui.number(audience.company_followers)]
	b.tooltip_text = b.accessibility_name
	var compact := box.size.y<=46.
	var left := 38 if compact else 44
	var w := box.size.x-left-5.
	var h := box.size.y
	ui.icon(b,"talk",Vector2(left*.5,h*.5),19 if compact else 22,ui.MINT)
	ui.label(b,caption,Rect2(left,1,w,h*.45),13 if compact else 14,ui.PAPER)
	var pixels := 18 if compact else 22
	while pixels>14 and ui.FACE.get_string_size(count,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>w:
		pixels -= 1
	ui.label(b,count,Rect2(left,h*.42,w,h*.55),pixels,ui.MINT)

static func _header(ui, sim: Company, pad: float, mobile: bool) -> void:
	var h := 50. if mobile else 56.
	var cw := 184. if mobile else 340.
	var end: float = ui.size.x-pad-46.
	var tx := end-cw-(6 if mobile else 10)
	var w := minf(tx-pad-6.,168. if mobile else 285.)
	var b: Button = ui.button(ui,"company",Rect2(pad,pad,w,h))
	b.set_meta("ui_group","header")
	b.accessibility_name = "Company finances and funding. "+sim.name+" · "+ui.money(sim.cash)
	b.tooltip_text = "Company   /   Freelance, funding, audience and career"
	var cash: String = ui.money(sim.cash)
	if mobile and cash.length()>9:
		cash = "$"+ui._short(sim.cash)
	var left := 10 if mobile else 16
	ui.label(b,"Company" if mobile else sim.name,Rect2(left,3,w-32 if mobile else 130,20),14,ui.PAPER)
	ui.label(b,cash,Rect2(left,21,w-21 if mobile else 136,h-23),19 if mobile or cash.length()>10 else 23,ui.MINT if sim.cash+sim.daily_net>0 else ui.DANGER)
	if not mobile:
		ui.label(b,"Company",Rect2(w-142,3 if sim.product else 0,109,21 if sim.product else h),16,ui.PAPER,false,HORIZONTAL_ALIGNMENT_RIGHT)
		if sim.product:
			var right: String = ui._short(sim.customers)+" "+sim.unit(sim.customers)
			ui.label(b,right,Rect2(w-137,25,125,25),15,ui.MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	ui.icon(b,"more",Vector2(w-17,h*.5),14,ui.PAPER)
	var room := tx-2.*pad-w-2.
	if room>=130:
		followers(ui,sim,Rect2(pad+w+10.,pad,minf(166.,room),h))
	else:
		followers(ui,sim,Rect2(pad,pad+h+8.,minf(150.,maxf(124.,w)),44.))
	var menu: Button = ui.icon_button(ui,"pause",end,pad+(h-46.)*.5,"menu","Game menu and camera (Esc)")
	menu.set_meta("ui_group","header")
	ui.day_hud = DayHUD.new()
	ui.day_hud.size = Vector2(cw,h)
	ui.day_hud.position = Vector2(tx,pad)
	ui.add_child(ui.day_hud)
	ui.day_hud.set_meta("ui_group","clock")
	ui.day_hud.command.connect(ui.command.emit)
	ui.day_hud.open(sim,mobile,sim.work_info(),true)

static func render(ui, sim: Company, saved: bool, meal: String, animate: bool) -> void:
	var mobile: bool = ui.size.x<750
	var pad := 10. if mobile else 22.
	var frame: float = ui.size.x-2*pad
	_header(ui,sim,pad,mobile)
	var gap := 8. if mobile else 12.
	var h := 60. if mobile else 66.
	var w := minf(frame,660.)
	var side := minf(174.,floorf(w*.25))
	var x: float = (ui.size.x-w)*.5
	var y: float = ui.size.y-pad-h
	var leg := sim.journey()
	if sim.task:
		ui.day_hud.show_task(ui,pad)
		var progress: Control = ui.get_node("TaskProgress")
		y = progress.position.y
		if leg.get("scene")=="allhands":
			var top := pad+115.
			ui.video_wall(sim,animate,Rect2(pad,top,frame,maxf(1.,y-top-10)))
		if not saved:
			ui.label(ui,"Progress is temporary",Rect2(pad,y-33,frame,29),15,ui.DANGER,false,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var chapter: String = Company.Startups.card(sim.track).short
	var team := sim.jobs.size()-sim.jobs.count("vacant")
	var hired := sim.offices.headcount()
	var roster := "%d AI  ·  %d human%s"%[team,hired,"" if hired==1 else "s"] if hired else "%d AI agent%s"%[team,"" if team==1 else "s"]
	_tile(ui,"project",Rect2(x,y,side,h),"Project","history","" if mobile else chapter)
	var note := "Sketch · Freelance · Post" if not sim.product else "Sketch · Grow · Expand"
	var middle := w-2.*(side+gap)
	if middle<180.:
		note = "Build or earn" if not sim.product else "Build or grow"
	_tile(ui,"tasks",Rect2(x+side+gap,y,middle,h),"Choose task","tasks",note,true)
	_tile(ui,"crew",Rect2(x+w-side,y,side,h),"Team","team","" if mobile else roster)
	if not saved:
		ui.label(ui,"Progress is temporary",Rect2(pad,y-96,frame,28),15,ui.DANGER,false,HORIZONTAL_ALIGNMENT_CENTER)
	if not ui.skin.ui.bar.show_hint:
		return
	if leg.get("key")=="wake":
		ui._departure(sim.founder,leg.hint,Rect2(x,y-66,w,58),mobile)
		return
	var lead: String = ""
	if leg:
		lead = leg.hint
		if leg.key=="terrace" and meal:
			lead += "    /    "+meal
	elif sim.clock.activity=="lunch":
		lead = meal
	elif sim.clock.activity=="exercise":
		lead = "Workout   ·   +%d focus"%sim.clock.schedule.focus
	else:
		_objective(ui,sim,x,y,w,mobile,animate)
		return
	if not lead:
		return
	var hint: Label = ui.label(ui,lead,Rect2(x,y-61,w,52),16 if mobile else 18,ui.PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	hint.set_meta("ui_group","hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_shadow_color",Color.BLACK)
	hint.add_theme_constant_override("shadow_outline_size",4)
	hint.add_theme_constant_override("shadow_offset_y",1)

# Use the existing hint space. A story and the normal goal never stack.
static func _objective(ui,sim: Company,x: float,y: float,w: float,mobile: bool,animate: bool) -> void:
	var deal := sim.journal.active(sim)
	var command := "opportunity" if deal else "goals"
	var tag := "Goals"
	var blurb := ""
	var tint: Color = ui.AMBER
	if deal:
		tag = {"offer":"New offer","active":"Mission","won":"Won","missed":"Missed"}[deal.state]
		blurb = deal.title
		match deal.state:
			"won":
				tint = ui.MINT
				blurb = "Collect "+ui.money(deal.prize)+"  ·  "+deal.title
			"missed": tint = ui.DANGER
			_: blurb = "%dd  ·  %s"%[deal.left,deal.title]
	else:
		var goal: Dictionary = Company.Journal.Goals.info(sim,sim.journal.path).next
		if not goal: return
		blurb = goal.title
		if not sim.product and not sim.journal.path and goal.id=="launch":
			blurb = "Pick your path" if mobile else "Stay solo, build with AI or hire people"
		elif goal.id in ["customers","agent","pair"] and goal.target>1:
			blurb += "   %s/%s"%[ui._short(goal.progress),ui._short(goal.target)]
	var width := minf(w,500.)
	var b: Button = ui.button(ui,command,Rect2(x+(w-width)*.5,y-54,width,44))
	b.set_meta("ui_group","hint")
	b.accessibility_name = tag+". "+blurb
	b.tooltip_text = b.accessibility_name
	var offset: float = 18.+ui.FACE.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	ui.label(b,tag,Rect2(13,0,offset-7,44),15,tint)
	ui.label(b,blurb,Rect2(offset+7,0,width-offset-38,44),15,ui.PAPER)
	ui.icon(b,"next",Vector2(width-18,22),15,tint)
	if deal and deal.state in ["won","missed"] and animate and b.is_inside_tree():
		b.modulate.a = .3
		b.create_tween().tween_property(b,"modulate:a",1.,.38)

# Give returning players a fast path to details. Each row is an existing
# command, so previews, consent, fees, time and save behaviour all stay shared.
static func _metrics(ui, v: Control, sim: Company) -> void:
	var data := sim.metrics()
	var w := minf(ui.size.x-92.,389.)
	var b: Button = ui.button(v,"metrics",Rect2(0,0,w,88))
	b.custom_minimum_size.y = 88.
	ui.label(b,"Product metrics",Rect2(12,3,w-40,23),15,ui.PAPER)
	ui.icon(b,"next",Vector2(w-14,15),15,ui.MUTED)
	var keys := ["activation","conversion","retention","nrr"]
	var titles := ["Activated","Paid","Returned","Rev. kept"]
	var names := ["Activation","Trial to paid","Day 7 return","Revenue kept"]
	b.accessibility_name = "Product metrics"
	for i in 4:
		var span := w/4.
		var n := int(data[keys[i]])
		var percent := "%d%%"%n if n>=0 else "—"
		ui.label(b,percent,Rect2(i*span,27,span,29),20,ui.MINT if n>=0 else ui.MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		ui.label(b,titles[i],Rect2(i*span,54,span,24),13,ui.MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		b.accessibility_name += ". "+names[i]+" "+(percent if n>=0 else "pending")
	b.tooltip_text = b.accessibility_name

static func _project(ui, v: Control, sim: Company) -> void:
	var stage := "First sketch" if not sim.product else "v%d"%sim.product
	ui.paragraph(v,"%s   /   %s"%[Company.Startups.TITLES[sim.track],stage],17,ui.AMBER)
	if sim.product:
		ui.paragraph(v,"%s %s   ·   %s / day"%[ui.number(sim.customers),sim.unit(sim.customers),ui.money(sim.recurring)],17)
		_metrics(ui,v,sim)
	else:
		ui.paragraph(v,sim.ideas[sim.track] if sim.ideas[sim.track] else Company.Startups.PITCHES[sim.track],17)
	if sim.week==1:
		var hint := Company.Journal.debut_hint(sim.track)
		if hint: ui.paragraph(v,hint,16,ui.MINT)
	if sim.task:
		ui.paragraph(v,sim.task_title()+" in progress",16,ui.MINT)
	else:
		var plans := sim.offers()
		var next := recommend(sim,plans)
		var draw := "Resume sketch" if sim.drafts else "Sketch v%d"%(sim.product+1)
		if sim.points:
			draw += "   ·   Save "+ui.money(sim.savings())
		ui.row(v,"build",draw,"pen",next.id=="build")
		if sim.product:
			for i in [1,2]:
				var plan: Dictionary = plans[i]
				if plan.disabled: continue
				var extra: String = ui.money(-plan.net) if plan.net<0 else plan.effect
				ui.row(v,plan.id,plan.title+"   ·   "+extra,ICONS[plan.id],plan.id==next.id)
			if sim.customers>=sim._market(sim.product):
				ui.paragraph(v,"This release has reached its market. Sketch the next version to grow.",16,ui.MUTED)
			elif sim.customers<sim.expansion_target() and sim.capacity<sim._market(sim.product):
				ui.paragraph(v,"%s / %s %s to unlock %s."%[ui.number(sim.customers),ui.number(sim.expansion_target()),sim.unit(),sim.scale_title()],16,ui.MUTED)
			elif not plans[2].disabled:
				ui.paragraph(v,"%s   ·   %s of %s in use"%[sim.capacity_label(),ui.number(sim.customers),ui.number(sim.capacity)],15,ui.MUTED)
		if not sim.product:
			ui.paragraph(v,"Test the sketch for free. A release costs "+ui.money(sim._launch_cost(sim.points))+".",16,ui.MUTED)
			ui.row(v,"metrics","Product metrics","history")
	ui.row(v,"goals","Goals & stories","guide")
	if sim.published:
		ui.row(v,"live","Try live product","play")
	if not sim.task:
		ui.row(v,"ideas","Ideas & pivot","guide")

static func menu(ui, sim: Company, page: String, saved: bool, animate := false) -> void:
	if page=="tasks":
		preload("res://task_picker.gd").open(ui,sim)
		return
	if page=="goals":
		preload("res://goals_view.gd").menu(ui,sim)
		return
	if page=="opportunity":
		preload("res://opportunity_view.gd").menu(ui,sim,animate)
		return
	if page=="view_tools":
		# Keep the view clear while checking a lens or the zoom level.
		var y: float = (ui.size.y-276.)*.5
		for i in 5:
			var id: String = ["back","camera","reset","zoom_in","zoom_out"][i]
			var glyph: String = ["close","camera","reset","new","time"][i]
			var tip: String = ["Done","Change camera","Reset camera","Zoom in","Zoom out"][i]
			ui.icon_button(ui,id,16,y+i*56,glyph,tip)
		return
	var heading: String = {"project":"Project","crew":"Team","company":"Company","pause":"Game menu","funding_menu":"Funding"}[page]
	var rows := []
	var summary := ""
	match page:
		"crew":
			rows = [["agents","AI agents","desk"],["people","People & hiring","team"],["workspace","Workspace","work"],["world","Offices & events","pin"]]
			summary = "%d agents   ·   %d people   ·   %d/%d offices"%[sim.jobs.size()-sim.jobs.count("vacant"),sim.offices.headcount(),sim.offices.open_count(),sim.offices.limit()]
			if sim.meeting:
				rows.append(["meeting","Replay last meeting","talk"])
		"company":
			summary = "%s cash   ·   %s value"%[ui.money(sim.cash),ui.money(sim.valuation)]
			if sim.task:
				rows = [["project","Project","history"],["crew","Team","team"]]
			else:
				var job: Dictionary = sim.offers()[3]
				if not job.disabled:
					rows.append(["work","Freelance   ·   "+ui.money(job.net),"work"])
				if Config.section("gameplay").activities:
					rows.append(["activities","Other activities","play"])
			rows.append_array([["funding_menu","Funding & accelerators","growth"],["audience","Audience & events","talk"],["career","Career & exits","desk"],["log","Company log","history"]])
		"funding_menu":
			rows = [["investors","Investors","work"],["programs","Accelerators","growth"]]
			if not sim.task:
				rows.append(["requests","Investor requests","guide"])
		"pause":
			if sim.can_visit() and sim.journey().get("scene","home")=="home":
				rows.append(["walk","Walk around","walk"])
			rows.append_array([["view_tools","Camera & zoom","camera"],["toggle_hud","Hide controls","eye"],["locations","Travel","pin"],["guide","How to play","guide"],["settings","Settings","settings"],["customize","Customize","pen"],["home","Main menu" if saved else "Leave without saving","back"]])
	var height := 100.+62.*rows.size()+(44. if summary else 0.)
	if page=="project":
		height = 640. if sim.product else 490.
		if sim.week==1 and Company.Journal.debut(sim.track):
			height += 92.
	var v: VBoxContainer = ui.panel_frame(heading,height)
	if summary:
		ui.paragraph(v,summary,18,ui.MINT)
	if page=="project":
		_project(ui,v,sim)
	for item in rows:
		ui.row(v,item[0],item[1],item[2])
	# Tab starts inside the open menu even when the player used a shortcut.
	if ui.is_inside_tree() and DisplayServer.get_name()!="headless":
		var first := v.find_children("*","Button",true,false)
		if first and first[0].is_visible_in_tree():
			first[0].grab_focus()

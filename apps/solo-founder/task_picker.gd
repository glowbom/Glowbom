extends RefCounted
## Read the existing quotes while time is paused. Opening a row is always a
## preview, a sketchbook or the channel picker. The original action settles it.
const Company := preload("res://company.gd")

static func _row(ui, v: VBoxContainer, id: String, title: String, detail: String,
		glyph: String, duration := "", blocked := "") -> void:
	var enabled := blocked.is_empty()
	var note := detail if enabled else blocked
	var b: Button = ui.button(v,id,Rect2())
	b.custom_minimum_size.y = 62.
	b.disabled = not enabled
	b.accessibility_name = title+". "+note+(". "+duration if duration else "")
	b.tooltip_text = b.accessibility_name
	if not enabled:
		b.add_theme_stylebox_override("disabled",ui.style(ui.INK,4,ui.LINE))
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var tint: Color = ui.MINT if enabled else ui.MUTED
	ui.icon(b,glyph,Vector2(23,31),21,tint)
	var caption: Label = ui.label(b,title,Rect2(44,5,0,26),18,ui.PAPER if enabled else ui.MUTED)
	caption.anchor_right = 1.
	caption.offset_right = -64 if duration else -16
	var info: Label = ui.label(b,note,Rect2(44,31,0,24),15,ui.MUTED if enabled else ui.AMBER)
	info.anchor_right = 1.
	info.offset_right = -12
	if duration:
		var time: Label = ui.label(b,duration,Rect2(-67,5,55,26),16,tint,false,HORIZONTAL_ALIGNMENT_RIGHT)
		time.anchor_left = 1.
		time.anchor_right = 1.
		time.offset_left = -67.
		time.offset_right = -12.

static func _market(ui, v: VBoxContainer, sim: Company, plans: Array) -> void:
	for i in [1,2]:
		var plan: Dictionary = plans[i]
		var detail: String = plan.effect
		var blocked := ""
		if plan.disabled:
			blocked = plan.effect
			if not sim.product:
				blocked = "Unlocks after launch"
			elif plan.effect=="At capacity":
				blocked = "At capacity · "+sim.scale_title()
			elif plan.effect=="Tomorrow":
				blocked = "Too late today"
		elif plan.id=="scale":
			detail = "−"+ui.money(-plan.net)+" · "+detail
		_row(ui,v,plan.id,plan.title,detail,"growth" if i==1 else "expand","%dh"%sim.clock.hours(plan.id),blocked)

static func open(ui, sim: Company) -> void:
	var plans := sim.offers()
	if not plans: return
	var launch := sim.appearances.release_kind(sim)
	var cohort := sim.program_info() if sim.accelerator.busy else {}
	var in_batch: bool = cohort.get("state","") in ["offer","active"]
	var extras: bool = not Company.Config.section("gameplay").activities.is_empty()
	var late := sim.clock.phase==5 and sim.clock.schedule_error("build") and not plans.slice(1).any(func(p): return not p.disabled)
	var h := 558.+70.*(int(in_batch)+int(extras)+int(not launch.is_empty())+int(late))
	var v: VBoxContainer = ui.panel_frame("Choose task",h)
	v.add_theme_constant_override("separation",8)
	var hours := sim.clock.hours_left()
	ui.paragraph(v,"Day %02d   ·   %s cash   ·   %dh left"%[sim.week,ui.money(sim.cash),hours],15,ui.AMBER)
	if in_batch:
		var title := "Review admission" if cohort.state=="offer" else ("Present at Demo Day" if cohort.can_demo else "Prepare for Demo Day")
		var due := "Due tonight" if cohort.days==1 else "%dd left"%cohort.days
		_row(ui,v,"programs",title,due+" · "+cohort.current.name,"guide")
	if late:
		_row(ui,v,"skip_time","End day","Review bills and overnight work","next")
	var title := "Resume sketch" if sim.drafts else "Sketch v%d"%(sim.product+1)
	var cost: String = ui.money(sim._launch_cost(sim.points))
	var shipping := "Draw free · "+cost+" to launch"
	if sim.clock.schedule_error("build"): shipping = "Draw now · Launch tomorrow"
	_row(ui,v,"build",title,shipping,"pen","%dh"%sim.clock.hours("build"))
	if sim.product: _market(ui,v,sim,plans)
	var job: Dictionary = plans[3]
	_row(ui,v,"work",job.title,job.effect,"work","%dh"%sim.clock.hours("work"),"Too late today" if job.disabled else "")
	if launch:
		_row(ui,v,"compose_"+launch,"Announce v%d"%sim.product,"Pick launch channels","build","",sim.appearances.reason(sim,launch))
	var founder := sim.appearances.reason(sim,"post").is_empty()
	var company := sim.appearances.reason(sim,"post","company").is_empty()
	var hint := "Choose your account and channels" if founder and company else ("Post as founder" if founder else "Post as company")
	_row(ui,v,"compose_post","Post on social",hint,"talk","","" if founder or company else "Already posted today")
	_row(ui,v,"audience","Podcasts & events","Be a guest or host an event","sound")
	if extras:
		_row(ui,v,"activities","More activities","See hours and rewards","tasks")
	if not sim.product: _market(ui,v,sim,plans)

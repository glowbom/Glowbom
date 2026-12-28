extends RefCounted
## Audience lives in the career panel, including the period between companies.
const Config := preload("res://custom_config.gd")
const Controls := preload("res://controls.gd")
const GLYPHS := {"hunt":"new","forum":"talk","short":"pen","work":"work","photo":"camera"}

static func fill(body: Control, sim, width: float, target: Signal) -> void:
	var ui := target.get_object() as Controls
	var day: int = sim.career.day
	var stats: Dictionary = sim.publicity.info(day)
	var career: Dictionary = sim.career_info()
	var kinds: Dictionary = Config.section("publicity").kinds
	var live: bool = sim.status=="playing"
	var profiles := HBoxContainer.new()
	profiles.add_theme_constant_override("separation",12)
	body.add_child(profiles)
	_profile(ui,profiles,"Founder",sim.founder,stats.founder_followers)
	if live:
		_profile(ui,profiles,"Company",sim.name,stats.company_followers)
	var note := "Your personal followers stay with you between companies."
	if stats.pending:
		note = sim.appearances.counted(stats.pending,"trial")+" tonight. Check product metrics after sleep."
	if career.leads:
		note += " "+sim.appearances.counted(career.leads,"introduction")+(" available." if career.exits else " after your first exit.")
	ui.paragraph(body,note,16,ui.MUTED)
	var highlight := true
	if live:
		var program: Dictionary = sim.program_info()
		var milestone := "acceptance" if program.state=="active" else "demo_day"
		if program.state in ["active","graduated"] and not sim.appearances.milestones.has(milestone):
			var title := "Share your acceptance" if milestone=="acceptance" else "Share your Demo Day launch"
			_option(ui,body,width,sim,milestone,title,program.current.name,"camera",true)
			highlight = false
	var launch: String = sim.appearances.release_kind(sim)
	if launch:
		_option(ui,body,width,sim,launch,"Announce v%d"%sim.product,"Choose launch channels","build",highlight)
		highlight = false
	var source_post: Dictionary = sim.appearances.repost_source(sim)
	if source_post:
		var original: String = kinds[source_post.kind].name+"   ·   "+_networks(source_post)
		_option(ui,body,width,sim,"repost","Repost as founder",original,"next",highlight)
		highlight = false
	var personal: String = sim.appearances.reason(sim,"post")
	var company: String = sim.appearances.reason(sim,"post","company")
	var posted := "One per account each day" if live else "One personal post each day"
	if live and personal.is_empty()!=company.is_empty():
		posted = "Company post available today" if personal else "Founder post available today"
	_option(ui,body,width,sim,"post",kinds.post.name,posted,"pen",highlight)
	ui.paragraph(body,"APPEARANCES    /    ONE PER DAY",14,ui.AMBER)
	var balance: int = sim.cash if sim.status=="playing" else career.wealth
	var source := "company" if sim.status=="playing" else "personal"
	ui.paragraph(body,ui.money(balance)+" "+source+" cash available",15,ui.MUTED)
	var events: Dictionary = Config.section("appearances").events
	for id in sim.Appearances.EVENTS:
		var event: Dictionary = events[id]
		var price := ui.money(event.cost) if event.cost else "Free"
		_option(ui,body,width,sim,id,event.invite,price+"   ·   "+event.title,
			{"podcast":"sound","salon":"team","hackathon":"build"}[id])
	var latest: Dictionary = sim.appearances.last
	if latest:
		ui.paragraph(body,"%s   ·   %s   ·   +%s"%[latest.title,sim.appearances.counted(latest.attending,"listener" if latest.kind=="podcast" else "guest"),
			sim.appearances.counted(latest.leads,"introduction")],16,ui.MINT)
	ui.paragraph(body,"FOLLOWERS BY CHANNEL",14,ui.AMBER)
	var brand: Dictionary = sim.publicity.info(day,"company")
	for i in stats.channels.size():
		var channel: Dictionary = stats.channels[i]
		var detail := _channel_stats(ui,"Founder",channel)
		if live:
			detail += "\n"+_channel_stats(ui,"Company",brand.channels[i])
		var b := _card(ui,body,width,"compose_"+channel.id,channel.name,detail,GLYPHS[channel.id],false)
		b.disabled = not personal.is_empty() and not company.is_empty()
		b.tooltip_text = channel.tip
	if stats.recent:
		ui.paragraph(body,"RECENT POSTS",14,ui.AMBER)
	for post in stats.recent:
		var title: String = kinds[post.kind].name
		var subject: String = post.subject.trim_suffix(" · "+title)
		ui.paragraph(body,"DAY %02d    /    %s    /    %s"%[post.day,post.account.to_upper(),title.to_upper()],14,ui.AMBER)
		ui.paragraph(body,subject+("   ·   Reposted by founder" if post.get("shared",false) else ""),17)
		if post.get("text",""):
			ui.paragraph(body,post.text,15)
		ui.paragraph(body,_networks(post)+"\n%s   ·   +%s   ·   %s"%[sim.appearances.counted(post.views,"view"),
			sim.appearances.counted(post.gained,"follower"),sim.appearances.counted(post.trials,"trial")],15,ui.MUTED)
		ui.paragraph(body,post.message,15,ui.MINT if post.repost else ui.MUTED)

static func _channel_stats(ui: Controls, role: String, channel: Dictionary) -> String:
	return "%s %s   ·   Skill %d   ·   %d-day streak"%[role,ui.number(channel.followers),channel.practice,channel.streak]

static func _networks(post: Dictionary) -> String:
	var names := PackedStringArray()
	for outlet in post.rows:
		names.append(outlet.name)
	return "  ·  ".join(names)

static func _profile(ui: Controls, parent: Control, role: String, author: String, count: int) -> void:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(col)
	ui.label(col,role.to_upper()+"   /   "+author,Rect2(),14,ui.AMBER)
	ui.paragraph(col,ui.number(count)+(" follower" if count==1 else " followers"),20,ui.MINT)

static func _option(ui: Controls, body: Control, width: float, sim, id: String, title: String,
		detail: String, glyph: String, primary := false) -> void:
	var reason: String = sim.appearances.reason(sim,id)
	if id=="post" and reason and not sim.appearances.reason(sim,id,"company"):
		reason = ""
	var b := _card(ui,body,width,"compose_"+id,title,reason if reason else detail,glyph,primary and not reason)
	b.disabled = not reason.is_empty()
	if reason:
		b.tooltip_text = reason
		b.add_theme_stylebox_override("disabled",ui.style(ui.INK,4,ui.LINE))

static func _card(ui: Controls, parent: Control, width: float, id: String, title: String,
		detail: String, glyph: String, primary: bool) -> Button:
	var b := ui.button(parent,id,Rect2(0,0,width-8,62),"","",primary)
	b.accessibility_name = title+"   "+detail
	ui.icon(b,glyph,Vector2(23,30),20,ui.INK if primary else ui.MINT)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(44,8)
	box.size.x = width-65.
	box.add_theme_constant_override("separation",2)
	b.add_child(box)
	ui.paragraph(box,title,17,ui.INK if primary else ui.PAPER)
	ui.paragraph(box,detail,14,ui.INK if primary else ui.MUTED)
	b.custom_minimum_size.y = 62
	box.resized.connect(func(): b.custom_minimum_size.y = maxf(62.,box.size.y+16.))
	return b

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
	var follow := " follower" if stats.followers==1 else " followers"
	ui.paragraph(body,ui.number(stats.followers)+follow+"   /   %d "%career.leads+("introduction" if career.leads==1 else "introductions"),22,ui.MINT)
	var note := "Your audience follows you to your next company."
	if stats.pending:
		note = "%d social trials join tonight. Check Product metrics after sleep."%stats.pending
	elif career.leads:
		note = "Introductions bring new pitches when you pass or invest." if career.exits else "Introductions wait for you after your first exit."
	ui.paragraph(body,note,16,ui.MUTED)
	var launch: String = sim.appearances.release_kind(sim)
	if launch:
		_option(ui,body,width,sim,launch,"Announce v%d"%sim.product,"Choose launch channels","build",true)
	_option(ui,body,width,sim,"post",kinds.post.name,"Choose a format and up to three channels","pen",not launch)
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
	ui.paragraph(body,"YOUR ACCOUNTS",14,ui.AMBER)
	for channel in stats.channels:
		var detail := "%d %s    ·    %d skill    ·    %d streak"%[channel.followers,"follower" if channel.followers==1 else "followers",channel.practice,channel.streak]
		var b := _card(ui,body,width,"compose_"+channel.id,channel.name,detail,GLYPHS[channel.id],false)
		b.disabled = not sim.appearances.reason(sim,"post").is_empty()
		b.tooltip_text = channel.tip
	if stats.recent:
		ui.paragraph(body,"RECENT POSTS",14,ui.AMBER)
	for post in stats.recent:
		var names := PackedStringArray()
		for outlet in post.rows:
			names.append(outlet.name)
		ui.paragraph(body,"Day %d   /   %s   /   %s"%[post.day,post.subject,kinds[post.kind].name],17)
		if post.get("text",""):
			ui.paragraph(body,post.text,15)
		ui.paragraph(body,"  ·  ".join(names)+"\n%s views   ·   +%s   ·   %s"%[ui.number(post.views),
			sim.appearances.counted(post.gained,"follower"),sim.appearances.counted(post.trials,"trial")],15,ui.MUTED)
		ui.paragraph(body,post.message,15,ui.MINT if post.repost else ui.MUTED)

static func _option(ui: Controls, body: Control, width: float, sim, id: String, title: String,
		detail: String, glyph: String, primary := false) -> void:
	var reason: String = sim.appearances.reason(sim,id)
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

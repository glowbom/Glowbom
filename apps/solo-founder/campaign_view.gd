extends "res://controls.gd"
## A draft belongs to one account. The founder can quote a company post once.
## The parent owns the transaction and can show a cutscene before the recap.
const Config := preload("res://custom_config.gd")
const Public := preload("res://public_view.gd")
signal submit
signal closed
var kind := ""
var account := "founder"
var channels := []
var angle := ""
var report := {}
var _sim
var _stats: Dictionary
var _event: Dictionary
var _source: Dictionary
var _settings: Dictionary
var _motion := true
var _scroll: ScrollContainer
var _frame: Panel
var _wide: bool
var _width: float
var _progress := 0.
var _counters := []
var _meters := []

func configure(sim, activity: String, first: String, motion: bool) -> void:
	name = "Campaign"
	_sim = sim
	_motion = motion
	_settings = Config.section("publicity")
	_draft_for(activity,first)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var backdrop := block(self,Rect2(),Color("03070edb"))
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	command.connect(choose)
	resized.connect(_layout)
	_layout()

func _draft_for(activity: String, first: String) -> void:
	report = {}
	kind = activity
	_event = Config.section("appearances").events.get(kind,{})
	_source = _sim.appearances.repost_source(_sim) if kind=="repost" else {}
	account = "company" if kind in ["launch","update","demo_day"] else "founder"
	if kind=="post" and _sim.appearances.reason(_sim,kind) and not _sim.appearances.reason(_sim,kind,"company"):
		account = "company"
	_stats = _sim.publicity.info(_sim.career.day,account)
	channels = [first]
	if _source:
		channels = _source.rows.map(func(row): return row.id)
	angle = _settings.channels[channels[0]].best

func _choose_account() -> bool:
	return _sim.status=="playing" and not _event and kind!="repost"

func _can_repost() -> bool:
	return account=="company" and not _sim.appearances.reason(_sim,"repost")

func display(result: Dictionary) -> void:
	report = result
	_stats = _sim.publicity.info(_sim.career.day,account)
	_progress = 0. if _motion else 1.
	_layout(false)

func choose(id: String) -> void:
	if id=="cancel" or (report and id=="submit"):
		closed.emit()
	elif report and id=="quote_post" and _can_repost():
		_draft_for("repost","short")
		_layout(false)
	elif report:
		return
	elif id=="submit":
		submit.emit()
	elif id in ["account_founder","account_company"] and _choose_account():
		var next := id.trim_prefix("account_")
		if next!=account and not _sim.appearances.reason(_sim,kind,next):
			account = next
			_stats = _sim.publicity.info(_sim.career.day,account)
			_layout()
	elif id.begins_with("channel_") and kind!="repost":
		var network := id.trim_prefix("channel_")
		if network in channels:
			if channels.size()>1:
				channels.erase(network)
		elif channels.size()<3 and network in _settings.channels:
			channels.append(network)
		_layout()
	elif id.begins_with("angle_") and id.trim_prefix("angle_") in _settings.angles:
		angle = id.trim_prefix("angle_")
		_layout()

func shortcut(key: int) -> void:
	if key in [KEY_ENTER,KEY_KP_ENTER]:
		choose("submit")
	elif key==KEY_ESCAPE:
		choose("cancel")
	elif key==KEY_R and report:
		choose("quote_post")
	elif key in [KEY_F,KEY_C]:
		choose("account_founder" if key==KEY_F else "account_company")
	elif key>=KEY_1 and key<=KEY_5:
		choose("channel_"+_stats.channels[key-KEY_1].id)

func _column(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",9)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(v)
	return v

func _layout(keep := true) -> void:
	var offset := 0
	if _frame:
		if keep:
			offset = _scroll.scroll_vertical
		_frame.hide()
		_frame.queue_free()
	_counters.clear()
	_meters.clear()
	_frame = Panel.new()
	add_child(_frame)
	var w := minf(size.x-20,910)
	var tall: bool = report.rows.size()==3 if report else not _source
	var h := minf(size.y-20,650 if tall else 534)
	var pad := 24. if w>=540 else 14.
	_wide = w>=748
	_width = w-2*pad
	_frame.position = ((size-Vector2(w,h))*.5).floor()
	_frame.size = Vector2(w,h)
	_frame.add_theme_stylebox_override("panel",style(PANEL,8,LINE))
	block(_frame,Rect2(0,0,92,3),AMBER)
	var title: String = _event.get("title",_settings.kinds[kind].name)
	label(_frame,"DAY %02d    /    "%_sim.career.day+("RESULTS" if report else "IN-GAME POST"),Rect2(pad,10,_width,24),14,AMBER)
	label(_frame,title,Rect2(pad,34,_width-48,40),28 if w>440 else 22,PAPER,true)
	icon_button(_frame,"cancel",w-pad-42.,20.,"close","Close")
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(pad,88)
	_scroll.size = Vector2(_width+7,h-172.)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_frame.add_child(_scroll)
	var stack: BoxContainer = HBoxContainer.new() if _wide else VBoxContainer.new()
	stack.add_theme_constant_override("separation",26 if _wide else 16)
	stack.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(stack)
	var left := _column(stack)
	var right := _column(stack)
	if report:
		_results(left,right)
	else:
		_draft(left,right)
	_scroll.set_deferred("scroll_vertical",offset)
	block(_frame,Rect2(pad,h-74,_width,1),LINE)
	var bw := minf(_width*.66,275.)
	var caption: String = "Done" if report else ("Post as "+account if not _event else _event.invite)
	if not report and kind=="repost":
		caption = "Repost"
	var show_repost: bool = report and _can_repost()
	if show_repost:
		bw = minf(_width*.29,132.)
		button(_frame,"quote_post",Rect2(pad,h-61,minf(_width-bw-8.,260.),46),"Repost as founder","",true,true)
	if not report and _event.get("cost",0):
		caption += "   "+money(_event.cost)
	if w<570 and _event and not report:
		caption = "Confirm"+("  "+money(_event.cost) if _event.cost else "")
	button(_frame,"submit",Rect2(w-pad-bw,h-61,bw,46),caption,"",not show_repost,true)
	if not report:
		button(_frame,"cancel",Rect2(pad,h-61,minf(122,_width-bw-8),46),"Back","",false,true)
	elif w>500 and not show_repost:
		label(_frame,"Saved to Audience",Rect2(pad,h-61,_width-bw-10,46),16,MUTED)

func _draft(left: Control, right: Control) -> void:
	if _choose_account():
		paragraph(left,"POST AS",14,AMBER)
		var roles := HBoxContainer.new()
		roles.add_theme_constant_override("separation",8)
		left.add_child(roles)
		for role in ["founder","company"]:
			var count: int = _stats[role+"_followers"]
			var desc := number(count)+(" follower" if count==1 else " followers")
			var reason: String = _sim.appearances.reason(_sim,kind,role)
			var b := _choice(roles,"account_"+role,role.capitalize()+"\n"+("Posted today" if reason else desc),role==account)
			b.disabled = not reason.is_empty()
			b.tooltip_text = reason if reason else (_sim.founder if role=="founder" else _sim.name)
			if reason:
				b.modulate.a = .6
	if _source:
		var networks := PackedStringArray()
		for row in _source.rows:
			networks.append(row.name)
		paragraph(right,"ORIGINAL    /    "+", ".join(networks),14,AMBER)
		_quote(right,_sim.name,_source.text)
		paragraph(right,"Your comment reaches your personal followers on the same channels. You can share this post once.",16,MUTED)
	else:
		_networks(right if _wide else left)
	paragraph(left,"ADD A COMMENT" if _source else "FORMAT",14,AMBER)
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation",7)
	left.add_child(options)
	for item in _stats.angles:
		_choice(options,"angle_"+item.id,item.name,angle==item.id).tooltip_text = item.tip
	if _event:
		paragraph(left,_event.guest+"   /   "+_event.question,16,MUTED)
	_quote(left,_sim.founder if account=="founder" else _sim.name,_sim.appearances.copy_for(_sim,kind,angle,account))
	if _event:
		paragraph(left,"%d %s guaranteed    ·    %s"%[_event.base_guests,"listeners" if kind=="podcast" else "guests",
			money(_event.cost)+(" company cash" if _sim.status=="playing" else " personal cash") if _event.cost else "Free"],15,MINT)
	else:
		paragraph(left,_settings.lessons.get(kind,_settings.angles[angle].tip),15,MUTED)
	for network in _stats.channels:
		if network.id in channels:
			var prefix: String = "Good fit" if network.best==angle else network.name
			if network.last_angle==angle:
				prefix = "Repeat format"
			paragraph(left,prefix+"   /   "+network.tip,15,MUTED if network.last_angle!=angle else AMBER)

func _choice(parent: Control, id: String, title: String, active: bool) -> Button:
	var b := button(parent,id,Rect2())
	b.accessibility_name = title.replace("\n",", ")+(", selected" if active else "")
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	var lines := "\n" in title
	b.custom_minimum_size.y = 56. if lines else 44.
	if active:
		b.add_theme_stylebox_override("normal",style(AMBER.darkened(.83),4,AMBER))
	var pixels := 14 if _width<340. else (15 if lines else 16)
	var text := label(b,title,Rect2(),pixels,AMBER if active else PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	text.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return b

func _networks(parent: Control) -> void:
	var reach: int = _settings.crosspost[channels.size()-1]
	paragraph(parent,"CHANNELS    %d / 3     ·     %d%% REACH EACH"%[channels.size(),reach],14,AMBER)
	var holder := parent
	if not _wide:
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation",6)
		grid.add_theme_constant_override("v_separation",6)
		parent.add_child(grid)
		holder = grid
	for network in _stats.channels:
		var active: bool = network.id in channels
		var b: Button
		if _wide:
			var detail := number(network.followers)+(" follower" if network.followers==1 else " followers")
			detail += "    ·    %d-day streak"%network.streak if network.streak else "    ·    New streak"
			b = Public._card(self,holder,(_width-26.)*.5,"channel_"+network.id,network.name,detail,Public.GLYPHS[network.id],false)
			if active:
				b.add_theme_stylebox_override("normal",style(MINT.darkened(.84),4,MINT))
				var check := icon(b,"check",Vector2(0,31),19,MINT)
				check.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT,PRESET_MODE_KEEP_SIZE,12)
		else:
			b = _choice(holder,"channel_"+network.id,network.name,active)
		b.tooltip_text = network.tip
		if not active and channels.size()==3:
			b.disabled = true
			b.modulate.a = .46
	if _wide:
		paragraph(parent,"Choose one channel to maximize reach there. Adding more divides your attention.",15,MUTED)

func _quote(parent: Control, author: String, text: String) -> void:
	var quote := PanelContainer.new()
	var bg := style(INK,5,LINE)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		bg.set_content_margin(side,14.)
	quote.add_theme_stylebox_override("panel",bg)
	parent.add_child(quote)
	var copy := _column(quote)
	paragraph(copy,author,15,MINT)
	paragraph(copy,text,18 if _wide else 16)

func _results(left: Control, right: Control) -> void:
	paragraph(left,"REACH BY CHANNEL",14,AMBER)
	var high := 1
	for row_data in report.rows:
		high = maxi(high,row_data.views)
	for network in report.rows:
		paragraph(left,network.name,20)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 8.
		bar.add_theme_stylebox_override("background",style(LINE,3))
		bar.add_theme_stylebox_override("fill",style(MINT if network.fit else AMBER,3))
		left.add_child(bar)
		_meters.append([bar,100.*network.views/high])
		var line := "%s views   ·   +%d %s"%[number(network.views),network.gained,"follower" if network.gained==1 else "followers"]
		if network.trials:
			line += "   ·   %d "%network.trials+("trial" if network.trials==1 else "trials")
		paragraph(left,line,15,MUTED)
		var why: String = "Repeat fatigue" if network.tired else ("Good format" if network.fit else "Try "+_settings.angles[_settings.channels[network.id].best].name)
		paragraph(left,"%s   /   %d-day streak   ·   %d skill"%[why,network.streak,network.practice],15,MUTED)
	var noun := " FOLLOWER" if _stats.followers==1 else " FOLLOWERS"
	paragraph(right,account.to_upper()+"    /    "+number(_stats.followers)+noun,14,AMBER)
	for metric in [["views","views"],["gained","new followers"],["trials","trials tonight"],
			["attending","listeners" if kind=="podcast" else "guests"],["leads","introductions"]]:
		var n: int = report[metric[0]]
		if n or metric[0] in ["views","gained"]:
			var item := paragraph(right,"",24 if _wide else 21,MINT if metric[0]!="views" else PAPER)
			var singular := {"views":"view","gained":"new follower","trials":"trial tonight","attending":"listener" if kind=="podcast" else "guest","leads":"introduction"}
			_counters.append([item,n,singular[metric[0]] if n==1 else metric[1]])
	paragraph(right,report.message,17,AMBER if report.repost else MUTED)
	if report.rows.size()<3:
		paragraph(left,"POSTED    /    "+_settings.angles[angle].name.to_upper(),14,AMBER)
		paragraph(left,report.text,16,MUTED)
	if report.trials:
		paragraph(right,"Trials join the product funnel tonight. Check Metrics tomorrow to see who stayed.",15,MUTED)
	elif report.leads:
		paragraph(right,"Meet introduced founders after an exit. Pass or invest to see the next pitch.",15,MUTED)
	_count()

func _process(delta: float) -> void:
	if report and _progress<1.:
		_progress = minf(_progress+delta,1.)
		_count()

func _count() -> void:
	var amount := 1.-pow(1.-_progress,3.)
	for item in _counters:
		item[0].text = number(roundi(item[1]*amount))+" "+item[2]
	for meter in _meters:
		meter[0].value = meter[1]*amount

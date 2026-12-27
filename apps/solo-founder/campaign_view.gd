extends "res://controls.gd"
## Single composer for releases, event invitations and the founder's posts.
## The parent owns the transaction and can show a cutscene before the recap.
const Config := preload("res://custom_config.gd")
const Public := preload("res://public_view.gd")
signal submit
signal closed
var kind := ""
var channels := []
var angle := ""
var report := {}
var _sim
var _stats: Dictionary
var _event: Dictionary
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
	kind = activity
	_motion = motion
	_settings = Config.section("publicity")
	_event = Config.section("appearances").events.get(kind,{})
	_stats = sim.publicity.info(sim.career.day)
	channels = [first]
	angle = _settings.channels[first].best
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var backdrop := block(self,Rect2(),Color("03070edb"))
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	command.connect(choose)
	resized.connect(_layout)
	_layout()

func display(result: Dictionary) -> void:
	report = result
	_progress = 0. if _motion else 1.
	_layout(false)

func choose(id: String) -> void:
	if id=="cancel" or (report and id=="submit"):
		closed.emit()
	elif report:
		return
	elif id=="submit":
		submit.emit()
	elif id.begins_with("channel_"):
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
	var h := minf(size.y-20,604 if not report or report.rows.size()==3 else 512)
	var pad := 24. if w>=540 else 14.
	_wide = w>=748
	_width = w-2*pad
	_frame.position = ((size-Vector2(w,h))*.5).floor()
	_frame.size = Vector2(w,h)
	_frame.add_theme_stylebox_override("panel",style(PANEL,8,LINE))
	block(_frame,Rect2(0,0,92,3),AMBER)
	var title: String = _event.get("title",_settings.kinds[kind].name)
	label(_frame,"DAY %02d    /    "%_sim.career.day+("RESULTS" if report else "PUBLISH"),Rect2(pad,10,_width,24),14,AMBER)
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
	var caption: String = "Done" if report else ("Send post" if not _event else _event.invite)
	if not report and _event.get("cost",0):
		caption += "   "+money(_event.cost)
	if w<570 and _event and not report:
		caption = "Confirm"+("  "+money(_event.cost) if _event.cost else "")
	button(_frame,"submit",Rect2(w-pad-bw,h-61,bw,46),caption,"",true,true)
	if not report:
		button(_frame,"cancel",Rect2(pad,h-61,minf(122,_width-bw-8),46),"Back","",false,true)
	elif w>500:
		label(_frame,"Saved to Audience",Rect2(pad,h-61,_width-bw-10,46),16,MUTED)

func _draft(left: Control, right: Control) -> void:
	var reach: int = _settings.crosspost[channels.size()-1]
	paragraph(left,"CHANNELS    %d / 3     ·     %d%% REACH EACH"%[channels.size(),reach],14,AMBER)
	for network in _stats.channels:
		var active: bool = network.id in channels
		var detail := number(network.followers)+(" follower" if network.followers==1 else " followers")
		detail += "    ·    %d-day streak"%network.streak if network.streak else "    ·    New streak"
		var b := Public._card(self,left,(_width-26.)*.5 if _wide else _width,"channel_"+network.id,
			network.name,detail,Public.GLYPHS[network.id],false)
		b.tooltip_text = network.tip
		if active:
			b.add_theme_stylebox_override("normal",style(MINT.darkened(.84),4,MINT))
			var check := icon(b,"check",Vector2(0,31),19,MINT)
			check.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT,PRESET_MODE_KEEP_SIZE,12)
		elif channels.size()==3:
			b.disabled = true
			b.modulate.a = .46
	paragraph(left,"More channels split your attention. Choose one to focus your reach.",15,MUTED)
	paragraph(right,"FORMAT",14,AMBER)
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation",7)
	right.add_child(options)
	for item in _stats.angles:
		var b := button(options,"angle_"+item.id,Rect2())
		b.accessibility_name = item.name
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 44.
		b.tooltip_text = item.tip
		var active: bool = angle==item.id
		if active:
			b.add_theme_stylebox_override("normal",style(AMBER.darkened(.83),4,AMBER))
		var text := label(b,item.name,Rect2(),16,AMBER if active else PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
		text.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if _event:
		paragraph(right,_event.guest+"   /   "+_event.question,16,MUTED)
	else:
		paragraph(right,_settings.angles[angle].tip,15,MUTED)
	var quote := PanelContainer.new()
	var bg := style(INK,5,LINE)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		bg.set_content_margin(side,14.)
	quote.add_theme_stylebox_override("panel",bg)
	right.add_child(quote)
	var copy := _column(quote)
	paragraph(copy,_sim.founder,15,MINT)
	paragraph(copy,_sim.appearances.copy_for(_sim,kind,angle),18)
	for network in _stats.channels:
		if network.id in channels:
			var prefix: String = "Good fit" if network.best==angle else network.name
			if network.last_angle==angle:
				prefix = "Repeat format"
			paragraph(right,prefix+"   /   "+network.tip,15,MUTED if network.last_angle!=angle else AMBER)
	if _event:
		paragraph(right,"%d %s guaranteed    ·    %s"%[_event.base_guests,"listeners" if kind=="podcast" else "guests",
			money(_event.cost)+(" company cash" if _sim.status=="playing" else " personal cash") if _event.cost else "Free"],15,MINT)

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
	paragraph(right,"IMPACT",14,AMBER)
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

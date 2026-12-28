extends "res://controls.gd"
## Keep the four observed results separate from today's editable priority.
## The forecast and signup history are optional reading in the same panel.
const Company := preload("res://company.gd")
const Metrics := preload("res://product_metrics.gd")
const TITLES := ["Activation","Trial to paid","7-day return","Revenue kept"]
const KEYS := ["activation","conversion","retention","nrr"]
const DELAYS := [0,Metrics.TRIAL_DAYS,Metrics.PERIOD]
var _small := false
var _width := 0.
var _body: VBoxContainer
var _sim: Company
var _usage: Dictionary
var _book: Dictionary
var _groups: Array
var _forecast: Dictionary
var _details: VBoxContainer
var _scroll: ScrollContainer

func open(sim: Company, selected := 0) -> void:
	_sim = sim
	_book = sim.product_metrics.state(sim.track)
	_groups = sim.audience.funnel(sim.track)
	_usage = sim.metrics()
	_forecast = sim.night_plan()
	var w := minf(746.,size.x-24.)
	var pad := 15. if w<600. else 24.
	_width = w-2*pad-10
	_small = _width<600.
	var h := minf(688. if _small else 504.,size.y-32.)
	block(self,Rect2(Vector2.ZERO,size),Color("03070a74")).mouse_filter = MOUSE_FILTER_STOP
	var card := Panel.new()
	card.set_meta("ui_group","panel")
	card.size = Vector2(w,h)
	card.position = ((size-card.size)*.5).round()
	card.add_theme_stylebox_override("panel",style(surface("panel","0a1019fa"),6,LINE))
	add_child(card)
	block(card,Rect2(0,0,86,3),AMBER)
	var stage := "PRE-LAUNCH" if not sim.product else "V%d"%sim.product
	var caption := "DAY %02d    /    %s    /    %s"%[sim.week,stage,sim.name.to_upper()]
	label(card,caption,Rect2(pad,9,w-2*pad-54,20),13,AMBER)
	label(card,"PRODUCT METRICS",Rect2(pad,28,w-2*pad-54,37),26,PAPER,true)
	icon_button(card,"back",w-pad-46,13,"close","Close metrics")
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(pad,70)
	_scroll.size = Vector2(_width+14,h-145)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	card.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.custom_minimum_size.x = _width
	_body.size_flags_vertical = SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation",8)
	_scroll.add_child(_body)
	_tiles(selected)
	_strategy()
	block(_body,Rect2(),LINE).custom_minimum_size.y = 1.
	_insight(selected)
	_disclosure(card,pad,selected)

func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2 if _small else 4
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	_body.add_child(grid)
	return grid

func _cell(grid: GridContainer, id: String, height: float, highlight: bool) -> Button:
	var w := floorf((_width-8*(grid.columns-1))/grid.columns)
	var b := button(grid,id,Rect2(0,0,w,height))
	b.custom_minimum_size = b.size
	if highlight:
		b.add_theme_stylebox_override("normal",style(AMBER.darkened(.84),5,AMBER))
	return b

func _fit(line: Label) -> void:
	var font := line.get_theme_font("font")
	var px := line.get_theme_font_size("font_size")
	while px>12 and font.get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>line.size.x:
		px -= 1
	line.add_theme_font_size_override("font_size",px)

func _timing(index: int, value: int) -> String:
	if not _sim.product:
		return ["First night","After 3 days","After 7 days","First renewal"][index]
	if value>=0:
		if index==3:
			return "Same accounts"
		var age: int = DELAYS[index]
		# Legacy saves can supply a return rate without the signup day.
		return "Day %02d trials"%_groups[age].day if age<_groups.size() else "Last group"
	var days: int
	if index==3:
		if not _book.accounts:
			return "First renewal" if _sim.customers else "Needs a sale"
		days = Metrics.PERIOD-_book.age
	else:
		days = DELAYS[index]+1-_groups.size()
	return "Tomorrow" if days==1 else "In %d days"%days

func _tiles(selected: int) -> void:
	var grid := _grid()
	for i in TITLES.size():
		var b := _cell(grid,"metric_"+KEYS[i],86,selected==i)
		var value := int(_usage[KEYS[i]])
		var color := AMBER if i==selected else PAPER
		var span := b.size.x-20
		var hint := _timing(i,value)
		var result := "%d%%"%value if value>=0 else "—"
		_fit(label(b,TITLES[i],Rect2(10,4,span-16,22),16,color))
		label(b,str(i+1),Rect2(b.size.x-22,4,12,22),13,MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
		label(b,result,Rect2(10,24,span,35),27,color,true)
		_fit(label(b,hint,Rect2(10,59,span,21),14,MUTED))
		b.accessibility_name = TITLES[i]+". "+(result if value>=0 else "Pending")+". "+hint
		b.tooltip_text = "Inspect "+TITLES[i].to_lower()+" (%d)"%[i+1]

func _strategy() -> void:
	var selected: int = _book.priority
	paragraph(_body,"TODAY’S PRIORITY",14,AMBER)
	var grid := _grid()
	for i in Metrics.PRIORITIES.size():
		var b := _cell(grid,"priority_"+Metrics.PRIORITIES[i],46,i==selected)
		_fit(label(b,Metrics.LABELS[i],Rect2(5,0,b.size.x-10,46),16,AMBER if i==selected else PAPER,false,HORIZONTAL_ALIGNMENT_CENTER))
		b.accessibility_name = ("Current priority. " if i==selected else "Set priority to ")+Metrics.LABELS[i]
	var explanation: String = [
		"Balance first use, sales and renewals.",
		"Help more people get started. Fewer see the payment prompt.",
		"Ask for payment sooner. More may buy, but fewer will come back.",
		"Help customers stay and upgrade. Spend less time closing sales."
	][selected]
	paragraph(_body,explanation,16,MUTED)

func _insight(selected: int) -> void:
	var first: String = Company.Startups.card(_sim.track).first_action
	var question: String = [
		"Do new users %s?"%first,
		"How many trials became paying accounts?",
		"Who came back seven days later?",
		"Are existing accounts spending more?"
	][selected]
	if selected<3 and _groups.size()>DELAYS[selected]:
		var group: Dictionary = _groups[DELAYS[selected]]
		var count: int = [group.activated,group.paid,group.returned][selected]
		var action: String = ["reached first use","became paying customers","returned after seven days"][selected]
		question = "%s of %s %s."%[number(count),number(group.trials),action]
	elif selected==3 and _book.last:
		question = "Existing accounts went from %s to %s per day."%[money(_book.last.opening),money(_book.last.retained)]
	var advice: String
	if not _sim.product:
		advice = [
			"Launch to see first use tomorrow.",
			"Launch and follow your first trials for three days.",
			"Launch and check back a week after the first trials.",
			"Launch and sign your first customer. Track their plan for a week."
		][selected]
	elif _sim.audience.due(_sim.track)>_forecast.converting:
		var lost: int = _sim.audience.due(_sim.track)-_forecast.converting
		advice = "You could lose %s tonight. Make room for new accounts or ship another version."%("one sale" if lost==1 else number(lost)+" sales")
	else:
		advice = [
			"Try Onboarding and compare first use tomorrow.",
			"Try Early paywall and check sales when those trials end.",
			"Try Customer care. Check today’s group in a week.",
			"Try Customer care to encourage upgrades at the next renewal."
		][selected]
		if selected==3 and not _sim.customers:
			advice = "Land a paying customer to start tracking renewals."
		elif _book.priority==[1,2,3,3][selected]:
			advice = "Keep this priority and compare the next renewal." if selected==3 else "Keep this priority today. Compare results with an earlier group."
	var insight := VBoxContainer.new()
	insight.add_theme_constant_override("separation",6)
	insight.size_flags_vertical = SIZE_EXPAND_FILL
	insight.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(insight)
	paragraph(insight,question,18 if _small else 20)
	paragraph(insight,advice,16,MINT)
	if _sim.product:
		var rates: Dictionary = _forecast.rates
		var active := roundi(_forecast.trials*rates.activation/100.)
		var estimates := [
			"%s of %s new trials reach this step"%[number(active),number(_forecast.trials)],
			"%s of %s new trials may buy"%[number(roundi(active*rates.paid/100.)),number(_forecast.trials)],
			"%d%% of new trials return after a week"%rates.retention,
			"%d%% upgrade, %d%% downgrade and %d%% cancel"%[rates.up,rates.down,rates.churn]
		]
		paragraph(insight,"Forecast    ·    "+estimates[selected],15,MUTED)

func _disclosure(card: Panel, pad: float, selected: int) -> void:
	var toggle := button(card,"product_details",Rect2(pad,card.size.y-62,_width,46))
	# Local disclosure never triggers a simulation command or a save.
	toggle.pressed.disconnect(_pressed.bind(toggle))
	icon(toggle,"history",Vector2(23,23),19,MUTED)
	var caption := label(toggle,"Details & history",Rect2(44,0,_width-83,46),16)
	var sign := label(toggle,"+",Rect2(_width-37,0,27,46),21,AMBER,false,HORIZONTAL_ALIGNMENT_CENTER)
	toggle.accessibility_name = caption.text
	_details = VBoxContainer.new()
	_details.name = "ProductDetails"
	_details.add_theme_constant_override("separation",9)
	_details.custom_minimum_size.x = _width
	_scroll.add_child(_details)
	_details.hide()
	toggle.pressed.connect(func():
		var expanded := not _details.visible
		_body.visible = not expanded
		_details.visible = expanded
		_scroll.scroll_vertical = 0
		caption.text = "Back to overview" if expanded else "Details & history"
		toggle.accessibility_name = caption.text
		sign.text = "−" if expanded else "+")
	_explain(selected)
	_projection()
	_history()

func _explain(selected: int) -> void:
	var detail := ""
	match selected:
		0:
			if _groups:
				detail = "%s of %s new trials completed the first action. "%[number(_groups[0].activated),number(_groups[0].trials)]
			detail += "Activation measures the share of new trials that reach the first useful step. Design and engineering help."
		1:
			if _groups.size()>Metrics.TRIAL_DAYS:
				var g: Dictionary = _groups[Metrics.TRIAL_DAYS]
				detail = "%s of %s trials paid. "%[number(g.paid),number(g.trials)]
				if g.lost:
					detail += "%s more wanted to pay, but capacity ran out. "%number(g.lost)
			detail += "Only activated users can buy after three days. Divide buyers by all trial starts. Direct sales stay separate."
		2:
			if _groups.size()>Metrics.PERIOD:
				var g: Dictionary = _groups[Metrics.PERIOD]
				detail = "%s of %s trials returned. "%[number(g.returned),number(g.trials)]
			detail += "Compare the early paywall with onboarding. Did you win more sales but lose repeat users?"
		3:
			if _book.last:
				var last: Dictionary = _book.last
				detail = "The same accounts went from %s to %s per day. Upgrades added %s and downgrades cost %s. "%[money(last.opening),money(last.retained),money(last.expansion),money(last.contraction)]
				if last.cancelled:
					detail += "Cancellations cost %s across %s accounts. "%[money(last.loss),number(last.cancelled)]
				detail += "New sales of %s are excluded. "%money(last.new)
			elif _book.accounts:
				detail = "Tracking %s per day from %s opening accounts. "%[money(_book.opening),number(_book.accounts)]
			detail += "Net revenue retention compares ending revenue with starting revenue over seven days. Above 100% means spending grew."
	paragraph(_details,TITLES[selected].to_upper(),14,AMBER)
	paragraph(_details,detail,16,MUTED)

func _projection() -> void:
	if _sim.product:
		var r: Dictionary = _forecast.rates
		var active := roundi(_forecast.trials*r.activation/100.)
		var ready := roundi(active*r.paid/100.)
		paragraph(_details,"TODAY’S FORECAST",14,AMBER)
		paragraph(_details,"%s trials   →   %s activated   →   %s potential buyers"%[number(_forecast.trials),number(active),number(ready)],16)
		paragraph(_details,"Close rate %d%% of activated trials   ·   Expected 7-day return %d%%"%[r.paid,r.retention],15,MUTED)
		paragraph(_details,"Renewals   ·   Upgrades %d%%   ·   Downgrades %d%%   ·   Cancellations %d%%"%[r.up,r.down,r.churn],15,MUTED)
	paragraph(_details,"Earlier trials keep their terms. Renewals use the average of seven days. Your priority stays active until you change it.",15,MUTED)

func _history() -> void:
	paragraph(_details,"TRIAL GROUPS    /    BY SIGNUP DAY",14,AMBER)
	if not _groups:
		paragraph(_details,"The first group appears after one night. Paid results follow three active days later and return data after seven.",16,MUTED)
		return
	var line := HBoxContainer.new()
	_details.add_child(line)
	for col in 5:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		column.size_flags_stretch_ratio = 1.65 if col==0 else 1.
		column.add_theme_constant_override("separation",6)
		line.add_child(column)
		var header: String = ["Priority","Trials","Active" if _small else "Activated","Paid","D7"][col]
		var align := HORIZONTAL_ALIGNMENT_LEFT if col==0 else HORIZONTAL_ALIGNMENT_RIGHT
		label(column,header,Rect2(),14,MUTED,false,align).custom_minimum_size.y = 20
		for group in _groups:
			var priority: String = ["Base","Guide","Sales","Care"][group.priority] if _small else Metrics.LABELS[group.priority]
			var values := ["%02d   %s"%[group.day,priority],number(group.trials),number(group.activated),
				number(group.paid) if group.paid>=0 else "—",number(group.returned) if group.returned>=0 else "—"]
			var cell := label(column,values[col],Rect2(),14 if _small else 16,MINT if col>2 else PAPER,false,align)
			cell.custom_minimum_size.y = 20
			cell.tooltip_text = values[col]
	paragraph(_details,"Each row follows the same people. A dash means the result is still pending. Other factors may also explain differences between days.",15,MUTED)

extends "res://controls.gd"
## Results come from closed cohorts. Today's levers only change the forecast.
const Config := preload("res://custom_config.gd")
const Company := preload("res://company.gd")
const Metrics := preload("res://product_metrics.gd")
const TITLES := ["Activation","Trial to paid","Day 7 return","Revenue kept"]
const KEYS := ["activation","conversion","retention","nrr"]
var _small := false
var _width := 0.
var _body: VBoxContainer
var _sim: Company
var _usage: Dictionary
var _book: Dictionary
var _groups: Array

func open(sim: Company, selected := 0) -> void:
	_sim = sim
	_book = sim.product_metrics.state(sim.track)
	_groups = sim.audience.funnel(sim.track)
	_usage = sim.metrics()
	var w := minf(776.,size.x-24.)
	var h := minf(756.,size.y-32.)
	var pad := 15. if w<600. else 24.
	_width = w-2*pad-10
	_small = _width<600.
	block(self,Rect2(Vector2.ZERO,size),Color("03070a74")).mouse_filter = MOUSE_FILTER_STOP
	var card := Panel.new()
	card.set_meta("ui_group","panel")
	card.size = Vector2(w,h)
	card.position = ((size-card.size)*.5).round()
	card.add_theme_stylebox_override("panel",style(surface("panel","0a1019fa"),6,LINE))
	add_child(card)
	block(card,Rect2(0,0,86,3),AMBER)
	var caption := "DAY %02d    /    %s    /    V%d"%[sim.week,sim.name.to_upper(),sim.product]
	label(card,caption,Rect2(pad,9,w-2*pad-54,20),13,AMBER)
	label(card,"PRODUCT METRICS",Rect2(pad,28,w-2*pad-54,37),26,PAPER,true)
	icon_button(card,"back",w-pad-46,13,"close","Close metrics")
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(pad,78)
	scroll.size = Vector2(_width+14,h-92)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	card.add_child(scroll)
	_body = VBoxContainer.new()
	_body.custom_minimum_size.x = _width
	_body.add_theme_constant_override("separation",10)
	scroll.add_child(_body)
	_tiles(selected)
	_explain(selected)
	_rule()
	_strategy()
	_rule()
	_history()

func _rule() -> void:
	block(_body,Rect2(),LINE).custom_minimum_size.y = 1.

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

func _pct(n: int) -> String:
	return "%d%%"%n if n>=0 else "—"

func _tiles(selected: int) -> void:
	var grid := _grid()
	var notes := ["First use","After 3 days","After 7 days","7-day NRR"]
	for i in TITLES.size():
		var b := _cell(grid,"metric_"+KEYS[i],92,selected==i)
		var value := int(_usage[KEYS[i]])
		var color := AMBER if i==selected else PAPER
		var span := b.size.x-20
		label(b,TITLES[i],Rect2(10,5,span,22),16,color)
		label(b,_pct(value),Rect2(10,26,span,38),28,color,true)
		var hint: String = notes[i]
		if i==3 and value>=0:
			hint = "Same accounts"
		elif i==3 and _book.accounts:
			hint = "In %d days"%(Metrics.PERIOD-_book.age)
		elif i<3:
			var at: int = [0,Metrics.TRIAL_DAYS,Metrics.PERIOD][i]
			if at<_groups.size():
				hint = "Day %02d trials"%_groups[at].day
			elif _groups and value<0:
				hint = "In %d days"%(at+1-_groups.size())
		label(b,hint,Rect2(10,63,span,23),14,MUTED)
		b.accessibility_name = TITLES[i]+"   "+_pct(value)+"   "+hint
		b.tooltip_text = "How to read "+TITLES[i].to_lower()

func _explain(selected: int) -> void:
	var takeaway := ""
	var detail := ""
	match selected:
		0:
			takeaway = "How many new users %s?"%Config.section("startups")[_sim.track].first_action
			if _groups:
				detail = "%s of %s new trials completed this first action. "%[number(_groups[0].activated),number(_groups[0].trials)]
			detail += "Try Onboarding for a day. Compare the share reaching this step with the previous group. Design and engineering help too."
		1:
			takeaway = "How many trials became paying accounts?"
			if _groups.size()>Metrics.TRIAL_DAYS:
				var g: Dictionary = _groups[Metrics.TRIAL_DAYS]
				detail = "%s of %s trials paid. "%[number(g.paid),number(g.trials)]
				if g.lost:
					detail += "%s more wanted to pay. Add slots or ship a bigger release."%number(g.lost)
			if not detail or not _groups[Metrics.TRIAL_DAYS].lost:
				detail += "Only activated users can buy after three days. Divide buyers by all trial starts. Direct sales stay separate."
		2:
			takeaway = "Who came back exactly seven days later?"
			if _groups.size()>Metrics.PERIOD:
				var g: Dictionary = _groups[Metrics.PERIOD]
				detail = "%s of %s trials returned. "%[number(g.returned),number(g.trials)]
			detail += "Compare the early paywall with onboarding. Did you win more sales but lose repeat users?"
		3:
			takeaway = "Are existing accounts spending more?"
			if _book.last:
				var last: Dictionary = _book.last
				detail = "The same accounts went from %s to %s per day. Upgrades added %s and downgrades cost %s. "%[money(last.opening),money(last.retained),money(last.expansion),money(last.contraction)]
				if last.cancelled:
					detail += "Cancellations cost %s across %s accounts. "%[money(last.loss),number(last.cancelled)]
				detail += "New sales of %s are excluded. "%money(last.new)
			elif _book.accounts:
				detail = "Tracking %s per day from %s opening accounts. "%[money(_book.opening),number(_book.accounts)]
			detail += "Net revenue retention divides ending revenue by starting revenue over seven days. Above 100% means spending grew."
	paragraph(_body,takeaway,19,PAPER)
	paragraph(_body,detail,16,MUTED)

func _strategy() -> void:
	var forecast := _sim.night_plan()
	var selected: int = _book.priority
	paragraph(_body,"TODAY’S PRIORITY    /    "+Metrics.LABELS[selected].to_upper(),14,AMBER)
	var grid := _grid()
	for i in Metrics.PRIORITIES.size():
		var b := _cell(grid,"priority_"+Metrics.PRIORITIES[i],41,i==selected)
		label(b,Metrics.LABELS[i],Rect2(3,0,b.size.x-6,41),16,AMBER if i==selected else PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
		b.accessibility_name = "Set priority to "+Metrics.LABELS[i]
	var r: Dictionary = forecast.rates
	var explanation: String = [
		"Give equal attention to first use, sales and customer care.",
		"Guide new users to their first win. Fewer see the payment prompt.",
		"Ask sooner. More activated users may pay, but fewer reach the first win or return.",
		"Help existing customers get more value. Spend less time closing new sales."
	][selected]
	paragraph(_body,explanation,16)
	if _sim.product:
		var active := roundi(forecast.trials*r.activation/100.)
		var ready := roundi(active*r.paid/100.)
		paragraph(_body,"New trial forecast    ·    %s starts   →   %s activated   →   %s potential buyers"%[number(forecast.trials),number(active),number(ready)],17,MINT)
		paragraph(_body,"Close rate %d%% of activated trials   ·   Expected D7 return %d%%"%[r.paid,r.retention],15,MUTED)
		paragraph(_body,"Today’s renewal rates   ·   Upgrades %d%%   ·   Downgrades %d%%   ·   Cancellations %d%%"%[r.up,r.down,r.churn],15,MUTED)
		if _sim.audience.due(_sim.track)>forecast.converting:
			paragraph(_body,"Limited capacity tonight. Upgrade servers or release the next version before sleeping.",16,AMBER)
	else:
		paragraph(_body,"Choose a priority now. Ship a release to see the first forecast.",16,MINT)
	paragraph(_body,"Earlier trials keep their terms. Renewals use the average of seven days. This priority stays active until you change it.",15,MUTED)

func _history() -> void:
	paragraph(_body,"TRIAL GROUPS    /    BY SIGNUP DAY",14,AMBER)
	if not _groups:
		paragraph(_body,"The first group appears after one night. Paid results follow three active days later and return data after seven.",16,MUTED)
		return
	var line := HBoxContainer.new()
	_body.add_child(line)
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
	paragraph(_body,"Each row follows the same people. A dash means the result is still pending. Other factors may also explain differences between days.",15,MUTED)

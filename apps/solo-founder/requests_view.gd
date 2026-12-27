extends "res://controls.gd"
## The chooser shows day one before a career exists. Later ventures keep the
## founder's actual deadline and receipts, including time between companies.
const Requests := preload("res://requests.gd")

func open(sim, preview := false) -> void:
	var day: int = 1 if preview else sim.career.day
	var board: Requests = Requests.new() if preview else sim.requests
	var data := board.info(day)
	var count: int = data.rows.size()
	var columns := mini(count,clampi(floori((size.x-64.)/248.),1,3))
	if count==3 and columns==2:
		columns = 1
	var width := minf(size.x-24.,560. if columns==1 else 334.*columns+36.)
	var height := minf(size.y-24.,462. if columns==count else 760.)
	var pad := 14. if width<480. else 20.
	block(self,Rect2(Vector2.ZERO,size),Color("02050899")).mouse_filter = MOUSE_FILTER_STOP
	var panel := Panel.new()
	panel.set_meta("ui_group","panel")
	panel.position = ((size-Vector2(width,height))*.5).round()
	panel.size = Vector2(width,height)
	panel.add_theme_stylebox_override("panel",style(surface("panel","0a1019fa"),6,LINE))
	add_child(panel)
	block(panel,Rect2(0,0,86,3),AMBER)
	var timing := "CAREER DAY %02d    /    DUE DAY %02d"%[day,data.end]
	label(panel,timing,Rect2(pad,10,width-pad-68,22),13,AMBER)
	label(panel,"INVESTOR REQUESTS",Rect2(pad,30,width-pad-68,42),22 if width<420 else 28,PAPER,true)
	icon_button(panel,"back",width-60,15,"close","Back")
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(pad,78)
	scroll.size = Vector2(width-2*pad,height-78-pad)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",16)
	scroll.add_child(body)
	paragraph(body,"Ship a new version by the end of day %d. Each grant pays automatically once this round. You keep your equity."%data.end,16,MUTED)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",12)
	body.add_child(grid)
	for item: Dictionary in data.rows:
		var active: bool = not preview and sim.status=="playing" and item.track==sim.track
		_card(grid,item,active,width/columns<280.)

func _card(grid: GridContainer, item: Dictionary, active: bool, compact: bool) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	var edge := style(surface("button","121b26"),5,AMBER if active else LINE)
	edge.set_content_margin_all(12 if compact else 16)
	card.add_theme_stylebox_override("panel",edge)
	grid.add_child(card)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",6 if compact else 9)
	card.add_child(body)
	var startup: String = Requests.Startups.card(item.track).title
	paragraph(body,("ACTIVE   /   " if active else "")+startup.to_upper(),14,AMBER)
	paragraph(body,item.title,19 if compact else 22)
	paragraph(body,item.investor,15,MUTED)
	var pitch := paragraph(body,item.pitch,16 if compact else 17)
	pitch.size_flags_vertical = SIZE_EXPAND_FILL
	pitch.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var line := block(body,Rect2(),LINE)
	line.custom_minimum_size.y = 1
	if item.paid:
		paragraph(body,"Grant paid this round",17,MINT)
		return
	paragraph(body,"%s   ·   v%d+   ·   At least %d/100"%[money(item.cash),item.version,item.score],16,MINT)
	var action := button(body,"request_idea_"+item.track,Rect2(0,0,192,46),"Brainstorm","pen",active,true)
	action.custom_minimum_size.y = 46
	action.accessibility_name = "Brainstorm "+startup

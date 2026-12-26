extends "res://controls.gd"
## UI lives in logical pixels so the same scene can run on HiDPI and phone screens.
const Company := preload("res://company.gd")
const PRINT := preload("res://art/print.gdshader")
var founder_field: LineEdit
var company_field: LineEdit
var portrait := false

func resize_to(view: Vector2) -> void:
	var density := 1.
	if OS.has_feature("web"):
		var scale_hint: Variant = JavaScriptBridge.get_interface("window").soloScale
		if scale_hint != null:
			density = float(scale_hint)
	var fit := clampf(minf(view.x/1440.,view.y/860.)/density,.83,1.9) * density
	if view.aspect() < .98:
		fit = minf(view.y/580., minf(view.x/375., maxf(density,view.x/650.)))
	else:
		fit = minf(fit, minf(view.x/800.,view.y/474.))
	scale = Vector2.ONE * fit
	size = view / fit
	portrait = view.aspect() < .98

func clear_view() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	founder_field = null
	company_field = null

func _heading(word: String, x: float, center_y: float, pixels: int, tint: Color) -> void:
	var width := DISPLAY.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x + 18
	var l := label(self,word,Rect2(x,0,width,pixels*2),pixels,tint,true)
	l.clip_text = false
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	l.pivot_offset = Vector2(0,l.size.y*.5)
	l.position.y = center_y-l.size.y*.5
	l.material = ShaderMaterial.new()
	l.material.shader = PRINT

func title(has_saves: bool, sound: bool) -> void:
	var w := size.x
	var h := size.y
	var pixels := roundi(minf(w*.097,h*.156))
	var x := roundf(w*.065)
	var y := h*.484 - pixels*.94 - (121. if has_saves else 90.)
	var bw := clampf(w*.213,248.,356.)
	var bh := 58. if h>630 else 47.
	var menu_y := y+pixels*1.97+85.
	if portrait:
		pixels = roundi(minf(w*.245,h*.123))
		x = w*.085
		y = maxf(h*.145,109.)
		bw = w-2.*x
		menu_y = h - (3 if has_saves else 2)*(bh+10.) - 26.
		if w / h >= .70:
			x = w*.066
			pixels = roundi(w*.148)
			y = maxf(h*.238,97.)
			bw = w*.465
			bh = clampf(h*.077,44.,58.)
			menu_y = h*.61 - (18. if has_saves else 0.)
			menu_y = minf(menu_y,h- (3 if has_saves else 2)*(bh+10.)-12.)
		elif h < 625.:
			pixels = roundi(minf(w*.23,h*.102))
			bh = 46.
			menu_y = h - (3 if has_saves else 2)*(bh+10.) - 14.
	elif h < 690.:
		y = maxf(67.,h*.19)
		menu_y = minf(y+pixels*1.97+50.,h- (3 if has_saves else 2)*(bh+10.)-16)
	var tag := y - (28. if portrait else 39.)
	icon(self,"pin",Vector2(x+9,tag),18,AMBER)
	label(self,"SAN FRANCISCO, CA",Rect2(x+25,tag-14,181,28),15,PAPER)
	block(self,Rect2(x+173,tag-1,53,2),AMBER)
	_heading("SOLO",x+pixels*.062,y+pixels*.47,pixels,PAPER)
	_heading("FOUNDER",x+pixels*.062,y+pixels*1.45,pixels,AMBER)
	if not portrait and menu_y-y-pixels*1.94 > 64:
		label(self,"Draw your app. Build a unicorn.",Rect2(x+1,y+pixels*1.94+10,415,37),21)
	if has_saves:
		button(self,"continue",Rect2(x,menu_y,bw,bh),"Continue","play",true)
		menu_y += bh+10
	button(self,"new",Rect2(x,menu_y,bw,bh),"New Game","new" if has_saves else "play",not has_saves)
	button(self,"guide",Rect2(x,menu_y+bh+10,bw,bh),"How to Play","guide")
	var pad := 16. if portrait else 32.
	icon_button(self,"sound",w-pad-158,pad,"sound" if sound else "silent","Mute effects" if sound else "Unmute effects")
	icon_button(self,"settings",w-pad-102,pad,"settings","Settings")
	icon_button(self,"full",w-pad-46,pad,"full","Toggle fullscreen")
	if not portrait:
		icon(self,"mouse",Vector2(w-188,h-43),18)
		label(self,"Drag to look around",Rect2(w-169,h-59,160,32),15)

func setup_form(names: Array) -> void:
	var v := panel_frame("New game",443,-1)
	paragraph(v,"One bakery needs a pickup app. You have $2,000, a sketchbook and one agent. Draw your first release to get started.")
	founder_field = field(v,names[0],"Founder")
	company_field = field(v,names[1],"Company")
	founder_field.text_submitted.connect(func(_s): company_field.grab_focus())
	company_field.text_submitted.connect(func(_s): command.emit("start"))
	row(v,"start","Start company","next",true)

func select_save(saves: Array) -> void:
	var v := panel_frame("Continue",clampf(119+saves.size()*80,200,605),-1)
	for i in saves.size():
		var s: Dictionary = saves[i].company
		var summary := "Week %d   /   %s" % [s.week,money(s.cash)]
		if s.status != "playing":
			summary += "   /   " + ("Unicorn" if s.status=="won" else "Closed")
		selection(v,"slot%d"%i,s.name+"   ·   "+s.founder,summary)

func how_to() -> void:
	var v := panel_frame("How to play",662)
	paragraph(v,"Build a pickup app worth $1 billion by signing 200,000 shops.",19)
	paragraph(v,"DRAW TO BUILD",15,AMBER)
	paragraph(v,"Open the notebook or press 1. Draw a wide box for a pastry and a circle for Order. Try the app and run a free test. At least 50 of 100 simulated customers must complete their orders.")
	paragraph(v,"Launch to earn shops. New requests add a line for pickup times and a check mark for favorites. Each release takes one week. The first three unlock markets of 20, 500 and 200,000 shops.")
	paragraph(v,"DELEGATE",15,AMBER)
	paragraph(v,"Open the monitor or press A. Give agents weekly jobs, then pitch on the phone (2), add servers (3) or freelance on the laptop (4). Every fourth week brings 50% more leads.")
	paragraph(v,"Each shop adds $5,000 in value and pays $10 a week. Bills cost $250. If cash hits zero, you close.")
	paragraph(v,"Drag to orbit. Scroll to zoom. Press C for cameras, Enter to confirm and Esc to go back.",16,MUTED)
	row(v,"back","Got it","check",true)

func settings(sound: bool, motion: bool) -> void:
	var v := panel_frame("Settings",283)
	row(v,"sound","Sound effects    "+("On" if sound else "Off"),"sound" if sound else "silent")
	row(v,"motion","Camera motion    "+("On" if motion else "Off"),"camera")
	row(v,"full","Toggle fullscreen","full")

func pause_menu(sim: Company, saved: bool) -> void:
	var v := panel_frame("Game menu",445)
	paragraph(v,"%s    /    Week %d" % [sim.name,sim.week],18,AMBER)
	row(v,"back","Resume","play",true)
	row(v,"log","Company log","history")
	row(v,"guide","How to play","guide")
	row(v,"settings","Settings","settings")
	row(v,"home","Main menu" if saved else "Leave without saving","back")

func number(n: int) -> String:
	var s := str(absi(n))
	for i in range(s.length()-3,0,-3):
		s = s.insert(i,",")
	return s

func money(n: int) -> String:
	return ("-$" if n < 0 else "$")+number(n)

func _stat(b: Control, x: float, w: float, key: String, value: String, tint := PAPER) -> void:
	label(b,key,Rect2(x,9,w-6,21),13,MUTED)
	var px := clampi(floori(22.*(w-12)/FACE.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x),14,22)
	label(b,value,Rect2(x,27,w-6,31),px,tint)

func office(sim: Company, saved: bool) -> void:
	var w := size.x
	var h := size.y
	var pad := 12 if portrait else 29
	var y := float(pad)
	var ww := w-2*pad
	var phone := w < 750
	var metrics := button(self,"log",Rect2(pad,y,ww-57 if not phone else ww,66))
	metrics.accessibility_name = "Company log"
	if phone:
		_stat(metrics,12,ww*.28,"WEEK %02d"%sim.week,money(sim.cash),MINT)
		_stat(metrics,12+ww*.28,ww*.34,"SHOPS  /  SLOTS","%s / %s"%[number(sim.customers),number(sim.capacity)])
		_stat(metrics,12+ww*.62,ww*.38-9,"VALUE  /  $1B",money(sim.valuation),AMBER)
		y += 74.
	else:
		var step := (ww-105)/5.
		_stat(metrics,21,step,"WEEK %02d"%sim.week,sim.name)
		_stat(metrics,21+step,step,"CASH",money(sim.cash),MINT)
		_stat(metrics,21+step*2,step,"SHOPS   /   SLOTS","%s  /  %s"%[number(sim.customers),number(sim.capacity)])
		_stat(metrics,21+step*3,step,"PRODUCT","Version %d"%sim.product if sim.product else "Unreleased")
		_stat(metrics,21+step*4,step,"VALUATION   /   $1B",money(sim.valuation),AMBER)
		icon(metrics,"history",Vector2(ww-86,33),20,MUTED)
		y += 10.
	icon_button(self,"pause",w-pad-46,y,"menu","Game menu")
	y += 56 if phone else 70
	var ay := float(pad+74 if phone else y)
	var staff := 3-sim.jobs.count("vacant")
	var agents := button(self,"agents",Rect2(pad,ay,175,46),"Agents   %d / 3"%staff,"robot",false,true)
	agents.tooltip_text = "Visit the agent office (A)"
	if sim.published:
		button(self,"live",Rect2(pad,ay+54,175,44),"Try live app","play",false,true)
	icon_button(self,"camera",w-pad-46,y,"camera","Change camera (C)")
	icon_button(self,"reset",w-pad-46,y+54,"reset","Reset camera")
	var cols := 2 if phone else 4
	var gap := 9 if phone else 12
	var bar_w := minf(ww,1112.)
	var tile_w := (bar_w-(cols-1)*gap)/cols
	var tile_h := 67 if phone else 76
	var left := (w-bar_w)*.5
	var start := h-pad-(tile_h+gap)*ceilf(4./cols)+gap
	var plans := sim.offers()
	for i in plans.size():
		var a: Dictionary = plans[i]
		var rect := Rect2(left+(tile_w+gap)*(i%cols),start+(tile_h+gap)*floorf(float(i)/cols),tile_w,tile_h)
		var featured := i==0
		var tile := button(self,a.id,rect,"","",featured)
		tile.accessibility_name = a.title
		var tx := 38 if phone else 55
		icon(tile,"pen" if featured else a.id,Vector2(22 if phone else 28,tile_h*.5),19 if phone else 25,INK if featured else AMBER)
		label(tile,a.title,Rect2(tx,8,tile_w-tx,28),16 if phone else 20,INK if featured else PAPER)
		var effect: String = a.effect
		if featured and sim.drafts:
			effect = "Resume draft"
		label(tile,effect,Rect2(tx,34 if phone else 39,tile_w-tx-2,23),14 if phone else 16,Color("533610") if featured else (AMBER if a.disabled else MUTED))
		if not phone:
			label(tile,str(i+1),Rect2(tile_w-24,9,21,20),14,INK if featured else MUTED)
	var lead: String = sim.history[0] if sim.history else "The bakery needs a pickup app. Open your sketchbook to draw it."
	var msg := label(self,lead,Rect2(left,start-64,bar_w,53),16 if phone else 19,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_color_override("font_shadow_color",Color.BLACK)
	msg.add_theme_constant_override("shadow_offset_y",2)
	if not saved:
		label(self,"Storage unavailable. Progress is temporary.",Rect2(left,start-85,bar_w,29),15,DANGER,false,HORIZONTAL_ALIGNMENT_CENTER)

func preview(sim: Company, id: String) -> void:
	var plan: Dictionary
	for a in sim.offers():
		if a.id == id:
			plan = a
			break
	if not plan:
		return
	var balance: int = sim.cash + plan.net
	var closes := balance <= 0
	var height := 260. if plan.disabled else (427. if closes else 371.)
	var v := panel_frame(plan.title,height,-1)
	paragraph(v,"WEEK %02d    /    %s CASH" % [sim.week,money(sim.cash)],15,AMBER)
	if plan.disabled:
		paragraph(v,plan.disabled,18)
		row(v,"back","Back","back")
		return
	paragraph(v,plan.detail,18)
	paragraph(v,plan.effect,21,MINT)
	paragraph(v,"After bills    %s%s    ·    %s left" % ["+" if plan.net>0 else "",money(plan.net),money(maxi(balance,0))],17)
	if closes:
		paragraph(v,"This spends your last dollar. The company will close.",17,DANGER)
	row(v,"commit","Close company" if closes else "Spend week","next",true)

func story(sim: Company) -> void:
	var d := sim.dilemma()
	var v := panel_frame(d.title,418,1,false)
	paragraph(v,"CUSTOMER STORY     /     NO TIME COST",15,AMBER)
	paragraph(v,d.text,18)
	for i in d.options.size():
		selection(v,"option%d"%i,"%d    %s"%[i+1,d.options[i].title],d.options[i].effect)

func ending(sim: Company) -> void:
	var won := sim.status == "won"
	var v := panel_frame("Unicorn" if won else "Out of cash",397,-1,false)
	paragraph(v,"WEEK %02d     /     %s" % [sim.week,sim.name],15,AMBER)
	paragraph(v,sim.history[0] if sim.history else ("You reached $1 billion!" if won else "You ran out of cash."),21)
	paragraph(v,"%s shops   ·   %s valuation" % [number(sim.customers),money(sim.valuation)],17,MUTED)
	row(v,"new","Start over","new",true)
	row(v,"log","Company log","history")
	row(v,"home","Main menu","back")

func logbook(sim: Company) -> void:
	var v := panel_frame("Company log",540,1)
	paragraph(v,"%s     /     %s" % [sim.founder,sim.name],21,AMBER)
	paragraph(v,"Week %d    ·    Version %d    ·    %s cash" % [sim.week,sim.product,money(sim.cash)])
	paragraph(v,"%s of %s slots filled. You earn %s per week before $250 in bills." % [number(sim.customers),number(sim.capacity),money(sim.customers*Company.SHOP_FEE)])
	paragraph(v,"%s of $1 billion    ·    %d of 4 stories" % [money(sim.valuation),sim.milestones],17,MINT)
	paragraph(v,"LATEST ACTIVITY",15,AMBER)
	if not sim.history:
		paragraph(v,"You opened the company with $2,000.")
	for line in sim.history:
		paragraph(v,line,17,MUTED)

const NAMES := ["Pip","Ember","Vega"]
const ACCENTS := [Color("53ebd5"), AMBER, Color("bc9fff")]

func team(sim: Company, feed: Texture2D, selected: int) -> void:
	var scene := TextureRect.new()
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.size = size
	scene.mouse_filter = MOUSE_FILTER_IGNORE
	scene.texture = feed
	add_child(scene)
	var compact := size.aspect()<1.25
	var edge := 13 if compact else 29
	icon_button(self,"back",edge,edge,"back","Back to studio")
	label(self,"AGENT OFFICE",Rect2(edge+62,edge-2,size.x-199,50),24 if compact else 31,PAPER,true)
	label(self,money(sim.cash),Rect2(size.x*.62,edge,size.x*.38-edge,46),18,MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var w := minf(size.x-24,475.) if compact else minf(444.,size.x*.346)
	var h := minf(size.y*.507,377.) if compact else minf(size.y-104.,505.)
	var x := (size.x-w)*.5 if compact else size.x-w-edge
	var y := size.y-h-9 if compact else (size.y-h)*.5+18
	var panel := Panel.new()
	panel.position = Vector2(x,y)
	panel.size = Vector2(w,h)
	panel.add_theme_stylebox_override("panel",style(Color("111520f9"),8,LINE))
	add_child(panel)
	var tiny := h<356.
	var inset := 12 if h<400 else 20
	var available := w-2*inset
	var tab_w := (available-12.)/3.
	for i in 3:
		var vacant: bool = sim.jobs[i]=="vacant"
		var tab := button(panel,"seat%d"%i,Rect2(inset+i*(tab_w+6),inset,tab_w,54))
		if i==selected:
			tab.add_theme_stylebox_override("normal",style(Color("293146"),4,ACCENTS[i]))
		label(tab,NAMES[i],Rect2(0,2,tab_w,26),17,ACCENTS[i],false,HORIZONTAL_ALIGNMENT_CENTER)
		label(tab,"Hire" if vacant else sim.jobs[i].capitalize(),Rect2(0,26,tab_w,22),14,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		tab.accessibility_name = NAMES[i]
	var top := float(inset+64)
	if sim.jobs[selected]=="vacant":
		var cost := sim.hire_cost(selected)
		var allowed := sim.cash>cost
		label(panel,"HIRE "+NAMES[selected].to_upper(),Rect2(inset,top,available,46),24,ACCENTS[selected],true)
		var text := "A second pair of hands. Assign one weekly job and change it for free."
		if selected==2:
			text = "Run all three jobs every week with a full crew."
		if not allowed:
			text = "You need more than %s in cash. Try freelancing or adding shops."%money(cost)
		var info := label(panel,text,Rect2(inset,top+41,available,maxf(50,h-top-111)),16)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if allowed:
			button(panel,"hire",Rect2(inset,h-inset-45,available,45),"Hire for %s   ·   One time"%money(cost),"robot",true,true)
		else:
			label(panel,"Earn %s more"%money(cost-sim.cash+1),Rect2(inset,h-inset-39,available,38),18,AMBER)
		return
	if not tiny:
		label(panel,"WEEKLY JOB   /   "+NAMES[selected].to_upper(),Rect2(inset,top,available,33),15,ACCENTS[selected])
		top+=39
	var row_h := minf(69.,(h-top-inset-(66 if h>=440 else 0))/4.)
	for i in 4:
		var role: String = ["contract","sales","hosting","idle"][i]
		var active: bool = sim.jobs[selected]==role
		var owner := sim.jobs.find(role)
		var taken := role!="idle" and owner>=0 and not active
		var b := button(panel,"job_"+role,Rect2(inset,top+i*row_h,available,row_h-5))
		b.accessibility_name = role.capitalize()
		b.disabled = taken
		if active:
			b.add_theme_stylebox_override("normal",style(Color("1e3236"),4,MINT))
		var label_txt: String = "Assigned to "+NAMES[owner] if taken else sim.job_effect(role)
		icon(b,["work","pitch","scale","reset"][i],Vector2(21,(row_h-5)*.5),18,MINT if active else MUTED)
		if row_h>=52:
			label(b,role.capitalize(),Rect2(42,2,available-78,24),17)
			label(b,label_txt,Rect2(42,24,available-53,22),14,MUTED)
		else:
			label(b,role.capitalize(),Rect2(37,0,74,row_h-5),14)
			label(b,label_txt,Rect2(111,0,available-133,row_h-5),13,MUTED)
		if active:
			icon(b,"check",Vector2(available-17,(row_h-5)*.5),16,MINT)
	if h>=440:
		var note := label(panel,"Agents work whenever you spend a week. You draw every release.",Rect2(inset,h-inset-56,available,54),16,MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not compact:
		label(self,"Select a desk to manage an agent. Drag to orbit.",Rect2(edge,size.y-63,x-18,36),16,MUTED)

func release(sim: Company, added: int, motion: bool) -> void:
	var v := panel_frame("Version %d is live"%sim.product,425,-1,false)
	paragraph(v,"%d OF 100 TEST ORDERS COMPLETED"%sim.rating,15,AMBER)
	var count := paragraph(v,"+%s shops"%number(added),33,MINT)
	if motion and added>0:
		var tween := count.create_tween()
		tween.tween_method(func(n: int): count.text = "+%s shops"%number(n),0,added,.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	paragraph(v,"%s total shops   ·   %s valuation"%[number(sim.customers),money(sim.valuation)])
	paragraph(v,"NEXT REQUEST",15,AMBER)
	paragraph(v,"“"+preload("res://design.gd").brief(sim.product+1).request+"”",18)
	row(v,"back","Continue","next",true)

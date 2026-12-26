extends "res://controls.gd"
## UI lives in logical pixels so the same scene can run on HiDPI and phone screens.
const Company := preload("res://company.gd")
const PRINT := preload("res://art/print.gdshader")
const Startups := preload("res://startups.gd")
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

func select_save(saves: Array) -> void:
	var v := panel_frame("Continue",clampf(119+saves.size()*80,200,605),-1)
	for i in saves.size():
		var s: Dictionary = saves[i].company
		var summary := "%s   /   Week %d   /   %s" % [Startups.TITLES[s.track],s.week,money(s.cash)]
		if s.status != "playing":
			summary += "   /   " + ("Unicorn" if s.status=="won" else "Closed")
		selection(v,"slot%d"%i,s.name+"   ·   "+s.founder,summary)

func how_to() -> void:
	var v := panel_frame("How to play",662)
	paragraph(v,"Build a billion-dollar company by signing 200,000 customers.",19)
	paragraph(v,"IDEAS & PIVOTS",15,AMBER)
	paragraph(v,"Choose a startup and press I to edit its pitch with Pulse. Reach 20 of 25 in your target group to earn a $150 pilot at launch. Switch projects to try a different market. Only your active product earns money and counts toward the goal.")
	paragraph(v,"DRAW TO BUILD",15,AMBER)
	paragraph(v,"Open the notebook or press 1. Draw a wide box to show what your customer needs and a circle for the main action. Try your app and test it for free. At least 50 out of 100 people must finish the task.")
	paragraph(v,"Each release takes a week. The first three unlock markets of 20, 500 and 200,000 customers. Watch for requests to draw a horizontal line or a check mark.")
	paragraph(v,"DELEGATE",15,AMBER)
	paragraph(v,"Press A for the office. Choose a group with Q/E, then click a portrait to hire or assign work. Up to four teammates can share each job.")
	paragraph(v,"New hires meet Pulse. Assign at least two people to work and a pair meets each week. Earn 2 project points, or 3 for different jobs. Each point saves $10 on your next launch, up to $100. Press M to watch the latest meeting.")
	paragraph(v,"Each customer adds $5,000 in value and pays $10 a week. Bills cost $250. If cash hits zero, you close.")
	paragraph(v,"Pitch on the phone (2), add servers (3) or freelance (4). Every fourth week brings 50% more leads. Drag to orbit, scroll to zoom, C for cameras and Esc to return.",16,MUTED)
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
		_stat(metrics,12+ww*.28,ww*.34,sim.unit().to_upper()+(" / SLOTS" if w>=450 else ""),"%s / %s"%[number(sim.customers),number(sim.capacity)])
		_stat(metrics,12+ww*.62,ww*.38-9,"VALUE  /  $1B",money(sim.valuation),AMBER)
		y += 74.
	else:
		var step := (ww-105)/5.
		_stat(metrics,21,step,"WEEK %02d"%sim.week,sim.name)
		_stat(metrics,21+step,step,"CASH",money(sim.cash),MINT)
		_stat(metrics,21+step*2,step,sim.unit().to_upper()+"   /   SLOTS","%s  /  %s"%[number(sim.customers),number(sim.capacity)])
		_stat(metrics,21+step*3,step,Startups.TITLES[sim.track].to_upper(),"Version %d"%sim.product if sim.product else "Unreleased")
		_stat(metrics,21+step*4,step,"VALUATION   /   $1B",money(sim.valuation),AMBER)
		icon(metrics,"history",Vector2(ww-86,33),20,MUTED)
		y += 10.
	icon_button(self,"pause",w-pad-46,y,"menu","Game menu")
	y += 56 if phone else 70
	var ay := float(pad+74 if phone else y)
	var staff := sim.jobs.size()-sim.jobs.count("vacant")
	var agents := button(self,"agents",Rect2(pad,ay,175,46),"Agents   %d / %d"%[staff,sim.jobs.size()],"team",false,true)
	agents.tooltip_text = "Visit the agent office (A)"
	var board := button(self,"ideas",Rect2(pad,ay+54,175,44),"Ideas & pivot","guide",false,true)
	board.tooltip_text = "Brainstorm with Pulse or switch projects (I)"
	if sim.published:
		button(self,"live",Rect2(pad,ay+106,175,44),"Try live app","play",false,true)
	if sim.meeting:
		var caption := "%d pts · $%d off"%[sim.points,sim.savings()] if sim.points else "Last meeting"
		var watch := button(self,"meeting",Rect2(pad,ay+(158 if sim.published else 106),175,44))
		icon(watch,"talk",Vector2(23,22),20,MINT)
		label(watch,caption,Rect2(42,0,131,44),16)
		watch.tooltip_text = "Watch the last meeting (M). Each point saves $10 on your next launch."
		watch.accessibility_name = "Watch the last meeting. "+caption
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
	var first: String = Startups.PITCHES[sim.track]
	if sim.ideas[sim.track]:
		first = sim.ideas[sim.track]
	var lead: String = sim.history[0] if sim.history else first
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
	paragraph(v,"%s %s   ·   %s valuation" % [number(sim.customers),sim.unit(sim.customers),money(sim.valuation)],17,MUTED)
	row(v,"new","Start over","new",true)
	row(v,"log","Company log","history")
	row(v,"home","Main menu","back")

func logbook(sim: Company) -> void:
	var v := panel_frame("Company log",540,1)
	paragraph(v,"%s     /     %s" % [sim.founder,sim.name],21,AMBER)
	paragraph(v,Startups.TITLES[sim.track]+"    /    %d project points    /    $%d off next launch"%[sim.points,sim.savings()],16,MINT)
	paragraph(v,"Week %d    ·    Version %d    ·    %s cash" % [sim.week,sim.product,money(sim.cash)])
	paragraph(v,"%s of %s slots filled. You earn %s per week before $250 in bills." % [number(sim.customers),number(sim.capacity),money(sim.customers*Company.SHOP_FEE)])
	paragraph(v,"%s of $1 billion    ·    %d of 4 stories" % [money(sim.valuation),sim.milestones],17,MINT)
	paragraph(v,"LATEST ACTIVITY",15,AMBER)
	if not sim.history:
		paragraph(v,"You opened the company with $2,000.")
	for line in sim.history:
		paragraph(v,line,17,MUTED)

func release(sim: Company, added: int, motion: bool) -> void:
	var v := panel_frame("Version %d is live"%sim.product,425,-1,false)
	paragraph(v,"%d OF 100 TESTERS FINISHED THE TASK"%sim.rating,15,AMBER)
	var count := paragraph(v,"+%s %s"%[number(added),sim.unit(added)],33,MINT)
	if motion and added>0:
		var tween := count.create_tween()
		tween.tween_method(func(n: int): count.text = "+%s %s"%[number(n),sim.unit(n)],0,added,.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	paragraph(v,"%s total %s   ·   %s valuation"%[number(sim.customers),sim.unit(sim.customers),money(sim.valuation)])
	paragraph(v,"NEXT REQUEST",15,AMBER)
	paragraph(v,"“"+preload("res://design.gd").brief(sim.product+1,sim.track).request+"”",18)
	row(v,"back","Continue","next",true)

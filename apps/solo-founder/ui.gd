extends "res://controls.gd"
## UI lives in logical pixels so the same scene can run on HiDPI and phone screens.
const Config := preload("res://custom_config.gd")
const Team := preload("res://team.gd")
const Company := preload("res://company.gd")
const PRINT := preload("res://art/print.gdshader")
const Startups := preload("res://startups.gd")
const Dock := preload("res://studio_dock.gd")
const DayHUD := preload("res://day_hud.gd")
const Locations := preload("res://locations.gd")
const NightView := preload("res://night_view.gd")
const AllHands := preload("res://all_hands.gd")
var call_view: AllHands
var day_hud: DayHUD
var night: NightView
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
	day_hud = null
	call_view = null
	night = null
	for child in get_children():
		remove_child(child)
		child.queue_free()

func _heading(word: String, x: float, center_y: float, pixels: int, tint: Color) -> void:
	var limit := minf(size.x-x-12.,size.x*(.88 if portrait else .53))
	var target := roundi(pixels*skin.ui.fonts.display_percent/100.)
	var measured := DISPLAY.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,target).x
	var fit := mini(target,floori(target*limit/maxf(1.,measured)))
	if skin.fit_text:
		fit = UiSkin.fitted(DISPLAY,fit,pixels*1.15)
	var width := DISPLAY.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x + 18
	var l := label(self,word,Rect2(x,0,width,pixels*2),pixels,tint,true)
	l.set_meta("ui_group","brand")
	l.add_theme_font_size_override("font_size",maxi(12,fit))
	l.size.x = DISPLAY.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,maxi(12,fit)).x+12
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
	var location := Locations.title().to_upper()
	var length := minf(w-x-108,FACE.get_string_size(location,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+6)
	var picker := button(self,"locations",Rect2(x-6,tag-19,length+68,38))
	picker.tooltip_text = "Choose your city (L)"
	picker.accessibility_name = picker.tooltip_text
	icon(picker,"pin",Vector2(17,19),18,AMBER)
	label(picker,location,Rect2(34,4,length,30),15,PAPER)
	icon(picker,"next",Vector2(length+49,19),17,AMBER)
	var copy: Dictionary = skin.ui.title
	_heading(copy.first,x+pixels*.062,y+pixels*.47,pixels,PAPER)
	_heading(copy.second,x+pixels*.062,y+pixels*1.45,pixels,AMBER)
	if not portrait and menu_y-y-pixels*1.94 > 64 and copy.tagline:
		label(self,copy.tagline,Rect2(x+1,y+pixels*1.94+10,415,37),21).set_meta("ui_group","tagline")
	if has_saves:
		button(self,"continue",Rect2(x,menu_y,bw,bh),"Continue","play",true).set_meta("ui_group","menu")
		menu_y += bh+10
	button(self,"new",Rect2(x,menu_y,bw,bh),"New Game","new" if has_saves else "play",not has_saves).set_meta("ui_group","menu")
	button(self,"guide",Rect2(x,menu_y+bh+10,bw,bh),"How to Play","guide").set_meta("ui_group","menu")
	var pad := 16. if portrait else 32.
	var custom_width := minf(166,w-pad*2-168)
	button(self,"customize",Rect2(w-pad-168-custom_width,pad,custom_width,46),"Customize","pen",false,true).tooltip_text = "Customize your game (K)"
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
		var summary := "%s   /   Day %d   /   %s" % [Startups.TITLES[s.track],s.week,money(s.cash)]
		if s.status != "playing":
			summary += "   /   " + {"won":"Unicorn","sold":"Exited","lost":"Closed"}[s.status]
		selection(v,"slot%d"%i,s.name+"   ·   "+s.founder,summary)

func locations(choice: String, custom: bool, meal: String) -> void:
	var small := size.x<750.
	var compact := size.y<620.
	var pad := 14. if compact or small else 28.
	var w := minf(1040.,size.x-2.*pad)
	var x := (size.x-w)*.5
	var header := 62. if compact or small else 78.
	var top := block(self,Rect2(0,0,size.x,header),surface("panel","080d15df"))
	icon(top,"pin",Vector2(pad+10,header*.5),21,AMBER)
	label(top,"CITIES" if small else "CHOOSE YOUR CITY",Rect2(pad+30,0,size.x-pad*2-100,header),25,PAPER,true)
	icon_button(self,"back",size.x-pad-46,(header-46)*.5,"close","Cancel move")
	if custom:
		var pack := button(top,"place_",Rect2(size.x-pad-192,(header-42)*.5,136,42),"Pack setting","",false,true)
		if not choice:
			pack.add_theme_stylebox_override("normal",style(surface("pressed","16342e"),4,MINT))
	var gap := 6. if compact or small else 9.
	var bw := (w-gap*2.)/3.
	var h := 42. if compact else (47. if small else 50.)
	var y := size.y-pad-50.-3.*(h+gap)
	var detail_h := 79. if small else 68.
	var details := block(self,Rect2(x,y-gap-detail_h,w,detail_h),surface("panel","090e15ef"))
	block(details,Rect2(0,0,3,detail_h),AMBER)
	var active := choice if custom or choice else Locations.current()
	var work := Config.section("workplace")
	var rate := Company.Workforce.rent_for(Locations.current(),work.brands[0].desk)
	label(details,Locations.title(),Rect2(14,2,w-(28 if small else 215),32),19 if small else 23)
	label(details,meal if meal else "No lunch in this pack",Rect2(14,29,w-28,26),15 if small else 17,MINT)
	var rent_box := Rect2(14,52,w-28,22) if small else Rect2(w-210,4,194,30)
	label(details,money(rate)+" per desk on site",rent_box,14 if small else 16,AMBER,false,HORIZONTAL_ALIGNMENT_LEFT if small else HORIZONTAL_ALIGNMENT_RIGHT)
	for i in Locations.IDS.size():
		var id: String = Locations.IDS[i]
		var here := active==id
		var pos := Vector2(x+(i%3)*(bw+gap),y+floori(i/3.)*(h+gap))
		var name_: String = work.regions[id].short if small or bw<265 else Locations.title(id)
		if small and name_=="San Francisco":
			name_ = "SF"
		var b := button(self,"place_"+id,Rect2(pos,Vector2(bw,h)))
		b.accessibility_name = Locations.title(id)
		b.tooltip_text = "%d    /    %s"%[i+1,b.accessibility_name]
		if here:
			b.add_theme_stylebox_override("normal",style(surface("pressed","16342e"),4,MINT))
		if not small:
			label(b,str(i+1),Rect2(12,0,24,h),14,AMBER)
		var inset := 6. if small else 26.
		var text_width := bw-2.*inset
		var pixels := 15 if small else 17
		while pixels>12 and FACE.get_string_size(name_,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>text_width:
			pixels -= 1
		label(b,name_,Rect2(inset,0,text_width,h),pixels,MINT if here else PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	button(self,"move",Rect2(x,size.y-pad-50,w,50),"Use this location","",true)

func how_to() -> void:
	var rules := Config.section("gameplay")
	var v := panel_frame("How to play",662)
	paragraph(v,"YOUR FIRST RELEASE",15,AMBER)
	paragraph(v,"Pick an idea. Press 1 to sketch, or pick Sketch v1 from the task list. Draw a wide box for the main card and a circle for the action button. Test with 100 users for free. Once %d can finish, you can launch."%Company.economy.minimum_score,18)
	if Dock.focused(skin.ui):
		paragraph(v,"Open Choose task (D) to compare work, time and costs. Tap Followers to post and check each network. Project shows your results and goals. Team handles hiring and offices. Open Company for funding.",17)
	paragraph(v,"Grow to $1 billion, sell to a buyer or go public. Each new version can reach more customers. Watch for requests to draw a horizontal line or a check mark.",17)
	paragraph(v,"STARTUP IDEAS",15,AMBER)
	paragraph(v,"Open Setup → Investor requests (U) for a time-limited grant. Meet both the version and score targets when you ship. You keep your equity. In Brainstorm (I), switch between AI and Classic ideas.")
	paragraph(v,"YOUR DAY",15,AMBER)
	paragraph(v,"Press Space to pause, T to jump ahead or click 1× for fast time. Lunch and exercise each give today’s new users %d extra points of seven-day retention. Your team works through both breaks."%rules.schedule.focus)
	paragraph(v,"You can check the time each task takes before you begin. Start one at a time, then watch the clock or press T to finish. Menus pause time. Only sleep moves you to the next day.")
	paragraph(v,"On office days, open your team roster (P) before lunch to eat outside. Invite a coworker for coffee during work hours. After work, ride to the gym and then home. T skips to the next stop.")
	paragraph(v,"Press L to preview cities and local lunches. At 22:00 check the overnight forecast and choose Go to sleep.")
	paragraph(v,"PEOPLE & WORKSPACE",15,AMBER)
	paragraph(v,"Press P to hire people, set your work policy or rent space. Check salaries and rent against your cash. Shared desks cost money on office days. Private offices and headquarters bill daily. In Workspace, draw your company logo and see what you need to open HQ.")
	paragraph(v,"People work from %02d:00 to %02d:00. Meet by video or in person on an office day. Agents keep working while you sleep."%[rules.schedule.work_start,rules.schedule.work_end])
	paragraph(v,"Press Y for product metrics. Choose a priority and compare groups by signup day. Check who activates, pays and comes back. Review what the same customers spend after seven active days.")
	paragraph(v,"ACCELERATORS",15,AMBER)
	paragraph(v,"Press G before your first priced round. Compare entry requirements and funding terms. Join a program to meet mentors and prepare for Demo Day.")
	paragraph(v,"FUNDRAISING",15,AMBER)
	paragraph(v,"Choose your history and market with F during setup. In the studio, F opens Investors. Pitch for funding or let strong usage draw attention. A pivot cancels open talks. Selling shares brings in cash and reduces your ownership.")
	paragraph(v,"CAREER & EXITS",15,AMBER)
	paragraph(v,"Open the office map to start a branch, visit a team, or host an event. Each team stays in its own city and contributes to your product.",16)
	paragraph(v,"Press V to compare buyouts with your share of the company. At $1B you can keep growing and go public. After selling, meet founders, invest your proceeds or start another company. Paying investors back can help you raise again.")
	paragraph(v,"IDEAS & PIVOTS",15,AMBER)
	paragraph(v,"Choose a startup and press I to edit its pitch with "+Team.NAMES[0]+". Reach %d of 25 in your target group to earn a $%d pilot at launch. Switch projects to try a different market. Only your active product earns money and counts toward the goal."%[Company.economy.pilot_score,Company.PILOT_FEE])
	paragraph(v,"DELEGATE",15,AMBER)
	paragraph(v,"Press A for the agent office. Choose a group with Q/E, then click a portrait to hire or assign work. Up to four agents can share each job.")
	paragraph(v,"New agents meet "+Team.NAMES[0]+". Assign at least two agents to work and a pair meets each day. Each project point saves up to $%d on your next launch. Press M to watch the latest meeting."%Company.POINT_VALUE)
	paragraph(v,"Each customer adds $5,000 in private value. Check the company log for pricing and delivery costs. Plans renew weekly. Daily bills cost $%d. If cash hits zero, you close."%Company.BILLS)
	paragraph(v,"Use the game menu or press R to explore. Use WASD or tap the floor, E to interact and Esc to return. Drag to orbit, scroll to zoom and press C for cameras. Hide controls with H or the eye icon. Tap anywhere to bring them back.",16,MUTED)
	row(v,"back","Got it","check",true)

func settings(sound: bool, motion: bool) -> void:
	var v := panel_frame("Settings",283)
	row(v,"sound","Sound effects    "+("On" if sound else "Off"),"sound" if sound else "silent")
	row(v,"motion","Camera motion    "+("On" if motion else "Off"),"camera")
	row(v,"full","Toggle fullscreen","full")

func activities(sim: Company) -> void:
	var v := panel_frame("Activities",705)
	row(v,"audience","Audience & events","talk")
	var options := Company.Activities.offers(sim)
	paragraph(v,"DAY %02d    /    %s AVAILABLE"%[sim.week,money(sim.spendable_cash())],16,MINT)
	if not options:
		paragraph(v,"Add activities in gameplay.json to create tasks for your founder.",16,MUTED)
	for i in options.size():
		var item: Dictionary = options[i]
		paragraph(v,item.title,21)
		paragraph(v,item.description,16,MUTED)
		if item.effect:
			paragraph(v,item.effect,16,MINT)
		if item.blocked:
			paragraph(v,"%dh   ·   %s"%[item.hours,item.blocked],16,AMBER)
		else:
			var finish := sim.clock.finish_time("activity",sim.clock.elapsed,item.hours)
			row(v,"activity_start_%d"%i,"Start   ·   %dh   /   Finish at %s"%[item.hours,finish],"play",true)
		var gap := Control.new()
		gap.custom_minimum_size.y = 6
		v.add_child(gap)
	row(v,"back","Back","back")

func pause_menu(sim: Company, saved: bool) -> void:
	if Dock.focused(skin.ui) and sim.clock.elapsed<=sim.clock.BEDTIME:
		Dock.menu(self,sim,"pause",saved)
		return
	var v := panel_frame("Game menu",699)
	paragraph(v,"%s    /    Day %d" % [sim.name,sim.week],18,AMBER)
	var order: Array = skin.ui.pause_order.duplicate()
	if "programs" not in order:
		order.insert(order.find("career")+1,"programs")
	if "requests" not in order:
		order.insert(order.find("programs"),"requests")
	if "metrics" not in order:
		order.insert(order.find("log")+1,"metrics")
	if "activities" not in order:
		order.insert(1,"activities")
	for id in order:
		if id=="guide" and sim.clock.elapsed<=sim.clock.BEDTIME:
			row(v,"goals","Goals & stories   /   Q","guide")
		match id:
			"requests":
				if sim.status=="playing" and not sim.task and not sim.dilemma() and sim.clock.elapsed<=sim.clock.BEDTIME:
					row(v,id,"Investor requests   /   U","guide")
			"metrics":
				if sim.clock.elapsed<=sim.clock.BEDTIME:
					row(v,id,"Product metrics   /   Y","history")
			"activities":
				if Config.section("gameplay").activities and not sim.task and sim.clock.elapsed<=sim.clock.BEDTIME:
					row(v,id,"Activities   /   J","play")
			"back": row(v,id,"Resume","play",true)
			"career": row(v,id,"Career & audience","work")
			"programs":
				if sim.clock.elapsed<=sim.clock.BEDTIME:
					row(v,"programs","Accelerators   /   G","guide")
			"locations": row(v,id,"Move   /   "+Locations.title(),"pin")
			"log": row(v,id,"Company log","history")
			"guide": row(v,id,"How to play","guide")
			"settings": row(v,id,"Settings","settings")
			"customize": row(v,id,"Customize","pen")
			"home": row(v,id,"Main menu" if saved else "Leave without saving","back")

func show_restore_hint() -> void:
	var hint := label(self,"Tap anywhere or press H to show controls",Rect2(0,size.y-66,size.x,42),16,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	hint.add_theme_color_override("font_shadow_color",Color.BLACK)
	hint.add_theme_constant_override("shadow_offset_y",2)
	hint.create_tween().tween_property(hint,"modulate:a",0.,.4).set_delay(1.6)

func _stat(b: Control, x: float, w: float, key: String, value: String, tint := PAPER) -> void:
	var compact := b.size.y < 60
	var title := Rect2(x,3 if compact else 9,w-4,20)
	var amount := Rect2(x,20 if compact else 27,w-4,26 if compact else 31)
	label(b,key,title,12 if compact else 13,MUTED)
	var px := clampi(floori(22.*(w-6)/FACE.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x),12,19 if compact else 22)
	label(b,value,amount,px,tint)

func _short(n: int) -> String:
	if n>=1_000_000_000:
		return "%.1fB"%(n/1_000_000_000.)
	if n>=1_000_000:
		return "%.1fM"%(n/1_000_000.)
	if n>=10_000:
		return "%dk"%floori(n/1000.)
	return str(n)

func office(sim: Company, saved: bool, meal := "", animate := true) -> void:
	if Dock.focused(skin.ui):
		Dock.render(self,sim,saved,meal,animate)
		return
	var w := size.x
	var h := size.y
	var pad := 12 if portrait else 29
	var ww := w-2*pad
	var phone := w < 750
	var header := 50 if phone else 66
	var social_w := clampf(ww*.15,130.,166.)
	var metrics := button(self,"log",Rect2(pad,pad,ww-105-(0. if phone else social_w+8.),header))
	metrics.accessibility_name = "Company log"
	if phone:
		var span := metrics.size.x-14.
		var narrow := span < 365
		var seats := "%s / %s"%[_short(sim.customers),_short(sim.capacity)] if narrow else "%s / %s"%[number(sim.customers),number(sim.capacity)]
		_stat(metrics,9,span*.31,"DAY %02d"%sim.week,"$"+_short(sim.cash) if narrow else money(sim.cash),MINT)
		_stat(metrics,9+span*.31,span*.36,sim.unit().to_upper()+("" if narrow else " / SLOTS"),seats)
		_stat(metrics,9+span*.67,span*.33,"MARKET CAP" if sim.career.is_public else "VALUE","$"+_short(sim.valuation) if narrow else money(sim.valuation),AMBER)
	else:
		var step := (metrics.size.x-48)/5.
		_stat(metrics,21,step,"DAY %02d"%sim.week,sim.name)
		_stat(metrics,21+step,step,"CASH",money(sim.cash),MINT)
		_stat(metrics,21+step*2,step,sim.unit().to_upper()+"   /   SLOTS","%s  /  %s"%[number(sim.customers),number(sim.capacity)])
		_stat(metrics,21+step*3,step,Startups.TITLES[sim.track].to_upper(),"Version %d"%sim.product if sim.product else "Unreleased")
		var valuation_label := "MARKET CAP" if sim.career.is_public else ("UNICORN" if sim.valuation>=Company.GOAL else "VALUATION   /   $1B")
		_stat(metrics,21+step*4,step,valuation_label,money(sim.valuation),AMBER)
		icon(metrics,"history",Vector2(metrics.size.x-23,33),20,MUTED)
	var y := pad+(header-46)*.5
	icon_button(self,"toggle_hud",w-pad-98,y,"eye","Hide controls (H). Tap anywhere to restore.")
	icon_button(self,"pause",w-pad-46,y,"menu","Game menu")
	var ay := float(pad+header+(8 if phone else 14))
	var staff := sim.jobs.size()-sim.jobs.count("vacant")
	# Keep both teams on the existing top row, away from the founder.
	var agents := button(self,"agents",Rect2(pad,ay,46 if phone else 84,46),"","desk" if phone else "")
	agents.accessibility_name = "Agents   %d / %d"%[staff,sim.jobs.size()]
	agents.tooltip_text = "Agent office (A)   /   Assign overnight jobs"
	var office := sim.work_info()
	var leg := sim.journey()
	var people := button(self,"people",Rect2(pad+104 if phone else pad+91,ay,46 if phone else 84,46),"","team" if phone else "")
	people.accessibility_name = "People and workspace"
	people.tooltip_text = "People (P)   /   Hire, meet and choose a workplace"
	if not phone:
		for item in [[agents,"Agents",staff],[people,"People",office.headcount]]:
			label(item[0],item[1],Rect2(3,0,57,46),16,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
			label(item[0],str(item[2]),Rect2(57,0,22,46),16,MINT,false,HORIZONTAL_ALIGNMENT_CENTER)
	var board := button(self,"ideas",Rect2(pad+52,ay,46,46) if phone else Rect2(pad,ay+54,175,44),"" if phone else "Ideas & pivot","guide",false,true)
	board.accessibility_name = "Ideas & pivot"
	board.tooltip_text = "Brainstorm with "+Team.NAMES[0]+" or switch projects (I)"
	if sim.task:
		board.disabled = true
		board.modulate.a = .48
		board.tooltip_text = "Finish your current task before changing ideas."
	if sim.published:
		if phone:
			icon_button(self,"live",pad,ay+52,"play","Try live app")
		else:
			button(self,"live",Rect2(pad,ay+106,175,44),"Try live app","play",false,true)
	if sim.meeting:
		var caption := "%d pts · $%d off"%[sim.points,sim.savings()] if sim.points else "Last meeting"
		var watch := button(self,"meeting",Rect2(pad+(52 if sim.published else 0),ay+52,46,46) if phone else Rect2(pad,ay+(158 if sim.published else 106),175,44))
		icon(watch,"talk",Vector2(23,22),20,MINT)
		if not phone:
			label(watch,caption,Rect2(42,0,131,44),16)
		watch.tooltip_text = "Watch the last meeting (M). Each point saves up to $%d on your next launch."%Company.POINT_VALUE
		watch.accessibility_name = "Watch the last meeting. "+caption
	day_hud = DayHUD.new()
	day_hud.size = DayHUD.COMPACT_SIZE if phone else Vector2(229,191)
	day_hud.position = Vector2(w-pad-day_hud.size.x-(0 if phone else 54),ay)
	if phone:
		Dock.followers(self,sim,Rect2(day_hud.position.x,day_hud.get_rect().end.y+8.,day_hud.size.x,44.))
	else:
		Dock.followers(self,sim,Rect2(metrics.get_rect().end.x+8.,pad,social_w,header))
	var camera_y := ay
	if phone:
		camera_y += 104 if sim.published or sim.meeting else 52
	icon_button(self,"camera",pad if phone else w-pad-46,camera_y,"camera","Change camera (C)")
	icon_button(self,"reset",pad+52 if phone else w-pad-46,camera_y if phone else ay+54,"reset","Reset camera")
	# Keep the phone controls within the two existing columns at the left edge.
	zoom_buttons(self,Vector2(pad,camera_y+52) if phone else Vector2(w-pad-46,ay+106),phone)
	var extra := int(not sim.published.is_empty())+int(not sim.meeting.is_empty())
	var walk_at := Rect2(pad,camera_y+98,98,46) if phone else Rect2(pad,ay+106+extra*52,175,44)
	var walk := button(self,"walk",walk_at)
	icon(walk,"walk",Vector2(22 if phone else 31,22),21,MINT)
	label(walk,"Walk",Rect2(40 if phone else 58,0,56,44),17)
	walk.accessibility_name = "Walk around the office" if office.at_office and sim.clock.phase in [1,2,3] else "Walk around the loft"
	walk.tooltip_text = walk.accessibility_name+" (R)"
	if leg and leg.scene!="home":
		walk.disabled = true
		walk.visible = false
	elif sim.task.get("id") in ["meet","call","mentor"]:
		walk.disabled = true
		walk.modulate.a = .48
		walk.tooltip_text = "Finish the meeting first."
	add_child(day_hud)
	day_hud.set_meta("ui_group","clock")
	for item in get_children():
		match item.get_meta("ui_id",""):
			"log","toggle_hud","pause": item.set_meta("ui_group","header")
			"agents","people","ideas","meeting","live","walk": item.set_meta("ui_group","team")
			"camera","reset","zoom_in","zoom_out": item.set_meta("ui_group","camera")
	day_hud.command.connect(command.emit)
	day_hud.open(sim,phone,office)
	if sim.task:
		day_hud.show_task(self,pad)
		if leg.get("scene")=="allhands":
			# Keep the time controls and the task's progress bar usable.
			var top := maxf(camera_y+106.,day_hud.get_rect().end.y+52.)+8. if phone else ay+8.
			var bottom := h-pad-(98. if saved else 134.)
			var x := float(pad) if phone else walk_at.end.x+14.
			var right := w-pad if phone else day_hud.position.x-16.
			video_wall(sim,animate,Rect2(x,top,right-x,bottom-top))
		if not saved:
			label(self,"Progress is temporary",Rect2(pad,h-pad-118,ww,29),15,DANGER,false,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var bar: Dictionary = skin.ui.bar
	var bounds := preload("res://action_bar.gd").render(self,sim,bar,pad)
	var start := bounds.position.y
	var bar_w := minf(ww,1112.)
	var left := (w-bar_w)*.5
	# On short landscape screens the hint and warning must fit between rails.
	if not phone and start-94 < maxf(walk_at.end.y,day_hud.get_rect().end.y):
		left = walk_at.end.x+8.
		bar_w = day_hud.position.x-left-8.
	if not saved:
		var warning_y := start-94 if bar.show_hint else start-36
		var warning := "Storage unavailable. Progress is temporary." if bar_w>=310 else "Progress is temporary."
		label(self,warning,Rect2(left,warning_y,bar_w,29),15,DANGER,false,HORIZONTAL_ALIGNMENT_CENTER)
	if not bar.show_hint:
		return
	if leg.get("key")=="wake":
		_departure(sim.founder,leg.hint,Rect2(left,start-66,bar_w,58),phone)
		return
	var first: String = Startups.PITCHES[sim.track]
	if sim.ideas[sim.track]:
		first = sim.ideas[sim.track]
	var lead: String = sim.history[0] if sim.history else first
	if sim.clock.elapsed == sim.clock.BEDTIME:
		lead = "Bedtime   /   Choose End day to review the numbers and sleep."
	elif leg:
		lead = leg.hint
		if leg.key=="terrace":
			lead += "    /    "+meal
	elif sim.clock.activity=="lunch" and meal:
		lead = meal+"    /    "+Locations.title()
	elif sim.clock.activity in ["lunch","exercise"]:
		lead = "Taking a break   /   +%d points to seven-day retention"%sim.clock.schedule.focus if sim.product else "Take a break to help new users stick around after launch."
	elif sim.journal.active(sim) and bar_w>=310:
		Dock._objective(self,sim,left,start,bar_w,phone,animate)
		return
	elif sim.career_info().offer and not sim.career.is_public:
		lead = "A buyer is interested. Open Career to compare the offer with staying independent."
	elif sim.accelerator.busy and sim.program_info().state=="offer":
		lead = sim.accelerator.news
	elif sim.funding.state == "offer":
		lead = "A term sheet arrived. Open Investors to review the offer."
	elif sim.funding.state == "pending" and sim.funding.info(sim.metrics()).inbound:
		lead = "Investors reached out about your growth. Check your inbox."
	var msg := label(self,lead,Rect2(left,start-64,bar_w,53),16 if phone or bar_w<450 else 19,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	msg.set_meta("ui_group","hint")
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_color_override("font_shadow_color",Color.BLACK)
	msg.add_theme_constant_override("shadow_offset_y",2)

func video_wall(sim: Company, animate: bool, area: Rect2) -> void:
	call_view = AllHands.new()
	call_view.name = "AllHands"
	call_view.motion = animate
	call_view.size = area.size.min(Vector2(960,520))
	call_view.position = (area.get_center()-call_view.size*.5).round()
	add_child(call_view)
	call_view.open(Company.Gatherings.presentation(sim))
	call_view.seek(sim.journey().progress)

# Use the existing hint area so the dialogue never covers the door or the clock.
func _departure(founder: String, route: String, slot: Rect2, phone: bool) -> void:
	var line: String = Config.section("office").journey.departure_line
	var caption := Panel.new()
	caption.name = "Departure"
	caption.set_meta("ui_group","hint")
	caption.mouse_filter = MOUSE_FILTER_IGNORE
	caption.add_theme_stylebox_override("panel",style(surface("panel","09101dda"),6))
	var width := minf(slot.size.x,clampf(12.*line.length()+48.,420.,750.))
	caption.size = Vector2(width,slot.size.y)
	caption.position = slot.position+Vector2((slot.size.x-width)*.5,0.)
	add_child(caption)
	label(caption,founder+"   /   "+route,Rect2(8,2,width-16.,21),14 if phone else 15,AMBER,false,HORIZONTAL_ALIGNMENT_CENTER)
	var quote := label(caption,"“"+line+"”",Rect2(8,20,width-16.,35),17 if phone else 21,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	if quote.get_theme_font("font").get_string_size(quote.text,HORIZONTAL_ALIGNMENT_LEFT,-1,quote.get_theme_font_size("font_size")).x>width-16.:
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quote.add_theme_font_size_override("font_size",14 if phone else 16)
		quote.add_theme_constant_override("line_spacing",-2)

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
	var height := 268. if plan.disabled else (459. if closes else 380.)
	var v := panel_frame(plan.title,height,-1)
	paragraph(v,"DAY %02d    /    %s CASH" % [sim.week,money(sim.cash)],15,AMBER)
	if plan.disabled:
		paragraph(v,plan.disabled,18)
		row(v,"back","Back","back")
		return
	paragraph(v,plan.detail,18)
	paragraph(v,plan.effect,21,MINT)
	var finish := sim.clock.finish_time(id,sim.clock.elapsed)
	paragraph(v,"%dh    ·    Finish at %s"%[sim.clock.hours(id),finish],19)
	paragraph(v,"%s in cash on completion. Bills settle at night."%money(maxi(balance,0)),16,MUTED)
	if closes:
		paragraph(v,"This spends your last dollar. The company will close.",17,DANGER)
	row(v,"commit","Close company" if closes else "Start task","play",true)

func story(sim: Company) -> void:
	var d := sim.dilemma()
	var v := panel_frame(d.title,466 if d.options[0].has("outcome") else 418,1,false)
	paragraph(v,"CUSTOMER STORY     /     NO TIME COST",15,AMBER)
	paragraph(v,d.text,18)
	for i in d.options.size():
		selection(v,"option%d"%i,"%d    %s"%[i+1,d.options[i].title],d.options[i].effect)
		if d.options[i].get("locked",false):
			var locked: Button = v.get_child(-1)
			locked.disabled = true
			locked.modulate.a = .55

func ending(sim: Company) -> void:
	var won := sim.status == "won"
	var v := panel_frame("Unicorn" if won else "Out of cash",531 if sim.accelerator.album else 469,-1,false)
	paragraph(v,"DAY %02d     /     %s" % [sim.week,sim.name],15,AMBER)
	paragraph(v,sim.history[0] if sim.history else ("You reached $1 billion!" if won else "You ran out of cash."),21)
	paragraph(v,"%s %s   ·   %s valuation" % [number(sim.customers),sim.unit(sim.customers),money(sim.valuation)],17,MUTED)
	var ownership: float = sim.career_info().founder
	paragraph(v,"Your stake    %.1f%%    /    %s" % [ownership,money(roundi(sim.valuation*ownership/100.))],17,MINT)
	if won:
		paragraph(v,"Keep your company to unlock a larger market. Open Career to explore a sale or an IPO.",17)
		row(v,"grow","Keep growing","next",true)
	elif sim.career.exits:
		row(v,"career","Continue your career","work",true)
	else:
		row(v,"new","Start over","new",true)
	if sim.accelerator.album:
		row(v,"program_album","Acceptance photos","camera")
	row(v,"log","Company log","history")
	row(v,"home","Main menu","back")

func logbook(sim: Company) -> void:
	var v := panel_frame("Company log",540,1)
	paragraph(v,"%s     /     %s" % [sim.founder,sim.name],21,AMBER)
	paragraph(v,Startups.TITLES[sim.track]+"    /    %d project points    /    $%d off next launch"%[sim.points,sim.savings()],16,MINT)
	paragraph(v,"Day %d    ·    Version %d    ·    %s cash" % [sim.week,sim.product,money(sim.cash)])
	paragraph(v,"%s of %s %s in use. You earn %s per day before costs." % [number(sim.customers),number(sim.capacity),sim.capacity_label(),money(sim.recurring)])
	if sim.track in Startups.NEW_IDS:
		paragraph(v,"New plan %s/day   ·   %s costs %s per %s per day."%[money(sim.unit_price),Company.Business.label(sim.track),money(sim.unit_cost),sim.unit(1)],16,MUTED)
	var work := sim.work_info()
	if work.headcount or work.rent:
		paragraph(v,"%d on payroll    /    %s wages    /    %s rent today"%[work.headcount,money(work.payroll),money(work.rent)],16)
	paragraph(v,"%s valuation    ·    %d of 4 stories" % [money(sim.valuation),sim.milestones],17,MINT)
	paragraph(v,"Private rounds %s    /    %.1f%% founder ownership" % [money(sim.funding.raised),sim.career_info().founder],17)
	if sim.status=="playing" and sim.clock.elapsed<=sim.clock.BEDTIME:
		row(v,"metrics","Product metrics   /   Y","history")
	paragraph(v,"LATEST ACTIVITY",15,AMBER)
	if not sim.history:
		paragraph(v,"Opening balance   ·   "+money(sim.cash))
	for line in sim.history:
		paragraph(v,line,17,MUTED)

func release(sim: Company, added: int, motion: bool) -> void:
	var v := panel_frame("Version %d is live"%sim.product,540 if sim.grant_news else 495,-1,false)
	paragraph(v,"%d OF 100 TESTERS FINISHED THE TASK"%sim.rating,15,AMBER)
	var count := paragraph(v,"+%s %s"%[number(added),sim.unit(added)],33,MINT)
	if motion and added>0:
		var tween := count.create_tween()
		tween.tween_method(func(n: int): count.text = "+%s %s"%[number(n),sim.unit(n)],0,added,.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	paragraph(v,"%s total %s   ·   %s valuation"%[number(sim.customers),sim.unit(sim.customers),money(sim.valuation)])
	if sim.grant_news:
		paragraph(v,sim.grant_news,17,MINT if sim.grant_news.contains("+$") else AMBER)
	paragraph(v,"NEXT REQUEST",15,AMBER)
	paragraph(v,"“"+preload("res://design.gd").brief(sim.product+1,sim.track).request+"”",18)
	var kind := sim.appearances.release_kind(sim)
	if kind and not sim.appearances.reason(sim,kind):
		row(v,"compose_"+kind,"Choose launch channels" if kind=="launch" else "Announce update","talk",true)
	elif not kind:
		paragraph(v,"Shared with your audience",16,MINT)
	else:
		paragraph(v,"Announce this release tomorrow in Audience.",16,MUTED)
	row(v,"back","Continue","next",not kind)

func work_policy(selected: String, commute := "") -> void:
	var v := panel_frame("Work policy",625)
	var brand: Dictionary = Config.section("workplace").brands[0]
	if not commute:
		commute = Config.section("office").journey.transport
	paragraph(v,"OFFICE COMMUTE",15,AMBER)
	var transport := HBoxContainer.new()
	transport.add_theme_constant_override("separation",8)
	v.add_child(transport)
	for mode in ["tram","car"]:
		var b := button(transport,"start_transport_"+mode,Rect2(0,0,120,46))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 46.
		var text := "Take the tram" if mode=="tram" else "Drive a car"
		var caption := label(b,text,Rect2(0,0,120,46),17,MINT if mode==commute else PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
		caption.anchor_right = 1.
		caption.offset_right = 0.
		b.accessibility_name = text
		if mode==commute:
			b.add_theme_stylebox_override("normal",style(MINT.darkened(.86),4,MINT))
	paragraph(v,"CHOOSE A WORK POLICY",15,AMBER)
	var rate := money(Company.Workforce.rent_for(Locations.current(),brand.desk))
	for choice in [
		["remote","Remote","Home office  ·  No rent"],
		["hybrid","Hybrid","%d of %d days  ·  "%[Config.section("workplace").hybrid_days.size(),Config.section("workplace").cycle_days]+rate+" per desk on site"],
		["office","In person","Every day  ·  "+rate+" per desk"]
	]:
		selection(v,"start_policy_"+choice[0],choice[1],choice[2])
		if selected==choice[0]:
			var active := v.get_child(-1)
			active.add_theme_stylebox_override("normal",style(surface("pressed","162f30"),4,MINT))
			icon(active,"check",Vector2(minf(size.x-108.,371.)-14,19),18,MINT)
	paragraph(v,"Office days start at %s. Hybrid and in-person work use one of %d office slots."%[brand.name,Config.section("workplace").office_limit],16,MUTED)
	row(v,"back","Back to ideas","back")

func profile(boom: bool, repeat: bool, returning := false) -> void:
	var v := panel_frame("Starting conditions",570)
	paragraph(v,"FOUNDER HISTORY",14,AMBER)
	if returning:
		paragraph(v,"Your previous returns earned investor introductions." if repeat else "Build credibility with a working product. Your past exits remain on your record.")
	else:
		selection(v,"first","First-time founder","Build credibility with a working demo.")
		selection(v,"repeat","Returned capital","Investors remember your last exit.")
	paragraph(v,"FUNDING MARKET",14,AMBER)
	selection(v,"selective","Selective market","Investors look for proof of demand.")
	selection(v,"boom","2021 boom","Faster decisions and better terms.")
	for child in v.get_children():
		if child.name in [("repeat" if repeat else "first"),("boom" if boom else "selective")]:
			child.add_theme_stylebox_override("normal",style(surface("pressed","162f30"),4,MINT))
			icon(child,"check",Vector2(minf(size.x-108.,371.)-14,19),18,MINT)
	row(v,"back","Back to ideas","check",true)

func overnight(sim: Company, motion: bool) -> void:
	night = NightView.new()
	night.size = size
	add_child(night)
	night.command.connect(command.emit)
	night.open(sim,motion)

func sunrise() -> void:
	var curtain := block(self,Rect2(Vector2.ZERO,size),Color.BLACK)
	var reveal := curtain.create_tween()
	reveal.tween_property(curtain,"modulate:a",0.,.52).set_trans(Tween.TRANS_SINE)
	reveal.tween_callback(curtain.queue_free)

func bedtime(sim: Company) -> void:
	var text: Dictionary = Config.section("story").night
	var bid: Dictionary = sim.career_info().offer
	var deadline: bool = not bid.is_empty() and bid.days==1
	var plan := sim.night_plan()
	var v := panel_frame(text.title,(671 if deadline else 604)+(35 if plan.serving else 0)+(128 if plan.payroll or plan.rent or plan.people else 0),-1)
	var balance: int = sim.cash + plan.net
	var income: int = plan.billing.total
	paragraph(v,"DAY %02d    /    %s"%[sim.week,Locations.title().to_upper()],15,AMBER)
	paragraph(v,"Overnight forecast",22)
	paragraph(v,"%s paying %s   ·   +%s new users today"%[number(sim.customers),sim.unit(sim.customers),number(sim.live_signups())],16,MUTED)
	var rows := [["Cash now",sim.cash],["Subscriptions",income],["Overnight agents",plan.agent_net],["Daily bills",-Company.BILLS]]
	if plan.serving:
		rows.insert(2,[Company.Business.label(sim.track),-plan.serving])
	if plan.people_net:
		rows.append(["Day team",plan.people_net])
	if plan.payroll:
		rows.append(["Payroll",-plan.payroll])
	if plan.rent:
		rows.append(["Workspace",-plan.rent])
	for entry in rows:
		var line := HBoxContainer.new()
		v.add_child(line)
		var key := label(line,entry[0],Rect2(),17)
		key.size_flags_horizontal = SIZE_EXPAND_FILL
		var amount := label(line,money(entry[1]),Rect2(),17,MUTED if entry[1]==0 else (DANGER if entry[1]<0 else PAPER))
		amount.custom_minimum_size.x = FACE.get_string_size(amount.text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+4.
	if plan.people:
		paragraph(v,"Day team   /   "+plan.people,15,MUTED)
	if plan.agents:
		paragraph(v,"Overnight   /   "+plan.agents,15,MUTED)
	block(v,Rect2(),LINE).custom_minimum_size.y = 1
	paragraph(v,"%s at 07:00    /    %s%s net" % [money(maxi(0,balance)),"+" if plan.net>0 else "",money(plan.net)],19,MINT if balance>0 else DANGER)
	if balance <= 0:
		var advice := "Try freelance work first." if not sim.clock.schedule_error("work") else "Check agent contracts or pending offers first."
		paragraph(v,"This will close your company. "+advice,16,DANGER)
	if deadline:
		row(v,"career","Review expiring buyout","work")
	if sim.accelerator.busy:
		var program := sim.program_info()
		if program.state=="offer":
			row(v,"programs","Last chance to accept" if program.days==1 else "Review program offer","guide")
		elif program.state=="active" and program.days==1:
			row(v,"programs","Last day for Demo Day","guide")
	var working := sim.jobs.size()-sim.jobs.count("vacant")-sim.jobs.count("idle")
	var assign := row(v,"agents","Night shift   /   %d assigned"%working,"desk")
	assign.tooltip_text = "Assign overnight work (A) and return to the forecast."
	var sleep_button := row(v,"sleep","Close company" if balance<=0 else text.sleep,"next",true)
	if balance > 0:
		sleep_button.tooltip_text = "Go to sleep (S)"
	if sim.product:
		var note := "%s trials paying tonight"%number(plan.converting)
		if plan.billing.renewal:
			var changes: Dictionary = plan.billing.renewal
			note += "   ·   %d cancelled   ·   %d%% NRR"%[changes.cancelled,roundi(100.*changes.retained/changes.opening)]
		row(v,"metrics",note,"history")
	row(v,"back","Back to studio","back")

func investors(sim: Company) -> void:
	var m := sim.metrics()
	var info := sim.funding_info()
	var v := panel_frame("Investors",717,1)
	row(v,"programs","Accelerators   /   G","guide")
	row(v,"career","Career & exits","work")
	paragraph(v,"%s    /    %s"%[info.round.to_upper(),"2021 BOOM" if info.boom else "SELECTIVE MARKET"],15,AMBER)
	paragraph(v,info.title,25)
	paragraph(v,info.text)
	if info.state == "offer":
		paragraph(v,"%s for %.1f%% equity"%[money(info.amount),info.equity],23,MINT)
		paragraph(v,"Pre-money   %s     /     Post-money   %s"%[money(info.pre),money(info.post)],16)
		paragraph(v,"Your stake    %.1f%%   →   %.1f%%"%[info.founder,info.after],19,AMBER)
	paragraph(v,info.advice,17,MUTED)
	if info.can_pitch:
		row(v,"raise","Send "+info.round+" pitch","next",true)
	elif info.state == "offer":
		row(v,"accept_round","Accept "+money(info.amount),"check",true)
		row(v,"decline_round","Decline offer","close")
	paragraph(v,"PRODUCT    /    "+Startups.TITLES[sim.track].to_upper(),15,AMBER)
	paragraph(v,"%s paying %s    ·    %s per day"%[number(m.customers),sim.unit(m.customers),money(m.revenue)],18)
	paragraph(v,"%s daily users    /    %s weekly"%[number(m.users),number(m.weekly)],18,MINT)
	var series := sim.audience.recent_users(sim.track)
	if series.size() > 1:
		_activity_chart(v,series)
	if m.retention >= 0:
		paragraph(v,"%d%% day 7 retention    /    %d%% DAU/WAU"%[m.retention,m.stickiness],18)
		paragraph(v,"The first number tracks new users who came back a week later. The second shows how many weekly users were active yesterday.",15,MUTED)
	else:
		paragraph(v,"Keep this product live for %d more days to measure seven-day retention and daily use."%(8-m.samples),15,MUTED)
	row(v,"metrics","Product metrics   /   Y","history")
	paragraph(v,"OWNERSHIP    /    "+("PRIOR EXIT" if info.repeat_founder else "FIRST-TIME FOUNDER"),15,AMBER)
	paragraph(v,"%.1f%% yours    ·    %s raised"%[info.founder,money(info.raised)],18)
	if not sim.career.is_public:
		paragraph(v,"Selling shares funds your company. Only paying customers count toward the $1B goal.",15,MUTED)

func _activity_chart(v: Control, series: Array[int]) -> void:
	var chart := HBoxContainer.new()
	chart.custom_minimum_size.y = 68
	chart.add_theme_constant_override("separation",5)
	v.add_child(chart)
	var peak: int = series.max()
	for i in series.size():
		var column := VBoxContainer.new()
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		column.alignment = BoxContainer.ALIGNMENT_END
		chart.add_child(column)
		var users := number(series[i]) if series[i]<10000 else "%.0fk"%(series[i]/1000.)
		label(column,users,Rect2(),13,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		var bar := block(column,Rect2(),MINT if i==series.size()-1 else Color("31756c"))
		bar.custom_minimum_size.y = maxf(3.,44. * series[i]/peak)
	paragraph(v,"Daily users over the last %d active days"%series.size(),14,MUTED)

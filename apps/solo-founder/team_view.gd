extends "res://controls.gd"
## The labels use the office camera's screen projection, in logical pixels.
const Team := preload("res://team.gd")
const Company := preload("res://company.gd")
const Office := preload("res://agent_office.gd")
const ROLES := ["contract","sales","hosting","idle"]
const GLYPHS := ["work","pitch","scale","time"]
var _office: Office
var _badges := {}
var _top := 0.
var _bottom := 0.
var _selected := 0
var _small := false
var _replay: Button
var _dialogue: Control
var _reset: Button

func open(sim: Company, office: Office, feed: Texture2D, selected: int) -> void:
	_office = office
	_selected = selected
	_small = size.x<800
	_top = 110. if _small else (66. if size.y<610 else 81.)
	_bottom = 171. if _small else (104. if size.y<610 else 139.)
	mouse_filter = MOUSE_FILTER_IGNORE
	var scene := TextureRect.new()
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.size = size
	scene.mouse_filter = MOUSE_FILTER_IGNORE
	scene.texture = feed
	add_child(scene)
	_header(sim)
	_inspector(sim)
	for i in Team.MEMBERS[Team.room(selected)]:
		_marker(i,sim.jobs[i])
	if sim.meeting:
		var x := 12. if _small else 22.
		var caption := "%d pts · $%d off"%[sim.points,sim.savings()] if sim.points else "Last meeting"
		var rect := Rect2(65,8,137,44) if _small else Rect2(x,_top+10,195,44)
		_replay = button(self,"meeting",rect,caption,"" if _small else "talk",false,true)
		_replay.tooltip_text = "Replay last meeting (M). Each point saves up to $%d on your next launch."%Company.POINT_VALUE
		_replay.accessibility_name = "Replay last meeting. "+caption
		_dialogue = preload("res://meeting_view.gd").new()
		_dialogue.size = size
		_dialogue.command.connect(func(id: String): command.emit(id))
		add_child(_dialogue)
		_dialogue.prepare(sim,office,_top,_bottom)
	zoom_buttons(self,Vector2(size.x-55 if _small else _reset.position.x,_top+8 if _small else _reset.position.y+52))
	_office.framed.connect(_project)
	_office.frame(size,_top+minf(size.x*.04,55.),_bottom)

func _exit_tree() -> void:
	if is_instance_valid(_office) and _office.framed.is_connected(_project):
		_office.framed.disconnect(_project)

func _portrait(parent: Control, index: int, pos: Vector2, diameter: float, rim: Color) -> void:
	var face := TextureRect.new()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.size = Vector2.ONE*diameter
	face.position = pos
	face.texture = Team.PORTRAITS[index]
	face.mouse_filter = MOUSE_FILTER_IGNORE
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://art/avatar.gdshader")
	shader.set_shader_parameter("rim",rim)
	face.material = shader
	parent.add_child(face)

func _header(sim: Company) -> void:
	var pad := 12. if _small else 22.
	var height := 60. if _small else _top
	var narrow := size.x<1070.
	var cash := money(sim.cash)
	var bar := block(self,Rect2(0,0,size.x,_top),surface("panel","080e16ed"))
	bar.set_meta("ui_group","header")
	bar.mouse_filter = MOUSE_FILTER_STOP
	icon_button(bar,"back",pad,height*.5-23,"back","Back to studio  ·  Esc")
	if not (_small and sim.meeting):
		label(bar,"AGENT OFFICE",Rect2(pad+58,0,206,height),21 if narrow else 30,PAPER,true)
	if not narrow or size.x>=535 and _small:
		var people := button(bar,"people",Rect2(size.x-pad-233,height*.5-22,106,44),"People","",false,true)
		people.tooltip_text = "Human teammates and workspaces (P)"
	label(bar,cash,Rect2(size.x-pad-163,0,163,height),18 if narrow else 21,MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var tabs := minf(505.,size.x-(2*pad if _small else (351. if narrow else 552.)))
	var x := (size.x-tabs)*.5 + (0 if _small else (24 if narrow else -18))
	var y := height if _small else height*.5-23
	var group := Team.room(_selected)
	# A custom office name can be longer than its neighbours on a phone.
	var widths := PackedFloat32Array()
	var total := 0.
	for room in Team.ROOMS:
		var weight := FACE.get_string_size(room,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+26.
		widths.append(weight)
		total += weight
	for i in 3:
		var w: float = tabs*widths[i]/total if _small else tabs*[.27,.355,.375][i]
		var tab := button(bar,"seat%d"%Team.MEMBERS[i][0],Rect2(x,y,w-3,44))
		var text: String = Team.ROOMS[i]
		var fg := AMBER if group==i else MUTED
		tab.accessibility_name = text
		tab.tooltip_text = "%s   ·   %d teammates"%[text,Team.MEMBERS[i].size()]
		tab.add_theme_stylebox_override("normal",style(Color("ffffff0d") if group==i else Color.TRANSPARENT,5))
		label(tab,text,Rect2(0,0,w-3,44),15 if _small else 18,fg,false,HORIZONTAL_ALIGNMENT_CENTER)
		if group==i:
			block(tab,Rect2(8,42,w-19,2),AMBER)
		x += w
	_reset = icon_button(self,"recenter",209. if _small else size.x-pad-46,7. if _small else _top+10,"reset","Reset camera  ·  C")

func _marker(index: int, job: String) -> void:
	var short := size.x<1040 or size.y<620
	var tiny := size.x<530
	var active := index==_selected
	var staff := job!="vacant"
	var name_text: String = Team.NAMES[index]
	var tech := Team.tool(index)
	if staff and not short:
		tech += "  ·  "+job.capitalize()
	var h := 43. if short else 56.
	var fs := 16 if short else 21
	var font_px := 12 if short else 14
	var measure := FACE.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	measure = maxf(measure,FACE.get_string_size(tech,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px).x)
	var w := minf(size.x*.48,ceilf(measure)+h+19.)
	var badge := button(self,"seat%d"%index,Rect2(0,0,w,h))
	badge.tooltip_text = name_text+"   ·   "+(job.capitalize() if staff else "Available to hire")
	badge.accessibility_name = badge.tooltip_text+"   ·   "+Team.tool(index)
	_badges[index] = badge
	var rim := AMBER if active else (MINT if staff else Color("f6eee1"))
	var dark := surface("button","0b1017f5" if active else "0b1017dc")
	var bg := style(dark,int(h*.5),AMBER if active else LINE)
	bg.shadow_color = Color("01050b6c")
	bg.shadow_size = 6
	bg.shadow_offset = Vector2(0,3)
	badge.add_theme_stylebox_override("normal",bg)
	badge.add_theme_stylebox_override("hover",style(surface("hover","1a2636"),int(h*.5),AMBER))
	badge.add_theme_stylebox_override("pressed",style(surface("pressed","334055"),int(h*.5),AMBER))
	badge.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,int(h*.5),PAPER))
	_portrait(badge,index,Vector2(3,3),h-6,rim)
	if staff:
		var dot := Panel.new()
		dot.add_theme_stylebox_override("panel",style(MINT,8,INK))
		dot.position = Vector2(h-14,h-14)
		dot.size = Vector2(11,11)
		dot.mouse_filter = MOUSE_FILTER_IGNORE
		badge.add_child(dot)
	label(badge,name_text,Rect2(h+1,2,w-h-6,h*.53),fs,AMBER if active else PAPER)
	label(badge,tech,Rect2(h+1,h*.49,w-h-6,h*.41),font_px,MUTED)
	if not tiny:
		block(badge,Rect2(w*.5-1,h,2,10),rim)

func _project() -> void:
	if _dialogue:
		var talking := not _office.meeting_pair.is_empty()
		_dialogue.visible = talking
		_replay.visible = not talking
		_reset.visible = not talking
		get_node("zoom_in").visible = not talking
		get_node("zoom_out").visible = not talking
		if talking:
			for marker in _badges.values():
				marker.visible = false
			return
	# Keep labels attached during orbit, lifting a tag if two heads align.
	var used: Array[Rect2] = []
	var zoom_edge: Rect2 = get_node("zoom_out").get_rect()
	for i in _badges:
		var badge: Button = _badges[i]
		var head := _office.anchor(i)*size
		var pos := head-Vector2(badge.size.x*.5,badge.size.y+9.)
		pos.y = maxf(_top+3,pos.y)
		# On phones the rightmost worker can stand under the zoom controls.
		var edge := zoom_edge.position.x if pos.y<zoom_edge.end.y+3 else size.x
		pos.x = clampf(pos.x,3.,edge-badge.size.x-3.)
		badge.visible = head.x>-22 and head.x<size.x+22 and head.y>_top and head.y<size.y-_bottom+10
		if not badge.visible:
			continue
		for area in used:
			if area.intersects(Rect2(pos,badge.size)):
				var above := area.position.y-badge.size.y-3.
				pos.y = above if above>_top else area.end.y+3.
		badge.position = pos.round()
		used.append(Rect2(badge.position,badge.size))

func _inspector(sim: Company) -> void:
	var bar := block(self,Rect2(0,size.y-_bottom,size.x,_bottom),surface("panel","080e16f7"))
	bar.set_meta("ui_group","inspector")
	bar.mouse_filter = MOUSE_FILTER_STOP
	block(bar,Rect2(0,0,size.x,1),LINE)
	var pad := 12. if _small else (20. if size.x<1100 else 34.)
	var h := 85. if _small else _bottom
	var d := minf(h-24,76. if size.x<1120 else 92.)
	_portrait(bar,_selected,Vector2(pad,(h-d)*.5),d,AMBER)
	var left := pad+d+14
	var narrow := size.x<1140
	var title: String = Team.NAMES[_selected]
	var specialty: String = Team.SPECIALTIES.get(_selected,"")
	var host := Team.profile(_selected)
	var y := h*.5
	var start := 0. if _small else (maxf(344.,size.x*.315) if narrow else size.x*.34)
	var width := (size.x-pad if _small else start-10)-left
	var fs := 23 if narrow else 29
	var name_width := minf(width,DISPLAY.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+13)
	label(bar,title,Rect2(left,y-36,name_width,36),fs,PAPER,true)
	if specialty and width-name_width>36:
		label(bar,specialty.to_upper(),Rect2(left+name_width,y-33,width-name_width,32),13 if narrow else 15,AMBER)
	var tech := Team.tool(_selected)
	var room := Team.room(_selected)
	if room==0:
		label(bar,tech,Rect2(left,y-3,width,21),16,PAPER)
		label(bar,host,Rect2(left,y+17,width,22),14 if narrow else 15,MUTED)
	else:
		label(bar,host,Rect2(left,y-1,width,24),14 if narrow else 17,MUTED)
	var available: bool = sim.jobs[_selected]=="vacant"
	var right := size.x-pad
	var from := pad if _small else start
	var row_height := 66. if _small else minf(78.,_bottom-31.)
	var row_y := 91. if _small else (_bottom-row_height)*.5
	if available:
		var cost := sim.hire_cost(_selected)
		var available_cash := sim.spendable_cash()
		var can_hire := available_cash>cost
		var w := minf(right-from,316. if not _small else right-from)
		if right-w-from>258:
			label(bar,"AVAILABLE TO HIRE",Rect2(from,y-26,right-w-from,22),15,AMBER)
			label(bar,"Meet "+Team.NAMES[0]+" and earn up to 2 points.",Rect2(from,y,right-w-from,23),16,MUTED)
		var text := "Hire %s    ·    %s"%[title,money(cost)] if can_hire else "Need "+money(cost+1-available_cash)+" more"
		var b := button(bar,"hire",Rect2(right-w,row_y,w,row_height),"","",can_hire)
		b.accessibility_name = text
		b.disabled = not can_hire
		label(b,text,Rect2(0,6,w,row_height*.5),20,INK if can_hire else DANGER,false,HORIZONTAL_ALIGNMENT_CENTER)
		var bonus := mini(2,Company.MAX_POINTS-sim.points)
		var note := "One-time hire"+("   ·   +%d project pt%s"%[bonus,"s" if bonus==2 else ""] if bonus else "")
		label(b,note if can_hire else "One-time hire   ·   "+money(cost),Rect2(0,row_height*.5,w,25),15,INK if can_hire else MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var gap := 5. if narrow else 10.
	var button_w := (right-from-3*gap)*.25
	for i in 4:
		var job: String = ROLES[i]
		var active: bool = job==sim.jobs[_selected]
		var full := job!="idle" and not active and sim.jobs.count(job)>=Company.JOB_LIMIT
		var effect := sim.job_effect(job,_selected)
		var b := button(bar,"job_"+job,Rect2(from+i*(button_w+gap),row_y,button_w,row_height))
		b.disabled = full
		var caption: String = {"sales":"Growth","hosting":"Operations"}.get(job,job.capitalize())
		b.accessibility_name = caption+". "+effect
		b.tooltip_text = effect
		if active:
			b.add_theme_stylebox_override("normal",style(surface("pressed","142d2d"),5,MINT))
		var tint := MINT if active else (MUTED if full else PAPER)
		var wide := button_w>=162
		var offset := 42 if wide else 0
		var align := HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER
		if wide:
			icon(b,GLYPHS[i],Vector2(24,row_height*.33),18,tint)
		label(b,caption,Rect2(offset,5,button_w-offset,row_height*.5),14 if button_w<110 else (16 if narrow or caption=="Operations" else 20),tint,false,align)
		if active and wide:
			icon(b,"check",Vector2(button_w-21,row_height*.33),16,MINT)
		if not wide:
			effect = effect.get_slice(" · ",1) if effect.contains(" · ") else effect
			effect = effect.replace(" shops/day"," shops").replace(" schools/day"," schools").replace("No daily task","Paused")
			effect = effect.replace(" to expand","").replace("All servers online","Maxed out")
			if button_w<102:
				effect = effect.replace("/day","/d")
		label(b,effect,Rect2(2,row_height*.51,button_w-4,row_height*.37),13 if narrow else 15,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)

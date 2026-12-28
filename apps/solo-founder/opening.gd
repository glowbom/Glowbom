extends "res://controls.gd"
## New company setup and a short, manually paced, black-screen prologue.
const Journal := preload("res://founder_journal.gd")
const Controls := preload("res://controls.gd")
const Startups := preload("res://startups.gd")
const Config := preload("res://custom_config.gd")
const StoryPack := preload("res://story_pack.gd")
const Team := preload("res://team.gd")
const SOCIAL := preload("res://art/social.png")
const VENTURES := preload("res://art/ventures.png")
const ATLAS := preload("res://art/startups.png")
var founder_field: LineEdit
var company_field: LineEdit
var _chooser: Control
var _setup: Controls

func _frame(parent: Control, id: String, rect: Rect2) -> void:
	var frame := AtlasTexture.new()
	var index := Startups.IDS.find(id)
	if id in Startups.NEW_IDS:
		index = Startups.NEW_IDS.find(id)
		frame.atlas = VENTURES
		var tile := VENTURES.get_size()/Vector2(2,4)
		frame.region = Rect2(tile*Vector2(index%2,floori(index/2.)),tile).grow(-3)
	elif index<2:
		frame.atlas = SOCIAL
		var tile := SOCIAL.get_size()/Vector2(1,2)
		frame.region = Rect2(Vector2(0,tile.y*index),tile).grow(-5)
	else:
		frame.atlas = ATLAS
		var tile := ATLAS.get_size()/Vector2(2,3)
		var origin := tile * Vector2((index-2)%2, floori((index-2)/2.))
		frame.region = Rect2(origin,tile).grow(-4)
	frame.filter_clip = true
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.texture = Config.image(Startups.card(id).image, frame)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.position = rect.position
	picture.size = rect.size
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(picture)

func _opportunity(parent: Control, id: String, index: int, pitch: String, active: bool, rect: Rect2) -> void:
	var b := button(parent,id,rect)
	var data := Startups.card(id)
	b.accessibility_name = data.title+". "+pitch
	b.tooltip_text = pitch
	var w := rect.size.x
	var h := rect.size.y
	var edge := style(surface("pressed","231f19") if active else surface("button","0d141ef7"),4,AMBER if active else LINE)
	edge.set_border_width_all(int(skin.ui.border)*(2 if active else 1))
	b.add_theme_stylebox_override("normal",edge)
	b.add_theme_stylebox_override("hover",style(surface("hover","292923"),4,AMBER))
	b.add_theme_stylebox_override("pressed",style(surface("pressed","363126"),4,AMBER))
	var title_h := 30. if h<125 else (39. if h<172 else 48.)
	var title: String = data.title
	var title_size := 15 if w<195 else (18 if w<245 else 21)
	var line := Rect2(11,h-title_h,w-22,title_h)
	if h<89:
		# On short phones, keep a full-height thumbnail beside the name.
		var side := minf(h-6,w*.36)
		_frame(b,id,Rect2(3,3,side,h-6))
		line = Rect2(side+11,0,w-side-18,h)
		title = data.short
	else:
		_frame(b,id,Rect2(3,3,w-6,h-title_h-3))
		if size.x>=750:
			block(b,Rect2(3,3,28,26),surface("button","07090fdb"))
			label(b,str(index+1),Rect2(3,3,28,26),14,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	if active:
		var x := 3. if h<89 else w-29.
		block(b,Rect2(x,3,26,24),AMBER)
		icon(b,"check",Vector2(x+13,15),18,INK)
	while title_size>13 and FACE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>line.size.x:
		title_size -= 1
	if FACE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>line.size.x:
		title = data.short
	label(b,title,line,title_size,AMBER if active else PAPER)

func _input_field(parent: Control, x: float, y: float, w: float, initial: String, caption: String) -> LineEdit:
	var col := VBoxContainer.new()
	col.position = Vector2(x,y)
	col.size = Vector2(w,74)
	col.add_theme_constant_override("separation",5)
	parent.add_child(col)
	return field(col,initial,caption)

func _pressed(b: Button) -> void:
	if b.get_meta("ui_action",b.get_meta("ui_id"))=="setup":
		_chooser.hide()
		_setup.show()
		return
	super._pressed(b)

func _close_setup() -> void:
	_setup.hide()
	_chooser.show()

func _unhandled_key_input(event: InputEvent) -> void:
	if _setup and _setup.visible and event.pressed and event.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		_close_setup()
		get_viewport().set_input_as_handled()

func _setup_menu(track: String, boom: bool, repeat: bool, policy: String) -> void:
	# Build these controls at the same time as the chooser so layout packs
	# and previews can reach their existing IDs even while the sheet is shut.
	_setup = Controls.new()
	_setup.size = size
	add_child(_setup)
	_setup.hide()
	_setup.command.connect(func(_id): _close_setup())
	var rows := _setup.panel_frame("Company setup",549)
	rows.add_theme_constant_override("separation",8)
	# The chooser keeps the existing @panel layout target.
	rows.get_parent().get_parent().set_meta("ui_group","setup_panel")
	var name_ := "In person" if policy=="office" else policy.capitalize()
	var history := ("Prior exit" if repeat else "First time") + " · " + ("2021 boom" if boom else "Selective")
	var options := [
		["ideas","Brainstorm with "+Team.NAMES[0],"talk","I"],
		["requests","Investor requests","guide","U"],
		["locations",preload("res://locations.gd").title(),"pin","L"],
		["policy","Work policy · "+name_,"team","P"],
		["profile","Founder & funding","settings","F"],
	]
	for item in options:
		var b := row(rows,item[0],item[1],item[2])
		var caption := b.find_children("*","Label",false,false)[0] as Label
		caption.size.x -= 30.
		label(b,item[3],Rect2(b.size.x-32,0,26,50),14,MUTED)
		b.tooltip_text = item[1]+" ("+item[3]+")"
		if item[0]=="profile":
			b.tooltip_text += " · "+history
			b.accessibility_name = b.tooltip_text
	paragraph(rows,Startups.TITLES[track].to_upper(),14,AMBER)
	paragraph(rows,Startups.QUESTIONS[track],16)
	if track in Startups.NEW_IDS:
		var terms: Dictionary = Config.section("business").terms[track]
		paragraph(rows,"Per %s each day   ·   $%d revenue   ·   $%d %s   ·   $%d left before bills"%[
			Startups.card(track).market.unit,terms.price,terms.cost,terms.label,int(terms.price)-int(terms.cost)],15,MINT)

func _brief(parent: Control, box: Rect2, track: String, pitch: String) -> void:
	var strip := block(parent,box,surface("panel","090e15f2"))
	var w := box.size.x
	var h := box.size.y
	var narrow := w<730
	var pad := 13. if narrow else 20.
	block(strip,Rect2(0,0,3,h),AMBER)
	var first := "Sketch a way to "+str(Startups.card(track).first_action)+"."
	var split := roundf(h*.51)
	var description := label(strip,pitch,Rect2(pad,2,w-pad*2,split),15 if narrow else (17 if w<935 else 20))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	icon(strip,"pen",Vector2(pad+9,split+(h-split)*.5-1),17,MINT)
	var step := label(strip,first,Rect2(pad+26,split,w-2*pad-26,h-split-2),14 if narrow else 17,MINT)
	step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func choose(names: Array, track: String, ideas: Dictionary, boom := false, repeat := false, returning := false, policy := "remote") -> void:
	block(self,Rect2(Vector2.ZERO,size),Color("04070ab7"))
	var phone := size.x<750
	var compact := size.y<670
	var w := minf(1140.,size.x-(24. if phone else 52.))
	var gap := 8. if compact or phone else 14.
	var columns := 2 if phone else 4
	var rows := 4 if phone else 2
	var header := 61. if compact else (76. if phone else 93.)
	var footer := 74.+(gap+48 if phone else 0.)
	var margin := 20. if compact else 44.
	var span := (w-gap*(columns-1))/columns
	var insight := 88. if phone else (66. if compact else 80.)
	var available := size.y-header-footer-margin-gap*(rows+1)-insight
	var card_h := floorf(minf(available/rows,153. if phone else 207.))
	_chooser = Control.new()
	var panel := _chooser
	panel.set_meta("ui_group","panel")
	panel.size = Vector2(w,header+card_h*rows+gap*(rows+1)+insight+footer)
	panel.position = ((size-panel.size)*.5).round()
	add_child(panel)
	var cash := money(Journal.opening_capital(track))
	var context := (("NEXT VENTURE" if returning else "NEW GAME")+"    /    "+cash) if phone else (
		cash+"    /    "+preload("res://locations.gd").title().to_upper()+"    /    "+("IN PERSON" if policy=="office" else policy.to_upper()))
	var setup_width := 92. if phone else 133.
	var setup_x := w-setup_width-46-gap
	var heading := ("YOUR NEXT IDEA" if returning else "PICK AN IDEA") if phone else "WHAT WILL YOU BUILD?"
	var setup_y := (header-46-gap)*.5
	label(panel,context,Rect2(0,0,setup_x-5,19),13 if compact or phone else 15,AMBER)
	label(panel,heading,Rect2(0,16,setup_x-gap,header-21),27 if phone else (33 if compact else 45),PAPER,true)
	var setup := button(panel,"setup",Rect2(setup_x,setup_y,setup_width,46),"Setup","" if phone else "settings",false,true)
	setup.tooltip_text = "Brainstorm, investor requests, city, work policy and founder history"
	icon_button(panel,"back",w-46,setup_y,"close","Back")
	var lineup := Startups.lineup(track)
	for i in lineup.size():
		var id: String = lineup[i]
		var rect := Rect2((span+gap)*(i%columns),header+(card_h+gap)*floori(float(i)/columns),span,card_h)
		var pitch: String = ideas[id] if ideas[id].strip_edges() else Startups.PITCHES[id]
		_opportunity(panel,id,i,pitch,track==id,rect)
	var y := panel.size.y-footer
	var selected: String = ideas[track] if ideas[track].strip_edges() else Startups.PITCHES[track]
	_brief(panel,Rect2(0,y-insight-gap,w,insight),track,selected)
	var half := (w-gap)*.5 if phone else (w-span-gap*2.)*.5
	founder_field = _input_field(panel,0,y,half,names[0],"Founder")
	founder_field.editable = not returning
	company_field = _input_field(panel,half+gap,y,half,names[1],"Company")
	founder_field.text_submitted.connect(func(_s): company_field.grab_focus())
	company_field.text_submitted.connect(func(_s): command.emit("start"))
	var start := Rect2(0,y+74+gap,w,48) if phone else Rect2(w-span,y+24,span,46)
	var go := button(panel,"start",start,"Start company","",true,w<930)
	if start.size.x>215:
		icon(go,"next",Vector2(start.size.x-25,start.size.y*.5),20,INK)
	_setup_menu(track,boom,repeat,policy)

static func original_story(repeat: bool) -> bool:
	var key := "repeat" if repeat else "first"
	return Config.section("story").prologue[key]==Config.defaults("story").prologue[key]

static func has_voice(track: String, repeat: bool) -> bool:
	var book := Config.section("campaigns")
	return book.narration and original_story(repeat) and track in Startups.ALL_IDS \
		and book.tracks[track].opening==Config.defaults("campaigns").tracks[track].opening

func prologue(founder: String, company: String, track: String, step: int, motion: bool, repeat := false, speaking := true) -> void:
	var small := size.x<690
	var edge := 22. if small else 52.
	var width := minf(830.,size.x-edge*2.)
	var offset := (size.x-width)*.5
	var stage := block(self,Rect2(Vector2.ZERO,size),Color.BLACK)
	var beat := Control.new()
	beat.size = size
	beat.mouse_filter = MOUSE_FILTER_IGNORE
	stage.add_child(beat)
	var intro: Dictionary = Config.section("story").prologue
	var values := StoryPack.context(founder, company)
	values.starting_cash = money(Journal.opening_capital(track))
	values.request = StoryPack.render(Startups.REQUESTS[track], values)
	values.plan = StoryPack.render(Startups.PLANS[track], values)
	var scene := StoryPack.render([intro.scene, intro.inbox, intro.chat][step], values).to_upper()
	var voice := StoryPack.render([intro.voice, Startups.CUSTOMERS[track], intro.speaker][step], values).to_upper()
	var line := StoryPack.render([intro.repeat if repeat else intro.first, intro.message, intro.reply][step], values)
	var opening: Dictionary = Config.section("campaigns").tracks[track]
	if step==0 and original_story(repeat):
		line = opening.opening
		voice = ("NEXT VENTURE" if repeat else "DAY ZERO")+"   /   "+Startups.card(track).short.to_upper()
	var pixels := 24 if small else 37
	var t := label(beat,line,Rect2(offset,0,width,0),pixels,PAPER)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.clip_text = false
	t.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	t.add_theme_constant_override("line_spacing",5)
	var challenge := Journal.debut_hint(track) if step==2 else ""
	var shift := 26. if step==0 else (43. if challenge else 0.)
	var available := maxf(60.,size.y-2.*(edge+84.+shift))
	while pixels>15 and t.get_minimum_size().y>available:
		pixels -= 1
		t.add_theme_font_size_override("font_size",pixels)
	var height := minf(available,t.get_minimum_size().y)
	if t.get_minimum_size().y>available:
		t.clip_text = true
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.position.y = roundf(size.y*.5-height*.5-shift)
	t.size.y = height
	label(beat,voice,Rect2(offset,t.position.y-50,width,37),16 if small else 19,AMBER)
	var voiced := step==0 and has_voice(track,repeat)
	label(stage,scene,Rect2(edge,edge,size.x-edge*2-(56 if voiced else 0),28),14,MUTED)
	if voiced:
		icon_button(stage,"narrate",size.x-edge-46,edge-6,"sound" if speaking else "silent","Mute narrator" if speaking else "Play narration")
	if step==0:
		var funds: Label = label(stage,values.starting_cash+"   /   "+opening.source,Rect2(offset,size.y-edge-126,width,48),15 if small else 18,MINT)
		funds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if challenge:
		var mission := label(beat,challenge,Rect2(offset,t.position.y+height+12.,width,0),16 if small else 20,MINT)
		mission.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mission.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		mission.size.y = maxf(0.,size.y-edge-83.-mission.position.y)
	var y := size.y-edge-52
	for i in 3:
		block(stage,Rect2(edge+i*26,y-19,20,2),AMBER if i<=step else LINE)
	button(stage,"skip",Rect2(edge,y,113,48),"Skip intro","",false,true)
	var bw := minf(204.,size.x-edge*2-123.)
	button(stage,"advance",Rect2(size.x-edge-bw,y,bw,48),"Begin day 1" if step==2 else "Next","",true,true)
	if motion:
		beat.modulate.a = 0.
		beat.create_tween().tween_property(beat,"modulate:a",1.,.42).set_trans(Tween.TRANS_SINE)

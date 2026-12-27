extends "res://controls.gd"
## New company setup and a short, manually paced, black-screen prologue.
const Startups := preload("res://startups.gd")
const Config := preload("res://custom_config.gd")
const StoryPack := preload("res://story_pack.gd")
const Team := preload("res://team.gd")
const SOCIAL := preload("res://art/social.png")
const VENTURES := preload("res://art/ventures.png")
const ATLAS := preload("res://art/startups.png")
var founder_field: LineEdit
var company_field: LineEdit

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

func _opportunity(parent: Control, id: String, index: int, pitch: String, active: bool, rect: Rect2, condensed: bool) -> void:
	var b := button(parent,id,rect)
	var title: String = Startups.TITLES[id]
	b.accessibility_name = title+". "+pitch
	var w := rect.size.x
	var h := rect.size.y
	var narrow := w<246
	var compact := h<175
	var pad := 9. if narrow else (12. if compact else 16.)
	var edge := style(surface("pressed","231f19") if active else surface("button","0d141ef7"),4,AMBER if active else LINE)
	edge.set_border_width_all(int(skin.ui.border)*(2 if active else 1))
	b.add_theme_stylebox_override("normal",edge)
	b.add_theme_stylebox_override("hover",style(surface("hover","292923"),4,AMBER))
	b.add_theme_stylebox_override("pressed",style(surface("pressed","363126"),4,AMBER))
	var text_size := 14 if compact or w<264 else 16
	var title_size := 17 if narrow else (20 if compact else 23)
	var title_h := 25. if narrow else (27. if compact else 34.)
	var art_h := h-title_h-(10. if condensed else (50. if compact else 60.))
	_frame(b,id,Rect2(3,3,w-6,art_h))
	var tag := "%02d   /   %s"%[index+1,Startups.SECTORS[id]]
	var tag_size := 11 if narrow else 13
	var tag_width := FACE.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,tag_size).x+16
	block(b,Rect2(3,3,tag_width,23),surface("button","07090fdb"))
	label(b,tag,Rect2(11,3,tag_width-12,23),tag_size,AMBER if active else PAPER)
	if active:
		block(b,Rect2(w-30,3,27,25),AMBER)
		icon(b,"check",Vector2(w-16,15),18,INK)
	while title_size>13 and FACE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>w-pad*2:
		title_size -= 1
	label(b,title,Rect2(pad,art_h+5,w-pad*2,title_h),title_size,AMBER if active else PAPER)
	if condensed:
		return
	var y := art_h+5+title_h
	var desc := label(b,pitch,Rect2(pad,y,w-2*pad,h-y-4),text_size,surface("muted","d5dce3"))
	desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.tooltip_text = pitch if pitch!=Startups.PITCHES[id] or desc.get_line_count()>desc.get_visible_line_count() else ""

func _input_field(parent: Control, x: float, y: float, w: float, initial: String, caption: String) -> LineEdit:
	var col := VBoxContainer.new()
	col.position = Vector2(x,y)
	col.size = Vector2(w,74)
	col.add_theme_constant_override("separation",5)
	parent.add_child(col)
	return field(col,initial,caption)

func choose(names: Array, track: String, ideas: Dictionary, boom := false, repeat := false, returning := false, policy := "remote") -> void:
	block(self,Rect2(Vector2.ZERO,size),Color("04070ab7"))
	var phone := size.x<750
	var compact := size.y<670
	var w := minf(1180.,size.x-(24. if phone else 52.))
	var gap := 8. if compact or phone else 14.
	var columns := 2 if phone else 4
	var rows := 4 if phone else 2
	var header := 61. if compact else (76. if phone else 93.)
	var footer := 133. if compact else 153.
	var margin := 16. if compact else 42.
	var span := (w-gap*(columns-1))/columns
	var condensed := phone or span<234 or size.y<600
	var insight := 57. if condensed else 59.
	var available := size.y-header-footer-margin-gap*(rows-1)-insight
	var card_h := floorf(minf(available/rows,165. if phone else 230.))
	var panel := Control.new()
	panel.set_meta("ui_group","panel")
	panel.size = Vector2(w,header+card_h*rows+gap*(rows-1)+insight+footer)
	panel.position = ((size-panel.size)*.5).round()
	add_child(panel)
	var header_text := "NEXT VENTURE" if returning else "NEW GAME"
	label(panel,header_text+"    /    "+money(Config.section("gameplay").economy.starting_cash)+("" if phone else " CASH"),Rect2(0,0,w-160,19),13 if compact or phone else 15,AMBER)
	var scenario := ("Prior exit" if repeat else "First time") + "  /  " + ("2021 boom" if boom else "Selective")
	var button_w := 46 if phone else (243 if compact else 294)
	var place := preload("res://locations.gd").title()
	var city_w := 46 if w<1140 else 214
	var city_x := w-button_w-66-city_w
	var city := button(panel,"locations",Rect2(city_x,(header-50)*.5,city_w,46),place if city_w>46 else "","pin",false,true)
	city.tooltip_text = "Choose your city (L)   /   "+place
	city.accessibility_name = city.tooltip_text
	var options := button(panel,"profile",Rect2(w-button_w-56,(header-50)*.5,button_w,46),"" if phone else scenario,"settings",false,true)
	options.tooltip_text = "Choose founder history and funding market (F)"
	options.accessibility_name = options.tooltip_text + ". " + scenario
	var request_w := 46 if w<995 else 138
	var request_x := city_x-10-request_w
	var requests := button(panel,"requests",Rect2(request_x,(header-50)*.5,request_w,46),"Requests" if request_w>46 else "","guide",false,true)
	requests.tooltip_text = "Investor requests and deadlines (U)"
	requests.accessibility_name = requests.tooltip_text
	var heading := "YOUR NEXT IDEA" if returning else "WHAT WILL YOU BUILD?"
	if request_x<340:
		heading = "IDEAS" if request_x<158 else "PICK AN IDEA"
	var heading_size := mini(33 if compact else 46,floori((request_x-8)*32/FACE.get_string_size(heading,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x))
	label(panel,heading,Rect2(0,16,request_x-3,header-21),maxi(14,heading_size),PAPER,true)
	icon_button(panel,"back",w-46,(header-50)*.5,"close","Back")
	var lineup := Startups.lineup(track)
	for i in lineup.size():
		var id: String = lineup[i]
		var rect := Rect2((span+gap)*(i%columns),header+(card_h+gap)*floori(float(i)/columns),span,card_h)
		var pitch: String = ideas[id] if ideas[id].strip_edges() else Startups.PITCHES[id]
		_opportunity(panel,id,i,pitch,track==id,rect,condensed)
	var y := panel.size.y-footer-insight+gap*.65
	var strip := block(panel,Rect2(0,y,w,insight-5),surface("panel","090e15e8"))
	block(strip,Rect2(0,0,3,strip.size.y),AMBER)
	if condensed:
		var line: String = ideas[track] if ideas[track].strip_edges() else Startups.PITCHES[track]
		var selected := label(strip,line,Rect2(12,0,w-24,strip.size.y),15 if phone else 17)
		selected.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		label(strip,"THE BET",Rect2(18,0,83,strip.size.y),15,AMBER)
		var economics := track in Startups.NEW_IDS
		label(strip,Startups.QUESTIONS[track],Rect2(99,0,w-115,30 if economics else strip.size.y),18)
		if economics:
			var terms: Dictionary = Config.section("business").terms[track]
			var line := "Per %s each day    /    $%d revenue    ·    $%d %s    ·    $%d left before bills"%[
				Startups.card(track).market.unit,terms.price,terms.cost,terms.label,int(terms.price)-int(terms.cost)]
			label(strip,line,Rect2(99,27,w-115,22),15,MINT)
	y = panel.size.y-footer+(5. if compact else 11.)
	var half := (w-gap)*.5
	founder_field = _input_field(panel,0,y,half,names[0],"Founder")
	founder_field.editable = not returning
	company_field = _input_field(panel,half+gap,y,half,names[1],"Company")
	founder_field.text_submitted.connect(func(_s): company_field.grab_focus())
	company_field.text_submitted.connect(func(_s): command.emit("start"))
	y += 78. if compact else 87.
	var height := 46. if compact else 54.
	var slot := (w-2*gap)/3.
	var edit: String = "Brainstorm" if slot<285 else "Brainstorm with "+Team.NAMES[0]
	var brainstorm := button(panel,"ideas",Rect2(0,y,slot,height),edit,"" if phone else "talk",false,true)
	brainstorm.tooltip_text = "Edit the pitch or find a different audience (I)"
	var policy_name := "In person" if policy=="office" else policy.capitalize()
	var place_label := "Work policy   /   "+policy_name if slot>=260 else policy_name
	var people := button(panel,"policy",Rect2(slot+gap,y,slot,height),place_label,"" if phone else "team",false,true)
	people.tooltip_text = "Choose remote, hybrid or in-person work (P)"
	people.accessibility_name = "Work policy   /   "+policy_name
	var go := button(panel,"start",Rect2(2*(slot+gap),y,slot,height),"Start" if slot<150 else "Start company","",true,phone)
	if not phone:
		icon(go,"next",Vector2(slot-28,height*.5),20,INK)

func prologue(founder: String, company: String, track: String, step: int, motion: bool, repeat := false) -> void:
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
	values.request = StoryPack.render(Startups.REQUESTS[track], values)
	values.plan = StoryPack.render(Startups.PLANS[track], values)
	var scene := StoryPack.render([intro.scene, intro.inbox, intro.chat][step], values).to_upper()
	var voice := StoryPack.render([intro.voice, Startups.CUSTOMERS[track], intro.speaker][step], values).to_upper()
	var line := StoryPack.render([intro.repeat if repeat else intro.first, intro.message, intro.reply][step], values)
	var pixels := 24 if small else 37
	var t := label(beat,line,Rect2(offset,0,width,0),pixels,PAPER)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.clip_text = false
	t.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	t.add_theme_constant_override("line_spacing",5)
	var available := maxf(60.,size.y-2.*(edge+84.))
	while pixels>15 and t.get_minimum_size().y>available:
		pixels -= 1
		t.add_theme_font_size_override("font_size",pixels)
	var height := minf(available,t.get_minimum_size().y)
	if t.get_minimum_size().y>available:
		t.clip_text = true
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.position.y = roundf(size.y*.5-height*.5)
	t.size.y = height
	label(beat,voice,Rect2(offset,t.position.y-50,width,37),16 if small else 19,AMBER)
	label(stage,scene,Rect2(edge,edge,size.x-edge*2,28),14,MUTED)
	var y := size.y-edge-52
	for i in 3:
		block(stage,Rect2(edge+i*26,y-19,20,2),AMBER if i<=step else LINE)
	button(stage,"skip",Rect2(edge,y,113,48),"Skip intro","",false,true)
	var bw := minf(204.,size.x-edge*2-123.)
	button(stage,"advance",Rect2(size.x-edge-bw,y,bw,48),"Begin day 1" if step==2 else "Next","",true,true)
	if motion:
		beat.modulate.a = 0.
		beat.create_tween().tween_property(beat,"modulate:a",1.,.42).set_trans(Tween.TRANS_SINE)

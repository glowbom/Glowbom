extends "res://controls.gd"
## Edits to any pitch stay local to this screen until the player accepts.
const Company := preload("res://company.gd")
const Team := preload("res://team.gd")
const Startups := preload("res://startups.gd")
const Hypothesis := preload("res://hypothesis.gd")
var ideas: Dictionary
var track: String
var _sim: Company
var _initial: String
var _pitch: TextEdit
var _tabs := {}
var _roll := {}
var _copying := false
var _heading: Label
var _action: Button
var _action_text: Label
var _advice: Label
var _target: Label
var _status: Label
var _count: Label
var _use: Button

func open(initial: String, pitches: Dictionary, sim: Company, request := {}) -> void:
	_initial = initial
	_sim = sim
	ideas = pitches.duplicate()
	track = request.get("track",initial)
	if request:
		ideas[track] = request.pitch
	command.connect(_choose)
	layout()

func layout() -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	var pad := 16. if size.x<600 else 28.
	var compact := size.y<562
	var h := minf(568.,size.y-18)
	var w := minf(654.,size.x-20)
	var inner := w-pad*2
	block(self,Rect2(Vector2.ZERO,size),Color("03070aae"))
	var card := Panel.new()
	card.set_meta("ui_group","panel")
	card.add_theme_stylebox_override("panel",style(surface("panel","0c131cfb"),9,LINE))
	card.size = Vector2(w,h)
	card.position = ((size-card.size)*.5).round()
	add_child(card)
	block(card,Rect2(pad,0,77,3),AMBER)
	var top := 54. if compact else 64.
	_tabs.clear()
	var swap_width := 86. if w<490 else 133.
	_heading = label(card,"",Rect2(pad,2,inner-swap_width-57,top),18 if w<490 else 25,PAPER,true)
	var classic := track in Startups.NEW_IDS
	var swap := button(card,"catalog",Rect2(w-pad-51-swap_width,(top-40)*.5,swap_width,40))
	var destination := "Classic" if classic else "AI"
	swap.accessibility_name = "Switch to "+destination+" ideas"
	label(swap,destination+(" ideas" if w>=490 else ""),Rect2(0,0,swap_width,40),15,AMBER,false,HORIZONTAL_ALIGNMENT_CENTER)
	icon_button(card,"back",w-pad-42,(top-46)*.5,"close","Cancel")
	var span := (inner-18.)/4.
	var tab_h := 33. if compact else 42.
	var lineup := Startups.lineup(track)
	for i in lineup.size():
		var id: String = lineup[i]
		var x := pad+(span+6.)*(i%4)
		var b := button(card,"idea_"+id,Rect2(x,top+floori(i/4.)*(tab_h+5),span,tab_h))
		b.accessibility_name = Startups.TITLES[id]
		var pixels := 13 if w<490 else 16
		var title: String = Startups.TITLES[id] if w>=490 and Startups.TITLES[id].length()<15 else Startups.card(id).short
		var name_tag := label(b,title,Rect2(3,0,span-6,tab_h),pixels,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
		name_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tabs[id] = b
	var y := top+tab_h*2+10
	label(card,"YOUR IDEA",Rect2(pad,y,151,26),13,MUTED)
	_count = label(card,"",Rect2(w-pad-100,y,100,26),13,MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	y += 26
	_pitch = TextEdit.new()
	_pitch.name = "Pitch"
	_pitch.accessibility_name = "Describe the startup idea"
	_pitch.placeholder_text = "Who needs this app? What will it help them do?"
	_pitch.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pitch.position = Vector2(pad,y)
	_pitch.size = Vector2(inner,56. if compact else 84.)
	_pitch.add_theme_font_override("font",FACE)
	_pitch.add_theme_color_override("font_color",PAPER)
	var pitch_px := 16 if compact or w<440 else 18
	_pitch.add_theme_font_size_override("font_size",roundi(pitch_px*skin.ui.fonts.body_percent/100.))
	for state in ["normal","focus"]:
		var box := style(surface("button","192330"),4,AMBER if state=="focus" else LINE)
		box.set_content_margin_all(7)
		_pitch.add_theme_stylebox_override(state,box)
	card.add_child(_pitch)
	_pitch.text_changed.connect(_edit)
	y += _pitch.size.y+7
	span = (inner-14.)/3.
	button(card,"suggest",Rect2(pad,y,span,38),"Suggest" if w<510 else "Suggest an idea","",false,true)
	button(card,"preset",Rect2(pad+span+7,y,span,38),"Use preset","",false,true)
	_use = button(card,"borrow",Rect2(pad+2*(span+7),y,span,38),"Copy to…","",false,true)
	y += 47
	var face := TextureRect.new()
	face.texture = Team.PORTRAITS[0]
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.mouse_filter = MOUSE_FILTER_IGNORE
	face.size = Vector2.ONE*38
	face.position = Vector2(pad,y)
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://art/avatar.gdshader")
	shader.set_shader_parameter("rim",AMBER)
	face.material = shader
	card.add_child(face)
	_target = label(card,"",Rect2(pad+49,y-2,inner-49,27),15,AMBER)
	_advice = label(card,"",Rect2(pad+49,y+23,inner-49,64),15 if w<490 or compact else 17)
	_advice.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bottom := h-(54 if compact else 64)
	var line := y+(65 if compact else 86)
	block(card,Rect2(pad,line,inner,1),LINE)
	_status = label(card,"",Rect2(pad,line+2,inner,bottom-line-5),14 if compact or w<490 else 16,MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action = button(card,"accept_idea",Rect2(pad,bottom,inner,45 if compact else 50),"","",true)
	_action_text = label(_action,"",Rect2(5,0,inner-10,_action.size.y),17,INK,false,HORIZONTAL_ALIGNMENT_CENTER)
	_switch(track)
	preload("res://ui_layout.gd").apply(self,"ideas")

func _edit() -> void:
	var pitch := _pitch.text
	if pitch.length()>Company.MAX_IDEA_LENGTH:
		pitch = pitch.left(Company.MAX_IDEA_LENGTH)
		_pitch.text = pitch
	ideas[track] = pitch.replace("\n"," ")
	_refresh()

func _switch(id: String) -> void:
	track = id
	_pitch.text = ideas[id]
	for key in _tabs:
		_tabs[key].add_theme_stylebox_override("normal",style(surface("pressed","243141") if key==id else INK,4,AMBER if key==id else LINE))
	_refresh()

func _refresh() -> void:
	var text: String = ideas[track].strip_edges()
	_count.text = "%d / %d"%[_pitch.text.length(),Company.MAX_IDEA_LENGTH]
	if text.is_empty():
		_copying = false
	_heading.text = "COPY PITCH TO…" if _copying else "BRAINSTORM"
	_use.get_child(0).text = "Cancel" if _copying else "Copy to…"
	_use.disabled = text.is_empty()
	_use.modulate.a = .42 if _use.disabled else 1.
	if text.is_empty():
		_target.text = Team.NAMES[0].to_upper()+"    /    $%d PILOT"%Company.PILOT_FEE
		_advice.text = "Write a pitch or try a suggestion. We’ll pick a group of 25 people to test it."
	else:
		var audience := Hypothesis.group(text)
		_target.text = Team.NAMES[0].to_upper()+"    /    "+str(Hypothesis.AUDIENCE[track][audience]).to_upper()
		_advice.text = Hypothesis.advice(track,text)
	var caption := "Use this idea"
	_status.text = "Earn a $%d pilot at launch if %d of 25 in this group and %d of 100 overall finish the task."%[Company.PILOT_FEE,Company.economy.pilot_score,Company.economy.minimum_score]
	if _sim:
		caption = "Save ideas"
		if track!=_initial:
			var old: Dictionary = _sim.parked.get(track,{})
			var n: int = old.get("customers",0)
			caption = ("Resume " if old else "Pivot to ")+Startups.TITLES[track]
			var income: int = _sim.product_metrics.revenue(track,n,Company.Business.price(track))-Company.Business.cost(track)*n
			var paused: String = "Pause "+Startups.TITLES[_initial]
			var value := money(n*Company.SHOP_VALUE)
			_status.text = "%s. New value %s at %s/day. Keep your team, cash and capacity. Return anytime."%[paused,value,money(income)]
			if _sim.funding.state in ["pending","offer"]:
				_status.text = "%s. Pivoting cancels your investor talks. You keep your team, cash and capacity."%paused
	elif text.is_empty():
		caption = "Choose "+Startups.TITLES[track]
	if _copying:
		_status.text = "Pick a product above to replace its pitch with this one. Your drawings stay with the original product."
	_action.disabled = _copying
	_action.modulate.a = .4 if _copying else 1.
	_action_text.text = caption
	_action.accessibility_name = caption

func _choose(id: String) -> void:
	match id:
		"catalog":
			_copying = false
			track = Startups.IDS[0] if track in Startups.NEW_IDS else Startups.lineup("model")[0]
			layout()
		_ when id.begins_with("idea_"):
			var next := id.trim_prefix("idea_")
			if _copying:
				ideas[next] = ideas[track]
				_copying = false
			_switch(next)
		"preset":
			_copying = false
			_pitch.text = Startups.PITCHES[track]
			_edit()
		"suggest":
			var options: Array = Hypothesis.SEEDS[track]
			_copying = false
			var at: int = _roll.get(track,0)
			if options[at]==_pitch.text:
				at = (at+1)%options.size()
			_roll[track] = (at+1)%options.size()
			_pitch.text = options[at]
			_edit()
		"borrow":
			_copying = not _copying
			_refresh()

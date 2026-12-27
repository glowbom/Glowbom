extends "res://controls.gd"
## Pack controls stay out of the studio HUD. The preview can be collapsed to
## inspect each camera and the three office layouts before applying a pack.
const Config := preload("res://custom_config.gd")
const Team := preload("res://team.gd")
const Startups := preload("res://startups.gd")

func customize(active: Dictionary, notice: String, problem: bool) -> void:
	original_ui = true
	var height := 478 if not active else 609
	if size.x<500:
		height += 64
	var v := panel_frame("Customize",height + (70 if notice else 0),-1)
	paragraph(v,"ACTIVE    /    "+active.get("name","Original game"),16,MINT)
	if notice:
		paragraph(v,notice,16,DANGER if problem else MINT)
	paragraph(v,"Make a game pack with ChatGPT",21)
	paragraph(v,"Attach the ZIP in chat. Try “Read START_HERE.md. Give my founder a bob haircut and a pull-up routine. Return a ZIP.”",17,MUTED)
	row(v,"pack_starter","Download starter ZIP","download")
	row(v,"pack_import","Import ZIP to preview","upload",true)
	if active:
		row(v,"pack_save","Save current ZIP with assets","copy")
		row(v,"pack_reset","Restore original game","reset")
	paragraph(v,"Change tasks, hiring, accelerators and drawing challenges with a ZIP. Company progress stays here.",15,MUTED)

func _picture(parent: Control, texture: Texture2D, side: float) -> void:
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.custom_minimum_size = Vector2.ONE * side
	image.texture = texture
	parent.add_child(image)

func _founder(v: Control) -> void:
	var profile := Config.section("profile")
	var row_ := HBoxContainer.new()
	row_.add_theme_constant_override("separation",14)
	v.add_child(row_)
	if profile.portrait:
		_picture(row_,Config.image(profile.portrait),58)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	row_.add_child(details)
	paragraph(details,profile.founder,21)
	paragraph(details,preload("res://locations.gd").title(""),16,MUTED)

func preview(pack: Dictionary, can_combine := false) -> void:
	original_ui = true
	var animated := not preload("res://motion_preview.gd").list().is_empty()
	var interface_changed: bool = "Interface" in pack.get("changes",[])
	var gameplay_changed: bool = pack.get("changes",[]).any(func(s): return s in ["Gameplay","Workplace","Programs","Office","Presentation"])
	var v := panel_frame("Preview",535+62*int(gameplay_changed)+62*(int(animated)+int(interface_changed))+110*int(can_combine),-1)
	paragraph(v,pack.get("name","Original game"),20,MINT)
	_founder(v)
	var profile := Config.section("profile")
	var changes: Array = pack.get("changes",[])
	if changes:
		paragraph(v,"   ·   ".join(changes),15,AMBER)
	else:
		paragraph(v,"Built-in settings",15,AMBER)
	var count: int = profile.questions.size()
	var detail: String = Startups.TITLES[profile.startup]
	if count:
		detail += "   /   %d opening question%s" % [count,"" if count==1 else "s"]
	paragraph(v,detail,16)
	paragraph(v,"Applies across your companies. Saved names and company progress stay the same.",16,MUTED)
	if can_combine:
		paragraph(v,"Apply replaces your active pack. Preview both together to keep your world.",16,AMBER)
		row(v,"pack_combine","Preview with my world","copy")
	if animated:
		row(v,"pack_motion","Preview animations","play")
	if gameplay_changed:
		row(v,"pack_gameplay","Preview gameplay","time")
	if interface_changed:
		row(v,"pack_ui","Preview interface","desk")
	row(v,"pack_look","Look around","eye")
	var apply_text := "Apply both" if pack.get("combined",false) else "Apply pack"
	row(v,"pack_apply",apply_text if pack else "Restore original","check",true)
	row(v,"back","Discard preview","undo")

func look(index: int, feed: Texture2D) -> void:
	original_ui = true
	mouse_filter = MOUSE_FILTER_IGNORE
	if index in [3,4,5]:
		var office := TextureRect.new()
		office.texture = feed
		office.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		office.size = size
		office.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(office)
		var faces := HBoxContainer.new()
		faces.mouse_filter = MOUSE_FILTER_IGNORE
		var members: Array = Team.MEMBERS[index-3]
		faces.position = Vector2((size.x-members.size()*48+4)*.5,16)
		add_child(faces)
		for id in members:
			_picture(faces,Team.PORTRAITS[id],44)
	zoom_buttons(self,Vector2(size.x-62,20))
	var title: String = ["Studio","Desk","Bay",Team.ROOMS[0],Team.ROOMS[1],Team.ROOMS[2],"Founder","Lunch","Workout","Bedroom"][index]
	var w := minf(425,size.x-26)
	var x := (size.x-w)*.5
	var y := size.y-72
	button(self,"pack_next",Rect2(x,y,w-149,50),title,"camera",false,true).tooltip_text = "Next view (C)"
	button(self,"pack_detail",Rect2(x+w-140,y,140,50),"Preview","back",true,true)

func interview(index: int) -> void:
	var questions: Array = Config.section("profile").questions
	var q: Dictionary = questions[index]
	var height: int = (360 if size.x<500 else 328)+80*q.choices.size()
	var v := panel_frame("Your story   /   %d of %d"%[index+1,questions.size()],height,-1)
	_founder(v)
	paragraph(v,q.prompt,21)
	for i in q.choices.size():
		var choice: Dictionary = q.choices[i]
		var effect := []
		if choice.has("startup"):
			effect.append(Startups.TITLES[choice.startup])
		if choice.has("boom"):
			effect.append("2021 boom" if choice.boom else "Selective market")
		if choice.has("repeat_founder"):
			effect.append("Prior exit" if choice.repeat_founder else "First company")
		selection(v,"answer%d"%i,"%d    %s"%[i+1,choice.label],"   ·   ".join(effect))
	row(v,"questions_skip","Skip to startup selection","next")

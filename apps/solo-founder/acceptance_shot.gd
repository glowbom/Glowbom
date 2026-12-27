extends "res://presentation_set.gd"
## A one-exposure portrait. The album keeps the roster at admission,
## never a rendered bitmap. The active ZIP supplies the set and wardrobe.
const Space := preload("res://work_space.gd")
const PRINT := Vector2i(1440,900)
var style := Config.section("presentation").photo as Dictionary

func expose(photo: Dictionary, thumbnail := false) -> void:
	var team: Array = photo.staff
	var group := not team.is_empty()
	var frame: Dictionary = style.group if group else style.solo
	prepare(style,frame,PRINT/3 if thumbnail else PRINT,thumbnail)
	_entrance(photo,frame,group)
	var middle := floori(team.size()*.5)
	var spacing: float = style.spacing
	founder(photo.founder,frame,(middle-team.size()*.5)*spacing)
	for i in team.size():
		var person := Space.Person.new()
		var look := int(team[i].get("look",int(team[i].id)%4))
		person.name = "Teammate"+str(i)
		person.set_meta("name",team[i].name)
		add_child(person)
		Space.dress(person,look,true)
		var x := ((i if i<middle else i+1)-team.size()*.5)*spacing
		var pose := Transform3D(Basis(Vector3.UP,PI-.23*x),Vector3(x,0,.065*x*x))
		person.meeting_pose(pose,1.,0.,0.,.75,0.)
		person.animate(.75+i*.13,"idle",false)
	grade()
	_caption(photo)

func _entrance(photo: Dictionary, frame: Dictionary, group: bool) -> void:
	var image := Config.image(style.background)
	if image:
		backdrop(image)
	else:
		# Leave room behind a repositioned sign, even with a wider lens.
		var z := minf(-.69,frame.sign[2]-.2)
		block(Vector3(0,1.5,z),Vector3(64.,48.,.10),Color(style.wall))
		var wood: Array = style.wood
		if wood:
			for side in [-1,1]:
				for i in 9:
					block(Vector3(side*(1.12+i*.137),1.5,z+.093),Vector3(.088,8.,.115),Color(wood[i%wood.size()]))
				block(Vector3(side*1.053,1.5,z+.122),Vector3(.011,8.,.025),Color(style.strip),true)
	var center := Kit._vec(frame.sign)
	var w: float = frame.size[0]
	var h: float = frame.size[1]
	var accent := Color(photo.color)
	plaque(center,Vector2(w,h),style,accent)
	var symbol := Vector3(-w*.4,0,0) if group else Vector3(0,h*.244,0)
	var offset := Vector3(w*.066,0,0) if group else Vector3(0,-h*.113,0)
	var bounds := Vector2(w*.746,h*.64) if group else Vector2(w*.86,h*.395)
	emblem(photo.get("badge",0),accent,center+symbol,minf(w*.15,h*.51) if group else minf(w*.35,h*.31))
	lettering(photo.program.to_upper(),center+offset,bounds,Color(style.lettering))

func _caption(photo: Dictionary) -> void:
	var strip := ColorRect.new()
	strip.color = Color(style.paper)
	strip.position = Vector2(0,756)
	strip.size = Vector2(1440,144)
	strip.scale = Vector2.ONE*(float(size.x)/PRINT.x)
	strip.position *= strip.scale
	add_child(strip)
	var people := PackedStringArray()
	for member in photo.staff:
		people.append(member.name)
	people.insert(floori(people.size()*.5),photo.founder)
	var text: Dictionary = style.caption
	var data := {"company":photo.company,"program":photo.program,"founder":photo.founder,
		"team":text.separator.join(people),"day":"%02d"%photo.day,"venture":"%02d"%photo.venture}
	_caption_line(strip,filled(text.company,data).to_upper(),Rect2(43,7,1050,77),52,true)
	_caption_line(strip,filled(text.people,data),Rect2(44,82,1100,45),32)
	_caption_line(strip,filled(text.day,data),Rect2(1120,14,274,69),42,true,true)
	_caption_line(strip,filled(text.venture,data),Rect2(1160,82,234,45),28,false,true)

func _caption_line(strip: Control, copy: String, rect: Rect2, pixels: int, display := false, right := false) -> void:
	var l := Label.new()
	var face: Font = UiSkin.current().display if display else UiSkin.current().body
	var width := face.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	var fit := UiSkin.fitted(face,mini(pixels,floori(pixels*rect.size.x/maxf(1.,width))),rect.size.y)
	l.add_theme_font_override("font",face)
	l.add_theme_font_size_override("font_size",fit)
	l.add_theme_color_override("font_color",Color(style.ink))
	l.text = copy
	l.clip_text = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = rect.position
	l.size = rect.size
	strip.add_child(l)

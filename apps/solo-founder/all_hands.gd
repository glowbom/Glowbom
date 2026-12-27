extends "res://controls.gd"
## A video wall for a scheduled all-hands. Each branch has its own skyline
## and camera. The simulation clock alone selects the speaker and caption.
const Portraits := preload("res://candidate_portraits.gd")
const Person := preload("res://teammate.gd")
const Rules := preload("res://office_rules.gd")
const Scene := preload("res://scene_pack.gd")
const Config := preload("res://custom_config.gd")

var motion := true
var _speakers: Array[Dictionary] = []
var _actors: Array[Person] = []
var _feeds: Array[SubViewport] = []
var _lips: Array[MeshInstance3D] = []
var _edges: Array[Panel] = []
var _meters: Array[Control] = []
var _lines: Array
var _caption: Label
var _who: Label
var _portrait: TextureRect
var _turn := -1
var _last := -1.

func _panel(parent: Control, rect: Rect2, color: Color, border := Color.TRANSPARENT) -> Panel:
	var part := Panel.new()
	part.position = rect.position
	part.size = rect.size
	part.mouse_filter = MOUSE_FILTER_IGNORE
	part.add_theme_stylebox_override("panel",style(color,6,border))
	parent.add_child(part)
	return part

func open(data: Dictionary) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_lines = data.lines
	# Hear from each city before including a second person from one branch.
	var cities := []
	for guest: Dictionary in data.guests:
		if _speakers.size()>=_lines.size():
			break
		if guest.city not in cities:
			cities.append(guest.city)
			_speakers.append(guest)
	for guest: Dictionary in data.guests:
		if _speakers.size()>=_lines.size():
			break
		if guest not in _speakers:
			_speakers.append(guest)
	if _speakers.is_empty() or _lines.is_empty():
		return
	var small := size.y<245.
	var wide := size.x>=535. and not small
	var pad := 12. if wide else 6.
	var header := 46. if wide else (28. if small else 36.)
	var footer := 80. if wide else (54. if small else 75.)
	var gap := 9. if wide else 5.
	var panel := _panel(self,Rect2(Vector2.ZERO,size),surface("panel","080f19fa"),LINE)
	var live := _panel(panel,Rect2(pad,(header-21.)*.5,41,21),MINT)
	label(live,"LIVE",Rect2(0,0,41,21),13,INK,false,HORIZONTAL_ALIGNMENT_CENTER)
	var title: String = data.title
	if wide:
		title += "    /    "+data.company
	var count: int = data.guests.size()+1
	var status := "%d online"%count
	var status_width := 81.
	if wide and size.x>=680.:
		status = data.founder+" hosting    ·    "+status
		status_width = minf(size.x*.4,FACE.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+10.)
	label(panel,title,Rect2(pad+51,0,size.x-pad*2-62-status_width,header),19 if wide else 15)
	label(panel,status,Rect2(size.x-pad-status_width,0,status_width,header),15 if wide else 13,MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var width := (size.x-2.*pad-gap*(_speakers.size()-1))/_speakers.size()
	for i in _speakers.size():
		var rect := Rect2(pad+(width+gap)*i,header,width,size.y-header-footer)
		_tile(panel,rect,_speakers[i],small,wide)
	var y := size.y-footer
	var text_x := pad
	if wide:
		_portrait = TextureRect.new()
		_portrait.size = Vector2(46,46)
		_portrait.position = Vector2(pad+1.,y+17.)
		_portrait.mouse_filter = MOUSE_FILTER_IGNORE
		_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var avatar := ShaderMaterial.new()
		avatar.shader = preload("res://art/avatar.gdshader")
		avatar.set_shader_parameter("rim",MINT)
		_portrait.material = avatar
		panel.add_child(_portrait)
		text_x += 60.
	var head := 29. if wide else (19. if small else 24.)
	_who = label(panel,"",Rect2(text_x,y+2,size.x-text_x-pad,head),15 if wide else 13,MINT)
	_caption = label(panel,"",Rect2(text_x,y+head,size.x-text_x-pad,footer-head-4),19 if wide else (13 if small else 16))
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_caption.add_theme_constant_override("line_spacing",-1)
	seek(0.)

func _tile(parent: Control, rect: Rect2, guest: Dictionary, small: bool, wide: bool) -> void:
	var edge := _panel(parent,rect,LINE)
	_edges.append(edge)
	var inside := edge.size-Vector2(4,4)
	var frame := Control.new()
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.position = Vector2(2,2)
	frame.size = inside
	frame.clip_contents = true
	edge.add_child(frame)
	# Resolve the panorama directly. A video call never changes the founder's
	# selected city, even transiently while constructing these cameras.
	var city: Dictionary = Config.section("locations")[guest.city]
	var sky := Config.image(city.sky)
	if not sky:
		sky = Scene.panorama(guest.city)
	var skyline := TextureRect.new()
	skyline.mouse_filter = MOUSE_FILTER_IGNORE
	skyline.texture = sky
	skyline.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skyline.stretch_mode = TextureRect.STRETCH_SCALE
	var span := maxf(inside.x,inside.y*sky.get_size().aspect())
	skyline.size = Vector2(span,span/sky.get_size().aspect())
	skyline.position = (inside*.5-skyline.size*Vector2(city.framing[0],city.framing[1])).clamp(inside-skyline.size,Vector2.ZERO)
	skyline.modulate = Color("dbe3f3")
	frame.add_child(skyline)
	var lower := 48. if wide else (20. if small else 39.)
	_camera(frame,guest,lower)
	var strip := block(frame,Rect2(0,inside.y-lower,inside.x,lower),surface("panel","07111ee8"))
	var place: String = guest.place.get_slice(",",0)
	if not wide and FACE.get_string_size(place,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x>inside.x-9.:
		place = Config.section("workplace").regions[guest.city].short
	var half := lower*.5 if not small else 0.
	if not small:
		label(strip,guest.name,Rect2(6,1,inside.x-12,half),16 if wide else 13)
	if wide:
		icon(strip,"pin",Vector2(15,half+10),14,MUTED)
	var left := 26. if wide else 6.
	label(strip,place,Rect2(left,half-1,inside.x-left-3,lower-half),14 if wide else 12,MUTED)
	var meter := _panel(frame,Rect2(5,5,26,21),surface("panel","07111ee8"))
	for i in 5:
		block(meter,Rect2(4+4*i,5,2,10),MINT)
	_meters.append(meter)

func _camera(parent: Control, guest: Dictionary, lower: float) -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_2X
	view.size = Vector2i((parent.size*1.45).ceil())
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	parent.add_child(view)
	_feeds.append(view)
	var picture := TextureRect.new()
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	picture.size = parent.size
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture = view.get_texture()
	parent.add_child(picture)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	var profile := Rules.appearance(int(guest.look),false,guest.get("city","sf"))
	# Preserve room for custom ears, horns and hair above the standard rig.
	var headroom := .22
	if profile.model:
		for part in Config.model(profile.model).parts:
			var joint: String = part.get("joint","root")
			if joint in ["head","ear_l","ear_r"]:
				var extent := Person.Kit._vec(part.size)
				var bounds := Person.Kit._pose(part,Vector3.ONE)*AABB(-extent*.5,extent)
				headroom = maxf(headroom,bounds.end.y+(.108 if joint!="head" else 0.))
	lens.size = maxf(maxf(.69,headroom*2.9),.47/parent.size.aspect())
	lens.position = Vector3(0,1.6-lens.size*lower*.34/parent.size.y,3)
	view.add_child(lens)
	for side in [-1.,1.]:
		var light := DirectionalLight3D.new()
		view.add_child(light)
		light.look_at(Vector3(side,-.73,-1.))
		light.light_color = Color("ffe1cb") if side<0 else Color("b0dafe")
		light.light_energy = 1.41 if side<0 else .89
	var person := Person.new()
	view.add_child(person)
	person.setup(int(profile.rig),true,profile.colors,profile.model)
	person.rotation.y = PI
	_actors.append(person)
	# The stock heads have a closed mouth baked into the face. Only the
	# current speaker opens it. ZIP avatars keep their own expression rig.
	if profile.model:
		_lips.append(null)
	else:
		var mouth := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = .015
		shape.height = .012
		shape.radial_segments = 10
		shape.rings = 4
		mouth.mesh = shape
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("552522")
		paint.roughness = .9
		mouth.material_override = paint
		person._head.add_child(mouth)
		mouth.position = Vector3(0,-.064,-.094)
		_lips.append(mouth)

func seek(progress: float) -> void:
	if _speakers.is_empty() or _lines.is_empty():
		return
	var turn := clampi(floori(progress*_lines.size()),0,_lines.size()-1)
	var speaker := turn%_speakers.size()
	if turn!=_turn:
		_turn = turn
		var guest := _speakers[speaker]
		_caption.text = _lines[turn]
		_who.text = guest.name+"   ·   "+guest.role+"   /   "+guest.place
		if _portrait:
			_portrait.texture = Portraits.texture(guest)
		for i in _edges.size():
			_edges[i].add_theme_stylebox_override("panel",style(MINT if i==speaker else LINE,6))
			_meters[i].visible = i==speaker
	elif not motion or _last==progress:
		return
	_last = progress
	var t := progress*7. if motion else 0.
	for i in _actors.size():
		var active := i==speaker
		var actor := _actors[i]
		actor.meeting_pose(Transform3D.IDENTITY,1.,0.,0.,1. if active else .15,float(active))
		actor.animate(t+i*.7,"idle",active)
		if _lips[i]:
			_lips[i].visible = active and motion
			_lips[i].scale = Vector3(1.,.07+absf(sin(14.*t))*absf(sin(9.*t)),.18)
		_feeds[i].render_target_update_mode = SubViewport.UPDATE_ONCE
	for j in 5:
		var bar := _meters[speaker].get_child(j) as ColorRect
		bar.size.y = 3.+11.*absf(sin(11.*t+.87*j))
		bar.position.y = (21.-bar.size.y)*.5

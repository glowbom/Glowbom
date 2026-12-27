extends "res://controls.gd"
## A transparent, square mark shared by the editor, the wall and the save.
signal accepted(strokes: Array)
signal cancelled

const LIMIT := 32
const SAMPLES := 128
const SIDE := 512
const PAD := 320.
const NONE := -2
var _company: String
var _colors: Array[Color]
var _fallback: Texture2D
var _strokes: Array
var _path := PackedVector2Array()
var _pointer := NONE
var _pen := 0
var _card := Panel.new()
var _pad := Control.new()
var _tools := Control.new()
var _preview := TextureRect.new()
var _hint: Label

static func _palette(accent: Color) -> Array[Color]:
	return [accent,Color.WHITE,Color("ffb440"),Color("77baff")]

# A stroke stores a pen number followed by one or more pairs of coordinates.
# JSON loads integers as floats, so check their value before rasterizing.
static func valid(strokes: Variant) -> bool:
	if not strokes is Array or strokes.size()>LIMIT:
		return false
	for line in strokes:
		if not line is Array or line.size()<3 or line.size()>SAMPLES*2+1 or line.size()%2==0:
			return false
		for n in line:
			if not (n is int or n is float) or not (n>=0 and n<=255 and n==int(n)):
				return false
		if line[0]>3:
			return false
	return true

static func _svg(body: String) -> Image:
	var image := Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 256 256">'+body+'</svg>')
	return image

static func _monogram(company: String, accent: Color) -> Image:
	# Cut the initial out of an enamel tile using the bundled font's glyph
	# mask. This also works headlessly, without a viewport or a render pass.
	var tile := _svg('<path fill="#%s" d="M52 10H246V204Q246 246 204 246H10V52Q10 10 52 10Z"/>'%accent.to_html(false))
	var face := UiSkin.BARLOW
	var size := Vector2i(320,0)
	var initial := company.strip_edges().to_upper().left(1)
	var id := face.get_glyph_index(size.x,(initial if initial else "S").unicode_at(0),0)
	if id==0:
		id = face.get_glyph_index(size.x,83,0)
	face.render_glyph(0,size,id)
	var idx := face.get_glyph_texture_idx(0,size,id)
	if idx>=0:
		var box := Rect2i(face.get_glyph_uv_rect(0,size,id))
		var mask := face.get_texture_image(0,size,idx).get_region(box)
		var blank := Image.create_empty(box.size.x,box.size.y,false,Image.FORMAT_RGBA8)
		tile.blit_rect_mask(blank,mask,Rect2i(Vector2i.ZERO,box.size),(tile.get_size()-box.size)/2)
	return tile

static func _fit(source: Image) -> Image:
	var image := Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGBA8)
	if source.is_compressed():
		source.decompress()
	source.convert(Image.FORMAT_RGBA8)
	var factor := float(SIDE)/maxi(source.get_width(),source.get_height())
	source.resize(maxi(1,roundi(source.get_width()*factor)),maxi(1,roundi(source.get_height()*factor)))
	image.blit_rect(source,Rect2i(Vector2i.ZERO,source.get_size()),(image.get_size()-source.get_size())/2)
	return image

static func company_mark(sim) -> Texture2D:
	var config := UiSkin.Config.section("workplace").headquarters as Dictionary
	return texture(sim.name,sim.logo,Color(UiSkin.Config.section("office").hq.accent),UiSkin.Config.image(config.logo))

static func texture(company: String, strokes: Array, accent: Color, fallback: Texture2D = null) -> Texture2D:
	var image: Image
	if strokes and valid(strokes):
		var colors := _palette(accent)
		var parts := PackedStringArray()
		for line in strokes:
			var rgb := colors[int(line[0])].to_html(false)
			if line.size()==3:
				parts.append('<circle cx="%d" cy="%d" r="7" fill="#%s"/>'%[line[1],line[2],rgb])
			else:
				var points := PackedStringArray()
				for i in range(1,line.size(),2):
					points.append("%d,%d"%[line[i],line[i+1]])
				parts.append('<polyline points="%s" stroke="#%s" fill="none" stroke-width="14" stroke-linecap="round" stroke-linejoin="round"/>'%[" ".join(points),rgb])
		image = _svg("".join(parts))
	elif fallback:
		image = _fit(fallback.get_image())
	else:
		image = _monogram(company,accent)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func configure(company: String, strokes: Array, accent: Color, panel_color: Color, fallback: Texture2D) -> void:
	_company = company
	_colors = _palette(accent)
	_fallback = fallback
	_strokes = strokes.duplicate(true)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	block(self,Rect2(),Color("03070cc9")).set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_card.add_theme_stylebox_override("panel",style(surface("panel","0a1019fc"),8,LINE))
	add_child(_card)
	block(_card,Rect2(0,0,76,3),AMBER)
	label(_card,"DESIGN YOUR LOGO",Rect2(18,6,310,48),25,PAPER,true)
	_pad.name = "LogoPad"
	_pad.accessibility_name = "Draw your company logo"
	_pad.mouse_default_cursor_shape = CURSOR_CROSS
	_pad.size = Vector2.ONE*PAD
	_pad.clip_contents = true
	_pad.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pad.draw.connect(_draw_pad.bind(panel_color))
	_pad.gui_input.connect(_input_pad)
	_card.add_child(_pad)
	_card.add_child(_tools)
	_tools.size = Vector2(PAD,220)
	var sign := block(_tools,Rect2(0,0,PAD,74),panel_color)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_preview.position = Vector2(10,8)
	_preview.size = Vector2(58,58)
	sign.add_child(_preview)
	var lettering := Color("0a1019") if panel_color.get_luminance()>.5 else Color.WHITE
	label(sign,company,Rect2(80,0,228,74),24,lettering)
	for i in 4:
		var pen := button(_tools,"logo_pen_%d"%i,Rect2(54*i,86,46,46))
		pen.accessibility_name = ["Brand color","White","Amber","Blue"][i]
		pen.tooltip_text = pen.accessibility_name
		pen.draw.connect(_swatch.bind(pen,i))
	icon_button(_tools,"logo_undo",218,86,"undo","Undo last stroke")
	icon_button(_tools,"logo_reset",274,86,"reset","Restore original logo")
	_hint = label(_tools,"",Rect2(0,136,PAD,30),16,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
	button(_tools,"logo_cancel",Rect2(0,172,118,48),"Cancel","",false,true)
	button(_tools,"logo_save",Rect2(128,172,192,48),"Use logo","save",true,true)
	command.connect(_action)
	resized.connect(_layout)
	_layout()
	_refresh()

func _layout() -> void:
	var wide := size.aspect()>1.14
	_card.size = Vector2(704,394) if wide else Vector2(356,630)
	# The overlay receives physical pixels, including on high-density phones.
	var fit := minf((size.x-16)/_card.size.x,(size.y-16)/_card.size.y)
	if wide:
		fit = minf(fit,maxf(1.25,size.x/1070.))
	_card.scale = Vector2.ONE*maxf(.1,fit)
	_card.position = ((size-_card.size*_card.scale)*.5).round()
	_pad.position = Vector2(18,56)
	_tools.position = Vector2(366,106) if wide else Vector2(18,392)

func _swatch(b: Button, i: int) -> void:
	var center := b.size*.5
	b.draw_circle(center,11,_colors[i],true,-1,true)
	if i==_pen:
		b.draw_circle(center,16,PAPER,false,2,true)

func _draw_pad(bg: Color) -> void:
	_pad.draw_rect(Rect2(Vector2.ZERO,_pad.size),bg)
	var dots := Color(Color.BLACK if bg.get_luminance()>.5 else Color.WHITE,.18)
	for x in range(10,320,20):
		for y in range(10,320,20):
			_pad.draw_circle(Vector2(x,y),1.1,dots,true,-1,true)
	if _strokes:
		_pad.draw_texture_rect(_preview.texture,Rect2(Vector2.ZERO,_pad.size),false)
	if _path:
		var tint := _colors[_pen]
		var width := PAD*14./256.
		if _path.size()>1:
			_pad.draw_polyline(_path,tint,width,true)
		for p in _path:
			_pad.draw_circle(p,width*.5,tint,true,-1,true)
	elif not _strokes:
		_pad.draw_string(FACE,Vector2(0,166),"Draw here",HORIZONTAL_ALIGNMENT_CENTER,PAD,23,Color(dots,.72))

func _sample(point: Vector2) -> void:
	var p := point.clamp(Vector2.ZERO,_pad.size)
	if _path and p.distance_to(_path[-1])<2.:
		return
	if _path.size()==SAMPLES:
		var simpler := PackedVector2Array()
		for i in range(0,SAMPLES,2):
			simpler.append(_path[i])
		_path = simpler
	_path.append(p)
	_pad.queue_redraw()

func _input_pad(event: InputEvent) -> void:
	if event.device==InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if _pointer==(event.index if event is InputEventScreenDrag else -1):
			_sample(event.position)
		return
	if not (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT)):
		return
	var finger: int = event.index if event is InputEventScreenTouch else -1
	if event.pressed and _pointer==NONE and _strokes.size()<LIMIT:
		_pointer = finger
		_sample(event.position)
	elif not event.pressed and _pointer==finger:
		_pointer = NONE
		if not event.canceled:
			_sample(event.position)
			var line := [_pen]
			for point in _path:
				line.append(mini(255,roundi(point.x*256./PAD)))
				line.append(mini(255,roundi(point.y*256./PAD)))
			_strokes.append(line)
		_path.clear()
		_refresh()

func _refresh() -> void:
	_preview.texture = texture(_company,_strokes,_colors[0],_fallback)
	_hint.text = "Draw on the grid to replace your logo."
	if _strokes:
		_hint.text = "Headquarters sign preview" if _strokes.size()<LIMIT else "Stroke limit reached. Undo or reset."
	for key in ["logo_undo","logo_reset"]:
		var b := _tools.get_node(key) as Button
		b.disabled = _strokes.is_empty()
		b.modulate.a = .4 if b.disabled else 1.
	_pad.queue_redraw()

func _action(id: String) -> void:
	if id=="logo_cancel":
		cancelled.emit()
	elif _pointer!=NONE:
		return
	elif id=="logo_save":
		accepted.emit(_strokes.duplicate(true))
	elif id.begins_with("logo_pen_"):
		_pen = int(id.right(1))
		for i in 4:
			_tools.get_node("logo_pen_%d"%i).queue_redraw()
	elif id in ["logo_undo","logo_reset"]:
		if id=="logo_reset":
			_strokes.clear()
		else:
			_strokes.pop_back()
		_refresh()

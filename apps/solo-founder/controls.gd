extends Control
## Common typography, buttons and panels shared by native and web.
const UiSkin := preload("res://ui_skin.gd")
var original_ui := false
var skin: Dictionary:
	get: return UiSkin.current(original_ui)
var DISPLAY: Font:
	get: return skin.display
var FACE: Font:
	get: return skin.body
var AMBER: Color:
	get: return skin.colors.accent
var PAPER: Color:
	get: return skin.colors.text
var MUTED: Color:
	get: return skin.colors.muted
var INK: Color:
	get: return skin.colors.ink
var PANEL: Color:
	get: return skin.colors.panel
var LINE: Color:
	get: return skin.colors.line
var MINT: Color:
	get: return skin.colors.positive
var DANGER: Color:
	get: return skin.colors.danger

signal command(id: String)
var _images := {}


const PATHS := {
	"tasks": '<path d="M2 6l2 2 4-5 M11 6h11 M2 16l2 2 4-5 M11 16h11"/>',
	"growth": '<path d="M3 18L10 11L14 15L21 6 M14 6H21V13"/>',
	"expand": '<path d="M3 9L12 4L21 9L12 14Z M3 13L12 18L21 13 M3 17L12 22L21 17"/>',
	"more": '<path d="M5 9L12 16L19 9"/>',
	"walk": '<circle cx="13" cy="4" r="2"/><path d="M5 13L7 9L12 7L16 11L20 12 M12 7L10 14L15 17L16 22 M10 14L8 19L4 22"/>',
	"download": '<path d="M12 3V15 M7 10L12 15L17 10 M3 15V21H21V15"/>',
	"upload": '<path d="M12 15V3 M7 8L12 3L17 8 M3 15V21H21V15"/>',
	"pen": '<path d="M4 15L16 3Q18 1 21 5L9 18L3 20Z M13 6L18 10 M14 20H22"/>',
	"talk": '<path d="M6 4h12q3 0 3 3v7q0 3-3 3h-7l-6 4v-4q-2 0-2-3V7q0-3 3-3Z M7 10.5h.1 M12 10.5h.1 M17 10.5h.1"/>',
	"team": '<circle cx="9" cy="8" r="4"/><path d="M2 20v-2q.2-4 7-4t7 4v2 M16 4a4 4 0 0 1 0 8M18 15q4 0 4 5"/>',
	"undo": '<path d="M9 4L3 10L9 16 M3 10H14Q22 10 20 17Q19 20 15 20"/>',
	"redo": '<path d="M15 4L21 10L15 16 M21 10H10Q2 10 4 17Q5 20 9 20"/>',
	"erase": '<path d="M3 14L14 3L21 10L11 20H9Z M8 9L15 16 M10 20H22"/>',
	"clear": '<path d="M3 6H21M9 6V3H15V6 M6 7L7 21H17L18 7 M10 10V17 M14 10V17"/>',
	"trace": '<path d="M3 9V3H9 M15 3H21V9 M21 15V21H15 M9 21H3V15 M7 15L11 9L14 13L17 10"/>',
	"card": '<rect x="2" y="5" width="20" height="14" rx="2"/>',
	"order": '<circle cx="12" cy="12" r="9"/>',
	"time": '<path d="M2 12H22"/>',
	"save": '<path d="M3 11L9 18L21 5"/>',
	"copy": '<rect x="8" y="7" width="12" height="15" rx="2"/><path d="M5 17H3V2H15V4"/>',
	"desk": '<rect x="2" y="3" width="20" height="14" rx="2"/><path d="M12 17V21 M7 21H17"/>',
	"play": '<path d="M5 3L21 12 5 21Z" fill="white" stroke-width="1.2"/>',
	"guide": '<path d="M12 5C9 3 6 3 2 4V19Q7 18 12 20Q17 18 22 19V4Q17 3 12 5V20"/>',
	"sound": '<path d="M3 9H7L12 5V19L7 15H3Z M16 8Q20 12 16 16 M19 5Q26 12 19 19"/>',
	"silent": '<path d="M3 9H7L12 5V19L7 15H3Z M16 9L22 15M22 9L16 15"/>',
	"full": '<path d="M3 9V3H9 M15 3H21V9 M3 15V21H9 M15 21H21V15"/>',
	"settings": '<circle cx="12" cy="12" r="3.4"/><path d="M10 2H14L15 5L17 6L20 5L22 9L20 11V13L22 15L20 19L17 18L15 19L14 22H10L9 19L7 18L4 19L2 15L4 13V11L2 9L4 5L7 6L9 5Z"/>',
	"mouse": '<rect x="5.5" y="2" width="13" height="20" rx="6.5"/><path d="M12 6V10"/>',
	"pin": '<path d="M12 22Q4 13.6 4 9A8 8 0 0 1 20 9Q20 13.6 12 22Z"/><circle cx="12" cy="9.4" r="2.5"/>',
	"new": '<path d="M12 4V20 M4 12H20"/>',
	"menu": '<path d="M3 5H21 M3 12H21 M3 19H21"/>',
	"back": '<path d="M11 5L4 12 11 19 M5 12H21"/>',
	"close": '<path d="M5 5L19 19 M19 5L5 19"/>',
	"next": '<path d="M13 5L20 12 13 19 M19 12H3"/>',
	"build": '<path d="M7 6L1 12 7 18 M17 6L23 12 17 18 M14 3L10 21"/>',
	"pitch": '<path d="M3 4Q2 8 7 15Q14 22 20 21L22 16 16 13 13 16Q9 13 8 10L11 8 8 2Z M14 3Q20 4 21 10 M14 7Q16 7 17 10"/>',
	"scale": '<rect x="2" y="3" width="20" height="7" rx="1.4"/><rect x="2" y="14" width="20" height="7" rx="1.4"/><path d="M6 6.5H7 M6 17.5H7"/>',
	"work": '<rect x="2" y="7" width="20" height="14" rx="1.8"/><path d="M8 6V3H16V6 M2 12Q12 16 22 12 M12 13V16"/>',
	"eye": '<path d="M2 12Q6 5 12 5T22 12Q18 19 12 19T2 12Z"/><circle cx="12" cy="12" r="3.2"/>',
	"camera": '<path d="M2 7H7L9 4H15L17 7H22V20H2Z"/><circle cx="12" cy="13" r="3.5"/>',
	"reset": '<path d="M3 5V11H9 M3 11A9 9 0 1 1 5 18"/>',
	"history": '<path d="M4 3H20V21H4Z M8 8H16 M8 12H16 M8 16H12"/>',
	"check": '<path d="M3 12L9 18L21 5"/>'
}

func icon_texture(id: String) -> Texture2D:
	if not PATHS.has(id):
		return UiSkin.Config.image(id)
	if not _images.has(id):
		var svg := '<svg width="72" height="72" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg" fill="none" stroke="white" stroke-width="2" stroke-linejoin="round" stroke-linecap="round">%s</svg>' % PATHS[id]
		var im := Image.new()
		im.load_svg_from_string(svg)
		_images[id] = ImageTexture.create_from_image(im)
	return _images[id]

func icon(parent: Control, id: String, center: Vector2, side: float, color := PAPER) -> TextureRect:
	var tex := TextureRect.new()
	tex.texture = icon_texture(id)
	tex.set_meta("ui_icon",id)
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.mouse_filter = MOUSE_FILTER_IGNORE
	tex.size = Vector2.ONE * side
	tex.position = center - tex.size / 2
	tex.modulate = color if PATHS.has(id) else Color.WHITE
	parent.add_child(tex)
	return tex

func style(color: Color, radius := 4, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = color
	bg.set_corner_radius_all(int(skin.ui.radius) if skin.ui.radius>=0 and radius>0 else radius)
	if border.a > 0.:
		bg.set_border_width_all(int(skin.ui.border))
		bg.border_color = border
	return bg

# Special controls keep their original tints until that role is customized.
func surface(role: String, original: String) -> Color:
	if skin.ui.colors[role]!=UiSkin.Config.defaults("ui").colors[role]:
		return skin.colors[role]
	return Color(original)

func block(parent: Control, rect: Rect2, color: Color) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = color
	bar.position = rect.position
	bar.size = rect.size
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	return bar

func label(parent: Control, text: String, rect: Rect2, pixels: int, color := PAPER, display := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	var font := DISPLAY if display else FACE
	if skin.fit_text:
		var percent: float = skin.ui.fonts.display_percent if display else skin.ui.fonts.body_percent
		pixels = UiSkin.fitted(font,roundi(pixels*percent/100.),rect.size.y)
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",pixels)
	l.add_theme_color_override("font_color",color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = align
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.text = text
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size = rect.size
	l.position = rect.position
	parent.add_child(l)
	return l

func button(parent: Control, id: String, rect: Rect2, text := "", glyph := "", primary := false, compact := false) -> Button:
	var b := Button.new()
	b.name = id
	b.set_meta("ui_id",id)
	b.accessibility_name = text if text else id.capitalize()
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.position = rect.position
	b.size = rect.size
	var fg := INK if primary else PAPER
	var bg: Color = AMBER if primary else skin.colors.button
	b.add_theme_stylebox_override("normal",style(bg,4,Color.TRANSPARENT if primary else LINE))
	b.add_theme_stylebox_override("hover",style(skin.colors.primary_hover if primary else skin.colors.hover,4,AMBER))
	b.add_theme_stylebox_override("pressed",style(skin.colors.primary_pressed if primary else skin.colors.pressed,4))
	b.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,4,skin.colors.focus))
	parent.add_child(b)
	b.pressed.connect(_pressed.bind(b))
	var w := rect.size.x
	var h := rect.size.y
	if glyph:
		icon(b,glyph,Vector2(w*.5 if text.is_empty() else 31.,h*.5),21 if compact or not text else 23,fg)
	if text:
		var x := 58 if glyph else 8
		var font_size := 17 if compact else 20
		var align := HORIZONTAL_ALIGNMENT_LEFT if glyph else HORIZONTAL_ALIGNMENT_CENTER
		label(b,text,Rect2(x,0,w-x-6,h),font_size,fg,false,align)
	return b

func _pressed(b: Button) -> void:
	command.emit(b.get_meta("ui_action",b.get_meta("ui_id")))

func icon_button(parent: Control, id: String, x: float, y: float, glyph: String, tip: String) -> Button:
	var b := button(parent,id,Rect2(x,y,46,46),"",glyph)
	b.tooltip_text = tip
	b.accessibility_name = tip
	return b

func zoom_buttons(parent: Control, pos: Vector2, horizontal := false) -> void:
	for i in 2:
		var point := pos+Vector2(52*i,0) if horizontal else pos+Vector2(0,45*i)
		var b := button(parent,"zoom_in" if i==0 else "zoom_out",Rect2(point,Vector2(46,40)),"","new" if i==0 else "time",false,true)
		b.tooltip_text = "Zoom in (+)" if i==0 else "Zoom out (−)"
		b.accessibility_name = b.tooltip_text
		b.focus_mode = Control.FOCUS_NONE

func panel_frame(title: String, height: float, side := 0, can_close := true) -> VBoxContainer:
	var w := minf(444.,size.x-36.)
	var h := minf(height,size.y-38.)
	var x := (size.x-w)*.5
	var y := (size.y-h)*.5
	if side != 0 and size.x >= 960.:
		x = size.x*.055 if side < 0 else size.x*.945 - w
	elif side != 0:
		y = size.y - h - 20
	var wash := block(self,Rect2(Vector2.ZERO,size),Color("0306089c") if side == 0 else Color("03070a38"))
	wash.mouse_filter = MOUSE_FILTER_STOP
	var card := Panel.new()
	card.set_meta("ui_group","panel")
	card.position = Vector2(x,y)
	card.size = Vector2(w,h)
	card.add_theme_stylebox_override("panel",style(PANEL,5,LINE))
	add_child(card)
	block(card,Rect2(0,0,86,3),AMBER)
	label(card,title.to_upper(),Rect2(24,12,w-80,58),29,PAPER,true)
	if can_close:
		icon_button(card,"back",w-59,15,"close","Close")
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24,78)
	scroll.size = Vector2(w-43,h-95)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	card.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",12)
	scroll.add_child(content)
	return content

func paragraph(parent: Control, text: String, pixels := 17, color := PAPER) -> Label:
	var l := label(parent,text,Rect2(),pixels,color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	l.clip_text = false
	l.add_theme_constant_override("line_spacing",3)
	return l

func row(parent: Control, id: String, text: String, glyph := "", primary := false) -> Button:
	var b := button(parent,id,Rect2(0,0,minf(size.x-85.,393.),50),text,glyph,primary,true)
	b.custom_minimum_size.y = 50
	return b

func selection(parent: Control, id: String, title: String, effect: String) -> void:
	var w := minf(size.x-100.,371.)
	var b := button(parent,id,Rect2(0,0,w,68))
	b.custom_minimum_size.y = 68.
	b.accessibility_name = title + ". " + effect
	label(b,title,Rect2(16,5,w-32,30),18)
	label(b,effect,Rect2(16,34,w-20,25),15,AMBER)

func field(parent: Control, initial: String, caption: String) -> LineEdit:
	paragraph(parent,caption,15,MUTED)
	var input := LineEdit.new()
	input.text = initial
	input.accessibility_name = caption
	input.max_length = 25
	input.select_all_on_focus = true
	input.custom_minimum_size.y = 46
	input.add_theme_font_override("font", FACE)
	input.add_theme_font_size_override("font_size",UiSkin.fitted(FACE,roundi(18.*skin.ui.fonts.body_percent/100.),36))
	input.add_theme_color_override("font_color",PAPER)
	for part in ["normal","focus"]:
		var box := style(surface("button","222935"),3,LINE if part=="normal" else AMBER)
		box.content_margin_left = 11
		box.content_margin_right = 11
		input.add_theme_stylebox_override(part,box)
	input.add_theme_constant_override("minimum_character_width",2)
	parent.add_child(input)
	return input

func number(n: int) -> String:
	var s := str(absi(n))
	for i in range(s.length()-3,0,-3):
		s = s.insert(i,",")
	return s

func money(n: int) -> String:
	return ("-$" if n < 0 else "$")+number(n)

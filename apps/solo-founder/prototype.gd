extends "res://sketch_phone.gd"
## A playable local bakery pickup app.
const COCOA := Color("3d241a")
const CREAM := Color("fff8ed")
const APRICOT := Color("ffac61")
const LEAF := Color("226647")
const ROSE := Color("c94d39")
const MENU := [
	["Croissant", "$4.50", "French butter", "ffe1b9"],
	["Cinnamon roll", "$5.00", "Maple icing", "f9d9cb"],
	["Berry danish", "$5.50", "Vanilla custard", "dcebd8"],
	["Choco chip", "$3.25", "Dark chocolate", "f6e1ba"]
]
const TIMES := ["8:00", "8:30", "9:00", "9:30", "10:00", "10:30", "11:00", "11:30", "12:00"]
# Two prior mornings of simulated demand, in orders per pickup window.
const HISTORY := [[5,10,14,11,7,3,7,8,6],[6,11,16,12,6,4,8,7,7]]

# Original illustrations rasterized once at double size for the phone canvas.
const PASTRIES := [
	"""<path fill="#aa5024" d="M17 84Q0 74 12 51Q46 0 87 26Q116 42 115 78Q112 96 96 85L82 64Q61 44 39 63Z"/>
	<path fill="#eb852d" d="M16 84Q6 76 10 58L27 52L35 65Q29 78 16 84ZM104 86Q95 82 87 63L98 49L112 64Q116 82 104 86Z"/>
	<path fill="#ffbc55" d="M16 77Q11 67 16 59L25 60ZM106 78L97 57L107 61Z"/>
	<path fill="#b5521e" d="M13 47Q19 28 43 24L50 58Q38 69 30 71Q12 64 13 47M72 55L80 25Q106 33 110 52Q108 65 89 72Z"/>
	<path fill="#f49732" d="M14 46Q23 28 38 27L47 55L32 67Q14 61 14 46M77 54L83 31Q104 34 108 50Q105 61 90 67Z"/>
	<path fill="#ffcd62" d="M17 48Q24 34 33 35Q29 43 31 49L38 60Q23 60 17 48M98 42Q99 55 88 62Q104 59 106 49Z"/>
	<path fill="#994115" d="M30 28Q53 4 84 23Q89 35 76 60Q68 65 49 60Q36 54 30 28"/>
	<path fill="#f1992e" d="M32 28Q53 6 83 22Q86 39 74 57Q47 67 32 28"/>
	<path fill="#ffcd61" d="M36 29Q50 14 76 22Q55 23 46 32L53 46Q43 45 36 29"/>
	<path fill="none" stroke="#ffe18c" stroke-width="3" d="M20 43L24 39M57 26L64 25M91 43L88 51M56 54L65 56"/>""",
	"""<path fill="#993c1f" d="M12 49C13 13 102 7 107 44L105 70C94 104 18 98 13 71Z"/>
	<path fill="#e68834" d="M14 50H105L102 67C98 89 70 85 52 86L44 69L41 84Q14 77 14 50"/>
	<ellipse cx="60" cy="46" rx="48" ry="33" fill="#ffb453"/>
	<path fill="none" stroke="#99421e" stroke-width="6" d="M50 78C-2 65 10 17 62 17C119 17 116 69 68 69C24 70 16 31 58 29C96 28 96 56 63 57C39 57 38 40 59 41Q72 40 68 47"/>
	<path fill="none" stroke="#ffe0a2" stroke-width="3" d="M28 56C5 28 66 3 94 32M82 63Q59 71 43 57M53 36Q76 32 79 43"/>
	<path stroke="#fff6dd" fill="none" stroke-width="6" d="M18 59Q18 40 33 27T45 25L35 64Q38 74 51 53L72 20Q79 15 73 37L59 74Q55 96 69 69L93 34Q99 27 96 46L90 73"/>""",
	"""<path fill="#a14b22" d="M8 55L50 17Q56 12 70 17L112 49Q119 56 111 68L65 94Q59 97 49 93L11 68Z"/>
	<path fill="#f09a38" d="M7 53L48 14Q55 8 69 14L110 44Q120 53 109 61L66 88Q59 92 49 87L11 62Z"/>
	<path fill="#ffcf6f" d="M17 56L50 21Q57 15 65 20L105 49L61 82Z"/>
	<ellipse cx="59" cy="50" rx="33" ry="24" fill="#fff0a0"/>
	<path fill="#bd3143" d="M24 46C26 28 58 29 57 44L46 65Q43 69 38 64ZM70 31C75 17 99 30 94 43L75 57Q69 61 68 54Z"/>
	<path fill="none" stroke="#ff8761" stroke-width="4" d="M31 44L38 40M38 49L42 55M78 33L84 37"/>
	<g fill="#36324f"><circle cx="61" cy="49" r="12"/><circle cx="80" cy="55" r="10"/><circle cx="62" cy="66" r="10"/></g>
	<path stroke="#7f729d" stroke-width="5" d="M56 47L60 44M76 51L81 50M59 62L62 61"/>
	<path fill="#438156" d="M60 42Q39 39 41 19Q57 20 60 42Q57 25 71 13Q76 28 60 42Z"/>""",
	"""<ellipse cx="60" cy="57" rx="49" ry="37" fill="#98421f"/>
	<ellipse cx="60" cy="51" rx="49" ry="36" fill="#e48b3a"/>
	<ellipse cx="60" cy="47" rx="46" ry="33" fill="#fcbf64"/>
	<path fill="#5a3024" d="M24 38L37 31L43 43L28 49ZM55 28L68 21L76 31L61 37ZM50 60L51 44L68 47L66 58ZM84 47L93 39L102 47L95 60ZM77 70L84 60L91 68L84 75ZM30 60L38 55L44 65L34 69ZM50 70L61 67L63 75L54 78Z"/>
	<path stroke="#ffe49a" stroke-width="4" d="M20 50L22 55M42 31L47 29M40 52L44 50M73 43L79 40M71 64L75 59M34 28L38 26"/>"""
]
const HEART := '<path d="M60 91C50 83 10 56 10 31C10 3 42 0 60 21C78 0 110 3 110 31C110 56 70 83 60 91Z"/>'
const BAG := '<path fill="none" stroke="white" stroke-width="8" d="M28 32H92L99 92H21ZM44 44V24C44 3 76 3 76 24V44"/>'

static var _art: Array[Texture2D] = []
var _favorites := {}
var _slot := 3
var _confirmed := false
var _receipt := 0
var _version := 1
var _orders := PackedInt32Array()

func _init() -> void:
	accessibility_name = "Test the bakery pickup app"
	if _art.is_empty():
		for drawing in PASTRIES:
			_art.append(_picture('<ellipse cx="60" cy="86" rx="46" ry="8" fill="#8f461b" opacity=".14"/>' + drawing))
		_art.append(_picture(HEART))
		_art.append(_picture(BAG))

func configure(parts: Array, version: int) -> void:
	super(parts,version)
	_version = version
	_favorites.clear()
	_confirmed = false
	_slot = 3
	_receipt = 0
	_orders = PackedInt32Array()
	_orders.resize(TIMES.size())

func _wait_minutes(item: int, slot: int) -> int:
	var expected := roundi(.35*HISTORY[0][slot]+.65*HISTORY[1][slot])+_orders[slot]
	var fresh_batch := (slot+item)%3==1
	return 1+maxi(0,expected-3)*2+(0 if fresh_batch else 2)

func _quiet_slot(item: int) -> int:
	var best := 0
	for i in TIMES.size():
		if _wait_minutes(item,i)<_wait_minutes(item,best):
			best = i
	return best

func _bounds(kind: String, box: Rect2) -> Rect2:
	var center := box.get_center()
	if kind == "time":
		return Rect2(box.position.x, center.y - 17., box.size.x, 34.)
	if kind == "save":
		var side := clampf(maxf(box.size.x, box.size.y), 24., 44.)
		return Rect2(center - Vector2.ONE*side*.5, Vector2.ONE*side)
	return box

func _draw() -> void:
	draw_rect(SHEET, CREAM)
	if _selected>=0:
		_forecast()
	for part in _parts:
		match part.kind:
			"card": _card(part.rect, part.item)
			"time": _time(part.rect)
			"order": _order(part.rect)
			"save": _heart(part.rect)

func _forecast() -> void:
	# Leave room for the sketch. Tight layouts keep the wait on each card.
	var first := 480.
	var last := 0.
	var controls := 480.
	for part in _parts:
		first = minf(first,part.rect.position.y)
		if part.kind=="card":
			last = maxf(last,part.rect.end.y)
		else:
			controls = minf(controls,part.rect.position.y)
	var best := _quiet_slot(_selected)
	if first>=24.:
		_label("AI BAKE PLANNER",Rect2(18,2,157,22),FACE,13,LEAF)
		_label("Quietest   "+TIMES[best],Rect2(194,2,115,22),FACE,13,LEAF,true)
	var h := minf(160.,controls-last-20.)
	if h<70.:
		return
	var box := Rect2(24,(last+controls-h)*.5,272,h)
	_panel(box,Color("fffefd"),14.,Color("e3d4c0"))
	var label := "AI forecast   ·   %s   ·   %d min wait"%[TIMES[_slot],_wait_minutes(_selected,_slot)]
	_label(label,Rect2(33,box.position.y+6,254,23),FACE,16,COCOA,true)
	if h>=97.:
		var bottom := box.end.y-37.
		for i in TIMES.size():
			var bar := (h-76.)*clampf(_wait_minutes(_selected,i)/28.,.09,1.)
			var r := Rect2(39+i*27.5,bottom-bar,21,bar)
			_panel(r,LEAF if i==best else (APRICOT if i==_slot else Color("eed6b9")),4.)
	var prompt := "Tap the pastry for %s  ·  %d min" % [TIMES[best],_wait_minutes(_selected,best)]
	if _slot==best:
		prompt = "Shortest wait selected"
	_label(prompt,Rect2(32,box.end.y-31.,256,24),FACE,15,LEAF,true)

func _picture_at(id: int, box: Rect2, tint := Color.WHITE) -> void:
	var dim := Vector2(1.2, 1.) * minf(box.size.x/1.2, box.size.y)
	draw_texture_rect(_art[id], Rect2(box.get_center()-dim*.5, dim), false, tint)

func _card(box: Rect2, id: int) -> void:
	var selected := id == _selected
	var entry: Array = MENU[id % MENU.size()]
	_panel(box, Color("fffdf9"), 15., LEAF if selected else Color("ead9c4"), 2 if selected else 1)
	var w := box.size.x
	var h := box.size.y
	var inset := minf(9., minf(w,h)*.13)
	var room := box.grow(-inset)
	var wide := w >= 95. and w >= h*1.16
	var art := room
	var text := room
	if wide:
		art.size.x = minf(w*(.24 if w < 139. else .34), room.size.y*1.18)
		text.position.x += art.size.x+inset
		text.size.x -= art.size.x+inset+(22. if w >= 120. else 0.)
	elif h >= 85. and w >= 64.:
		art.size.y = room.size.y * .55
		text.position.y += art.size.y + 3.
		text.size.y -= art.size.y + 3.
	else:
		text.size = Vector2.ZERO
	_panel(art, Color(entry[3]), 10.)
	_picture_at(id % MENU.size(), art.grow(-minf(4.,inset*.4)))
	if text.has_area():
		var detail := wide and text.size.y >= 67 and text.size.x >= 86.
		var price := text.size.y >= 35.
		var title_h := minf(32.,text.size.y * (.48 if price else 1.))
		var total := title_h + (19 if detail else 0) + (19 if price else 0)
		text.position.y += (text.size.y - total)*.5
		text.size.y = title_h
		_label(entry[0],text,TITLE,21,COCOA,not wide)
		text.position.y += title_h
		text.size.y = 19.
		if detail:
			_label("%s  ·  %d min wait"%[TIMES[_slot],_wait_minutes(id,_slot)],text,FACE,13,Color("91664b"))
			text.position.y += 19.
		if price:
			_label(entry[1],text,FACE,15,LEAF,not wide)
	if minf(w,h) >= 35. and (not wide or w >= 120.):
		var p := box.position + Vector2(w-19.,h*.5 if wide else 18.)
		draw_circle(p,9.,LEAF if selected else Color("fffdf9"),true,-1,true)
		if selected:
			_tick(p,10.,Color.WHITE)
		else:
			draw_circle(p,8.,Color("dccbb7"),false,1.6,true)
	if _favorites.has(id) and minf(w,h)>49.:
		_picture_at(MENU.size(),Rect2(art.position+Vector2(4,4),Vector2(16,14)),ROSE)

func _track(box: Rect2) -> Rect2:
	var pad := minf(14.,box.size.x*.23)
	var time_w := 64. if box.size.x >= 96. else 0.
	return Rect2(box.position.x+pad,box.get_center().y-2.,box.size.x-2.*pad-time_w,4.)

func _time(box: Rect2) -> void:
	_panel(box, Color("f4e6d3"),17.)
	var track := _track(box)
	var knob := track.position + Vector2(track.size.x * _slot / (TIMES.size()-1),2.)
	_panel(track,Color("dbc4a9"),2.)
	if _slot > 0:
		_panel(Rect2(track.position,Vector2(knob.x-track.position.x,4)), LEAF,2.)
	var r := minf(9.,minf(box.size.x*.2,box.size.y*.48))
	draw_circle(knob,r,LEAF,true,-1,true)
	draw_circle(knob,r*.48,Color.WHITE,true,-1,true)
	if box.size.x >= 96. and box.size.y > 10.:
		var badge := Rect2(box.end.x-63.,box.position.y+3.,60.,box.size.y-6.)
		_panel(badge,Color("fffdf9"),14.)
		_label(TIMES[_slot],badge,FACE,16,COCOA,true)

func _heart(box: Rect2) -> void:
	var r := minf(box.size.x,box.size.y)*.5
	var active := _favorites.has(_selected)
	draw_circle(box.get_center(),r,ROSE if active else Color("ffdece"),true,-1,true)
	_picture_at(MENU.size(),box.grow(-r*.43), Color.WHITE if active else ROSE)

func _order(box: Rect2) -> void:
	var p := box.get_center()
	var r := minf(box.size.x, box.size.y)*.5
	var ink := Color.WHITE if _confirmed else COCOA
	draw_circle(p, r, LEAF if _confirmed else APRICOT,true,-1,true)
	if r > 12:
		draw_circle(p,r-3.,Color(ink,.22),false,1.,true)
	var label := r >= 25.
	var c := p-Vector2(0,r*.21) if label else p
	if _confirmed:
		_tick(c,r*(.64 if label else .98),ink)
	else:
		var icon := Vector2.ONE*r*(.86 if label else 1.35)
		_picture_at(MENU.size()+1,Rect2(c-icon*.5,icon),ink)
	if label:
		_label("Again" if _confirmed else "Order",Rect2(p+Vector2(-r*.72,r*.13),Vector2(1.44*r,.51*r)),FACE,17,ink,true)

func _slide(x: float) -> void:
	var track := _track(_parts[_sliding].rect)
	_slot = roundi(clampf((x-track.position.x) / track.size.x,0.,1.) * (TIMES.size()-1))
	_confirmed = false
	var wait := "   ·   AI predicts %d min wait"%_wait_minutes(_selected,_slot) if _selected>=0 else ""
	feedback.emit("Pickup at "+TIMES[_slot]+wait)
	queue_redraw()

func _activate(part: Dictionary) -> void:
	if _selected < 0:
		feedback.emit("Draw a pastry card first")
		return
	if part.kind == "card":
		_selected = part.item
		_slot = _quiet_slot(_selected)
		_confirmed = false
		feedback.emit("%s   ·   AI pick %s   ·   %d min" % [MENU[_selected%MENU.size()][0],TIMES[_slot],_wait_minutes(_selected,_slot)])
	elif part.kind == "save":
		if _favorites.erase(_selected):
			feedback.emit("Removed from favorites")
		else:
			_favorites[_selected] = true
			feedback.emit(MENU[_selected % MENU.size()][0] + " saved")
	elif part.kind == "order":
		_receipt += 1
		_orders[_slot] += 1
		_confirmed = true
		feedback.emit("%s ordered for %s  ·  #%d%02d" % [MENU[_selected % MENU.size()][0], TIMES[_slot], _version, _receipt])

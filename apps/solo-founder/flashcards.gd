extends "res://sketch_phone.gd"
## A small, local Spanish course. Tap any card to turn it over, or use
## Reveal to work through the cards in order. Progress lasts for the session.
const NAVY := Color("1b1750")
const INDIGO := Color("5541ca")
const LIME := Color("deff74")
const MINT := Color("72f6d6")
const LILAC := Color("d0c6ff")
const TOPICS := ["Sky", "Nature", "Home"]
const CLUES := [
	["It warms the Earth","It changes shape at night","It can hide the sun","It twinkles at night","Bring an umbrella","Look for seven colors"],
	["It has petals","Look for a trunk","It grows on a branch","It swims","Look for a summit","It covers much of Earth"],
	["A place to live","Turn its pages","It opens a lock","Take a seat","It tells time","A place to sleep"],
]
# Each lesson is a multiple of both two and three for multi-card rounds.
const WORDS := [
	[
		["el sol", "the sun", '<path d="M60 9V18M60 82V91M19 50H28M92 50H101M31 21L38 28M82 72L89 79M89 21L82 28M38 72L31 79" stroke="#f07d31" stroke-width="7"/><circle cx="60" cy="50" r="25" fill="#ffab31"/><circle cx="57" cy="47" r="22" fill="#ffdc41"/><path d="M44 43Q47 36 54 34" stroke="#fffac5" stroke-width="5" fill="none"/>'],
		["la luna", "the moon", '<path fill="#7760e9" d="M74 10A40 40 0 1 0 100 67Q41 78 74 10"/><path fill="#b19cff" d="M74 10Q41 78 100 67Q55 94 44 53Q39 25 74 10"/><path fill="#ffb117" d="M90 15L94 28L107 32L94 36L90 49L86 36L73 32L86 28Z"/>'],
		["la nube", "the cloud", '<path fill="#568fee" d="M31 78A22 22 0 0 1 30 34A31 31 0 0 1 89 36A21 21 0 0 1 90 78Z"/><path fill="#adeaff" d="M31 68A18 18 0 0 1 31 32A31 31 0 0 1 89 36A16 16 0 0 1 90 68Z"/><path d="M45 32L55 25" stroke="#fff" stroke-width="7"/>'],
		["la estrella", "the star", '<path fill="#ffb323" d="M60 5L75 34L109 40L85 63L91 96L60 80L29 96L35 63L11 40L45 34Z"/><path fill="#ffdd51" d="M60 5V55L11 40L45 34ZM60 55L91 96L85 63L109 40Z"/><path d="M49 45L56 42L60 31" stroke="#fff6aa" stroke-width="5" fill="none"/>'],
		["la lluvia", "the rain", '<path fill="#695bb8" d="M32 59A17 17 0 0 1 31 25A29 29 0 0 1 84 24A18 18 0 0 1 90 59Z"/><path stroke="#3699e8" stroke-width="8" d="M34 69L28 80M52 76L46 88M73 69L67 80M91 76L85 88"/>'],
		["el arcoíris", "the rainbow", '<g fill="none" stroke-width="12"><path stroke="#ff676a" d="M12 74A48 48 0 0 1 108 74"/><path stroke="#ffbd30" d="M24 74A36 36 0 0 1 96 74"/><path stroke="#1dccab" d="M36 74A24 24 0 0 1 84 74"/><path stroke="#735bf0" d="M48 74A12 12 0 0 1 72 74"/></g>'],
	],
	[
		["la flor", "the flower", '<path d="M60 90V39M60 87Q29 83 30 65Q54 63 60 87M60 74Q73 52 95 58Q90 79 60 74" stroke="#168964" stroke-width="5" fill="#168964"/><g fill="#fa699e"><circle cx="60" cy="19" r="14"/><circle cx="79" cy="35" r="14"/><circle cx="71" cy="53" r="14"/><circle cx="49" cy="53" r="14"/><circle cx="41" cy="35" r="14"/></g><circle cx="60" cy="36" r="14" fill="#ffdc47"/>'],
		["el árbol", "the tree", '<path stroke="#805339" stroke-width="14" d="M60 91V40"/><g fill="#108463"><circle cx="60" cy="37" r="31"/><circle cx="40" cy="49" r="23"/><circle cx="80" cy="49" r="23"/></g><circle cx="56" cy="34" r="27" fill="#5dc651"/><circle cx="45" cy="24" r="8" fill="#a9eb6c"/>'],
		["la hoja", "the leaf", '<path fill="#61c653" d="M31 75Q12 13 101 10Q99 97 31 75"/><path fill="#0a976a" d="M31 75L101 10Q99 97 31 75"/><path stroke="#227956" stroke-width="6" d="M17 90L78 33M45 62L43 39M44 64L69 63"/>'],
		["el pez", "the fish", '<path fill="#ff823b" d="M77 50L110 23Q102 50 110 77ZM8 50Q44 -13 91 50Q44 113 8 50"/><path fill="#ffba33" d="M8 50Q44 -13 91 50Z"/><path stroke="#fff" stroke-width="8" fill="none" d="M48 25Q32 50 48 75M67 33Q55 50 67 67"/><circle cx="28" cy="47" r="5" fill="#28194c"/>'],
		["la montaña", "the mountain", '<path fill="#6359ac" d="M5 88L49 10L95 88Z"/><path fill="#9288f3" d="M44 88L80 27L116 88Z"/><path d="M30 43L49 10L68 43L53 39L45 47L40 39ZM66 51L80 27L95 51L83 47L77 56Z"/>'],
		["el mar", "the sea", '<g stroke-width="12" fill="none"><path stroke="#1db9ac" d="M12 31Q24 17 36 31T60 31T84 31T108 31"/><path stroke="#338fe3" d="M12 52Q24 38 36 52T60 52T84 52T108 52"/><path stroke="#495ad1" d="M12 73Q24 59 36 73T60 73T84 73T108 73"/></g>'],
	],
	[
		["la casa", "the house", '<path fill="#ffcb56" d="M24 44L60 16L96 44V90H24Z"/><path stroke="#e14b57" stroke-width="13" fill="none" d="M15 47L60 10L105 47"/><path fill="#613b72" d="M48 90V62A12 12 0 0 1 72 62V90Z"/>'],
		["el libro", "the book", '<rect fill="#5442b8" x="25" y="8" width="70" height="85" rx="10"/><path fill="#8978fb" d="M36 8H95V71H36Z"/><path stroke="#fff" stroke-width="11" d="M37 81H91"/><path stroke="#ffdb6b" stroke-width="7" d="M48 30H78M48 43H68"/>'],
		["la llave", "the key", '<g stroke="#f6a421" stroke-width="14" fill="none"><circle cx="80" cy="32" r="21"/><path d="M65 47L23 89M37 75L47 85M50 60L61 71"/></g><path stroke="#ffdf55" stroke-width="6" d="M65 44L21 86"/>'],
		["la silla", "the chair", '<path stroke="#724330" stroke-width="9" d="M37 27V90M84 27V90"/><rect x="28" y="9" width="64" height="30" rx="9" fill="#ed7644"/><rect x="23" y="51" width="74" height="15" rx="6" fill="#ffac58"/>'],
		["el reloj", "the clock", '<circle cx="60" cy="50" r="37" fill="white" stroke="#fa6670" stroke-width="10"/><path stroke="#282249" stroke-width="7" fill="none" d="M60 25V50L77 63"/>'],
		["la cama", "the bed", '<path stroke="#624973" stroke-width="10" d="M14 23V82M106 54V82M14 68H106"/><rect x="20" y="37" width="28" height="18" rx="7"/><path fill="#725cee" d="M47 33H89Q102 33 102 47V63H47Z"/><path fill="#a195ff" d="M47 33H62V63H47Z"/>'],
	],
]
# Hand-drawn paper rocket over a tiny ringed planet.
const ROCKET := """
	<circle cx="58" cy="55" r="39" fill="#7964ec"/>
	<path fill="#5e44ce" d="M27 32Q53 56 92 37Q99 48 96 61Q50 79 20 50Z M24 74Q61 95 96 57Q92 83 69 92Q39 100 24 74"/>
	<ellipse transform="rotate(-24 58 55)" cx="58" cy="55" rx="59" ry="14" fill="none" stroke="#cbadff" stroke-width="3"/>
	<path fill="#ff9325" d="M52 52L19 80L41 72L37 89L65 60Z"/>
	<path fill="#fff484" d="M57 54L33 75L50 68L49 74L62 59Z"/>
	<path fill="#ff627d" d="M42 38L26 42Q32 24 60 26L72 40L79 57Q83 72 64 83L62 65Z"/>
	<path fill="#f3ffff" d="M39 45Q60 9 103 5Q102 43 65 66Z"/>
	<path fill="#d6e0ff" d="M57 60Q85 45 103 5Q102 43 65 66Z"/>
	<path fill="#ff627d" d="M78 10Q89 6 103 5Q103 16 98 30Z"/>
	<circle cx="73" cy="34" r="11" fill="#423589"/><circle cx="73" cy="34" r="8" fill="#67e7e1"/>
	<circle cx="70" cy="31" r="3"/>
	<path fill="#eaff97" d="M19 6L22 16L31 19L22 22L19 32L16 22L7 19L16 16ZM101 66L104 75L112 78L104 81L101 90L98 81L90 78L98 75Z"/>
"""
static var _rocket: Texture2D
static var _sky: GradientTexture2D
static var _art := {}
var _topic := 0
var _page := []
var _seen := {}
var _struggles := {}
var _round := 0
var _revealed := {}
var _learned := {}
var _cards := 0

func _init() -> void:
	accessibility_name = "Practice with the AI Spanish tutor"
	if not _rocket:
		_rocket = _picture(ROCKET)
		_sky = GradientTexture2D.new()
		_sky.gradient = Gradient.new()
		_sky.gradient.offsets = PackedFloat32Array([0.,.52,.53,.73,.74,1.])
		_sky.gradient.colors = PackedColorArray([Color("453199"),Color("302674"),Color("292467"),Color("242061"),NAVY,Color("171440")])
		_sky.width = 320
		_sky.height = 480
		_sky.fill = GradientTexture2D.FILL_RADIAL
		_sky.fill_from = Vector2(.92,.81)
		_sky.fill_to = Vector2(.92,.21)

func configure(parts: Array, version: int) -> void:
	super(parts,version)
	_cards = parts.filter(func(part): return part.kind == "card").size()
	_topic = 0
	_page = range(WORDS[_topic].size())
	_seen.clear()
	_struggles.clear()
	_round = 0
	_revealed.clear()
	_learned.clear()

func _index(item: int) -> int:
	return _page[item%_page.size()]

# A local practice queue. Reopening a translation brings the word back
# sooner. The learner can mark it mastered to spend time on other words.
func _priority(index: int) -> int:
	var key: String = WORDS[_topic][index][0]
	if _learned.has(key):
		return -100
	if not _seen.has(key):
		return 18
	return (_round-_seen[key])*5+int(_struggles.get(key,0))*20

func _next_page() -> void:
	var recent := _page.slice(0,_cards)
	_round += 1
	_page = range(WORDS[_topic].size())
	_page.sort_custom(func(a: int,b: int):
		var left := _priority(a)-int(a in recent)*85
		var right := _priority(b)-int(b in recent)*85
		return left>right if left!=right else a<b)

func _clue() -> String:
	var key: String = _word(_selected)[0]
	if _seen.has(key) and not _revealed.has(_selected):
		return "Try again   ·   "+CLUES[_topic][_index(_selected)]
	return "Hint   ·   "+CLUES[_topic][_index(_selected)]

func _word(item: int) -> Array:
	return WORDS[_topic][_index(item)]

func _known() -> int:
	var n := 0
	for word in WORDS[_topic]:
		if _learned.has(word[0]):
			n += 1
	return n

func _action() -> String:
	if _known() == WORDS[_topic].size():
		return "Restart"
	return "Reveal" if _cards == 0 or _revealed.size() < _cards else "Next"

func _slide(x: float) -> void:
	var bar: Rect2 = _parts[_sliding].rect
	var topic := clampi(floori((x-bar.position.x)*TOPICS.size()/bar.size.x),0,TOPICS.size()-1)
	if topic != _topic:
		_topic = topic
		_page = range(WORDS[_topic].size())
		_selected = 0 if _cards else -1
		_revealed.clear()
	feedback.emit("%s   ·   %d of %d learned" % [TOPICS[_topic], _known(), WORDS[_topic].size()])
	queue_redraw()

func _flip(item: int) -> void:
	_selected = item
	var word := _word(item)
	if _revealed.erase(item):
		_struggles[word[0]] = 1
		feedback.emit(_clue())
	else:
		_seen[word[0]] = _round
		_revealed[item] = true
		feedback.emit("%s   ·   %s" % [word[0],word[1]])

func _activate(part: Dictionary) -> void:
	if _selected < 0:
		feedback.emit("Draw a word card first")
		return
	match part.kind:
		"card":
			_flip(part.item)
		"order":
			match _action():
				"Reveal":
					for item in _cards:
						if not _revealed.has(item):
							_flip(item)
							break
				"Next":
					_next_page()
					_selected = 0
					_revealed.clear()
					feedback.emit(_clue())
				"Restart":
					for word in WORDS[_topic]:
						_learned.erase(word[0])
						_seen.erase(word[0])
						_struggles.erase(word[0])
					_page = range(WORDS[_topic].size())
					_selected = 0
					_revealed.clear()
					feedback.emit("Practice %s again" % TOPICS[_topic].to_lower())
		"save":
			if not _revealed.has(_selected):
				feedback.emit("Reveal a word before marking it learned")
				return
			var key: String = _word(_selected)[0]
			if not _learned.erase(key):
				_learned[key] = true
			if _action() == "Restart":
				feedback.emit("¡Excelente! All six words learned")
			else:
				feedback.emit("%s   ·   %d of %d learned" % [key,_known(),WORDS[_topic].size()])

func _draw() -> void:
	draw_texture_rect(_sky,SHEET,false)
	for i in 48:
		var p := Vector2(3+(i*43+17)%314,35+(i*i*29+i*37)%435)
		draw_circle(p,1.+(i%4)*.28,Color(LILAC,.55),true,-1,true)
	_header_and_hint()
	for part in _parts:
		match part.kind:
			"card": _card(part.rect,part.item)
			"time": _tabs(part.rect)
			"order": _reveal(part.rect)
			"save": _got_it(part.rect)

# Decorations fit the negative space. They never obscure the sketch.
func _header_and_hint() -> void:
	var sorted := _parts.duplicate()
	sorted.sort_custom(func(a,b): return a.rect.position.y < b.rect.position.y)
	var cursor := 0.
	if not sorted or sorted[0].rect.position.y >= 27.:
		_label("AI TUTOR    /    "+TOPICS[_topic].to_upper(),Rect2(16,2,175,26),FACE,13,LILAC)
		for i in WORDS[_topic].size():
			var tint := Color("51478b")
			if _learned.has(WORDS[_topic][i][0]):
				tint = MINT
			elif _page.find(i)<_cards:
				tint = LIME
			_panel(Rect2(204+i*17,13,14,5),tint,3.)
		cursor = 30.
	var gap := Rect2()
	for part in sorted:
		var box: Rect2 = part.rect
		if box.position.y-cursor > gap.size.y:
			gap = Rect2(0,cursor,320,box.position.y-cursor)
		cursor = maxf(cursor,box.end.y)
	if SHEET.end.y-cursor > gap.size.y:
		gap = Rect2(0,cursor,320,SHEET.end.y-cursor)
	if gap.size.y < 54.:
		return
	var hint := _clue() if _cards else ""
	if not _cards:
		hint = "Draw a wide box for a word"
	elif _action() == "Next":
		hint = "Tap the word to practice it again"
	elif _action() == "Restart":
		hint = "¡Excelente! Lesson complete"
	elif _revealed:
		hint = "Reveal the next word"
	var art_h := minf(110.,gap.size.y-51.) if gap.size.y > 104. else 0.
	var y := gap.get_center().y - (art_h+26.)*.5
	if art_h:
		draw_texture_rect(_rocket,Rect2(160.-art_h*.6,y,art_h*1.2,art_h),false)
	_label(hint,Rect2(10,y+art_h+4.,300,24),FACE,17,Color.WHITE,true)

func _card(box: Rect2, item: int) -> void:
	var word := _word(item)
	var shown := _revealed.has(item)
	var known := _learned.has(word[0])
	var active := item == _selected
	var paper := Color("defff8") if shown else Color("fffaff")
	var shadow := box
	shadow.position.y += minf(4.,SHEET.end.y-box.end.y)
	_panel(shadow,Color("695acc"),16.)
	_panel(box,paper,16.,LIME if active and _cards>1 else Color.TRANSPARENT,3)
	var body := box.grow(-minf(12.,box.size.y*.12))
	if box.size.x >= 142.:
		var side := minf(body.size.y,box.size.x*.29)
		var art := Rect2(body.end.x-side,body.get_center().y-side*.5,side,side)
		_panel(art,Color("b7f1e4") if shown else Color("e9e3ff"),13.)
		if shown:
			if not _art.has(word[0]):
				_art[word[0]] = _picture(word[2])
			draw_texture_rect(_art[word[0]],Rect2(art.position.x,art.position.y+side/12.,side,side/1.2),false)
		else:
			_label("?",art,TITLE,50,INDIGO,true)
		if known:
			var p := art.position + Vector2(side-4.,4.)
			draw_circle(p,10.,Color("138468"),true,-1,true)
			_tick(p,11.,Color.WHITE)
		body.size.x -= side+8.
		body.position.x += 4.
	if body.size.y>37. and body.size.x>65.:
		var language := "ENGLISH" if shown else "SPANISH"
		_label("%s   /   %02d" % [language,_index(item)+1],Rect2(body.position,Vector2(body.size.x,15)),FACE,12,INDIGO)
		body.position.y += 16.
		body.size.y -= 16.
	if shown and body.size.y >= 44.:
		body.size.y -= 19.
		_label(word[0],Rect2(body.end.x-body.size.x,body.end.y,body.size.x,19),FACE,16,Color("206662"))
	_label(word[int(shown)],body,FACE,39,NAVY)

func _tabs(box: Rect2) -> void:
	_panel(box,Color("51478b"),16.)
	var tab := box
	tab.size.x /= TOPICS.size()
	for i in TOPICS.size():
		if i == _topic:
			_panel(tab.grow(-2.),LILAC,14.)
		_label(TOPICS[i],tab.grow(-3.),FACE,15,NAVY if i == _topic else Color.WHITE,true)
		tab.position.x += tab.size.x

func _got_it(box: Rect2) -> void:
	var learned := _selected >= 0 and _learned.has(_word(_selected)[0])
	var ink := NAVY if learned else MINT
	_panel(box,MINT if learned else Color("254864"),14.,MINT,2)
	var center := box.get_center()
	if box.size.x>46. and box.size.y>35.:
		center.y -= box.size.y*.15
		_label("Learned" if learned else "Got it",Rect2(box.position.x+4.,center.y+box.size.y*.15,box.size.x-8.,box.size.y*.41),FACE,15,ink,true)
	_tick(center,minf(22.,minf(box.size.x,box.size.y)*.43),ink)

func _reveal(box: Rect2) -> void:
	var next := _action() == "Next"
	var p := box.get_center()
	var r := minf(box.size.x,box.size.y)*.5
	draw_circle(p+Vector2(0,minf(3.,SHEET.end.y-box.end.y)),r,Color("178771") if next else Color("92b44c"),true,-1,true)
	draw_circle(p,r,MINT if next else LIME,true,-1,true)
	var c := p
	if r >= 23.:
		c.y -= r*.2
		_label(_action(),Rect2(p.x-r*.78,p.y+r*.12,r*1.56,r*.48),FACE,18,NAVY,true)
	if next:
		draw_line(c-Vector2(r*.28,0),c+Vector2(r*.28,0),NAVY,r*.07,true)
		draw_polyline([c+Vector2(.08,-.2)*r,c+Vector2(.28,0)*r,c+Vector2(.08,.2)*r],NAVY,r*.07,true)
	else:
		var oval := PackedVector2Array()
		for i in 33:
			oval.append(c+Vector2(.33*cos(i*TAU/32.),.21*sin(i*TAU/32.))*r)
		draw_polyline(oval,NAVY,r*.06,true)
		draw_circle(c,r*.105,NAVY,true,-1,true)

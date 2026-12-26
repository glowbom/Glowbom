extends "res://sketch_phone.gd"
## Local demos. Each drawn card owns its state, including settings, so
## switching cards never sends a draft or overwrites a work in progress.
const APPS := {
	"inbox": {
		"title":"Drop support", "object":"ticket", "action":["Draft","Send","Reset"],
		"flag":"Pin", "options":["Brief","Warm","Formal"], "setting":"Tone",
		"names":["Maya Chen","Leo Cruz","Rina King"],
		"bg":Color("fff1db"), "paper":Color("fffdfa"), "ink":Color("352340"),
		"accent":Color("7341c8"), "button":Color.WHITE,
	},
	"orbit": {
		"title":"Fire monitor", "object":"terrain tile", "action":["Scan","Alert","Reset"],
		"flag":"Watch", "options":["Jul 15","Jul 16","Jul 17"], "setting":"Image",
		"names":["Pine Basin","Quartz Ridge","Cedar Lake"],
		"bg":Color("071e23"), "paper":Color("12343a"), "ink":Color("edfff9"),
		"accent":Color("ffae4a"), "button":Color("291708"),
	},
	"robots": {
		"title":"Fleet control", "object":"route", "action":["Dispatch","Recall","Dispatch"],
		"flag":"Priority", "options":["1 m/s","2 m/s","3 m/s"], "setting":"Speed",
		"names":["Aisle 4","Rack B","Gate C"],
		"bg":Color("ebf3fd"), "paper":Color("ffffff"), "ink":Color("182848"),
		"accent":Color("215fe1"), "button":Color.WHITE,
	},
	"clips": {
		"title":"Highlight lab", "object":"stream", "action":["Cut","Export","Reset"],
		"flag":"Star", "options":["10 sec","20 sec","30 sec"], "setting":"Length",
		"names":["Last lap","Sky jump","Moon raid"],
		"bg":Color("160e29"), "paper":Color("312047"), "ink":Color("fff5fe"),
		"accent":Color("f4ff75"), "button":Color("291331"),
	},
	"ping": {
		"title":"Free now", "object":"group", "action":["Ping","Undo","Ping"],
		"flag":"Pin", "options":["15 min","30 min","45 min"], "setting":"Free for",
		"names":["Court crew","Park crew","Skate crew"],
		"bg":Color("4b24ad"), "paper":Color("321978"), "ink":Color("fffaff"),
		"accent":Color("80ffe1"), "button":Color("27155d"),
	},
	"rides": {
		"title":"Ride home", "object":"route", "action":["Request","Cancel","Request"],
		"flag":"Favorite", "options":["1 seat","2 seats","3 seats"], "setting":"Group",
		"names":["North Hill","Harbor","Old Town"],
		"bg":Color("0b1728"), "paper":Color("1b3049"), "ink":Color("f3fafe"),
		"accent":Color("58d6ff"), "button":Color("0a243c"),
	},
}
const QUESTIONS := ["More pairs on Friday?","Can I swap sizes?","Can I get a refund?"]
const REPLIES := [
	["Friday at 9 AM.","Yes! See you at 9 AM Friday.","Pairs return Friday at 9 AM."],
	["Yes. What size?","Sure! Which size do you need?","Please confirm your new size."],
	["Yes, within 30 days.","Of course! You have 30 days.","Returns are open for 30 days."],
]
const DISTANCE := [36,48,60]
const HANGOUTS := ["Court 4","Oak Park","River Bowl"]
const FRIENDS := ["Maya","Leo","Rina"]
# Small fictional datasets for the six offline AI simulations. Players can
# try different constraints on a card before committing to its suggestion.
const AVAILABILITY := [
	[[0,45],[8,40],[27,48]],
	[[14,39],[0,21],[3,38]],
	[[11,35],[24,46],[0,18]],
]
# Seats, pickup minutes and extra travel minutes per car.
const CARS := [
	["Jules",2,3,1], ["Sam",1,2,0], ["Brie",3,4,2], ["Remy",3,2,6],
]
# Each observation has three temperature samples plus a reference reading.
const HEAT := [
	[[57,39,34,32],[69,52,31,33],[81,65,59,35]],
	[[46,65,59,32],[67,51,70,33],[77,34,30,31]],
	[[71,61,67,37],[80,44,38,36],[89,55,39,33]],
]
# Candidate moments: seconds into the stream, chat activity, game action.
const HIGHLIGHTS := [
	[[59,92,28],[82,81,94],[94,98,21]],
	[[115,70,65],[143,86,88],[156,91,42]],
	[[258,97,72],[294,39,90],[311,60,83]],
]

var track := "inbox"
var motion := true
var _app: Dictionary
var _cards: Array[Dictionary] = []
var _gap := Rect2()
var _header := false
var _progress := 1.
var _seconds := 1.

func configure(parts: Array, version: int) -> void:
	super(parts,version)
	_app = APPS[track]
	accessibility_name = _app.title+" preview"
	_cards.clear()
	for part in _parts:
		if part.kind == "card":
			var id: int = part.item%3
			if track=="inbox":
				# Match the size swap and refund briefs to real tickets.
				if version==3:
					id = (id+1)%3
				elif version==4:
					id = [0,2,1][id]
			var card := {"phase":0, "option":1, "flag":false, "id":id}
			_recommend(card)
			_cards.append(card)
	_progress = 1.
	set_process(false)
	_find_gap()

func _action() -> String:
	return _app.action[_cards[_selected].phase if _selected>=0 else 0]

func _name_of(card: Dictionary) -> String:
	return _app.names[card.id]

func _clock(seconds: int) -> String:
	return "%02d:%02d" % [floori(seconds/60.),seconds%60]

func _value(card: Dictionary) -> String:
	return _app.options[card.option]

func _recommend(card: Dictionary) -> void:
	var id: int = card.id
	var setting: int = card.option
	match track:
		"ping":
			# Find the earliest ten-minute overlap with the most friends.
			var available: Array = AVAILABILITY[id]
			var best := []
			var start := 0
			for minute in range(15*(setting+1)-9):
				var team := []
				for i in available.size():
					if available[i][0]<=minute and available[i][1]>=minute+10:
						team.append(i)
				if team.size()>best.size():
					best = team
					start = minute
			card.ai = {"members":best,"start":start}
		"rides":
			# Minimize total passenger delay, ruling out cars without enough seats.
			var lowest := INF
			for car in CARS:
				if car[1]<setting+1:
					continue
				var detour := absi(car[3]-id*2)
				var delay: int = car[2]+detour*2
				if delay<lowest:
					lowest = delay
					card.ai = {"name":car[0],"pickup":car[2],"detour":detour,
						"fare":(4+id)*(2+setting),"seats":car[1]}
		"inbox":
			var question: String = QUESTIONS[id].to_lower()
			var intent := 2 if question.contains("refund") else (1 if question.contains("swap") else 0)
			card.ai = {"topic":["Restock","Exchange","Return"][intent],
				"policy":["Stock list","Size guide","30-day policy"][intent],
				"draft":REPLIES[intent][setting]}
		"orbit":
			var samples: Array = HEAT[id][setting]
			var spots := []
			for i in 3:
				if samples[i]-samples[3]>=18:
					spots.append(i)
			var contrast: int = samples.max()-samples[3]
			var confidence := clampi(48+contrast+spots.size()*4-[0,7,39][setting],15,98)
			card.ai = {"spots":spots,"peak":samples.max(),"confidence":confidence}
		"robots":
			var speed := float(setting+1)
			var direct := ceili(DISTANCE[id]/speed) + (0 if card.flag else 9+2*id)
			var bypass := ceili((DISTANCE[id]+12)/speed)+2
			card.ai = {"bypass":bypass<direct,"eta":mini(direct,bypass),"saved":absi(bypass-direct)}
		"clips":
			# Strong, simultaneous signals outrank isolated chat spikes.
			var best := -1
			for moment in HIGHLIGHTS[id]:
				var strength: int = moment[1]*moment[2]
				if strength>best:
					best = strength
					card.ai = {"peak":moment[0],"chat":moment[1],"action":moment[2]}

func _reason(card: Dictionary) -> String:
	var ai: Dictionary = card.ai
	match track:
		"ping": return "%d free %s" % [ai.members.size(),"in %d min"%ai.start if ai.start else "now"]
		"rides": return "%s   ·   %d min detour" % [ai.name,ai.detour]
		"inbox": return ai.topic+"   ·   "+ai.policy
		"orbit": return "%d%% confidence   ·   %s" % [ai.confidence,"Check clouds" if ai.confidence<75 else "Clear reading"]
		"robots": return "%s saves %d sec" % ["Bypass" if ai.bypass else "Direct route",ai.saved]
		"clips": return "Chat %d   ·   Action %d" % [ai.chat,ai.action]
	return ""

func _fare(card: Dictionary) -> int:
	return card.ai.fare

func _pickup(card: Dictionary) -> int:
	return card.ai.pickup

func _detail(card: Dictionary) -> String:
	var id: int = card.id
	var setting: int = card.option
	var phase: int = card.phase
	match track:
		"inbox":
			if phase==0:
				return QUESTIONS[id]
			return card.ai.draft if phase==1 else "Reply sent to "+_name_of(card).get_slice(" ",0)
		"orbit":
			if phase==0:
				return _value(card)+"   /   Color image"
			if phase==1:
				var n: int = card.ai.spots.size()
				return "%d hot spot%s  ·  %d°C" % [n,"" if n==1 else "s",card.ai.peak]
			return "Alert sent   /   "+_value(card)
		"robots":
			if phase==2:
				return "Back at the charger"
			return "ETA %d sec   /   %s" % [card.ai.eta,_value(card)]
		"clips":
			if phase==0:
				return "Peak at "+_clock(card.ai.peak)
			if phase==1:
				var radius := (setting+1)*5
				return _clock(card.ai.peak-radius)+"   –   "+_clock(card.ai.peak+radius)
			return "Exported   /   "+_value(card)
		"ping":
			if phase==2:
				return "Ping withdrawn"
			if phase==1:
				return "%d in   /   %s" % [card.ai.members.size(),_value(card)]
			return _reason(card)
		"rides":
			if phase==2:
				return "Ride canceled"
			if phase==1:
				return "$%d total   /   %d min" % [_fare(card),_pickup(card)]
			return "$%d total   /   %s" % [_fare(card),_value(card)]
	return ""

func _status(card: Dictionary) -> String:
	var phase: int = card.phase
	match track:
		"inbox": return ["AI   /   "+card.ai.topic.to_upper(),"AI DRAFT","SENT"][phase]
		"orbit": return ["SATELLITE","AI   /   %d%%"%card.ai.confidence,"REPORTED"][phase]
		"robots": return ["AI","MOVING","RECALLED"][phase]+"   /   "+("BYPASS" if card.ai.bypass else "DIRECT")
		"clips": return ["AI PICK","ROUGH CUT","EXPORTED"][phase]
		"ping": return HANGOUTS[card.id].to_upper()
		"rides": return ("MATCH   /   " if phase==1 else "AI   /   ")+card.ai.name.to_upper()
	return ""

func _need_card() -> bool:
	if _selected>=0:
		return false
	feedback.emit("Draw a wide box for a "+_app.object)
	return true

func _slide(x: float) -> void:
	if _need_card():
		return
	var area: Rect2 = _parts[_sliding].rect
	var card := _cards[_selected]
	var choice := clampi(floori(3.*(x-area.position.x)/area.size.x),0,2)
	if choice!=card.option:
		card.option = choice
		_recommend(card)
		# A new image needs a fresh scan. A new tone or length updates the
		# current preview, but a completed send or export is never repeated.
		if track in ["orbit","rides"] or (card.phase==2 and track!="robots"):
			card.phase = 0
		if card.phase==1:
			_animate()
	feedback.emit("%s   ·   %s   ·   %s" % [_name_of(card),_app.setting,_value(card)])
	queue_redraw()

func _activate(part: Dictionary) -> void:
	if _need_card():
		return
	if part.kind=="card":
		_selected = part.item
		_progress = 1.
		set_process(false)
	var card := _cards[_selected]
	match part.kind:
		"card":
			feedback.emit("%s   ·   %s" % [_name_of(card),_reason(card)])
			return
		"order":
			if track in ["robots","ping","rides"]:
				card.phase = 2 if card.phase==1 else 1
			else:
				card.phase = (card.phase+1)%3
			_animate()
			if track=="ping" and card.phase==1:
				feedback.emit("%s pinged   ·   %s" % [_name_of(card),_detail(card)])
				return
			if track=="rides" and card.phase==1:
				feedback.emit("Matched with %s   ·   %s" % [card.ai.name,_detail(card)])
				return
		"save":
			card.flag = not card.flag
			_recommend(card)
			feedback.emit("%s   ·   %s %s" % [_name_of(card),_app.flag,"on" if card.flag else "off"])
			return
	feedback.emit("%s   ·   %s" % [_name_of(card),_detail(card)])

func _animate() -> void:
	var card := _cards[_selected]
	var play: bool = motion and is_inside_tree() and (card.phase==1 or track=="robots")
	_seconds = (1.85-.42*card.option) if track=="robots" else .68
	_progress = 0. if play else 1.
	set_process(play)

func _process(delta: float) -> void:
	_progress = minf(1.,_progress+delta/_seconds)
	if _progress>=1.:
		set_process(false)
	queue_redraw()

# Only add the larger visual when it fits between the player's controls.
func _find_gap() -> void:
	var sorted := _parts.duplicate()
	sorted.sort_custom(func(a,b): return a.rect.position.y < b.rect.position.y)
	_header = not sorted or sorted[0].rect.position.y>=28.
	var cursor := 29. if _header else 0.
	_gap = Rect2()
	for part in sorted:
		var box: Rect2 = part.rect
		if box.position.y-cursor>_gap.size.y:
			_gap = Rect2(20,cursor,280,box.position.y-cursor)
		cursor = maxf(cursor,box.end.y)
	if 480.-cursor>_gap.size.y:
		_gap = Rect2(20,cursor,280,480.-cursor)

func _draw() -> void:
	if not _app:
		return
	draw_rect(SHEET,_app.bg)
	if track=="robots" or track=="orbit":
		for i in range(10,320,20):
			draw_line(Vector2(i,0),Vector2(i,480),Color(_app.ink,.055),1.)
		for i in range(10,480,20):
			draw_line(Vector2(0,i),Vector2(320,i),Color(_app.ink,.055),1.)
	if _header:
		draw_circle(Vector2(16,15),4.,_app.accent,true,-1,true)
		_label(_app.title.to_upper(),Rect2(28,2,186,26),FACE,14,_app.ink)
		_label("AI PREVIEW",Rect2(241,2,71,26),FACE,11,Color(_app.ink,.78),true)
	_draw_focus()
	for part in _parts:
		match part.kind:
			"card": _draw_card(part.rect,part.item)
			"time": _draw_options(part.rect)
			"save": _draw_flag(part.rect)
			"order": _draw_action(part.rect)

func _draw_card(box: Rect2, item: int) -> void:
	var card := _cards[item]
	var selected := _selected==item
	var active: bool = card.phase==1 and selected
	var corner := 15. if track in ["inbox","clips","ping","rides"] else 7.
	_panel(box,_app.paper,corner,_app.accent if selected else Color(_app.ink,.25),2 if selected else 1)
	var body := box.grow(-minf(10.,box.size.y*.12))
	if body.size.x>=112.:
		var width := minf(body.size.x*.36,body.size.y*1.36)
		var art := Rect2(body.position,Vector2(width,body.size.y))
		_draw_tile(art,card,selected)
		body.position.x += width+9.
		body.size.x -= width+9.
	if body.size.y>=44.:
		var tag := _status(card)
		_label(tag,Rect2(body.position,Vector2(body.size.x-(18 if card.flag else 0),15)),FACE,11,_app.accent)
		if card.flag:
			_icon("flag",Rect2(body.end.x-16,body.position.y,16,15),_app.accent)
		body.position.y += 16.
		body.size.y -= 16.
	var detail_h := minf(22.,body.size.y*.46) if body.size.y>=22. else 0.
	var title := Rect2(body.position,Vector2(body.size.x,body.size.y-detail_h))
	_label(_name_of(card),title,TITLE if track in ["clips","ping"] else FACE,23,_app.ink)
	if detail_h:
		var detail := Rect2(body.position.x,title.end.y,body.size.x,detail_h)
		_label(_detail(card),detail,FACE,15,Color(_app.ink,1. if active else .8))

func _draw_options(box: Rect2) -> void:
	var current: int = _cards[_selected].option if _selected>=0 else 1
	_panel(box,_app.paper,9.,Color(_app.ink,.2))
	var cell := box
	cell.size.x /= 3.
	for i in 3:
		if i==current:
			_panel(cell.grow(-3.),_app.accent,7.)
		var text: String = _app.options[i]
		if cell.size.x<39.:
			text = text.left(1) if track=="inbox" else text.get_slice(" ",1 if track=="orbit" else 0)
		_label(text,cell.grow(-3.),FACE,15,_app.button if i==current else _app.ink,true)
		cell.position.x += cell.size.x

func _draw_flag(box: Rect2) -> void:
	var on: bool = _selected>=0 and _cards[_selected].flag
	var ink: Color = _app.button if on else _app.accent
	_panel(box,_app.accent if on else _app.paper,9.,_app.accent,2)
	var icon := box.grow(-3.)
	if box.size.x>=42. and box.size.y>=32.:
		icon.size.y *= .6
		_label(_app.flag,Rect2(icon.position.x,icon.end.y,icon.size.x,box.end.y-icon.end.y-2.),FACE,14,ink,true)
	_icon("flag",icon,ink)

func _draw_action(box: Rect2) -> void:
	var p := box.get_center()
	var r := minf(box.size.x,box.size.y)*.5
	draw_circle(p,r,_app.accent,true,-1,true)
	var symbol := _action()
	if r>=22.:
		_label(symbol,Rect2(p.x-r*.8,p.y+r*.07,r*1.6,r*.55),FACE,18,_app.button,true)
		p.y -= r*.25
	var dim := Vector2.ONE*minf(38.,r*(.73 if r>=22. else 1.35))
	_icon(symbol,Rect2(p-dim*.5,dim),_app.button)

# These small illustrations are rendered once and cached across previews.
const SYMBOLS := {
	"Draft":"M60 5L73 37L104 50L73 63L60 95L47 63L16 50L47 37Z M95 5V25M85 15H105",
	"Send":"M16 44L103 10L78 91L56 60ZM56 60L103 10",
	"Scan":"M19 30V11H40M80 11H101V30M19 70V89H40M80 89H101V70M13 50H107",
	"Alert":"M60 8L109 90H11ZM60 38V58M60 74V75",
	"Dispatch":"M23 30H97V83H23ZM60 30V8M41 50V60M79 50V60M12 47V65M108 47V65",
	"Recall":"M18 36L42 13M18 36L42 59M18 36H80C112 36 112 86 80 86H54",
	"Cut":"M48 34L103 84M48 66L103 16M47 30A16 16 0 1 0 15 30A16 16 0 1 0 47 30M47 70A16 16 0 1 0 15 70A16 16 0 1 0 47 70",
	"Export":"M60 63V8M35 32L60 8L85 32M20 60V89H100V60",
	"Ping":"M68 6L26 57H55L51 94L94 42H65Z",
	"Undo":"M15 37L40 12M15 37L40 62M15 37H77C114 37 114 87 77 87H56",
	"Request":"M20 77V52L35 21H85L100 52V77ZM21 48H99M32 78V90M88 78V90M35 62H42M78 62H85",
	"Cancel":"M27 17L93 83M93 17L27 83",
	"Reset":"M20 39Q29 7 62 10A40 40 0 1 1 25 69M20 15V40H44",
	"inbox":"M40 8H80M45 8V39L25 60H95L75 39V8M60 60V93",
	"orbit":"M9 50Q60 -13 111 50Q60 113 9 50M75 50A15 15 0 1 0 45 50A15 15 0 1 0 75 50",
	"robots":"M24 51L60 17L96 51M24 82L60 48L96 82",
	"clips":"M60 6L75 36L108 41L84 64L89 95L60 80L31 95L36 64L12 41L45 36Z",
	"rides":"M60 88L18 48C-1 16 37 1 60 26C83 1 121 16 102 48Z",
}
const PORTRAITS := [
	"""<circle cx="60" cy="50" r="50" fill="#ffc98a"/><path fill="#342452" d="M21 68Q35 4 61 11Q90 9 99 72Q49 100 21 68"/>
	<path fill="#ff996e" d="M36 37Q61 34 62 17L85 45Q81 74 59 73Q35 70 36 37"/>
	<path fill="#ff6361" d="M25 85Q53 57 94 86Q60 113 25 85"/>""",
	"""<circle cx="60" cy="50" r="50" fill="#a6e2db"/><circle cx="60" cy="44" r="29" fill="#ae6248"/>
	<path fill="#48283c" d="M35 51Q12 24 35 23Q31 4 50 13Q63 -1 71 15Q94 7 92 27Q104 37 86 53L78 30Q63 45 43 32Z"/>
	<path fill="#29828d" d="M24 85Q60 52 96 85Q60 115 24 85"/>""",
	"""<circle cx="60" cy="50" r="50" fill="#f0b2d2"/><circle cx="81" cy="22" r="19" fill="#893c36"/>
	<circle cx="60" cy="45" r="29" fill="#e99967"/><path fill="#a54827" d="M32 51Q18 10 61 8Q95 6 90 51Q72 39 69 23Q61 41 32 51"/>
	<path fill="#854fce" d="M24 85Q60 52 96 85Q60 115 24 85"/>""",
]
const TERRAIN := """
	<path fill="#214b42" d="M0 0H120V100H0Z"/>
	<path fill="#477254" d="M0 0H78L60 19L56 42L43 59L48 73L25 78L19 100H0ZM120 15L87 43L78 69L83 100H120Z"/>
	<path fill="#9a9755" d="M0 0H49L39 12L43 27L20 32L22 50L0 66ZM120 35L113 66L91 80L86 100H120Z"/>
	<path stroke="#e0da8a" stroke-width="1" fill="none" opacity=".54" d="M0 8L21 4L17 19L24 31L3 48L0 54M0 0L6 11L2 14L14 29L0 37M0 76L30 53L29 38L48 29L53 11L65 0M10 100L14 76L38 63L37 41L56 31L68 12L88 0M79 100L77 66L84 46L99 39L105 22L120 18M96 100L108 80L120 72M105 100L120 85"/>
	<path fill="#42a4aa" d="M84 0L80 18L62 39L70 57L47 62L49 82L25 100H36L57 85L55 69L80 60L70 40L87 21L92 0Z"/>
	<path stroke="#bbd4ac" fill="none" stroke-width="1.1" d="M0 82L37 69L64 44L91 47L120 27M37 69L65 100"/>
"""
const CLOUDS := [
	"",
	'<path fill="#d2efeb" opacity=".58" d="M0 0H38Q32 15 23 12Q21 29 0 26ZM120 100H95Q90 84 104 85Q106 69 120 74Z"/>',
	'<path fill="#e6faef" opacity=".72" d="M0 0H93Q95 20 70 24Q64 38 49 32Q35 48 17 38Q12 49 0 49ZM120 100H41Q40 84 54 84Q51 68 74 70Q75 53 95 59Q96 41 120 40Z"/>',
]
const STREAMS := [
	"""<path fill="#54379a" d="M0 0H120V100H0Z"/><circle cx="72" cy="39" r="28" fill="#ffac53"/>
	<path fill="#c24990" d="M0 42L24 26L46 45L70 29L99 53L120 31V100H0Z"/>
	<path fill="#24144b" d="M0 33H11V51H25V38H39V60H81V45H93V27H105V42H120V100H0Z"/>
	<path stroke="#f551c9" stroke-width="3" d="M0 65H120M0 74H120M0 90H120M9 100L48 60M115 100L74 60"/>
	<path fill="#fd7349" d="M23 85L28 65L42 53H75L90 65L97 85Z"/>
	<path fill="#5ee1ee" d="M34 66L45 56H72L84 66Z"/><path stroke="#ffe6ac" stroke-width="5" d="M30 75H48M72 75H89"/>""",
	"""<path fill="#3986cf" d="M0 0H120V100H0Z"/><circle cx="36" cy="29" r="20" fill="#fff68a"/>
	<path fill="#94d6ee" d="M0 54Q20 29 32 50Q50 41 61 63Q88 28 120 54V100H0Z"/>
	<path fill="#31688e" d="M0 50L47 75L72 48L120 67V100H0Z"/><path fill="#173555" d="M0 63H46L26 100H0ZM78 72H120V100H89Z"/>
	<path stroke="#8af455" stroke-width="7" d="M0 63H44M80 72H120"/><path stroke="#fb6253" stroke-width="8" fill="none" d="M28 34L48 42L62 33L71 52"/>
	<circle cx="67" cy="30" r="10" fill="#ffda5b"/><path stroke="#192840" stroke-width="5" d="M68 30H74"/>""",
	"""<path fill="#2a2661" d="M0 0H120V100H0Z"/><circle cx="60" cy="48" r="37" fill="#81e6ff"/>
	<path fill="#6852ac" d="M0 20L14 14L22 47L34 37L45 74H73L84 36L98 60L110 17L120 31V100H0Z"/>
	<path fill="#ffcf82" d="M58 20L70 46L59 68L45 46Z"/><path fill="#ed5a82" d="M58 20L57 51L70 46L59 68L45 46Z"/>
	<path fill="#141932" d="M0 66L24 89L47 81L60 66L70 83L96 62L120 94V100H0Z"/>""",
]
const HANGOUT_ART := [
	"""<circle cx="60" cy="50" r="46" fill="#ffa438"/><path fill="#fa6a38" d="M17 36Q51 85 105 45A46 46 0 0 1 17 36"/>
	<path fill="none" stroke="#512338" stroke-width="5" d="M16 56Q59 34 103 57M47 7Q70 55 47 93M80 10Q53 43 97 76M21 29Q58 50 24 77"/>
	<path fill="none" stroke="#ffe181" stroke-width="6" d="M27 30Q33 20 40 18"/>""",
	"""<circle cx="60" cy="50" r="46" fill="#f6d260"/><circle cx="80" cy="31" r="15" fill="#fffad0"/>
	<path fill="#51bd70" d="M17 64Q52 53 103 65Q96 93 60 96Q26 93 17 64"/>
	<path stroke="#79503d" stroke-width="8" d="M47 40V77"/>
	<circle cx="47" cy="39" r="25" fill="#178472"/><circle cx="39" cy="34" r="18" fill="#45d77c"/>
	<path fill="#ff9857" d="M70 57L83 72H57Z"/><path fill="#72416a" d="M70 59L76 72H64Z"/>""",
	"""<circle cx="60" cy="50" r="46" fill="#ffb5ca"/>
	<path fill="#ff6eab" d="M15 50Q60 64 104 46Q104 88 61 96Q17 93 15 50"/>
	<g transform="rotate(-24 60 50)"><circle cx="38" cy="68" r="8" fill="#2d224e"/>
	<circle cx="82" cy="68" r="8" fill="#2d224e"/><path d="M21 42Q24 55 40 55H80Q96 55 99 42" fill="none" stroke="#70295b" stroke-width="11"/>
	<path d="M21 40Q24 51 40 51H80Q96 51 99 40" fill="none" stroke="#ffe14a" stroke-width="8"/></g>""",
]
var _images := {}

func _icon(id: String, area: Rect2, tint: Color) -> void:
	if id=="flag":
		id = "inbox" if track=="ping" else track
	if not _images.has(id):
		_images[id] = _picture('<path fill="none" stroke="white" stroke-width="9" d="%s"/>'%SYMBOLS[id])
	var h := minf(29.,minf(area.size.x/1.2,area.size.y))
	var dim := Vector2(h*1.2,h)
	draw_texture_rect(_images[id],Rect2(area.get_center()-dim*.5,dim),false,tint)

func _round_art(area: Rect2, id: int, avatar: bool) -> void:
	var key := ("person" if avatar else "hangout")+str(id)
	if not _images.has(key):
		var art: String = HANGOUT_ART[id]
		if avatar:
			art = PORTRAITS[id]+"""
				<path stroke="#3d1c33" stroke-width="4" d="M50 47V51M70 47V51"/>
				<path fill="none" stroke="#642435" stroke-width="3" d="M54 59Q60 65 66 59"/>"""
		_images[key] = _picture(art)
	var s := minf(area.size.x/1.2,area.size.y)
	var dim := Vector2(s*1.2,s)
	draw_texture_rect(_images[key],Rect2(area.get_center()-dim*.5,dim),false)

func _draw_tile(area: Rect2, card: Dictionary, selected: bool) -> void:
	var id: int = card.id
	var key := track+str(id)
	var progress := _progress if selected else 1.
	match track:
		"inbox", "ping":
			_round_art(area,id,track=="inbox")
		"rides":
			_city(area,card,progress)
		"orbit":
			key += str(card.option)
			if not _images.has(key):
				var flip: String = ["","translate(120 0) scale(-1 1)","translate(0 100) scale(1 -1)"][id]
				_images[key] = _picture('<g transform="%s">%s%s</g>'%[flip,TERRAIN,CLOUDS[card.option]])
			draw_texture_rect(_images[key],area,false)
			if card.phase:
				for i in card.ai.spots:
					var spot: Vector2 = [Vector2(.56,.47),Vector2(.24,.69),Vector2(.73,.23)][(id+i)%3]
					var p := area.position+spot*area.size
					var r := minf(area.size.x,area.size.y)*.16
					draw_circle(p,r,Color("ff463484"),true,-1,true)
					draw_circle(p,r*.58,Color("f85223"),true,-1,true)
					draw_circle(p,r*.29,Color("ffe674"),true,-1,true)
					draw_circle(p,r*1.1,Color.WHITE,false,1.,true)
				if progress<1.:
					var x := area.position.x+progress*area.size.x
					draw_line(Vector2(x,area.position.y),Vector2(x,area.end.y),Color("98ffd8"),2.)
		"robots":
			_route(area,card,progress)
		"clips":
			if not _images.has(key):
				_images[key] = _picture(STREAMS[id])
			draw_texture_rect(_images[key],area,false)
			if card.phase:
				var x := area.position.x+lerpf(.05,.95,progress)*area.size.x
				draw_line(Vector2(x,area.position.y),Vector2(x,area.end.y),_app.accent,2.)

func _route(area: Rect2, card: Dictionary, progress: float) -> void:
	_panel(area,Color("d8e7f8"),5.)
	var unit := area.size/Vector2(12,10)
	for x in [2,5,8]:
		for y in [0.6,6.]:
			_panel(Rect2(area.position+Vector2(x,y)*unit,Vector2(2,3.4)*unit),Color("90aed4"),2.)
			for j in 2:
				var p := area.position+Vector2(x,y+1.1*(j+1))*unit
				draw_line(p,p+Vector2(unit.x*2.,0),Color("c7ddfa"),1.)
	var route := PackedVector2Array()
	var lane: float = [11.,7.5,4.5][card.id]
	var corridor := .35 if card.ai.bypass else 5.
	for cell in [Vector2(1,8.5),Vector2(1,corridor),Vector2(lane,corridor),Vector2(lane,1.5)]:
		route.append(area.position+cell*unit)
	var r := minf(unit.x,unit.y)
	var path := Color("ea7413") if card.flag else Color("2364da")
	draw_polyline(route,path,maxf(1.,r*.29),true)
	draw_circle(route[3],r*.65,path,true,-1,true)
	var t := 0.
	if card.phase==1:
		t = progress
	elif card.phase==2:
		t = 1.-progress
	var leg := mini(2,floori(t*3.))
	var robot := route[leg].lerp(route[leg+1],t*3.-leg)
	_panel(Rect2(robot-Vector2.ONE*r,Vector2.ONE*r*2.),Color("ffbf43"),r*.48,Color("512e28"))
	_panel(Rect2(robot-Vector2(.7,.34)*r,Vector2(1.4,.68)*r),Color("203458"),r*.3)
	for direction in [-1.,1.]:
		draw_circle(robot+Vector2(direction*r*.34,0),r*.15,Color("99fff3"),true,-1,true)

func _draw_focus() -> void:
	if _gap.size.y<43.:
		return
	var center := _gap.get_center()
	if _selected<0:
		_label("Draw a wide box for a "+_app.object,Rect2(center-Vector2(140,13),Vector2(280,26)),FACE,18,_app.ink,true)
		return
	var card := _cards[_selected]
	if _gap.size.y<98.:
		_label(_reason(card),Rect2(center-Vector2(140,14),Vector2(280,28)),FACE,17,_app.ink,true)
		return
	var h := minf(152.,_gap.size.y-22.)
	var area := Rect2(24,center.y-h*.5,272,h)
	if track=="inbox":
		_chat(area,card)
		return
	if track=="ping":
		_friends(area,card)
		return
	_panel(area,_app.paper,10.,Color(_app.ink,.21))
	var display := area.grow(-9.)
	display.size.y -= 26.
	if track=="clips":
		_timeline(display,card)
	elif track in ["orbit","rides"]:
		_draw_tile(display,card,true)
	else:
		_route(display,card,_progress)
	var caption := "AI    /    "+_reason(card)
	if track=="rides":
		caption = "Meet "+card.ai.name+" at East Gate" if card.phase==1 else "AI match   ·   "+_reason(card)
	elif track=="orbit" and not card.phase:
		caption = "AI scan   ·   Check heat above baseline"
	_label(caption,Rect2(display.position.x,display.end.y+3,display.size.x,25),FACE,14,_app.ink,true)

func _chat(area: Rect2, card: Dictionary) -> void:
	var question := Rect2(area.position,Vector2(213,area.size.y*.4))
	var answer := Rect2(area.position.x+27,question.end.y+7,area.size.x-27,area.size.y*.6-7)
	_panel(question,_app.paper,14.)
	_label(QUESTIONS[card.id],question.grow(-5.),FACE,17,_app.ink,true)
	_panel(answer,_app.accent,14.)
	var caption: String = "AI   /   "+card.ai.policy.to_upper()+"   /   "+_value(card).to_upper()
	if card.phase==2:
		caption = "SENT   /   "+_name_of(card).to_upper()
	var reply: String = card.ai.draft if card.phase else "Tap Draft for a reply"
	if _progress<1.:
		reply = reply.left(maxi(1,ceili(reply.length()*_progress)))
	var line := answer.grow(-5.)
	if line.size.y>32.:
		_label(caption,Rect2(line.position,Vector2(line.size.x,17)),FACE,12,Color("ebdcff"),true)
		line.position.y += 17.
		line.size.y -= 17.
	_label(reply,line,FACE,17,Color.WHITE,true)

func _timeline(area: Rect2, card: Dictionary) -> void:
	var w := area.size.x
	var h := area.size.y
	var radius: float = .1*(card.option+1)
	var left := area.get_center().x-w*radius
	var right := area.get_center().x+w*radius
	if card.phase:
		_panel(Rect2(left,area.position.y,right-left,h),Color(_app.accent,.14),3.)
	for i in 52:
		var f := (i+.5)/52.
		var energy := .09
		for moment in HIGHLIGHTS[card.id]:
			var offset: float = (moment[0]-card.ai.peak)/50.
			energy += .82*moment[1]*moment[2]/10000.*exp(-absf(f-.5-offset)*10.)
		energy *= .55+.45*absf(sin(i*7.32+card.id))
		var p := Vector2(area.position.x+w*f,area.get_center().y)
		var ink := Color("ec7ec3") if i%3==0 else Color("b394ff")
		if card.phase and absf(f-.5)<radius:
			ink = _app.accent
		var v := Vector2(0,h*.5*energy)
		draw_line(p-v,p+v,ink,3.,true)
	for x in [left,right]:
		draw_line(Vector2(x,area.position.y),Vector2(x,area.end.y),_app.accent,2.)
	if card.phase:
		var x := lerpf(left,right,_progress)
		draw_line(Vector2(x,area.position.y),Vector2(x,area.end.y),Color.WHITE,2.)

func _friends(area: Rect2, card: Dictionary) -> void:
	var pinged: bool = card.phase==1
	var center := area.get_center()-Vector2(0,15)
	var radius := minf(34.,(area.size.y-32.)*.41)
	if pinged and _progress<1.:
		for i in 2:
			var ripple := fposmod(_progress+i*.5,1.)
			draw_circle(center,radius*(1.+ripple*.62),Color(_app.accent,1.-ripple),false,3.,true)
	var attending := PackedStringArray()
	for i in 3:
		var id: int = (i+card.id)%3
		var available: bool = id in card.ai.members
		var ready: bool = pinged and available and _progress>=.2*(i+1)
		var p := center+Vector2((i-1)*radius*2.6,0.)
		draw_circle(p,radius+2.,_app.accent if available else _app.paper,true,-1,true)
		var dim := Vector2(2.4,2.)*radius
		_round_art(Rect2(p-dim*.5,dim),id,true)
		if ready:
			attending.append(FRIENDS[id])
			var check := p+Vector2(.71,.71)*radius
			draw_circle(check,radius*.34,_app.accent,true,-1,true)
			_tick(check,radius*.36,_app.button)
	var hint: String = "AI match   ·   "+_reason(card)
	if pinged:
		hint = "Pinging the crew…"
		if attending.size()==1:
			hint = attending[0]+" is in!"
		elif attending.size()>1:
			hint = " + ".join(attending)+" are in!"
	_label(hint,Rect2(area.position.x,area.end.y-27.,area.size.x,26),FACE,18,_app.ink,true)

func _city(area: Rect2, card: Dictionary, progress: float) -> void:
	var unit := area.size/Vector2(12,10)
	var r := minf(unit.x,unit.y)
	_panel(area,Color("435676"),4.)
	for x in 6:
		for y in 5:
			var corner := area.position+Vector2(2*x+.12,2*y+.12)*unit
			var tile := Color("263858") if (x+2*y)%4 else Color("1d4855")
			draw_rect(Rect2(corner,unit*1.76),tile)
	var river := PackedVector2Array()
	for point in [Vector2(3.7,.1),Vector2(4.7,3.1),Vector2(5.2,5.7),Vector2(8.9,9.9)]:
		river.append(area.position+point*unit)
	draw_polyline(river,Color("19618b"),r*.81,true)
	var active: bool = card.phase==1
	var color := Color("82ffbb") if active else Color("5ed6ff")
	var turn: float = [8.,4.,6.][card.id]
	var route := PackedVector2Array()
	for point in [Vector2(2,8),Vector2(2,6),Vector2(turn,6),Vector2(turn,2),Vector2(10,2)]:
		route.append(area.position+point*unit)
	draw_polyline(route,Color("112239"),r*.73,true)
	draw_polyline(route,color,r*.43,true)
	for i in [0,2,4]:
		draw_circle(route[i],r*.76,Color("142139"),true,-1,true)
		draw_circle(route[i],r*.58,Color("fb91ce") if i==0 else color,true,-1,true)
		if i!=2:
			draw_circle(route[i],r*.27,Color("142139"),true,-1,true)
	if active:
		var p := route[0].lerp(route[1],.85)+(route[2]-route[1])*(1.-progress)
		var body := Vector2(1.95,1.12)*r
		_panel(Rect2(p-body*.5,body),Color("ffdb7b"),r*.3,Color("162441"))
		for side in [-1.,1.]:
			_panel(Rect2(p+Vector2(side*.43-.13,-.32)*r,Vector2(.26,.64)*r),Color("354864"),r*.08)

extends "res://sketch_phone.gd"
## A standalone sandbox on the player's paper. Each rectangle keeps its own
## experiment, even when the phone is projected on stage during Demo Day.
const Config := preload("res://custom_config.gd")
var _scenario: Dictionary
var _copy: Dictionary

var track := "model"
var motion := true
var _app: Dictionary
var _cards: Array[Dictionary] = []
var _bg: Color
var _accent: Color
var _ink: Color
var _paper: Color
var _button: Color
var _progress := 1.
var _seconds := 1.
var _gap := Rect2()
var _header := false

static func demo(key: String) -> Dictionary:
	return Config.section("ventures")[key].demo

func _contrast(color: Color) -> Color:
	return Color("091225") if color.get_luminance()>.2 else Color("f6f7ff")

func configure(parts: Array, version: int) -> void:
	super(parts,version)
	_app = demo(track)
	_scenario = Config.section("scenarios")[track]
	_copy = _scenario.labels
	accessibility_name = _app.title+" preview"
	_bg = Color.html(_app.bg)
	_ink = _contrast(_bg)
	_paper = _bg.lerp(_ink,.085)
	_accent = Color.html(_app.accent)
	_button = _contrast(_accent)
	_cards.clear()
	for part in _parts:
		if part.kind=="card":
			_cards.append(_new_card(part.item,version))
	_progress = 1.
	set_process(false)
	_find_gap()

func _new_card(item: int, version: int) -> Dictionary:
	var id := item%3
	var card := {"phase":0,"option":1,"flag":false,"id":id,"take":id%2,
		"flags":[false,false],"guests":0,"saved":-1}
	# Open the example requested by the customer. Each later release
	# starts with two independent, comparable cases.
	if track=="voice" and version in [1,2]:
		card.id = (id+1)%3
	elif version==3:
		match track:
			"model":
				card.option = 0
				card.take = 1
			"service","voice": card.id = (id+2)%3
			"earth": card.option = 2
	return card

func _action() -> String:
	return _app.action[_cards[_selected].phase if _selected>=0 else 0]

func _name_of(card: Dictionary) -> String:
	return _app.names[card.id]

func _value(card: Dictionary) -> String:
	return _app.options[card.option]

func _capacity(card: Dictionary) -> int:
	return mini(_scenario.requests[card.id], _scenario.seats[card.option])

func _escalate(card: Dictionary) -> bool:
	return card.flag or _scenario.refunds[card.id]>_scenario.limits[card.option]

func _late(card: Dictionary) -> bool:
	return _scenario.delay_ms[card.option]>_scenario.retry_ms[card.id]

func _passes(card: Dictionary) -> int:
	return _scenario.passes[card.id][card.take][card.option]

func _duration(card: Dictionary) -> float:
	return _scenario.seconds[card.id][card.take]/_scenario.pace[card.option]

func _detail(card: Dictionary) -> String:
	var phase: int = card.phase
	var id: int = card.id
	var option: int = card.option
	var take := "AB".substr(card.take,1)
	match track:
		"model":
			if phase==0:
				return "%s %s   ·   %d %s"%[_copy.ready,take,_scenario.tests[option],_copy.metric.to_lower()]
			var score := "%d/%d   ·   "%[_passes(card),_scenario.tests[option]]
			if _passes(card)<_scenario.tests[option]:
				return score+(_copy.blocked if phase==2 else _copy.regression)
			if card.flag:
				return score+_copy.held
			return score+(_copy.shipped if phase==2 else _copy.passed)
		"voice":
			if phase==2:
				return _copy.metric+" "+take+"   ·   "+(_copy.retake if card.flag else _copy.approved)
			return _scenario.lines[id] if not phase else take+"   ·   "+_scenario.takes[card.take]+"   ·   "+_value(card)
		"cinema":
			var cut: String = _copy.locked if card.flag else _copy.automatic
			return _value(card)+" · "+(_copy.exported if phase==2 else cut)
		"sketch":
			var seats := _capacity(card)
			if not phase:
				return _value(card)+" "+_copy.seats+"   ·   "+_copy.draft
			var extra: int = _scenario.requests[id]-seats
			var waiting := " · %d %s"%[extra,_copy.waiting] if card.flag and extra else ""
			return "%d/%d %s%s"%[card.guests,seats,_copy.entered,waiting]
		"service":
			var decision: String = _copy.ready if not phase else (_copy.escalate if _escalate(card) else _copy.allowed)
			if phase==2:
				decision = _copy.escalated if _escalate(card) else _copy.refunded
			return "$%d   ·   %s"%[_scenario.refunds[id],decision]
		"replay":
			if not phase:
				return "%s %.1f sec"%[_copy.retry,_scenario.retry_ms[id]/1000.]
			if _late(card):
				return _copy.blocked if phase==2 else _copy.duplicate
			return _copy.safe
		"dex":
			if not phase:
				return _value(card)+" "+_copy.grip
			if card.flag:
				return _copy.handed if phase==2 else _copy.manual
			if option==_scenario.required_grip[id]:
				return _copy.packed if phase==2 else _copy.stable
			return _copy.stopped if phase==2 else (_copy.loose if option<_scenario.required_grip[id] else _copy.tight)
		"earth":
			var loss: int = _scenario.canopy_loss[id][option]
			if not phase:
				return _value(card)+"   ·   "+_copy.survey
			var count := "%d %s   ·   "%[loss,_copy.gap if loss==1 else _copy.gaps]
			if phase==2 and card.flag:
				return _copy.review
			if _scenario.clouds[option] and phase==1:
				return count+_copy.clouds
			return count+(_copy.queued if phase==2 else (_copy.check if loss else _copy.clear))
	return ""

func _reason(card: Dictionary) -> String:
	match track:
		"model","cinema": return _copy.tip
		"voice": return "“"+_scenario.lines[card.id]+"”   ·   "+_copy.tip
		"sketch": return "%d %s   ·   %s %s"%[_scenario.requests[card.id],_copy.metric.to_lower(),_value(card),_copy.seats]
		"service": return _scenario.reasons[card.id]+"   ·   "+_value(card)+" "+_copy.limit
		"replay":
			if card.saved>=0:
				if not card.flag:
					return _copy.reload+"   ·   "+_app.options[card.saved]
				return _copy.saved+"   ·   "+_app.options[card.saved]+" "+_copy.delay
			return "%s %s   ·   %s %.1f sec"%[_copy.receipt,_value(card),_copy.retry,_scenario.retry_ms[card.id]/1000.]
		"dex": return _copy.metric+"   ·   "+_app.options[int(_scenario.required_grip[card.id])]
		"earth": return _copy.compare+" "+_app.options[0]+" "+_copy["with"]+" "+_value(card)
	return ""

func _slide(x: float) -> void:
	if _selected<0:
		feedback.emit("Draw a wide box first")
		return
	var box: Rect2 = _parts[_sliding].rect
	var card := _cards[_selected]
	var option := clampi(floori(3.*(x-box.position.x)/box.size.x),0,2)
	if card.option!=option:
		card.option = option
		if track=="replay":
			card.flag = card.saved==option
		# Changing a published invitation starts a new draft. Other preview
		# settings can update live, but never repeat a completed action.
		if card.phase==2 or track=="sketch":
			card.phase = 0
			card.guests = 0
		_animate()
	feedback.emit(_app.setting+"   ·   "+_value(card)+"   ·   "+_detail(card))
	queue_redraw()

func _activate(part: Dictionary) -> void:
	if _selected<0:
		feedback.emit("Draw a wide box first")
		return
	var again: bool = part.kind=="card" and part.item==_selected
	if part.kind=="card":
		_selected = part.item
	var card := _cards[_selected]
	var message := ""
	match part.kind:
		"card":
			if again and track in ["model","voice","cinema"] and card.phase!=2:
				card.take = 1-card.take
				if track!="cinema":
					card.flag = card.flags[card.take]
			elif again and track=="replay" and card.saved>=0 and not card.flag:
				card.option = card.saved
				card.flag = true
				card.phase = 1
			message = _reason(card) if card.phase!=2 else _detail(card)
		"order":
			if track=="sketch" and card.phase==1:
				card.guests += 1
				if card.guests==_capacity(card):
					card.phase = 2
			else:
				card.phase = (card.phase+1)%3
				card.guests = 0
			message = _detail(card)
		"save":
			if card.phase==2 and track in ["model","voice","service","dex","cinema","earth"]:
				feedback.emit("Tap "+_app.action[2]+" before changing "+_app.flag)
				return
			card.flag = not card.flag
			if track in ["model","voice"]:
				card.flags[card.take] = card.flag
			if track=="replay":
				card.saved = card.option if card.flag else -1
			message = _app.flag+(" on" if card.flag else " off")
			if card.phase:
				message += "   ·   "+_detail(card)
	_animate()
	feedback.emit(_name_of(card)+"   ·   "+message)

func _animate() -> void:
	var card := _cards[_selected]
	var play: bool = motion and is_inside_tree() and card.phase==1
	_seconds = .9
	if track=="voice":
		_seconds = _duration(card)
	elif track=="cinema":
		_seconds = _scenario.seconds[card.option]
	_progress = 0. if play else 1.
	set_process(play)

func _process(delta: float) -> void:
	_progress = minf(1.,_progress+delta/_seconds)
	if _progress>=1.:
		set_process(false)
	queue_redraw()

# Place the close-up only in unused space. Cards still have working
# thumbnails if the player's controls fill the whole sheet.
func _find_gap() -> void:
	var sorted := _parts.duplicate()
	sorted.sort_custom(func(a,b): return a.rect.position.y<b.rect.position.y)
	_header = not sorted or sorted[0].rect.position.y>=28.
	var cursor := 28. if _header else 0.
	_gap = Rect2()
	sorted.append({"rect":Rect2(0,480,0,0)})
	for part in sorted:
		var box: Rect2 = part.rect
		if box.position.y-cursor>_gap.size.y:
			_gap = Rect2(16,cursor,288,box.position.y-cursor)
		cursor = maxf(cursor,box.end.y)

func _draw() -> void:
	if not _app:
		return
	draw_rect(SHEET,_bg)
	if _header:
		for i in 3:
			draw_line(Vector2(12+i*4,18),Vector2(12+i*4,12-i*2),_accent,2.,true)
		_label(_app.title.to_upper(),Rect2(30,1,169,26),FACE,13,_ink)
		var tag: String = _app.setting
		if _selected>=0:
			tag += "  /  "+_value(_cards[_selected])
		_label(tag,Rect2(200,1,113,26),FACE,12,_accent,true)
	if _selected>=0 and _gap.size.y>=85:
		var active := _cards[_selected]
		var stage := _gap.grow(-6.)
		stage.size.y -= 25.
		_panel(stage,_paper,10.)
		_illustrate(stage.grow(-3.),active,_progress)
		var caption := _detail(active) if active.phase==2 else _reason(active)
		_label(caption,Rect2(stage.position.x,stage.end.y+3.,stage.size.x,23),FACE,14,_ink,true)
	for part in _parts:
		var box: Rect2 = part.rect
		match part.kind:
			"card": _draw_card(box,part.item)
			"time": _draw_options(box)
			"save": _draw_flag(box)
			"order": _draw_action(box)

func _draw_card(box: Rect2, index: int) -> void:
	var card := _cards[index]
	var selected := index==_selected
	_panel(box,_paper,11.,_accent if selected else Color(_ink,.22),2 if selected else 1)
	var body := box.grow(-minf(9.,box.size.y*.11))
	if body.size.x>=116. and body.size.y>=28.:
		var art := Rect2(body.position,Vector2(minf(body.size.x*.4,body.size.y*1.6),body.size.y))
		_panel(art,_bg,7.)
		if selected and _gap.size.y>=85 and art.size.y>=41.:
			_draw_reading(art.grow(-3.),card)
		else:
			_illustrate(art.grow(-2.),card,_progress if selected else 1.)
		body.position.x = art.end.x+9.
		body.size.x = box.end.x-body.position.x-8.
	if body.size.y>=44.:
		var tag := "%02d   /   "%(index+1)
		if track in ["model","voice","cinema"]:
			tag += "AB".substr(card.take,1)+"   ·   "
		tag += [_app.setting,_app.action[0],"DONE"][card.phase].to_upper()
		_label(tag,Rect2(body.position,Vector2(body.size.x-16.,15)),FACE,11,_accent)
		if card.flag:
			_tick(Vector2(body.end.x-7.,body.position.y+7.),11.,_accent)
		body.position.y += 16.
		body.size.y -= 16.
	var h := minf(22.,body.size.y*.46) if body.size.y>=22. else 0.
	_label(_name_of(card),Rect2(body.position,Vector2(body.size.x,body.size.y-h)),FACE,21,_ink)
	if h:
		_label(_detail(card),Rect2(body.position.x,body.end.y-h,body.size.x,h),FACE,15,Color(_ink,.85))

# Use the card for a live measurement when the full illustration fits below.
func _draw_reading(box: Rect2, card: Dictionary) -> void:
	var value := _value(card)
	var unit: String = _copy.metric.to_upper()
	match track:
		"model":
			value = "%d / %d"%[roundi(_passes(card)*_progress) if card.phase else 0,_scenario.tests[card.option]]
		"voice":
			value = "%.1f s"%_duration(card)
			unit += " "+"AB".substr(card.take,1)
		"cinema":
			value = "%02d.%d"%[floori(_seconds*_progress),floori(10.*_seconds*_progress)%10] if card.phase else "00.0"
			unit += " "+"AB".substr(card.take,1)
		"sketch":
			value = "%d"%_scenario.requests[card.id]
		"service":
			value = "$%d"%_scenario.refunds[card.id]
		"replay":
			value = "%.1f s"%(_scenario.retry_ms[card.id]/1000.)
		"dex":
			value = _app.options[int(_scenario.required_grip[card.id])]
		"earth":
			value = _app.options[0]
	var cy := box.get_center().y
	_label(unit,Rect2(box.position.x,cy-23,box.size.x,17),FACE,11,_accent,true)
	_label(value,Rect2(box.position.x,cy-7,box.size.x,26),FACE,21,_ink,true)
	if box.size.y>=50.:
		var start := Vector2(box.position.x+6.,cy+22.)
		var span := Vector2(box.size.x-12.,0.)
		draw_line(start,start+span,Color(_ink,.19),2.)
		if card.phase:
			draw_line(start,start+span*_progress,_accent,2.)

func _draw_options(box: Rect2) -> void:
	var current: int = _cards[_selected].option if _selected>=0 else 1
	_panel(box,_paper,9.,Color(_ink,.2))
	var cell := box
	cell.size.x /= 3.
	for i in 3:
		if current==i:
			_panel(cell.grow(-2.),_accent,7.)
		var text: String = _app.options[i]
		if cell.size.x<36.:
			text = text.get_slice(" ",1 if track=="earth" and text.contains(" ") else 0).left(2)
		_label(text,cell.grow(-2.),FACE,15,_button if current==i else _ink,true)
		cell.position.x += cell.size.x

func _draw_flag(box: Rect2) -> void:
	var on: bool = _selected>=0 and _cards[_selected].flag
	_panel(box,_accent if on else _paper,10.,_accent,2)
	var ink := _button if on else _accent
	var center := box.get_center()
	if box.size.x>=40 and box.size.y>=32:
		center.y -= box.size.y*.14
		_label(_app.flag,Rect2(box.position.x+3,box.end.y-box.size.y*.38,box.size.x-6,box.size.y*.33),FACE,15,ink,true)
	var r := minf(13.,minf(box.size.x,box.size.y)*.2)
	draw_circle(center,r,ink,false,1.6,true)
	if on:
		_tick(center,r*1.25,ink)

func _draw_action(box: Rect2) -> void:
	var center := box.get_center()
	var r := minf(box.size.x,box.size.y)*.5
	draw_circle(center,r,_accent,true,-1,true)
	if r>=20.:
		_label(_action(),Rect2(center.x-r*.81,center.y+r*.06,r*1.62,r*.55),FACE,18,_button,true)
		center.y -= r*.28
	var u := r*(.22 if r>=20. else .46)
	var phase: int = _cards[_selected].phase if _selected>=0 else 0
	if phase==0:
		draw_colored_polygon([center+Vector2(-.6,-1)*u,center+Vector2(1,0)*u,center+Vector2(-.6,1)*u],_button)
	elif phase==1:
		_tick(center,u*1.9,_button)
	else:
		draw_arc(center,u*.8,-2.35,2.85,28,_button,u*.24,true)
		draw_polyline([center+Vector2(-.64,-1)*u,center+Vector2(-.64,-.44)*u,center+Vector2(.02,-.44)*u],_button,u*.24,true)

# Both the large stage and tiny cards use a 120 × 84 drawing surface.
func _illustrate(box: Rect2, card: Dictionary, progress: float) -> void:
	var unit := minf(box.size.x/120.,box.size.y/84.)
	var center := box.get_center()
	draw_set_transform(center-Vector2(60,42)*unit,0.,Vector2.ONE*unit)
	var p := progress if card.phase else 0.
	match track:
		"model": _benchmark(card,p)
		"voice": _takes(card,p)
		"cinema": _shot(card,p)
		"sketch": _guests(card,p)
		"service": _receipt(card,p)
		"replay": _timeline(card,p)
		"dex": _claw(card,p)
		"earth": _survey(card,p)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

const GREEN := Color("69f1b8")
const RED := Color("ff876e")

func _benchmark(card: Dictionary, p: float) -> void:
	for y in [12,25,38]:
		draw_line(Vector2(7,y),Vector2(113,y),Color(_ink,.16),1.)
	var path := PackedVector2Array()
	for i in 7:
		var top := 33.-3.6*i+sin(3.6*i+card.id)*4.5
		if i==6 and _passes(card)<_scenario.tests[card.option]:
			top += 19.
		path.append(Vector2(8+i*17,lerpf(35.,top,p)))
	draw_polyline(path,_accent,3.,true)
	draw_circle(path[-1],4.,_ink,true,-1,true)
	for i in 10:
		var box := Rect2(7+(i%5)*22,45+floori(i/5.)*17,18,13)
		var ran := i<roundi(_scenario.tests[card.option]*p)
		var color := _paper.lerp(_ink,.28 if i<_scenario.tests[card.option] else .07)
		if ran:
			color = GREEN if i<_passes(card) else RED
		_panel(box,color,3.)
		if ran:
			if i<_passes(card):
				_tick(box.get_center(),8.,Color("102437"))
			else:
				draw_line(box.get_center()-Vector2(4,0),box.get_center()+Vector2(4,0),Color("102437"),2.)

func _takes(card: Dictionary, p: float) -> void:
	for row in 2:
		var y := 23.+38.*row
		var color := _accent if row==card.take else Color(_ink,.46)
		_label("AB".substr(row,1),Rect2(0,y-12.,20,24),FACE,17,color,true)
		for i in 30:
			var t: float = i*.22+card.id
			var h := 1.+absf(sin(t*2.7)*cos(t*1.5+row)*sin(t*4.2))*(14.+row*3.)
			var x := 22.+i*3.06
			draw_line(Vector2(x,y-h),Vector2(x,y+h),color,1.9,true)
		if row==card.take and card.phase:
			var x := 22.+p*90.
			draw_line(Vector2(x,y-16.),Vector2(x,y+16.),_ink,2.,true)
			draw_circle(Vector2(x,y-16.),2.8,_ink,true,-1,true)

func _shot(card: Dictionary, p: float) -> void:
	# The second angle rolls the camera as it pulls back. Without the
	# identity lock, the client's red shoe changes color in that cut.
	var sweep := p if not card.take else 1.-p
	var tint := Color.html(_scenario.shoe) if card.flag or not card.take else _accent
	var sun := Vector2(28.+sweep*61.,33.)
	draw_circle(sun,27.,Color("ac68e8"),true,-1,true)
	draw_circle(sun,20.,Color("ffa683"),true,-1,true)
	for i in 5:
		var y := 50.+i*5.
		draw_line(Vector2(8,y),Vector2(112,y),Color("b086ef",.6-i*.09),2.)
	for i in 9:
		draw_line(Vector2(60,48),Vector2(5+i*13.,78),Color("a37eee",.35),1.)
	var angle := .12+.25*sweep if card.take else -.22+.2*sweep
	var shape := Transform2D(angle,Vector2(50.+16.*sweep,46.)).scaled_local(Vector2.ONE*(.77+.28*sweep))
	draw_colored_polygon(shape*PackedVector2Array([Vector2(-44,-17),Vector2(-30,-11),Vector2(-21,-12),Vector2(-12,-21),Vector2(15,1),Vector2(39,6),Vector2(46,14),Vector2(37,20),Vector2(-46,17)]),tint)
	draw_colored_polygon(shape*PackedVector2Array([Vector2(-46,7),Vector2(-21,11),Vector2(3,11),Vector2(44,9),Vector2(46,14),Vector2(37,20),Vector2(-46,17)]),Color("fff3dd"))
	for i in 4:
		var a := Vector2(-11.+5.*i,-15.+4.*i)
		draw_line(shape*a,shape*(a+Vector2(-8,5)),Color("36224d"),2.3,true)
	draw_line(shape*Vector2(-43,-8),shape*Vector2(-31,6),Color("36224d"),6.,true)

func _guests(card: Dictionary, p: float) -> void:
	var seats := _capacity(card)
	for i in 8:
		var pos := Vector2(18+i%4*28,24+floori(i/4.)*36)
		if i>=seats:
			draw_circle(pos,11.,Color(_ink,.17),false,1.8,true)
		elif i<card.guests:
			draw_circle(pos,12.,_accent,true,-1,true)
			_tick(pos,15.,_button)
		else:
			var tone := Color("fdc591") if i%2==0 else Color("ca826b")
			var color := [_accent,Color("ff928c"),Color("b79afd")][(i+card.id)%3] as Color
			var alpha := 1. if i<ceili(seats*p) else .36
			draw_circle(pos-Vector2(0,5),6.6,Color(tone,alpha),true,-1,true)
			draw_arc(pos+Vector2(0,12),7.,PI,TAU,14,Color(color,alpha),5.,true)

func _receipt(card: Dictionary, p: float) -> void:
	_panel(Rect2(21,4,67,75),Color("fff4e0"),4.)
	var ink := Color("45354b")
	for i in 3:
		draw_line(Vector2(29,14+i*6),Vector2(76-i*9,14+i*6),Color(ink,.55),2.)
	_label("$%d"%_scenario.refunds[card.id],Rect2(27,30,55,24),FACE,19,ink,true)
	for i in 12:
		draw_line(Vector2(29+i*3,58),Vector2(29+i*3,70),ink,1.+i%2)
	if card.phase:
		var pos := Vector2(87,58)
		draw_circle(pos,18.,ink,true,-1,true)
		var color := RED if _escalate(card) else GREEN
		draw_arc(pos,15.,-PI*.5,TAU*p-PI*.5,30,color,3.,true)
		if _escalate(card):
			_label("!",Rect2(77,45,20,26),FACE,21,color,true)
		else:
			_tick(pos,17.,color)

func _timeline(card: Dictionary, p: float) -> void:
	var extent := maxf(5500.,maxf(_scenario.retry_ms.max(),_scenario.delay_ms.max()))
	var retry: float = 10.+100.*_scenario.retry_ms[card.id]/extent
	var receipt: float = 10.+100.*_scenario.delay_ms[card.option]/extent
	var end := 10.+100.*p
	for y in [19,62]:
		draw_line(Vector2(10,y),Vector2(110,y),Color(_ink,.18),3.)
		draw_line(Vector2(10,y),Vector2(end,y),_accent,3.)
	draw_circle(Vector2(10,19),6.,_accent,true,-1,true)
	draw_line(Vector2(receipt,19),Vector2(receipt,62),Color(_ink,.66),2.)
	draw_circle(Vector2(receipt,62),6.,GREEN if end>=receipt else _ink,true,-1,true)
	draw_line(Vector2(retry,12),Vector2(retry,72),RED,1.)
	if _late(card) and end>=retry:
		var pos := Vector2(retry,40)
		draw_circle(pos,11.,RED if card.phase==1 else GREEN,true,-1,true)
		if card.phase==1:
			_label("$",Rect2(pos-Vector2(10,11),Vector2(20,22)),FACE,16,Color("10172a"),true)
		else:
			_tick(pos,12.,Color("10172a"))

func _claw(card: Dictionary, p: float) -> void:
	var holding: bool = card.option==_scenario.required_grip[card.id] and not card.flag
	var shift := 32.*p if holding else 0.
	var lift := minf(1.,p*2.)*18. if holding else 0.
	var x := 43.+shift
	draw_line(Vector2(9,5),Vector2(111,5),Color(_ink,.5),4.)
	draw_line(Vector2(x,6),Vector2(x,36-lift),_ink,5.)
	draw_line(Vector2(8,78),Vector2(112,78),Color(_ink,.32),3.)
	var width: float = 19.+(_scenario.required_grip[card.id]-1)*3.
	var pinch := maxf(0.,(card.option-_scenario.required_grip[card.id])*p)*3. if not card.flag else 0.
	var box := Rect2(x-width+pinch,51-lift,2.*(width-pinch),24)
	_panel(box,Color("e27f56"),5.)
	draw_line(Vector2(x,box.position.y),Vector2(x,box.end.y),Color("ffcc82"),6.)
	for side in [-1,1]:
		var reach := 30. if card.flag else lerpf(30.,width+3.+(1-card.option)*3.,p)
		var joint := Vector2(x+side*reach,47-lift)
		draw_polyline([Vector2(x,34-lift),joint,joint+Vector2(0,17)],_accent,4.,true)
		draw_circle(joint,3.,_ink,true,-1,true)
	draw_circle(Vector2(x,34-lift),7.,_accent,true,-1,true)

func _survey(card: Dictionary, p: float) -> void:
	# The two frames share the same power line and stand of trees. Scan only
	# rings the missing trees in the newer frame.
	var gaps: int = _scenario.canopy_loss[card.id][card.option]
	for side in 2:
		var x := 2.+side*60.
		_panel(Rect2(x,4,56,76),Color("38685a"),3.)
		var line := PackedVector2Array([Vector2(x+8,80),Vector2(x+22,41),Vector2(x+51,4)])
		draw_polyline(line,Color("283a3f"),8.,true)
		draw_polyline(line,Color("b9c1a0"),2.,true)
		for t in 2:
			var tower := line[t].lerp(line[t+1],.5)
			draw_line(tower-Vector2(5,3),tower+Vector2(5,3),Color("efe5c3"),2.,true)
		for i in 13:
			var pos := Vector2(x+9+(i*19+card.id*13)%39,12+i*5)
			if side and i<gaps:
				draw_circle(pos,5.,Color("9a6048"),true,-1,true)
				if p*gaps>=i+1:
					draw_circle(pos,7.,_accent,false,2.,true)
			else:
				draw_circle(pos+Vector2(1,2),5.,Color("1b483f"),true,-1,true)
				draw_circle(pos,4.6,Color("6a9f58") if i%3 else Color("a7ba66"),true,-1,true)
		if side and _scenario.clouds[card.option]:
			for i in 6:
				var pos := Vector2(x+10.+i*7.,61.-sin(i*2.)*6.)
				draw_circle(pos,9.,Color(.82,.89,1.,.55),true,-1,true)
		if side and p>0. and p<1.:
			var y := 5.+p*74.
			draw_line(Vector2(x,y),Vector2(x+56,y),_ink,2.)

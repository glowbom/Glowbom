extends SceneTree
## Exercise the same card, circle, line and check hit tests as a player.
const Phone := preload("res://venture_phone.gd")
const CARD := {"kind":"card","rect":Rect2(26,33,268,108)}
const SECOND := {"kind":"card","rect":Rect2(26,153,268,104)}
const BUTTON := {"kind":"order","rect":Rect2(157,349,96,96)}
const CHECK := {"kind":"save","rect":Rect2(26,359,93,70)}
const LINE := {"kind":"time","rect":Rect2(27,276,258,36)}
const ACTIONS := {
	"inbox":["Draft","Send","Reset"],
	"orbit":["Scan","Alert","Reset"],
	"robots":["Dispatch","Recall","Dispatch"],
	"clips":["Cut","Export","Reset"],
	"ping":["Ping","Undo","Ping"],
	"rides":["Request","Cancel","Request"],
}
var failures := 0
var last_message := ""

func _expect(ok: bool, description: String) -> void:
	if not ok:
		printerr("FAIL ",description)
		failures += 1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for key in ACTIONS:
		_test_phone(key)
	if failures==0:
		print("Passed six startup phone demos, card switching, independent settings and action feedback.")
	quit(1 if failures else 0)

func _test_phone(key: String) -> void:
	var phone := Phone.new()
	phone.track = key
	phone.motion = false
	phone.feedback.connect(func(message: String): last_message = message)
	root.add_child(phone)
	phone.configure([CHECK,LINE,BUTTON],1)
	phone._press(BUTTON.rect.get_center())
	_expect(last_message.contains("wide box"),key+" needs a card")
	phone.configure([CHECK,CARD,BUTTON,LINE,SECOND],6)
	var action := BUTTON.rect.get_center()
	phone._press(BUTTON.rect.position + Vector2.ONE)
	_expect(phone._selected==0 and phone._action()==ACTIONS[key][0],key+" circle rejects corner taps")
	phone._press(action)
	_expect(phone._action()==ACTIONS[key][1] and not phone.is_processing(),key+" primary action with reduced motion")
	var first := phone._cards[0]
	var before := phone._detail(first)
	var recommendation: Dictionary = first.ai.duplicate(true)
	_expect(not phone._reason(first).is_empty(),key+" explains its recommendation")
	if key=="ping":
		_expect(last_message.contains("Court crew pinged") and before.contains("2 in"),"One tap gets replies")
		_expect(recommendation.start==8 and recommendation.members==[0,1],"Earliest ten-minute group overlap")
	elif key=="rides":
		_expect(last_message.contains("Matched with") and before.contains("$12 total"),"One tap finds a shared ride")
		_expect(recommendation.name=="Jules" and recommendation.seats==2,"Ignore a closer one-seat car")
	elif key=="robots":
		_expect(recommendation.bypass and recommendation.eta==26,"A bypass beats the direct queue")
	elif key=="clips":
		_expect(recommendation.peak==82 and recommendation.chat<98,"Prefer simultaneous chat and gameplay spikes")
	elif key=="inbox":
		_expect(recommendation.topic=="Restock" and recommendation.policy=="Stock list","Ground a draft in the matching shop rule")
	phone._press(CHECK.rect.get_center())
	_expect(first.flag and last_message.contains("on"),key+" flag on")
	phone._press(SECOND.rect.get_center())
	var second := phone._cards[1]
	_expect(phone._selected==1 and last_message.contains(phone._name_of(second)),key+" selection feedback")
	_expect(not second.flag and phone._action()==ACTIONS[key][0],key+" independent card states")
	for i in 3:
		phone._press(Vector2(70+86*i,294))
		_expect(second.option==i and last_message.contains(phone._value(second)),key+" option "+str(i))
	phone._slide(-100.)
	_expect(second.option==0,key+" clamp left")
	phone._slide(500.)
	_expect(second.option==2,key+" clamp right")
	phone._press(CARD.rect.get_center())
	_expect(first.option==1 and first.flag and phone._action()==ACTIONS[key][1],key+" restore selection")
	phone._press(Vector2(255,294))
	if key in ["orbit","rides"]:
		_expect(phone._action()==ACTIONS[key][0],key+" changed settings require renewed confirmation")
		phone._press(action)
	_expect(phone._detail(first)!=before,key+" setting changes the actual result")
	if key=="orbit":
		_expect(first.ai.confidence<recommendation.confidence,"Cloud cover reduces confidence despite higher heat")
	if key=="rides":
		_expect(first.ai.name!=recommendation.name and first.ai.seats>=3,"Find a larger car with space for everyone")
	if key=="robots":
		_expect(not first.ai.bypass,"Priority removes the queue and changes the best path")
	match key:
		"inbox": _expect(phone._detail(first).contains("Pairs return"),"Formal tone changes reply")
		"orbit": _expect(phone._detail(first).contains("3 hot spots"),"Thermal scan follows image date")
		"robots": _expect(phone._detail(first).contains("12 sec"),"Priority and speed affect travel time")
		"clips": _expect(phone._detail(first)=="01:07   –   01:37","A thirty-second cut centres on the peak")
		"ping": _expect(phone._detail(first).contains("3 in") and phone._value(first)=="45 min","Longer availability allows more friends to join")
		"rides": _expect(phone._detail(first).contains("$16 total") and phone._pickup(first)==4,"A third seat changes pickup and fare")
	phone._press(action)
	_expect(phone._action()==ACTIONS[key][2] and last_message.contains(phone._detail(first)),key+" final feedback")
	if key in ["rides","ping"]:
		phone._press(action)
		_expect(phone._action()==ACTIONS[key][1],key+" retry after canceling")
	phone._press(CHECK.rect.get_center())
	_expect(not first.flag and last_message.contains("off"),key+" flag off")
	phone.configure([CARD,BUTTON],1)
	_expect(phone._action()==ACTIONS[key][0] and phone._cards.size()==1,key+" reconfigure resets the demo")
	phone.motion = true
	phone._press(action)
	_expect(phone.is_processing() and phone._progress==0.,key+" animation starts")
	phone._process(3.)
	_expect(not phone.is_processing() and phone._progress==1.,key+" animation stops")
	phone.free()

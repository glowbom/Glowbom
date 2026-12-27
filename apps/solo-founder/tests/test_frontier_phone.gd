extends SceneTree
## Follow real paper hit tests, from a partly drawn product through Demo Day.
const Phone := preload("res://frontier_phone.gd")
const Book := preload("res://sketchbook.gd")
const Fixtures := preload("res://tests/test_company.gd")
const Rules := preload("res://scenario_rules.gd")
const Pack := preload("res://custom_pack.gd")
const CARD := {"kind":"card","rect":Rect2(20,32,278,95)}
const SECOND := {"kind":"card","rect":Rect2(20,142,278,95)}
const BUTTON := {"kind":"order","rect":Rect2(157,349,96,96)}
const CHECK := {"kind":"save","rect":Rect2(26,359,93,70)}
const LINE := {"kind":"time","rect":Rect2(27,284,258,36)}
var failures := 0
var last_message := ""

func _expect(ok: bool, description: String) -> void:
	if not ok:
		printerr("FAIL ",description)
		failures += 1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for key in Book.Startups.NEW_IDS:
		_test_phone(key)
		_test_sketch(key)
	_test_pack()
	_test_scenarios()
	if failures==0:
		print("Passed eight frontier previews, controls, project decisions, reduced motion and custom demo copy.")
	quit(1 if failures else 0)

func _test_phone(key: String) -> void:
	var phone := Book.make_phone(key,false) as Phone
	_expect(phone!=null,key+" editor and Demo Day use the frontier preview")
	if not phone:
		return
	root.add_child(phone)
	phone.feedback.connect(func(message: String): last_message = message)
	var action := BUTTON.rect.get_center()
	phone.configure([CHECK,LINE,BUTTON],1)
	for part in [CHECK,LINE,BUTTON]:
		phone._press(part.rect.get_center())
		_expect(last_message.contains("wide box"),key+" handles missing card")
	phone.configure([BUTTON,CARD,LINE,CHECK,SECOND],6)
	var first := phone._cards[0]
	var second := phone._cards[1]
	phone._press(BUTTON.rect.position+Vector2.ONE)
	_expect(phone._action()==Phone.demo(key).action[0],key+" rejects taps outside the circle")
	phone._press(action)
	_expect(phone._action()==Phone.demo(key).action[1] and not phone.is_processing(),key+" first action with reduced motion")
	var before := phone._detail(first)
	phone._press(SECOND.rect.get_center())
	_expect(phone._selected==1 and last_message.contains(phone._name_of(second)),key+" selects second card")
	phone._press(CHECK.rect.get_center())
	_expect(second.flag and not first.flag,key+" independent check marks")
	for i in 3:
		phone._press(Vector2(70+i*86,300))
		_expect(second.option==i and last_message.contains(phone._value(second)),key+" setting "+str(i))
	phone._slide(-100.)
	_expect(second.option==0,key+" clamps drag to left")
	phone._slide(500.)
	_expect(second.option==2 and first.option==1,key+" independent settings")
	phone._press(CARD.rect.get_center())
	_expect(phone._detail(first)==before and first.phase==1,key+" each card keeps its progress")
	match key:
		"model":
			phone._press(CHECK.rect.get_center())
			_expect(phone._detail(first).contains("Held"),"A green but flagged build stays in review")
			phone._press(CARD.rect.get_center())
			_expect(not first.flag and before.contains("8/8") and phone._detail(first).contains("Regression"),"Changing the fix regresses a test")
			phone._press(Vector2(50,300))
			_expect(phone._detail(first).contains("4/4"),"Cheap suite misses regression")
			phone._press(Vector2(254,300))
			phone._press(action)
			_expect(last_message.contains("Blocked"),"Regression blocks shipment")
		"voice":
			phone._press(CARD.rect.get_center())
			_expect(before!=phone._detail(first) and first.take==1,"Switch dialogue take")
			phone._press(CHECK.rect.get_center())
			phone._press(action)
			_expect(last_message.contains("Retake"),"Flagged take goes back to recording")
		"cinema":
			phone._press(CARD.rect.get_center())
			phone._press(CHECK.rect.get_center())
			phone._press(Vector2(254,300))
			_expect(first.take==1 and phone._detail(first).contains("Locked") and phone._seconds==9.,"Lock a second angle for the long cut")
			phone._press(action)
		"sketch":
			phone._press(CHECK.rect.get_center())
			_expect(phone._detail(first).contains("2 waiting"),"Waitlist handles overflow")
			for guest in 4:
				phone._press(action)
				_expect(first.guests==guest+1,"One guest per check-in")
		"service":
			_expect(not phone._escalate(first),"Standard refund is within policy")
			phone._press(Vector2(50,300))
			_expect(phone._escalate(first),"Low limit forces escalation")
			phone._press(Vector2(254,300))
			phone._press(CHECK.rect.get_center())
			phone._press(action)
			_expect(last_message.contains("Escalated"),"Escalate even within limit")
		"replay":
			_expect(phone._late(first) and before.contains("Double"),"Delayed receipt causes duplicate")
			phone._press(CHECK.rect.get_center())
			phone._press(Vector2(50,300))
			_expect(not phone._late(first) and not first.flag,"No retry on fast receipt")
			phone._press(CARD.rect.get_center())
			_expect(first.flag and first.option==1 and phone._late(first),"Reload the saved failure")
			phone._press(Vector2(254,300))
			phone._press(action)
			_expect(last_message.contains("blocked"),"Guard prevents second refund")
		"dex":
			phone._press(Vector2(254,300))
			_expect(before.contains("Stable") and phone._detail(first).contains("Dents"),"Excess pressure dents parcel")
			phone._press(CHECK.rect.get_center())
			phone._press(action)
			_expect(last_message.contains("Handed off"),"Route fragile parcel to a person")
		"earth":
			phone._press(Vector2(50,300))
			_expect(phone._detail(first).contains("Clear"),"Baseline matches itself")
			phone._press(Vector2(254,300))
			_expect(before.contains("2 gaps") and phone._detail(first).contains("4 gaps"),"New survey reveals more gaps")
			phone._press(action)
	_expect(first.phase==2 and last_message.contains(phone._detail(first)),key+" feedback matches final state")
	phone._press(action)
	_expect(first.phase==0 and first.guests==0,key+" reset")
	phone.configure([CARD,LINE,CHECK,BUTTON],3)
	if key=="earth":
		phone._press(action)
		_expect(last_message.contains("Clouds"),"Third brief opens the cloudy scene")
	elif key=="model":
		phone._press(action)
		_expect(last_message.contains("4/4"),"Third brief opens a false positive")
		phone._press(Vector2(254,300))
		_expect(last_message.contains("Regression"),"Running more cases exposes the defect")
	phone.motion = true
	phone.configure([CARD,BUTTON],1)
	phone._press(action)
	_expect(phone.is_processing() and phone._progress==0.,key+" motion starts")
	phone._process(10.)
	_expect(not phone.is_processing() and phone._progress==1.,key+" motion stops")
	phone.free()

func _test_sketch(key: String) -> void:
	var company := Book.Company.new()
	company.setup("Test","",key)
	var book := Book.new()
	book.motion = false
	book.size = Vector2(1280,800)
	root.add_child(book)
	book.open(company)
	book.pad.edit([Fixtures.CARD,Fixtures.BUTTON])
	book.handle("test")
	_expect(book._report.score>=Book.Company.economy.minimum_score,key+" recognizes a playable drawing")
	_expect(book._feedback.text==Phone.demo(key).hint,key+" shows calibrated hint")
	book.prototype._press(Vector2(160,400))
	_expect(book._feedback.text.contains(book.prototype._name_of(book.prototype._cards[0])),key+" responds to the drawn circle")
	var plan := company.launch_plan(book._report.score)
	if plan.get("grant",{}).get("cash",0)>0:
		var visible := false
		for label in book._stage.get_children():
			if label is Label and label.text.contains(" grant"):
				visible = true
		_expect(visible,key+" shows the grant in launch proceeds")
	book.free()

func _test_pack() -> void:
	var custom := Phone.Config.section("ventures").duplicate(true)
	custom.model.demo.title = "Custom studio"
	custom.model.demo.action[0] = "Measure"
	custom.model.demo.accent = "#ffaa88"
	Phone.Config.install({"ventures":custom},{})
	var phone := Book.make_phone("model",false) as Phone
	phone.configure([CARD,BUTTON],1)
	_expect(phone.accessibility_name=="Custom studio preview" and phone._action()=="Measure" and phone._accent==Color("ffaa88"),"Use active customization")
	phone.free()
	Phone.Config.install({},{})

func _test_scenarios() -> void:
	var defaults := Phone.Config.defaults("scenarios")
	_expect(Rules.validate(defaults)=="","Bundled simulation examples pass validation")
	var files := {
		"manifest.json": FileAccess.get_file_as_string("res://custom/manifest.json"),
		"scenarios.json": '{"service":{"limits":[50,100,150],"refunds":[120,72,34]}}',
		"ventures.json": '{"service":{"demo":{"options":["$50","$100","$150"]}}}',
	}
	var parsed := Pack.parse(Pack.Archive.encode(files))
	_expect(not parsed.error and parsed.sections.scenarios.service.limits[1]==100 and parsed.sections.ventures.service.demo.options[1]=="$100","Pair partial scenarios and option captions in a ZIP")
	files["scenarios.json"] = '{"voice":{"pace":[1,0,2]}}'
	_expect(Pack.parse(Pack.Archive.encode(files)).error.contains("scenarios.voice.pace"),"Reject invalid settings at ZIP import")
	for bad in [
		["model","passes",[[[4,8,9]]]],
		["voice","pace",[0,1.,1.2]],
		["voice","seconds",[[1.,2.],[1.,2.],[1.,"2"]]],
		["voice","lines",["Bad\nline","B","C"]],
		["cinema","shoe","#FFF"],
		["cinema","seconds",[3,6,999]],
		["sketch","seats",[1,2,8.5]],
		["service","refunds",[5,0,15]],
		["service","reasons",["A","B"]],
		["replay","delay_ms",[100,200,true]],
		["dex","required_grip",[-1,0,1]],
		["earth","clouds",[0,1,1]],
		["earth","canopy_loss",[[1,1,1],[0,1,1],[0,1,1]]],
		["earth","labels",{}],
	]:
		var invalid := defaults.duplicate(true)
		invalid[bad[0]][bad[1]] = bad[2]
		_expect(Rules.validate(invalid)!="","Reject invalid "+bad[0]+"."+bad[1])
	var custom := defaults.duplicate(true)
	custom.model.passes[0][0][1] = 9
	_expect(Rules.validate(custom)!="","Reject more passes than available tests")
	custom.model.passes[0][0][1] = 5
	custom.model.labels.regression = "Needs work"
	custom.voice.seconds[1][0] = 3.1
	custom.voice.takes[0] = "Tender"
	custom.cinema.seconds[1] = 4
	custom.sketch.requests[0] = 1
	custom.service.refunds[0] = 90
	custom.replay.retry_ms[0] = 4100
	custom.dex.required_grip[0] = 2
	custom.earth.canopy_loss[0][1] = 6
	_expect(Rules.validate(custom)=="","Accept customized simulations")
	Phone.Config.install({"scenarios":custom},{})
	for key in Book.Startups.NEW_IDS:
		var phone := Book.make_phone(key,false) as Phone
		phone.configure([CARD,BUTTON],1)
		phone._press(BUTTON.rect.get_center())
		var result := phone._detail(phone._cards[0])
		match key:
			"model": _expect(result.contains("5/8") and result.contains("Needs work"),"Custom benchmark and feedback")
			"voice": _expect(result.contains("Tender") and is_equal_approx(phone._seconds,3.1),"Custom take timing")
			"cinema": _expect(phone._seconds==4.,"Custom shot duration")
			"sketch": _expect(result.contains("0/1"),"Custom invitations")
			"service": _expect(result.contains("Escalate"),"Custom refund amount")
			"replay": _expect(result.contains("Safe"),"Custom receipt timeout")
			"dex": _expect(result.contains("Slips"),"Custom grip")
			"earth": _expect(result.contains("6 gaps"),"Custom survey")
		phone.free()
	Phone.Config.install({},{})

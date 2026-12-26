extends SceneTree
const Design := preload("res://design.gd")
const Pad := preload("res://sketch_pad.gd")
const Flashcards := preload("res://flashcards.gd")
const Bakery := preload("res://prototype.gd")
const Startups := preload("res://startups.gd")
const Hypothesis := preload("res://hypothesis.gd")
const CARD := [31,37, 293,45, 285,124, 30,131, 33,40]
const BUTTON := [155,344, 192,360, 205,401, 188,432, 156,451, 125,433, 111,399, 123,359, 157,347]
const SLOT := [35,319, 92,320, 290,318]
const SAVE := [186,259, 216,288, 280,244]
const SECOND := [30,152, 289,152, 289,235, 30,235, 33,152]
var errors := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		errors+=1

func _initialize() -> void:
	var first := [CARD,BUTTON]
	var score := Design.evaluate(first,1)
	check(score.score>=90,"A rough first release is accepted")
	check(Design.evaluate(first,1)==score,"Repeated tests give identical results")
	check(Design.same_layout(first,first+[[3,2,4,5]]),"Stray marks cannot unlock a release")
	check(not Design.same_layout(first,first+[SLOT]),"Changing the app counts")
	check(Design.evaluate([CARD],1).score==0,"No order button")
	check(Design.evaluate([[2,2,6,3]],1).score==0,"Stray marks")
	check(Design.evaluate(first,2).score==0,"Pickup time required")
	check(Design.evaluate(first+[SLOT],2).score>=75,"Time slot")
	check(Design.evaluate(first+[SLOT,SAVE],3).score>=75,"Save a favorite")
	check(Design.evaluate(first+[SLOT,SECOND],4).score>=75,"Compare menu items")
	var left := []
	var right := []
	for i in BUTTON.size():
		left.append(BUTTON[i]-(82 if i%2==0 else 0))
		right.append(BUTTON[i]+(82 if i%2==0 else 0))
	check(Design.evaluate([CARD,SECOND,SAVE,left],5).score>=70,"Reachable for a left hand")
	check(Design.evaluate([CARD,SECOND,SAVE,right],5).score==0,"Wrong side")
	check(Design.evaluate([CARD,SECOND,SAVE,SLOT,right],6).score>=70,"Right-handed")
	var overlap := [45,40,100,40,100,110,45,110,45,40]
	check(Design.evaluate([CARD,overlap],1).score==0,"Blocked controls")
	var tiny := [150,400,170,400,170,420,150,420,150,400]
	check(Design.evaluate([CARD,tiny],1).score<score.score,"Missed taps")
	check(Design.evaluate([CARD,tiny],1).taps.any(func(p):return not p.hit),"Misses visible on the map")
	var up := [50,10,100,10,100,60,50,60,50,10]
	check(Design.evaluate([SECOND,up],1).score<score.score,"Flow and thumb reach")
	var corners := [[12,30,232,30],[230,29,230,110],[230,110,12,110],[12,110,12,30]]
	check(Design.evaluate(corners+[BUTTON],1).score>50,"Connected segments")
	var pad := Pad.new()
	pad.edit(first)
	pad.edit([])
	pad.undo()
	check(pad.strokes==first,"Undo clear")
	pad.redo()
	check(pad.strokes.is_empty(),"Redo clear")
	pad.free()
	_test_lessons(left,right)
	_test_ventures(left,right)
	_test_phones()
	_test_suggestions()
	if errors==0:
		print("Gesture recognition, 48 briefs, customer tests, bakery and flashcard controls, and undo passed.")
	quit(1 if errors else 0)

func _test_ventures(left: Array, right: Array) -> void:
	var right_mark := [201,391,226,441,294,349]
	var layouts := [
		[CARD,BUTTON], [CARD,BUTTON,SLOT], [CARD,BUTTON,SLOT,SAVE],
		[CARD,SECOND,BUTTON,SLOT], [CARD,SECOND,right_mark,left], [CARD,SECOND,SLOT,SAVE,right],
	]
	for track in ["ping","rides","inbox","orbit","robots","clips"]:
		var names: Dictionary = Design.brief(1,track).names
		for i in layouts.size():
			var report := Design.evaluate(layouts[i],i+1,track)
			var title := "%s v%d"%[track,i+1]
			check(report.score>=70 and report.score<=100,title+" supports the requested layout")
			check(report==Design.evaluate(layouts[i],i+1,track),title+" repeatable user tests")
			check(report.score==report.group.reduce(func(a,b): return a+b),title+" four audiences")
			check(Design.evaluate([],i+1,track).note.contains(names.card.to_lower()),title+" first hint")
		var taps: int = Design.evaluate(layouts[0],1,track).taps.size()
		check(taps==(75 if track in ["inbox","orbit","clips"] else 50),track+" counts confirmation taps when needed")
		var precise := Design.evaluate(layouts[1],2,track)
		var narrow := Design.evaluate([CARD,BUTTON,[72,319,144,319]],2,track)
		check(narrow.group[1]<precise.group[1] and narrow.note.contains(names.time.to_lower()),track+" selector misses")
		var tiny := Design.evaluate([[30,30,113,30,113,59,30,59,30,30],BUTTON],1,track)
		check(tiny.group[0]==0 and tiny.note==Design.READABILITY_HINT[track],track+" readability matters")
		check(Design.evaluate(layouts[1],3,track).score==0,track+" check mark required")
		check(Design.evaluate(layouts[2],4,track).score==0,track+" compare two choices")
		check(Design.evaluate([CARD,SECOND,SAVE,right],5,track).score==0,track+" left hand required")
		check(Design.evaluate([CARD,SECOND,SAVE,SLOT,left],6,track).score==0,track+" right hand required")
		check(Design.brief(7,track)==Design.brief(4,track),track+" repeat advanced briefs")

func _test_lessons(left: Array, right: Array) -> void:
	var first := [CARD,BUTTON]
	var score := Design.evaluate(first,1,"language")
	check(score.score>=90 and score==Design.evaluate(first,1,"language"),"Repeatable language test")
	check(Design.evaluate(first+[SLOT],2,"language").score==0,"Lesson tabs cannot replace Got it")
	check(Design.evaluate(first+[SAVE],2,"language").score>=75,"Mark a word as learned")
	var lesson := Design.evaluate(first+[SAVE,SLOT],3,"language")
	check(lesson.score>=75,"Pick a lesson")
	var short_bar := [72,319,144,319]
	var missed := Design.evaluate(first+[SAVE,short_bar],3,"language")
	check(missed.group[1]<lesson.group[1],"Narrow lesson tabs cause wrong-topic taps")
	check(missed.taps.any(func(t): return t.at.y>300 and t.at.y<335 and not t.hit),"Tab misses visible")
	check(Design.evaluate(first+[SECOND,SAVE],4,"language").score>=70,"Study partners")
	check(Design.evaluate([CARD,SECOND,SLOT,left],5,"language").score>=70,"Left-handed reader")
	check(Design.evaluate([CARD,SECOND,SLOT,right],5,"language").score==0,"Wrong thumb")
	check(Design.evaluate([CARD,SECOND,SLOT,SAVE,right],6,"language").score>=70,"Final review")
	check(Design.brief(7,"language")==Design.brief(4,"language"),"Advanced briefs repeat")
	for version in range(1,7):
		var note: String = Design.evaluate([],version,"language").note
		check(note.contains("word card"),"Language hint v%d" % version)

func _test_phones() -> void:
	var first := Design.interpret([CARD,BUTTON,SAVE,SLOT])
	var card := Vector2(160,81)
	var button := Vector2(158,399)
	var mark := Vector2(228,266)
	var app := Flashcards.new()
	app.configure(first,3)
	check(app._word(0)[0]=="el sol" and app._action()=="Reveal","Spanish prompt")
	app._press(mark)
	check(app._known()==0,"A hidden answer cannot be marked")
	app._press(button)
	check(app._word(0)[1]=="the sun" and app._action()=="Next","Reveal English")
	app._press(mark)
	app._press(Vector2(170,319))
	check(app._known()==0 and app._word(0)[0]=="la flor","Separate lesson progress")
	app._press(Vector2(68,319))
	check(app._known()==1,"Remember learned words")
	app._press(card)
	app._press(mark)
	check(app._known()==0,"Undo a learned mark")
	app._press(card)
	check(app._action()=="Reveal","Turn a card back over")
	for i in 6:
		app._press(button)
		app._press(mark)
		check(app._known()==i+1,"Learn word %d" % i)
		if i<5:
			app._press(button)
	check(app._action()=="Restart","Lesson complete")
	app._press(button)
	check(app._known()==0 and app._word(0)[0]=="el sol","Restart completed lesson")
	app.configure(Design.interpret([CARD,SECOND,BUTTON]),4)
	app._press(button)
	check(app._action()=="Reveal" and app._selected==0,"Review first card")
	app._press(button)
	check(app._action()=="Next" and app._selected==1,"Review second card")
	app._press(button)
	check(app._word(0)[0]=="la nube","Advance a full pair")
	app.free()
	var bakery := Bakery.new()
	bakery.configure(first,3)
	bakery._press(mark)
	bakery._press(Vector2(175,319))
	bakery._press(button)
	check(bakery._favorites.has(0) and bakery._slot>3 and bakery._confirmed,"Pickup controls still work")
	bakery.free()

func _test_suggestions() -> void:
	var wide := [CARD,BUTTON]
	var short_card := [30,30,290,30,290,75,30,75,30,30]
	for track in Startups.IDS:
		check(Startups.TITLES[track].contains("AI"),track+" offers an AI product")
		var groups := {}
		for pitch in Hypothesis.SEEDS[track]:
			groups[Hypothesis.group(pitch)] = true
		check(groups.size()==4,track+" brainstorm reaches all four audiences")
		var compact := Design.evaluate([short_card,BUTTON],1,track)
		check(compact.group[3]<Design.evaluate(wide,1,track).group[3],track+" leave room to review suggestions")
	var bakery := Bakery.new()
	bakery.configure(Design.interpret(wide+[SLOT]),2)
	var rush := bakery._wait_minutes(0,bakery._slot)
	bakery._press(Vector2(160,80))
	var quiet := bakery._slot
	check(quiet==bakery._quiet_slot(0) and bakery._wait_minutes(0,quiet)<rush,"Accept a quieter pickup")
	for i in 3:
		bakery._press(Vector2(158,399))
	check(bakery._quiet_slot(0)!=quiet,"Forecast updates with new orders")
	bakery._press(Vector2(40,319))
	check(bakery._slot==0,"Manual pickup overrides the forecast")
	bakery.free()
	var tutor := Flashcards.new()
	tutor.configure(Design.interpret(wide+[SAVE]),2)
	var original := tutor._word(0)
	var button := Vector2(158,399)
	tutor._press(button)
	tutor._press(Vector2(160,80))
	check(tutor._clue().contains("Try again"),"Tutor provides a clue when the word is flipped back")
	tutor._press(button)
	tutor._press(button)
	check(tutor._word(0)!=original,"Space practice across words")
	tutor._press(button)
	tutor._press(button)
	check(tutor._word(0)==original,"Prioritize a troublesome word over a new one")
	tutor._press(button)
	tutor._press(Vector2(228,266))
	for i in 6:
		tutor._press(button)
		check(tutor._word(0)!=original,"Mastered words leave the practice queue")
		tutor._press(button)
	tutor.free()

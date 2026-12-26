extends SceneTree
const Design := preload("res://design.gd")
const Pad := preload("res://sketch_pad.gd")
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
	if errors==0:
		print("Gesture recognition, customer tests, six briefs and undo passed.")
	quit(1 if errors else 0)

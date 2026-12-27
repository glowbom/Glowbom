extends SceneTree
## Camera feeds are isolated from the founder's active city and move with
## the saved event clock. Calls share portraits and avatars with hiring.
const Call := preload("res://all_hands.gd")
const Config := preload("res://custom_config.gd")
const Locations := preload("res://locations.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _guest(look: int, city: String) -> Dictionary:
	return {"name":["Mara Chen","Nikos Petrou","Luana Vieira","Zoe Lee"][look],
		"city":city,"place":Locations.title(city),"role":"Engineer","look":look,"portrait":""}

func _run() -> void:
	Locations.select("drama")
	var data := {"founder":"Alex","company":"Sunset","title":"Global all-hands",
		"guests":[_guest(0,"sf"),_guest(3,"sf"),_guest(1,"drama"),_guest(2,"brazil"),_guest(3,"tokyo")],
		"lines":Config.section("office").gatherings.allhands.lines.care}
	var input := data.duplicate(true)
	for screen in [Vector2(750,375),Vector2(340,320),Vector2(330,175)]:
		var call := Call.new()
		call.size = screen
		root.add_child(call)
		call.open(data)
		_check(call._speakers.size()==3 and call._actors.size()==3,"One representative from each of the first three cities")
		for i in 3:
			var peer := call._speakers[i]
			_check(peer.city==Locations.IDS[i],"Put each location on camera before repeats")
			_check(Rect2(Vector2.ZERO,screen).encloses(call._edges[i].get_rect()),"Keep tile in frame "+str(screen))
			call.seek((i+.5)/3.)
			_check(call._meters[i].visible and call._meters.filter(func(m): return m.visible).size()==1,"One active speaker")
			_check(call._who.text.contains(peer.name) and call._caption.text==data.lines[i],"Subtitle follows speaker")
			_check(call._caption.get_rect().end.y<=screen.y,"Keep subtitles inside the call")
			if call._portrait:
				_check(call._portrait.texture==Call.Portraits.texture(peer),"Show the speaker's hiring photo")
			var pose := call._actors[i]._head.transform
			call.seek((i+.5)/3.)
			_check(pose==call._actors[i]._head.transform,"Pause freezes speech and poses")
		call.seek(0.)
		_check(call._turn==0 and call._meters[0].visible,"Scrub back to the start")
		call.free()
	_check(data==input and Locations.current()=="drama","Leave the campaign and its city untouched")
	var office := Config.defaults("office").duplicate(true)
	office.staff[0].model = "models/cat.json"
	Config.install({"office":office},{})
	var reduced := Call.new()
	reduced.motion = false
	reduced.size = Vector2(630,380)
	root.add_child(reduced)
	data.guests = [_guest(0,"sf"),_guest(1,"drama")]
	reduced.open(data)
	_check(reduced._actors[0]._avatar and not reduced._lips[0],"Use the custom character and its own face")
	var head := reduced._actors[0]._head.transform
	reduced.seek(.2)
	_check(head==reduced._actors[0]._head.transform,"Still portrait during reduced motion")
	reduced.seek(1.)
	_check(reduced._meters[0].visible and reduced._caption.text==data.lines[2],"Two offices alternate across three lines")
	reduced.free()
	Config.reset()
	Locations.select("")
	if not failures:
		print("Passed multi-office video, portraits, custom rigs, captions, seeking, reduced motion and compact layouts.")
	quit(int(failures>0))

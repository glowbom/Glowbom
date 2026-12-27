extends SceneTree
## Camera framing, world replacement and reduced-motion behavior without a GPU.
const Space := preload("res://work_space.gd")
const TEAM := [
	{"id":2,"name":"Nia","role":"Designer"},{"id":0,"name":"Mara","role":"Engineer"},
	{"id":1,"name":"Theo","role":"Sales"},{"id":3,"name":"Eli","role":"Consulting"}
]
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		printerr("FAIL ",reason)
		errors += 1

func _run() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	root.add_child(view)
	var floor := Space.new()
	floor.motion = false
	view.add_child(floor)
	floor.configure("shared","Coworking Space",[],"work",-1,"Alex")
	_check(not floor.is_processing() and not floor._team,"Book the first desk without hiring")
	floor.set_hour(12.)
	var peak := floor._room.sun.light_energy
	floor.set_hour(21.)
	_check(floor._room.sun.light_energy<peak,"The office follows the clock")
	for count in [1,2,4]:
		floor.configure("private","Studio",TEAM.slice(0,count),"work",-1,"Alex")
		_check(floor._team.size()==count and not floor._feed,"Place each hire at one desk")
		for size in [Vector2i(1440,900),Vector2i(390,844),Vector2i(648,720),Vector2i(390,256)]:
			view.size = size
			for person in floor._team:
				var screen := floor.camera.unproject_position(person.meeting_head())
				_check(Rect2(Vector2.ZERO,Vector2(size)).has_point(screen),"Frame every hire at "+str(size))
		var first := floor.camera.transform
		floor.orbit(Vector2(33,22))
		floor.zoom(-.2)
		_check(floor.camera.transform!=first,"Drag and zoom the floor")
		floor.reset()
		_check(floor.camera.transform.is_equal_approx(first),"Reset the same shot")
		floor.next_camera()
		_check(floor.camera.transform!=first,"Alternate office camera")
	floor.configure("private","Studio",TEAM,"meeting",2,"Alex")
	var speaker := floor._team[2]
	_check(speaker.meeting_head().y>1.75 and floor._team[0].meeting_head().y<1.7,"Only the invitee gets up")
	var start := speaker._head.rotation
	floor.motion = true
	floor._process(.09)
	_check(start!=speaker._head.rotation,"Meeting gestures advance")
	floor.configure("home","",TEAM,"work",-1,"Alex")
	_check(floor._feed.own_world_3d and floor._team.size()==4,"Remote staff appear on a video wall")
	floor.motion = false
	_check(floor._feed.render_target_update_mode==SubViewport.UPDATE_ONCE,"Freeze video for reduced motion")
	var old_feed := floor._feed
	floor.configure("home","",TEAM,"call",1,"Alex")
	_check(not is_instance_valid(old_feed) and floor._team.size()==1,"Replace the video wall with one caller")
	_check(floor._team[0].name=="Human0","Select by roster position even after hiring out of order")
	view.free()
	print("Human workplace camera and meetings · ",errors," failures")
	quit(int(errors>0))

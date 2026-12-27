extends SceneTree
## Exercise the ZIP boundary as well as the assembled human office.
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const Config := preload("res://custom_config.gd")
const Company := preload("res://company.gd")
const Stage := preload("res://workplace_stage.gd")
const Rules := preload("res://office_rules.gd")
const CUSTOM := "models/pedestal.json"
const PEDESTAL := {"parts":[{"shape":"box","position":[0,.42,0],"size":[.52,.84,.52],"color":"#CD7459"}]}
var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _initialize() -> void:
	call_deferred("_run")

func _zip(office: Dictionary) -> PackedByteArray:
	var staff: Array = Config.defaults("workplace").candidates.duplicate(true)
	var hire: Dictionary = staff[0].duplicate(true)
	hire.name = "Mila"
	hire.look = 3
	staff.append(hire)
	var topics: Array = Config.defaults("programs").topics.duplicate(true)
	topics[0].mentor = {"id":3,"name":"Meet Kai","role":"Coach"}
	var schedule := {"work_start":9,"work_end":18,"lunch_start":14,"lunch_minutes":45}
	return Archive.encode({
		"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json"),
		"office.json":JSON.stringify(office).to_utf8_buffer(),
		"workplace.json":JSON.stringify({"candidates":staff}).to_utf8_buffer(),
		"programs.json":JSON.stringify({"topics":topics}).to_utf8_buffer(),
		"gameplay.json":JSON.stringify({"schedule":schedule}).to_utf8_buffer(),
		CUSTOM:JSON.stringify(PEDESTAL).to_utf8_buffer()
	})

func _example() -> Dictionary:
	var office := Config.defaults("office").duplicate(true)
	office.staff[3].model = "models/woman_bob.json"
	office.mentors[3].model = "models/cat.json"
	office.cameras.work.angles = [0,25]
	office.cameras.work.zoom = 1.2
	var room: Dictionary = office.shared
	room.desks[1][0] = [-1.8,.4,-55]
	room.table = [.25,4.8]
	room.team_stop = [.3,2.65]
	room.meeting = [.36,2.64]
	room.models.office_desk = "models/office_desk.json"
	room.models.office_chair = "models/office_chair.json"
	room.models.office_plant = "none"
	room.objects = [{"model":CUSTOM,"position":[-2.8,0,4.6],"rotation":[0,25,0]}]
	room.lighting.sun = "#BFE3FF"
	room.lighting.lights = [{"position":[-2.8,1.3,4.6],"energy":1.3,"color":"#FFA755","range":2.6}]
	room.sign = [.2,2.5,-4.41]
	room.sign_color = "#FFCC99"
	return office

func _run() -> void:
	var pack := Pack.new()
	var issue := pack.preview(_zip(_example()))
	_check(not issue,"Preview edited workplace "+issue)
	if not issue:
		pack.accept()
		var copy := pack.editable()
		var files: Dictionary = Archive.decode(copy).files
		for file in [CUSTOM,"office.json","OFFICE.txt","models/office_desk.json","models/cat.json"]:
			_check(files.has(file),"Re-export "+file)
		var parsed := Pack.parse(copy)
		_check(not parsed.error and parsed.sections.office==pack.active.sections.office,"Preserve office edits")
		_test_space()
		var first := Config.section("office")
		_check(not pack.preview(_zip({"private":{"show_sign":false}})),"Partial office")
		_check(not Config.section("office").private.show_sign and not Config.section("office").shared.objects,
			"Partial patches start at defaults")
		pack.discard()
		_check(Config.section("office")==first,"Restore complete office after preview")
		Config.reset()
	_reject_bad_edits()
	if not failures:
		print("Passed imported office, avatars, desk layouts, lights, cameras, walking, schedule, rejection and re-export.")
	quit(int(failures>0))

func _test_space() -> void:
	var sim := Company.new()
	sim.setup("Alex","Studio")
	sim.setup_work("office")
	sim.cash = 20000
	_check(sim.work_action("hire_4"),"Hire a candidate outside the initial four")
	var stage := Stage.new()
	root.add_child(stage)
	sim.clock.elapsed = 90.
	stage.present(sim,"",Rect2(),false,false)
	_check(stage.destination!=null and sim.journey().key=="commute","Later office hours move the commute too")
	sim.clock.elapsed = 120.
	stage.present(sim,"",Rect2(),false,false)
	var room := stage.room
	if not room or room._team.size()!=1:
		_check(false,"Show the extra candidate")
		stage.free()
		return
	var person := room._team[0]
	_check(person.name=="Human4" and person._avatar!=null,"Use look 3 for hire 4")
	_check(room._founder.position.is_equal_approx(Vector3(-1.8,0,.4)),"Edited seated position")
	_check(room._founder._seat.has_node("office_chair_root") and person._chair.name=="office_chair_root","Matching chairs")
	_check(room._room.find_child("office_desk_root",true,false)!=null,"Replacement desks")
	_check(room._room.has_node("pedestal_root"),"Custom object")
	_check(room._room.find_children("*","OmniLight3D",false,false).any(
		func(lamp): return is_equal_approx(lamp.omni_range,2.6)),"Accent light")
	_check(room._room.find_children("*","Label3D",false,false).any(
		func(sign): return sign.position.x>.19 and sign.modulate.is_equal_approx(Color("FFCC99"))),"Brand sign")
	room.set_hour(12.)
	_check(room._room.sun.light_color.is_equal_approx(Color("BFE3FF")),"Daylight tint")
	_check(is_equal_approx(room.camera.rotation.x,deg_to_rad(-25.)),"New default camera")
	var visit := room.start_walk(1)
	_check(visit.stops.team.is_equal_approx(Vector3(.3,0,2.65)),"New team stop")
	_check(visit.stops.lunch.is_equal_approx(Vector3(-1.49,0,5.)),"Shift the lunch exit with the table")
	_check(not visit.map.can_stand(Vector3(-2.8,0,4.6)),"Imported pedestal blocks movement")
	_check(sim.work_action("meet_4"),"Start a meeting with hire 4")
	stage.present(sim,"",Rect2(),false,false)
	_check(stage.room._focus==0 and stage.room._team[0].meeting_head().x>.8,"Meeting follows hire and midpoint")
	_check(sim.finish_task(),"Finish the meeting")
	sim.clock.elapsed = 435.
	stage.present(sim,"",Rect2(),false,false)
	_check(stage.room._mode=="lunch" and stage.room._team[0].meeting_head().z>4.,"Move to the table at 14:15")
	_check(is_equal_approx(stage.room._break_phase(),1./3.),"New 45-minute lunch drives motion")
	sim.clock.elapsed = 465.
	stage.present(sim,"",Rect2(),false,false)
	_check(stage.room._mode=="work","Return to work after 45 minutes")
	sim.clock.elapsed = 660.
	stage.present(sim,"",Rect2(),false,false)
	_check(stage.destination!=null and sim.journey().key=="to_gym","Leave for the gym at 18:00")
	sim = Company.new()
	sim.setup("Alex","Studio")
	_check(sim.assign(0,"contract") and sim.program_action("apply_3") and sim.rest()
		and sim.program_action("accept") and sim.program_action("mentor_0"),"Join an edited mentor session")
	stage.present(sim,"",Rect2(),false,false)
	var mentor := stage.room._team[0]
	_check(mentor.name=="Mentor3" and mentor._avatar!=null,"Visiting mentor uses separate look")
	_check(stage.room._feed.find_children("*","Label3D",true,false).any(
		func(label): return label.text=="Meet Kai"),"Mentor name from topics")
	stage.free()

func _reject_bad_edits() -> void:
	for patch in [
		{"private":{"models":{"office_desk":"res://other.tscn"}}},
		{"shared":{"models":{"table":"models/cat.json"}}},
		{"private":{"lighting":{"lights":[{"color":"bad"}]}}},
		{"private":{"desks":[["bad"]]}},
		{"shared":{"objects":[{"position":[0,0,0],"model":CUSTOM}]}},
		{"shared":{"objects":[{"position":[0,0,0],"model":"models/missing.json"}]}},
		{"shared":{"team_stop":[0,4.91]}},
		{"shared":{"wander":[[0,2],[2,12]]}},
		{"shared":{"sign":[0,1]}},
		{"staff":[null,null,null,null]},
		{"cameras":{"walk":{"zoom":.1}}}
	]:
		var result := Pack.parse(_zip(patch))
		_check(result.error.begins_with("office."),"Reject invalid office "+str(patch)+" "+result.error)
	var office := Config.defaults("office").duplicate(true)
	office.mentors[1].model = "models/office_chair.json"
	_check(Rules.validate(office).contains("head and body"),"Reject a chair as a mentor")
	office = Config.defaults("office").duplicate(true)
	office.staff[0].rig = 5.5
	_check(Rules.validate(office).contains("integer"),"Reject a fractional rig index")
	office = Config.defaults("office").duplicate(true)
	office.private.desks[2][2] = office.private.desks[2][1]
	_check(Rules.validate(office).contains("too close"),"Reject overlapping seats")

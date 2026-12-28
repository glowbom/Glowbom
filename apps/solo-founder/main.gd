extends Node
## Keep menus separate from campaign state. Pending stories and endings are
## reconstructed from the save, so neither can be skipped by reloading.
const ACTIONS := ["build","pitch","scale","work"]
const CAMERAS := ["office","desk","bay","founder"]
const PREVIEW_SHOTS := ["office","desk","bay","agents","agents","agents","founder","lunch","exercise","sleep"]
const WalkView := preload("res://walk_view.gd")
var _walk_view: WalkView
var _seated_phase := -1
var _release_direction := false
const MotionPreview := preload("res://motion_preview.gd")
var _player: MotionPreview
const Studio := preload("res://studio.gd")
const Config := preload("res://custom_config.gd")
const CustomView := preload("res://custom_view.gd")
const InterfaceLayout := preload("res://ui_layout.gd")
const Dock := preload("res://studio_dock.gd")
const InterfacePreview := preload("res://ui_preview.gd")
var _ui_page := 0
var _ui_phone := false
const Locations := preload("res://locations.gd")
const CareerView := preload("res://career_view.gd")
const ProgramView := preload("res://program_view.gd")
const AcceptancePhoto := preload("res://acceptance_photo.gd")
var _goal_parent := ""
var _story_parent := ""
const PROGRAM_DEADLINE := ProgramView.DEADLINE
var _program_from := ""
var _program_detail := -1
var _photo_from := ""
var _photo_index := 0
const WorkplaceView := preload("res://workplace_view.gd")
const WorkplaceStage := preload("res://workplace_stage.gd")
var workplace := WorkplaceStage.new()
var _people_tab := "team"
var _world_city := ""
const WorldView := preload("res://world_view.gd")
const Flight := preload("res://flight_view.gd")
const LogoEditor := preload("res://hq_logo.gd")
const Campaign := preload("res://campaign_view.gd")
const Encounter := preload("res://encounter_view.gd")
var _campaign: Campaign
var _encounter: Encounter
var _flight: Flight
var _logo_editor: LogoEditor
var _metrics_from := ""
var _metric := 0
var _policy := "remote"
var _transport := "tram"
var _place := ""
var _preview_place := ""
var _locations_from := ""
var _reviewed := false
var _career_tab := "company"
var _return_to_offer := false
var _next_venture := false
var packs := preload("res://custom_pack.gd").new()
var pack_io := preload("res://pack_io.gd").new()
var _notice := ""
var _problem := false
var _pack_camera := 0
var _question := 0
var studio: Studio
var sim := preload("res://company.gd").new()
var store := preload("res://saves.gd").new()
var ui := preload("res://ui.gd").new()
var effects := AudioStreamPlayer.new()
var narrator := AudioStreamPlayer.new()
var narration := true
var sound := true
var motion := true
var saved := true
var slots := []
var current := ""
var panel := ""
var previous := ""
var action := ""
var camera_index := 0
var _hud_hidden := false
var _press := Vector2.ZERO
var _dragging := false
var _moved := false
const Team := preload("res://team.gd")
const Sketchbook := preload("res://sketchbook.gd")
var book: Sketchbook
const Startups := preload("res://startups.gd")
const Opening := preload("res://opening.gd")
var _opening: Opening
const Brainstorm := preload("res://brainstorm.gd")
var _board: Brainstorm
var _requested := {}
var _track: String = Startups.NEW_IDS[0]
var _names := ["Alex",Startups.DEFAULTS[_track]]
var _ideas := Startups.PITCHES.duplicate()
var _intro_step := 0
var _boom := false
var _repeat := false
var _background := false
var _last_meeting := {}
var _show_meeting := false
var _monitor_meeting := false
var seat := 0
var acquired := 0

func _rebuild() -> void:
	if workplace.is_inside_tree():
		workplace.close()
	if is_instance_valid(studio):
		studio.free()
	Locations.select(_preview_place if panel=="locations" else ("" if panel=="pack_preview" else _place))
	studio = Studio.new()
	studio.name = "Studio"
	add_child(studio)

func _ready() -> void:
	add_child(pack_io)
	if store.file_path != "user://companies.json":
		pack_io.path = store.file_path+".zip"
	pack_io.received.connect(_import_pack)
	pack_io.exported.connect(func(ok: bool):
		if panel == "customize":
			_problem = not ok
			_notice = "ZIP saved." if ok else "Couldn’t save the ZIP. Try a different folder."
			redraw())
	Config.reset()
	var archive := pack_io.saved_pack()
	if not archive.is_empty():
		_notice = packs.preview(archive)
		_problem = not _notice.is_empty()
		if not _problem:
			packs.accept()
	_rebuild()
	var hud := CanvasLayer.new()
	hud.layer = 2
	add_child(hud)
	hud.add_child(workplace)
	hud.add_child(ui)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.command.connect(_command)
	get_viewport().size_changed.connect(redraw)
	add_child(narrator)
	add_child(effects)
	effects.stream = _click()
	slots = store.read_saves()
	redraw()
	pack_io.connect_portal(_portal_pack)

# A damped plastic key tap, generated locally once.
func _click() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	data.resize(2000)
	var rng := RandomNumberGenerator.new()
	rng.seed = 257
	for i in 1000:
		var t := float(i)/22050.
		var sample := (rng.randf_range(-1.,1.)*exp(-225.*t)+.57*sin(t*2790.)*exp(-130.*t))
		data.encode_s16(i*2,int(sample*4600.))
	stream.data = data
	return stream

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_background = true
		if current and _free_camera():
			_save()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_background = false

func _sync_clock() -> void:
	var c := sim.clock
	if workplace.visible:
		workplace.sync(sim)
	if c.phase!=_seated_phase:
		_seated_phase = -1
	var stop := sim.journey()
	if stop.get("key")=="wake" and not studio.outing:
		studio.set_day(c.hour,"depart",stop.progress)
	elif c.phase==5 and c.elapsed<c.STARTS[5]+minf(30.,(c.BEDTIME-c.STARTS[5])*.5) and sim.workforce.office_day(sim.week) and not studio.outing and _seated_phase<0:
		studio.set_day(c.hour,"homecoming",(c.elapsed-c.STARTS[5])/minf(30.,(c.BEDTIME-c.STARTS[5])*.5))
	elif sim.task.get("id")=="activity" and not studio.outing:
		var animation: String = sim.task.activity.get("animation","work")
		var progress := clampf(inverse_lerp(sim.task.start,sim.task_end(),c.elapsed),0.,1.)
		studio.set_day(c.hour,animation,progress)
	else:
		studio.set_day(c.hour,"desk" if studio.outing or _seated_phase>=0 else c.activity,c.progress)
	if studio.outing and is_instance_valid(_walk_view):
		_sync_walk()
	if ui.day_hud:
		ui.day_hud.sync()
	if ui.call_view and stop.get("key")=="allhands":
		ui.call_view.seek(stop.progress)
	if ui.night:
		ui.night.sync(c.progress,motion)

func _sync_walk() -> void:
	var c := sim.clock
	var visit := studio.outing
	var minute := floori(c.hour*60.)
	var status := "Paused" if c.paused else visit.status()
	if c.elapsed==c.BEDTIME and not status:
		status = "Bedtime · Return to desk"
	_walk_view.set_wandering(visit.wandering)
	_walk_view.sync("%02d:%02d"%[floori(minute/60.),minute%60],visit.prompt(c.elapsed==c.BEDTIME),status)

func _exit_walk(next := "") -> void:
	studio.finish_walk()
	_seated_phase = sim.clock.phase
	_save()
	redraw()
	if next and (not sim.task or next in ["agents","people"]):
		_command(next)

func _walk_input() -> Vector3:
	var right := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var left := Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var down := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var up := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var input := Vector2(int(right)-int(left),int(down)-int(up))
	if input.is_zero_approx():
		_release_direction = false
	if _release_direction:
		return Vector3.ZERO
	return workplace.direction(input) if workplace.visible else studio.walk_direction(input)

func _walk_command(id: String) -> void:
	var visit := studio.outing
	# An explicit destination takes priority over a movement key still held.
	if id!="reset":
		_release_direction = true
	match id:
		"leave_walk":
			if sim.clock.paused or not visit.map.can_stand(visit.stops.desk) or visit.blocked:
				_exit_walk()
				return
			visit.go("desk")
		"wander":
			visit.toggle_wander()
		"reset":
			if workplace.visible:
				_location_camera(true)
			else:
				studio.reset()
		"interact":
			var place := visit.nearby()
			if visit.prompt(sim.clock.elapsed==sim.clock.BEDTIME):
				visit.go(place)
		_ when id.begins_with("go_"):
			visit.go(id.trim_prefix("go_"))
	_sync_walk()

func _finish_task() -> void:
	var publishing: bool = sim.task.id == "build"
	var flying_home: bool = sim.task.get("event",{}).get("kind")=="hawaii"
	var before := sim.customers
	if not sim.finish_task():
		return
	if flying_home:
		_fly("hawaii",sim.offices.city)
	if publishing and sim.status=="playing":
		acquired = sim.customers-before
		panel = "release"

func _morning() -> void:
	if not sim.rest():
		return
	_save()
	redraw()
	if motion:
		ui.sunrise()

func _process(delta: float) -> void:
	if _encounter:
		if not _background and _encounter.advance(delta):
			_end_encounter()
		return
	if _campaign:
		return
	if _flight:
		if not _background and _flight.advance(delta):
			_land()
		return
	if not current or _background or not _free_camera():
		return
	var c := sim.clock
	if studio.outing and not c.paused:
		studio.outing.step(minf(delta,.15),_walk_input())
		if studio.outing.finished:
			_exit_walk(studio.outing.after)
			return
		if c.elapsed==c.BEDTIME:
			if studio.outing.action=="bed" and not studio.outing.wandering:
				_exit_walk("skip_time")
				return
			_sync_walk()
	if c.paused or c.elapsed == c.BEDTIME:
		return
	var phase := c.phase
	var leg := sim.journey()
	var hours := c.hours_left()
	var interval := 15. if sim.task else 60.
	var last_save := floori(c.elapsed/interval)
	var new_day := c.tick(minf(delta,.25))
	# Even a slow frame at fast speed should show each trip. Explicit skips
	# and finishing a task may still jump straight to their destination.
	if leg:
		c.elapsed = minf(c.elapsed,leg.end)
	elif phase in [1,3] and sim.workforce.office_day(sim.week):
		c.elapsed = minf(c.elapsed,c.STARTS[phase+1])
	var changed_stop: bool = leg.get("key","")!=sim.journey().get("key","")
	if studio.outing and (changed_stop or (phase!=c.phase and c.phase in [1,4] and sim.workforce.office_day(sim.week))):
		studio.finish_walk()
	if new_day:
		_morning()
	elif sim.task and c.elapsed >= sim.task_end():
		_finish_task()
		_save()
		redraw()
	elif changed_stop or c.phase != phase or (not sim.task and hours != c.hours_left() and hours<=8):
		_save()
		if studio.outing and c.elapsed!=c.BEDTIME:
			_sync_clock()
		else:
			redraw()
	else:
		_sync_clock()
		if floori(c.elapsed/interval) != last_save:
			_save()

func redraw() -> void:
	# Let release results and customer decisions run before returning to the
	# buyer. At 22:00 the offer still comes before the end-of-day review.
	if _return_to_offer:
		if not current or sim.status!="playing" or sim.task or panel not in ["","release"]:
			_return_to_offer = false
		elif _free_camera():
			_return_to_offer = false
			if sim.career_info().can_sell:
				panel = "career"
				_career_tab = "company"
	if current and sim.status=="sold" and not panel:
		panel = "career"
		_career_tab = "company"
	# Admission and Demo Day wait for the active screen, launch and any
	# customer decisions. Never interrupt a task or accept terms here.
	if current and _free_camera() and not sim.task and sim.accelerator.notice(sim):
		_program_from = ""
		_program_detail = -1
		panel = "programs"
	# A launch or customer decision at 22:00 goes first. Offer the review
	# once the player is free, and let them dismiss it to check other menus.
	if not current or sim.clock.elapsed!=sim.clock.BEDTIME:
		_reviewed = false
	elif not _reviewed and not sim.task and _free_camera():
		_reviewed = true
		panel = "bedtime"
	if not current or not _free_camera():
		_hud_hidden = false
		if studio.outing:
			studio.finish_walk()
	if not current:
		_seated_phase = -1
	_dragging = false
	ui.resize_to(get_viewport().get_visible_rect().size)
	if is_instance_valid(book) and panel in ["build","live"]:
		book.size = ui.size
		book.motion = motion
		book.layout()
		return
	book = null
	if is_instance_valid(_board) and panel=="ideas":
		_board.size = ui.size
		_board.layout()
		return
	_board = null
	if is_instance_valid(_opening) and _opening.founder_field:
		_names = [_opening.founder_field.text,_opening.company_field.text]
	_opening = null
	_walk_view = null
	ui.clear_view()
	var shot: String = "title"
	if current:
		shot = CAMERAS[camera_index]
		if panel=="build":
			shot = "paper"
		elif panel=="live":
			shot = "pitch"
		elif panel=="release":
			shot = "build"
		elif sim.status != "playing":
			shot = "won" if sim.status=="sold" else sim.status
		elif sim.dilemma():
			shot = "story"
		elif action:
			shot = "desk" if action in ["pitch","scale"] else action
	var preview_office: bool = panel=="pack_look" and PREVIEW_SHOTS[_pack_camera]=="agents"
	if panel=="locations":
		shot = "city"
	elif panel=="pack_ui":
		shot = "title" if InterfacePreview.PAGES[_ui_page]=="title" else "office"
	elif panel=="pack_motion":
		shot = "office"
	elif panel=="pack_preview":
		shot = "model_preview" if Config.section("scene").models.founder else "title"
	elif panel=="questions":
		shot = "title"
	elif panel=="pack_look":
		shot = "office" if preview_office or PREVIEW_SHOTS[_pack_camera] in ["lunch","exercise","sleep"] else PREVIEW_SHOTS[_pack_camera]
	studio.focus(shot,sim,motion)
	var album := sim.accelerator.album
	studio.desk.souvenir(album[0] if current and album else {})
	if preview_office:
		var group := _pack_camera-3
		studio.show_agents(true,sim.jobs,Team.MEMBERS[group][0])
		studio.agents.frame(ui.size,70,90)
	else:
		studio.show_agents(panel=="agents",sim.jobs,seat)
	if panel=="pack_look" and PREVIEW_SHOTS[_pack_camera] in ["lunch","exercise","sleep"]:
		var part: String = PREVIEW_SHOTS[_pack_camera]
		var pose: Array = {"lunch":[12.5,.42],"exercise":[17.5,.5],"sleep":[22.5,.9]}[part]
		studio.set_day(pose[0],part,pose[1],true)
	elif current and panel not in ["pack_preview","pack_look","pack_motion","pack_ui","locations"]:
		_sync_clock()
	else:
		studio.set_day(18.4,"desk",0.0)
	match panel:
		"programs":
			if _program_detail==-1 and sim.accelerator.acknowledge(sim):
				_save()
			var view := ProgramView.new()
			view.size = ui.size
			ui.add_child(view)
			view.command.connect(_command)
			view.open(sim,_program_detail,motion)
		"photo":
			var view := AcceptancePhoto.new()
			view.size = ui.size
			ui.add_child(view)
			view.command.connect(_command)
			view.open(album,_photo_index,motion,_photo_index==0 and sim.appearances.reason(sim,"acceptance").is_empty())
		"people":
			if _world_open():
				var view := WorldView.new()
				view.size = ui.size
				ui.add_child(view)
				view.command.connect(_command)
				view.open(sim,_world_city,_people_tab)
			else:
				var view := WorkplaceView.new()
				view.size = ui.size
				ui.add_child(view)
				view.command.connect(_command)
				view.open(sim,_people_tab)
		"policy": ui.work_policy(_policy,_transport)
		"pack_ui":
			var view := InterfacePreview.new()
			view.size = ui.size
			ui.add_child(view)
			view.command.connect(_command)
			view.open(_ui_page,_ui_phone)
		"locations":
			ui.locations(_preview_place,not packs.active.is_empty(),studio.room.meal_name)
		"career":
			var view := CareerView.new()
			view.size = ui.size
			ui.add_child(view)
			view.command.connect(_command)
			view.open(sim,_career_tab,motion)
		"pack_motion":
			_player = MotionPreview.new()
			_player.size = ui.size
			ui.add_child(_player)
			_player.open(studio,sim.jobs,seat)
			_player.command.connect(func(id: String):
				if id in ["back","zoom_in","zoom_out"]:
					_command(id))
		"customize","pack_preview","pack_look","questions":
			var view := CustomView.new()
			view.size = ui.size
			ui.add_child(view)
			view.command.connect(_command)
			match panel:
				"customize": view.customize(packs.active,_notice,_problem)
				"pack_preview": view.preview(packs.candidate,packs.can_combine())
				"pack_look": view.look(_pack_camera,studio.feed.get_texture())
				"questions": view.interview(_question)
		"agents":
			var view := preload("res://team_view.gd").new()
			view.size = ui.size
			ui.add_child(view)
			view.command.connect(_command)
			view.open(sim,studio.agents,studio.feed.get_texture(),seat)
			if _show_meeting:
				studio.agents.meet(sim.meeting.pair)
				_show_meeting = false
				_monitor_meeting = false
		"release": ui.release(sim,acquired,motion)
		"build","live":
			book = Sketchbook.new()
			book.size = ui.size
			book.motion = motion
			ui.add_child(book)
			book.open(sim,panel=="live")
			book.ink_changed.connect(_save)
			book.command.connect(func(id: String):
				if id in ["back","publish"]:
					_command(id))
		"requests":
			var view := preload("res://requests_view.gd").new()
			view.size = ui.size
			ui.add_child(view)
			view.command.connect(_command)
			view.open(sim,previous=="new" and not _next_venture)
		"ideas":
			_board = Brainstorm.new()
			_board.size = ui.size
			ui.add_child(_board)
			if previous=="new":
				_board.open(_track,_ideas,null,_requested)
			else:
				_board.open(sim.track,sim.ideas,sim,_requested)
			_requested = {}
			_board.command.connect(func(id: String):
				if id in ["accept_idea","back"]:
					_command(id))
		"new","intro":
			_opening = Opening.new()
			_opening.size = ui.size
			ui.add_child(_opening)
			_opening.command.connect(_command)
			if panel=="new":
				_opening.choose(_names,_track,_ideas,_boom,_repeat,_next_venture,_policy)
			else:
				_opening.prologue(sim.founder,sim.name,sim.track,_intro_step,motion,sim.funding.repeat_founder,sound and narration)
		"profile": ui.profile(_boom,_repeat,_next_venture)
		"metrics":
			var view := preload("res://product_view.gd").new()
			view.size = ui.size
			ui.add_child(view)
			view.command.connect(_command)
			view.open(sim,_metric)
		"investors": ui.investors(sim)
		"bedtime": ui.bedtime(sim)
		"continue": ui.select_save(slots)
		"activities": ui.activities(sim)
		_ when panel in Dock.MENUS: Dock.menu(ui,sim,panel,saved,motion)
		"pause": ui.pause_menu(sim,saved)
		"settings": ui.settings(sound,motion)
		"guide": ui.how_to()
		"log": ui.logbook(sim)
		_:
			if not current:
				ui.title(not slots.is_empty(),sound)
			elif sim.status != "playing":
				ui.ending(sim)
			elif sim.dilemma():
				ui.story(sim)
			elif action:
				ui.preview(sim,action)
			else:
				if studio.outing:
					_walk_view = WalkView.new()
					_walk_view.size = ui.size
					ui.add_child(_walk_view)
					_walk_view.command.connect(_command)
					_walk_view.open(sim.founder,workplace.visible)
					_sync_walk()
				elif sim.clock.elapsed > sim.clock.BEDTIME:
					ui.overnight(sim,motion)
				elif not _hud_hidden:
					ui.office(sim,saved,studio.room.meal_name,motion)
				elif sim.task.get("event",{}).get("kind")=="allhands":
					ui.video_wall(sim,motion,Rect2(Vector2.ZERO,ui.size).grow(-12))
				if _monitor_meeting:
					_monitor_meeting = false
					studio.agents.meet(sim.meeting.pair)
	# The two editors re-layout themselves on input. Pack management always
	# uses the original controls, even if the imported palette is unreadable.
	if panel not in ["customize","build","live","ideas"] and not panel.begins_with("pack_"):
		InterfaceLayout.apply(ui,_screen(),sim)
	_workplace_view()

func _world_open() -> bool:
	return panel=="people" and (_people_tab in ["world","events"] or _people_tab.begins_with("event_"))

func _workplace_view() -> void:
	var show := not _world_open() and current!="" and sim.status=="playing" \
		and (panel in Dock.MENUS or panel in ["","people","build","live","ideas","release","pause","settings","log","guide","investors","career","programs","photo","activities","metrics"])
	if show:
		var card := Rect2()
		if panel=="people":
			# Use the final panel bounds, including layout rules from a pack.
			var view: WorkplaceView = ui.get_child(0)
			card = view.card.get_global_rect()
		workplace.present(sim,panel,card,panel=="people" and _people_tab=="space",motion,studio.outing)
	else:
		workplace.close()
	studio.visible = not workplace.visible

func _screen() -> String:
	if panel: return panel
	if not current: return "title"
	if sim.status!="playing": return "ending"
	if sim.dilemma(): return "story"
	if action: return "task"
	if studio.outing: return "walk"
	if sim.clock.elapsed>sim.clock.BEDTIME: return "night"
	return "hidden" if _hud_hidden else "studio"

func _reset_meetings() -> void:
	studio.agents.end_meeting()
	_last_meeting = sim.meeting
	_show_meeting = false
	_monitor_meeting = false

func _save() -> void:
	# The simulation already settled the reward. Watching or skipping is free.
	if sim.meeting and sim.meeting!=_last_meeting:
		_last_meeting = sim.meeting
		_show_meeting = true
		_monitor_meeting = panel!="agents"
		if not seat in sim.meeting.pair:
			seat = sim.meeting.pair[0]
	saved = store.write_save(current,sim.to_dict())
	action = ""

func _fullscreen() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen?.()",true)
	else:
		var mode := DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _free_camera() -> bool:
	return not panel and not action and (not current or (sim.status=="playing" and not sim.dilemma()))

func _portal_pack(data: PackedByteArray) -> void:
	# Don't interrupt a decision, an edit, an outing or an existing preview.
	# Enter Customize without the ordinary desk shortcut's save checkpoint.
	if _encounter or _campaign or _flight or _logo_editor or studio.outing \
			or (current and sim.clock.elapsed>sim.clock.BEDTIME) \
			or (panel not in ["customize","pause"] and not _free_camera()):
		pack_io.portal_reply("busy","Return to the desk or title screen, then choose the ZIP again.")
		return
	if panel!="customize":
		previous = panel
		panel = "customize"
	_import_pack(data,"")
	if _problem:
		pack_io.portal_reply("error",_notice)
	else:
		pack_io.portal_reply("preview","Review the changes in the game, then apply or cancel.")

func _import_pack(data: PackedByteArray, error: String) -> void:
	if panel != "customize":
		return
	_notice = error if error else packs.preview(data)
	_problem = not _notice.is_empty()
	if not _problem:
		panel = "pack_preview"
		_rebuild()
	redraw()

func _pack_command(id: String) -> void:
	match panel:
		"customize":
			match id:
				"pack_starter": pack_io.download(packs.starter(),"Solo Founder Starter.zip")
				"pack_import": pack_io.choose()
				"pack_save":
					if packs.active:
						pack_io.download(packs.editable(),"Solo Founder Custom.zip")
				"pack_reset":
					packs.preview_original()
					panel = "pack_preview"
					_rebuild()
				"back":
					panel = previous
					previous = ""
					_notice = ""
		"pack_preview":
			match id:
				"pack_combine":
					_notice = packs.combine()
					_problem = not _notice.is_empty()
					if _problem:
						packs.discard()
						panel = "customize"
						pack_io.portal_reply("error",_notice)
					_rebuild()
				"pack_ui","pack_gameplay":
					_ui_page = InterfacePreview.PAGES.find("gameplay") if id=="pack_gameplay" else 0
					_ui_phone = false
					panel = "pack_ui"
				"pack_apply":
					packs.accept()
					panel = "customize"
					var moves: bool = not packs.active or not Config.section("scene").sky.is_empty() \
						or Config.section("locations")!=Config.defaults("locations") \
						or Config.section("profile").location!=Config.defaults("profile").location
					if moves and not packs.active.get("combined",false):
						_place = ""
						if current:
							if not sim.can_visit():
								_place = sim.offices.city
							sim.visit(_place)
							_save()
						_rebuild()
					elif _place:
						_rebuild()
					_problem = not pack_io.remember(packs.active.get("bytes",PackedByteArray()))
					_notice = "This change lasts until you close the game. Local storage is unavailable or full." if _problem else "Applied on this device."
					pack_io.portal_reply("applied",_notice)
				"pack_motion":
					if MotionPreview.list():
						panel = "pack_motion"
				"pack_look":
					_pack_camera = 0
					panel = "pack_look"
				"back":
					packs.discard()
					panel = "customize"
					_notice = ""
					pack_io.portal_reply("discarded","Preview canceled. Your settings are unchanged.")
					_rebuild()
		"pack_ui":
			if id=="back":
				panel = "pack_preview"
			elif id=="ui_phone":
				_ui_phone = not _ui_phone
			elif id in ["ui_next","ui_previous"]:
				_ui_page = posmod(_ui_page+(1 if id=="ui_next" else -1),InterfacePreview.PAGES.size())
		"pack_motion":
			if id=="back":
				panel = "pack_preview"
			else:
				_player.handle(id)
				return
		"pack_look":
			if id == "pack_next":
				_pack_camera = (_pack_camera+1) % PREVIEW_SHOTS.size()
			elif id in ["pack_detail","back"]:
				panel = "pack_preview"
	redraw()

func _answer(id: String) -> void:
	var profile := Config.section("profile")
	if id.begins_with("answer"):
		var choices: Array = profile.questions[_question].choices
		var index := id.trim_prefix("answer").to_int()
		if index < 0 or index >= choices.size():
			return
		var choice: Dictionary = choices[index]
		_boom = choice.get("boom",_boom)
		_policy = choice.get("policy",_policy)
		_repeat = choice.get("repeat_founder",_repeat)
		_track = choice.get("startup",_track)
		_question += 1
		if _question < profile.questions.size():
			return
	if not profile.company:
		_names[1] = Startups.DEFAULTS[_track]
	panel = "new"

func _location_camera(reset_view := false) -> void:
	var view := workplace.view()
	if reset_view:
		view.reset()
	else:
		view.next_camera()
	if view.has_method("is_pov"):
		sim.workforce.set_first_person(view.is_pov())
		_save()

func _zoom(delta: float) -> void:
	if workplace.visible:
		workplace.view().zoom(delta)
	elif studio.visiting:
		studio.agents.zoom(delta)
	else:
		studio.zoom(delta)

# Overlay a committed visit or event. The trip is visual only, so reloading
# or skipping never repeats a payment, an arrival or an event reward.
func _fly(origin: String, destination: String) -> void:
	if origin==destination or not motion or Config.section("office").flight.seconds<=0:
		return
	_dragging = false
	ui.hide()
	_flight = Flight.new()
	ui.get_parent().add_child(_flight)
	_flight.configure(sim.name,origin,destination,LogoEditor.company_mark(sim))
	_flight.command.connect(_command)

func _land() -> void:
	_flight.hide()
	_flight.queue_free()
	_flight = null
	ui.show()

func _edit_logo() -> void:
	var scheme: Dictionary = Config.section("office").hq
	_dragging = false
	ui.hide()
	_logo_editor = LogoEditor.new()
	ui.get_parent().add_child(_logo_editor)
	_logo_editor.configure(sim.name,sim.logo,Color(scheme.accent),Color(scheme.panel_color),
		Config.image(sim.workforce.rules.headquarters.logo))
	_logo_editor.accepted.connect(_close_logo)
	_logo_editor.cancelled.connect(_close_logo)

func _close_logo(strokes: Variant = null) -> void:
	_logo_editor.hide()
	_logo_editor.queue_free()
	_logo_editor = null
	ui.show()
	if strokes!=null and LogoEditor.valid(strokes):
		sim.logo = strokes.duplicate(true)
		_save()
		redraw()

func _locations_command(id: String) -> void:
	if id.begins_with("place_"):
		var city := id.trim_prefix("place_")
		if city not in Locations.IDS and city!="":
			return
		_preview_place = city
	elif id in ["move","back"]:
		panel = _locations_from
		if id=="move":
			var origin := sim.offices.city
			if not current or panel=="new" or sim.visit(_preview_place):
				_place = _preview_place
				if current and panel!="new":
					_seated_phase = -1
					_save()
					_fly(origin,sim.offices.city)
		_locations_from = ""
	else:
		return
	_rebuild()
	redraw()

func _compose(activity: String) -> void:
	if panel=="photo":
		if _photo_index!=0 or activity!="acceptance":
			return
	elif panel=="programs":
		if _program_detail!=-1 or activity not in ["acceptance","demo_day"]:
			return
	elif panel=="release":
		if activity not in ["launch","update","repost"]:
			return
	elif panel!="tasks" and not (panel=="career" and _career_tab=="public"):
		return
	var first: String = {"post":"short","acceptance":"short","demo_day":"short","podcast":"short","salon":"work","hackathon":"forum"}.get(activity,"hunt")
	if activity in sim.Publicity.CHANNELS:
		first = activity
		activity = "post"
	if sim.appearances.reason(sim,activity) and sim.appearances.reason(sim,activity,"company"):
		return
	_dragging = false
	ui.hide()
	_campaign = Campaign.new()
	ui.get_parent().add_child(_campaign)
	_campaign.configure(sim,activity,first,motion)
	_campaign.submit.connect(_publish_campaign)
	_campaign.closed.connect(_close_campaign)

func _publish_campaign() -> void:
	if not _campaign or _campaign.report or _encounter:
		return
	var report := sim.appearances.publish(sim,_campaign.kind,_campaign.channels,_campaign.angle,_campaign.account)
	if not report:
		_close_campaign()
		return
	_save()
	redraw()
	_campaign.display(report)
	_play_encounter(_campaign.kind,{},report)

func _close_campaign() -> void:
	_campaign.hide()
	_campaign.queue_free()
	_campaign = null
	ui.show()

func _play_encounter(choice: String, before: Dictionary, result := {}) -> void:
	if not motion or Config.section("appearances").seconds<=0 or not Encounter.scene_for(choice):
		return
	_dragging = false
	ui.hide()
	if _campaign:
		_campaign.hide()
		_campaign.set_process(false)
	_encounter = Encounter.new()
	ui.get_parent().add_child(_encounter)
	_encounter.configure(sim,choice,before,result)
	_encounter.command.connect(_command)

func _end_encounter() -> void:
	_encounter.dismiss()
	_encounter = null
	if _campaign:
		_campaign.show()
		_campaign.set_process(true)
	else:
		ui.show()

func _career_command(id: String) -> void:
	if id=="program_album" and sim.accelerator.album:
		_open_photo()
	elif id=="back":
		if _career_tab.begins_with("confirm_"):
			_career_tab = "fund" if _career_tab in ["confirm_fund","confirm_independent","confirm_close_office","confirm_lp_commit"] else "company"
		elif sim.status=="sold":
			_command("home")
			return
		else:
			panel = previous
			previous = ""
	elif id=="finish_for_offer":
		if _career_tab!="company" or not sim.career_info().can_finish_for_offer:
			return
		panel = ""
		previous = ""
		_return_to_offer = true
		_finish_task()
		_save()
	elif id=="inbox" and sim.status=="playing":
		# The studio button leads to Career during buyouts and after an IPO.
		# Keep the investor inbox accessible on touchscreens as well.
		if previous=="investors":
			previous = ""
		panel = "investors"
	elif id=="another":
		if sim.status!="sold" and not (sim.status=="lost" and sim.career_info().exits):
			return
		_next_venture = true
		_policy = Config.section("workplace").default_policy
		_transport = sim.workforce.transport()
		var lineup := Startups.lineup(sim.track)
		_track = lineup[(lineup.find(sim.track)+1)%lineup.size()]
		_names = [sim.founder,Startups.DEFAULTS[_track]]
		_ideas = Startups.PITCHES.duplicate()
		_repeat = sim.career.proven
		_boom = sim.funding.boom
		panel = "new"
		previous = ""
	elif id.begins_with("tab_"):
		if id=="tab_confirm_sell" and (_career_tab!="company" or not sim.career_info().can_sell):
			return
		if id=="tab_confirm_pass_offer" and (_career_tab!="company" or not sim.career_info().can_pass_offer):
			return
		_career_tab = id.trim_prefix("tab_")
	elif id.begins_with("career_"):
		var choice := id.trim_prefix("career_")
		if choice in ["lp_commit","lp_pass"] and _career_tab!="confirm_lp_commit":
			return
		if choice in ["sell","pass_offer","ipo","fund","independent","close_office"] and _career_tab!="confirm_"+choice:
			return
		var before := sim.career_info()
		if not sim.career_action(choice):
			return
		if choice in ["sell","pass_offer","ipo"]:
			_career_tab = "company"
			previous = ""
		elif choice in ["fund","independent","close_office","angel","fund_deal","lp_commit","lp_pass"]:
			_career_tab = "fund"
		_save()
		redraw()
		_play_encounter(choice,before)
		return
	else:
		return
	redraw()

func _world_command(id: String) -> bool:
	if id=="back":
		_people_tab = "events" if _people_tab.begins_with("event_") else "team"
	elif id.begins_with("people_city_"):
		var city := id.trim_prefix("people_city_")
		if city not in Locations.IDS:
			return false
		_world_city = city
		_people_tab = "world"
	elif id.begins_with("people_do_open_"):
		if _people_tab!="world" or id!="people_do_open_"+_world_city or not sim.offices.open_branch(sim,_world_city):
			return false
		_save()
	elif id.begins_with("people_visit_") or id.begins_with("people_recruit_"):
		if _people_tab!="world" or id.get_slice("_",2)!=_world_city:
			return false
		var hiring := id.begins_with("people_recruit_")
		if _world_city!=sim.offices.city:
			var origin := sim.offices.city
			if not sim.visit(_world_city):
				return false
			_place = _world_city
			_seated_phase = -1
			_rebuild()
			_save()
			_fly(origin,_world_city)
			if not hiring:
				panel = ""
				previous = ""
		_people_tab = "hire" if hiring else "team"
	elif id.begins_with("people_event_"):
		var kind := id.trim_prefix("people_event_")
		if _people_tab!="events" or kind not in sim.Gatherings.KINDS or sim.gatherings.offer(sim,kind).blocked:
			return false
		_people_tab = "event_"+kind
	elif id.begins_with("people_do_event_"):
		var kind := id.get_slice("_",3)
		if _people_tab!="event_"+kind or not sim.gatherings.start(sim,kind,id.get_slice("_",4)):
			return false
		panel = ""
		previous = ""
		_hud_hidden = false
		_save()
		if kind=="hawaii":
			_fly(sim.offices.city,"hawaii")
	else:
		return false
	return true

func _people_command(id: String) -> void:
	if _world_open() and not id.begins_with("people_tab_"):
		if not _world_command(id):
			return
	elif id=="back":
		if _people_tab.begins_with("leave_"):
			_people_tab = "space"
		elif _people_tab.begins_with("release_"):
			_people_tab = "team"
		else:
			panel = previous
			previous = ""
	elif id=="people_logo" and _people_tab=="space":
		_edit_logo()
		return
	elif id=="agents":
		panel = "agents"
	elif id.begins_with("people_tab_"):
		if not _world_open():
			_world_city = sim.offices.city
		_people_tab = id.trim_prefix("people_tab_")
	elif id.begins_with("people_do_"):
		var choice := id.trim_prefix("people_do_")
		if choice.begins_with("fire_") and _people_tab!="release_"+choice.trim_prefix("fire_"):
			return
		var leaving := choice=="policy_remote" or choice.begins_with("shared_") or choice.begins_with("private_")
		if leaving and sim.workforce._book.venue=="hq" and _people_tab!="leave_"+choice:
			_people_tab = "leave_"+choice
			redraw()
			return
		if not sim.work_action(choice):
			return
		if _people_tab.begins_with("leave_"):
			_people_tab = "space"
		if choice.begins_with("meet_") or choice.begins_with("call_") or choice.begins_with("coffee_"):
			previous = ""
			panel = ""
		elif choice.begins_with("hire_") or choice.begins_with("fire_"):
			_people_tab = "team"
		_save()
	else:
		return
	if sound:
		effects.play()
	redraw()

func _open_photo() -> void:
	_photo_from = panel
	_photo_index = 0
	panel = "photo"

func _begin_night() -> void:
	sim.clock.sleep()
	panel = ""
	_save()

func _program_command(id: String) -> void:
	if panel=="photo":
		match id:
			"back": panel = _photo_from
			"photo_previous","photo_next":
				var step := 1 if id=="photo_next" else -1
				_photo_index = posmod(_photo_index+step,sim.accelerator.album.size())
			_: return
	elif _program_detail==PROGRAM_DEADLINE:
		if id not in ["back","program_review_deadline","program_skip_deadline"]:
			return
		_program_detail = -1
		if id=="back":
			panel = "bedtime"
		elif id=="program_skip_deadline" and _program_from=="bedtime" and sim.accelerator.sleep_warning(sim):
			_begin_night()
	elif id=="back":
		if _program_detail>=0:
			_program_detail = -1
		else:
			panel = _program_from
	elif id=="program_album" and sim.accelerator.album:
		_open_photo()
	elif id=="inbox":
		panel = "investors"
		previous = ""
	elif id=="program_rehearse" and sim.program_info().can_demo:
		_program_detail = sim.program_info().topics.size()
	elif id.begins_with("program_detail_"):
		var info := sim.program_info()
		var index := id.trim_prefix("program_detail_").to_int()
		var total: int = info.topics.size() if info.state=="active" else info.programs.size()
		if id!="program_detail_%d"%index or index<0 or index>=total:
			return
		if info.state not in ["ready","rejected","declined","expired","active"]:
			return
		_program_detail = index
	elif id.begins_with("program_"):
		var choice := id.trim_prefix("program_")
		if choice.get_slice("_",0) in ["apply","mentor"] and choice.get_slice("_",1)!=str(_program_detail):
			return
		if choice=="demo" and _program_detail!=sim.program_info().topics.size():
			return
		if not sim.program_action(choice):
			return
		_program_detail = -1
		_save()
		if choice=="accept":
			_open_photo()
		elif choice.begins_with("mentor_"):
			panel = ""
			previous = ""
	else:
		return
	if sound:
		effects.play()
	redraw()

# All desk shortcuts dispatch through the ordinary handlers. The parent is
# remembered for Cancel, never after committing a task or leaving a save.
func _dock_command(id: String) -> void:
	var origin := panel
	if id=="back":
		panel = "company" if origin=="funding_menu" else ""
		previous = ""
		redraw()
		return
	panel = ""
	previous = ""
	if id in ["workspace","world"]:
		_save()
		_people_tab = "space" if id=="workspace" else "world"
		_world_city = sim.offices.city
		panel = "people"
		previous = origin
		redraw()
		return
	_command(id)
	if panel=="metrics":
		_metrics_from = origin
	elif panel=="programs":
		_program_from = origin
	elif panel=="locations":
		_locations_from = origin
	elif panel=="view_tools":
		previous = ""
	elif panel or action:
		previous = origin
	elif not studio.outing and not _hud_hidden:
		redraw()

# Goals can point to existing screens and quotes, never directly sign a
# financing deal, buy capacity or hire a teammate.
func _goal_command(id: String) -> void:
	if id=="back":
		panel = _story_parent if panel=="opportunity" else _goal_parent
		previous = ""
		redraw()
		return
	var step := {}
	if panel=="opportunity":
		var deal := sim.journal.active(sim)
		if id=="deal_step" and deal:
			step = preload("res://opportunity_view.gd").next(sim,deal)
		elif id.begins_with("deal_") and sim.journal.decide(sim,id.trim_prefix("deal_")):
			if sound:
				effects.pitch_scale = 1.28 if id=="deal_collect" else .87
				effects.play()
			if not sim.journal.active(sim):
				panel = _story_parent
			_save()
			redraw()
			return
	else:
		var goals := preload("res://founder_goals.gd").info(sim,sim.journal.path)
		if id.begins_with("goal_path_"):
			for choice in goals.paths:
				if id=="goal_path_"+("free" if not choice.id else str(choice.id)) and choice.eligible:
					sim.journal.path = choice.id
					_save()
					redraw()
					return
		for i in goals.goals.size():
			if id=="goal_step_%d"%i:
				step = goals.goals[i]
				break
	if step:
		if step.action=="agents":
			var suggested := sim.jobs.find("vacant" if step.get("id")=="agent" else "idle")
			if suggested>=0:
				seat = suggested
		_dock_command(step.action)
		if panel=="programs" and step.has("program"):
			_program_detail = step.program
			redraw()
		elif panel=="people" and step.id=="hire":
			_people_tab = "hire"
			redraw()

func _command(id: String) -> void:
	if _encounter:
		if id=="skip_encounter":
			_end_encounter()
		return
	if _campaign:
		return
	if _flight:
		if id=="skip_flight":
			_land()
		return
	if _logo_editor:
		return
	if id in ["goals","opportunity"]:
		if not current or action or studio.outing or sim.status!="playing" or sim.dilemma() or sim.clock.elapsed>sim.clock.BEDTIME:
			return
		if id=="opportunity" and panel in ["","goals"] and sim.journal.active(sim):
			_story_parent = panel
		elif id=="goals" and panel in ["","project","pause"]:
			_goal_parent = panel
		else:
			return
		_save()
		panel = id
		previous = ""
		redraw()
		return
	if panel in ["goals","opportunity"]:
		_goal_command(id)
		return
	if panel=="tasks" and id.begins_with("compose_"):
		_compose(id.trim_prefix("compose_"))
		return
	if panel in ["tasks","crew","project","company","funding_menu"] or (panel=="pause" and id in ["walk","toggle_hud","view_tools"]):
		_dock_command(id)
		return
	if id in Dock.MENUS:
		if id=="tasks" and sim.task:
			return
		if current and _free_camera() and not studio.outing and sim.clock.elapsed<=sim.clock.BEDTIME:
			_save()
			panel = id
			previous = ""
			redraw()
		return
	if id.begins_with("compose_"):
		_compose(id.trim_prefix("compose_"))
		return
	if panel=="metrics":
		if id=="back":
			panel = _metrics_from
			_metrics_from = ""
		elif id.begins_with("metric_"):
			var index := preload("res://product_view.gd").KEYS.find(id.trim_prefix("metric_"))
			if index<0: return
			_metric = index
		elif id.begins_with("priority_") and sim.prioritize(id.trim_prefix("priority_")):
			_save()
		else:
			return
		redraw()
		return
	if id=="metrics":
		if not current or action or sim.dilemma() or sim.status!="playing" or studio.outing or sim.clock.elapsed>sim.clock.BEDTIME:
			return
		if panel not in ["","people","pause","investors","log","bedtime"]:
			return
		_metrics_from = panel
		_metric = 0
		panel = "metrics"
		redraw()
		return
	if id.begins_with("activity_start_"):
		var index := id.trim_prefix("activity_start_")
		if panel=="activities" and index.is_valid_int() and sim.Activities.start(sim,int(index)):
			panel = ""
			previous = ""
			_save()
			redraw()
		return
	if panel in ["programs","photo"]:
		_program_command(id)
		return
	if panel=="people" and id not in ["zoom_in","zoom_out"]:
		_people_command(id)
		return
	if panel=="locations":
		_locations_command(id)
		return
	if panel=="career" and id!="home":
		_career_command(id)
		return
	if id in ["zoom_in","zoom_out"]:
		_zoom(-.14 if id=="zoom_in" else .14)
		return
	if studio.outing and id in ["leave_walk","wander","interact","reset","go_desk","go_exercise","go_lunch","go_bed","go_restroom","go_team"]:
		_walk_command(id)
		return
	if id=="walk" and current and _free_camera() and not studio.outing and sim.clock.elapsed<=sim.clock.BEDTIME:
		if workplace.destination or not sim.can_visit():
			return
		_hud_hidden = false
		_release_direction = false
		studio.start_walk(sim.week)
		if workplace.visible:
			studio.outing = workplace.start_walk(sim.week)
		_save()
		redraw()
		return
	if panel in ["customize","pack_preview","pack_look","pack_motion","pack_ui"]:
		_pack_command(id)
		return
	if id=="toggle_hud":
		if current and _free_camera():
			_hud_hidden = not _hud_hidden
			redraw()
			if _hud_hidden:
				ui.show_restore_hint()
		return
	if current and _free_camera():
		if sim.task and id in ["ideas","requests","build","pitch","scale","work"]:
			return
		if sim.clock.elapsed > sim.clock.BEDTIME and id not in ["clock","speed","skip_time","camera","reset","back","pause","log"]:
			return
		if id in ["agents","people","ideas","requests","back","pause","build","live","investors","meeting","log","customize","career","audience","locations","programs"]:
			_save()
	match id:
		"activities":
			if not current or panel not in ["","pause"] or sim.status!="playing" or sim.task or action or sim.dilemma() or sim.clock.elapsed>sim.clock.BEDTIME or not Config.section("gameplay").activities:
				return
			previous = panel
			panel = "activities"
		"program_album":
			if panel or not current or sim.status not in ["won","lost"] or not sim.accelerator.album:
				return
			_open_photo()
		"programs":
			if not current or sim.status!="playing" or action or sim.dilemma() or sim.clock.elapsed>sim.clock.BEDTIME:
				return
			if panel not in ["","investors","pause","bedtime"]:
				return
			_program_from = panel
			_program_detail = -1
			panel = "programs"
		"people":
			if not current or sim.status!="playing" or sim.dilemma() or action or sim.clock.elapsed>sim.clock.BEDTIME:
				return
			if panel not in ["","pause","agents"]:
				return
			if panel!="agents":
				previous = panel
			panel = "people"
			_people_tab = "team"
		"policy":
			if panel!="new":
				return
			panel = "policy"
			previous = "new"
		"start_transport_car","start_transport_tram":
			if panel!="policy":
				return
			_transport = id.trim_prefix("start_transport_")
		"start_policy_remote","start_policy_hybrid","start_policy_office":
			if panel!="policy":
				return
			_policy = id.trim_prefix("start_policy_")
			panel = "new"
			previous = ""
		"locations":
			if current and panel!="new" and not sim.can_visit():
				return
			if panel not in ["pause","new"] and not _free_camera():
				return
			_locations_from = panel
			_preview_place = _place
			panel = "locations"
		"career","audience":
			if not current or panel not in ["pause","activities","investors","bedtime",""] or action or sim.dilemma() or (sim.status=="lost" and not sim.career.exits):
				return
			previous = panel
			_career_tab = "public" if id=="audience" else "company"
			panel = "career"
		"grow":
			if not current or sim.status!="won" or not sim.career_action("continue"):
				return
			_save()
		"profile":
			if panel != "new":
				return
			previous = panel
			panel = "profile"
		"boom","selective","first","repeat":
			if panel != "profile" or (_next_venture and id in ["first","repeat"]):
				return
			if id in ["boom","selective"]:
				_boom = id=="boom"
			else:
				_repeat = id=="repeat"
		"clock","speed","skip_time":
			if not current or not _free_camera():
				return
			var c := sim.clock
			if c.elapsed > c.BEDTIME:
				if id != "skip_time":
					return
				_morning()
				return
			elif id=="skip_time" and sim.task:
				var stop := sim.journey()
				if stop.get("key","") in ["to_cafe","coffee"] and sim.task.get("session",{}).get("coffee",false):
					c.elapsed = stop.end
					c.paused = false
				else:
					_finish_task()
			elif id=="speed":
				c.fast = not c.fast
			elif c.elapsed == c.BEDTIME or (id=="skip_time" and c.phase==5):
				panel = "bedtime"
			elif id=="clock":
				c.paused = not c.paused
			else:
				var leg := sim.journey()
				if leg:
					c.elapsed = leg.end
				else:
					c.skip()
				c.paused = false
			_save()
		"sleep":
			if panel != "bedtime" or sim.task:
				return
			if sim.accelerator.sleep_warning(sim):
				_program_from = "bedtime"
				_program_detail = PROGRAM_DEADLINE
				panel = "programs"
			else:
				_begin_night()
		"investors":
			if not current or not _free_camera():
				return
			panel = "investors"
		"raise","accept_round","decline_round":
			if panel!="investors":
				return
			var done := sim.pitch_investors() if id=="raise" else sim.respond(id=="accept_round")
			if not done:
				return
			_save()
		"back":
			if panel=="new" and _next_venture:
				_next_venture = false
				panel = "career"
				_place = sim.selected_place()
				_rebuild()
			elif panel:
				panel = previous
				previous = ""
			elif action:
				action = ""
				panel = previous if previous in Dock.MENUS else ""
				previous = ""
			elif current:
				panel = "pause"
			else:
				return
		"requests":
			if panel!="new" and (not current or panel not in ["pause",""] or action or sim.task or sim.dilemma() or sim.status!="playing" or sim.clock.elapsed>sim.clock.BEDTIME):
				return
			previous = panel
			panel = "requests"
		_ when id.begins_with("request_idea_"):
			if panel!="requests":
				return
			var preview := previous=="new" and not _next_venture
			var board := preload("res://requests.gd").new() if preview else sim.requests
			_requested = board.find(1 if preview else sim.career.day,id.trim_prefix("request_idea_"))
			if not _requested:
				return
			panel = "ideas"
		"ideas":
			if panel!="new" and (not current or not _free_camera()):
				return
			previous = panel
			panel = "ideas"
		"accept_idea":
			if panel!="ideas":
				return
			if previous=="new":
				_ideas = _board.ideas.duplicate()
				if _names[1]==Startups.DEFAULTS[_track]:
					_names[1] = Startups.DEFAULTS[_board.track]
				_track = _board.track
			else:
				if _board.track!=sim.track and not sim.pivot(_board.track):
					return
				for id_ in _board.ideas:
					sim.set_idea(id_,_board.ideas[id_])
				_save()
			panel = previous
			previous = ""
		"customize":
			if panel != "pause" and not _free_camera():
				return
			previous = panel
			panel = "customize"
		"new":
			var profile := Config.section("profile")
			_policy = Config.section("workplace").default_policy
			_transport = Config.section("office").journey.transport
			_next_venture = false
			_repeat = false
			_boom = false
			_track = profile.startup
			_ideas = Startups.PITCHES.duplicate()
			_names = [profile.founder,profile.company if profile.company else Startups.DEFAULTS[_track]]
			previous = panel
			_question = 0
			panel = "questions" if profile.questions else "new"
		"questions_skip","answer0","answer1","answer2","answer3":
			if panel == "questions":
				_answer(id)
		_ when id in Startups.ALL_IDS:
			if panel!="new" or _track==id:
				return
			if _opening.company_field.text==Startups.DEFAULTS[_track]:
				_opening.company_field.text = Startups.DEFAULTS[id]
			_track = id
		"narrate":
			if panel!="intro" or _intro_step or not _opening.has_voice(sim.track,sim.funding.repeat_founder):
				return
			narration = not (sound and narration)
			if narration: sound = true
			_narrate()
		"advance","skip":
			if panel!="intro":
				return
			narrator.stop()
			_intro_step += 1
			if id=="skip" or _intro_step>=3:
				panel = ""
		"continue","pause","guide","settings","log":
			previous = panel
			panel = id
		"sound": sound = not sound
		"motion": motion = not motion
		"full":
			_fullscreen()
			return
		"start":
			if panel!="new":
				return
			if _next_venture:
				if not sim.next_venture(_opening.company_field.text,_track,_boom):
					return
			else:
				sim.setup(_opening.founder_field.text,_opening.company_field.text,_track)
				sim.funding.setup(_boom,_repeat)
				current = store.new_id()
			sim.location = _place
			sim.setup_work(_policy,_transport)
			_next_venture = false
			for key in _ideas:
				sim.set_idea(key,_ideas[key])
			_reset_meetings()
			_intro_step = 0
			var start: Dictionary = Config.section("ui").start
			panel = "" if start.skip_intro else "intro"
			_narrate()
			previous = ""
			camera_index = CAMERAS.find(start.camera)
			sim.clock.paused = start.clock=="paused"
			sim.clock.fast = start.clock=="fast"
			seat = 0
			_save()
		"home":
			_next_venture = false
			current = ""
			action = ""
			panel = ""
			previous = ""
			slots = store.read_saves()
			sim.setup("Alex","PickUp")
			_reset_meetings()
			seat = 0
		"camera":
			if workplace.visible:
				_location_camera()
			else:
				camera_index = (camera_index+1)%CAMERAS.size()
		"reset":
			if workplace.visible:
				_location_camera(true)
			else:
				studio.reset()
		"agents","build","live":
			if panel=="bedtime" and id=="agents":
				previous = panel
				panel = id
				redraw()
				return
			if not current or not _free_camera() or (id=="live" and not sim.published):
				return
			panel = id
		"meeting":
			if not sim.meeting or not (panel=="agents" or _free_camera()):
				return
			if not seat in sim.meeting.pair:
				seat = sim.meeting.pair[0]
			_show_meeting = true
			panel = "agents"
		"skip_meeting":
			studio.agents.end_meeting()
			return
		"recenter":
			studio.agents.reset()
		"hire":
			if panel!="agents" or not sim.hire(seat):
				return
			_save()
		"job_contract","job_sales","job_hosting","job_idle":
			if panel!="agents" or not sim.assign(seat,id.trim_prefix("job_")):
				return
			_save()
		"publish":
			if panel!="build" or not book._testing:
				return
			if not sim.launch(book._report.score):
				return
			panel = ""
			previous = ""
			_save()
		"pitch","scale","work":
			if not current or not _free_camera():
				return
			action = id
		"commit":
			if not action or not sim.choose(action):
				return
			previous = ""
			_save()
		"option0","option1":
			if not sim.decide(id.right(1).to_int()):
				return
			_save()
		_:
			if panel=="agents" and id.begins_with("seat"):
				var index := id.trim_prefix("seat").to_int()
				if index<0 or index>=sim.jobs.size():
					return
				seat = index
			elif id.begins_with("slot"):
				var slot: Dictionary = slots[id.substr(4).to_int()]
				if not sim.restore(slot.company):
					return
				if _place != sim.selected_place():
					_place = sim.selected_place()
					_rebuild()
				_reviewed = false
				camera_index = 0
				seat = 0
				_reset_meetings()
				current = slot.id
				saved = true
				panel = ""
				previous = ""
			else:
				return
	if sound:
		effects.pitch_scale = .74 if id in ["start","commit","option0","option1"] else 1.
		effects.play()
	redraw()

func _narrate() -> void:
	narrator.stop()
	if panel=="intro" and sound and narration and _opening.has_voice(sim.track,sim.funding.repeat_founder):
		narrator.stream = load("res://narration/"+sim.track+".mp3")
		narrator.play()

func _shortcut(key: int) -> void:
	if _encounter:
		if key in [KEY_SPACE,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:
			_end_encounter()
		return
	if _campaign:
		_campaign.shortcut(key)
		return
	if _flight:
		if key in [KEY_SPACE,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_T]:
			_land()
		return
	if _logo_editor:
		if key==KEY_ESCAPE:
			_close_logo()
		return
	if panel=="tasks":
		if key in [KEY_ESCAPE,KEY_D]:
			_command("back")
		elif key>=KEY_1 and key<=KEY_4:
			var choice: String = ACTIONS[key-KEY_1]
			if not sim.offers()[key-KEY_1].disabled:
				_command(choice)
		elif key==KEY_B:
			_command("audience")
		return
	if panel in Dock.MENUS and key==KEY_ESCAPE:
		_command("back")
		return
	if panel=="pack_ui":
		match key:
			KEY_ESCAPE: _command("back")
			KEY_LEFT: _command("ui_previous")
			KEY_RIGHT,KEY_C: _command("ui_next")
		return
	if current and _free_camera() and not studio.outing and sim.clock.elapsed<=sim.clock.BEDTIME:
		for binding: Dictionary in Config.section("ui").shortcuts:
			if binding.key.unicode_at(0)==key:
				_command(binding.action)
				return
	if key==KEY_D and current and _free_camera() and not studio.outing:
		_command("tasks")
		return
	if key==KEY_Q and current and _free_camera() and not studio.outing:
		_command("goals")
		return
	if key==KEY_B and _free_camera() and not studio.outing:
		_command("audience")
		return
	if panel=="metrics":
		match key:
			KEY_Y,KEY_ESCAPE: _command("back")
			KEY_1,KEY_2,KEY_3,KEY_4:
				_command("metric_"+preload("res://product_view.gd").KEYS[key-KEY_1])
		return
	if key==KEY_Y and current and (_free_camera() or panel in ["people","pause","investors","log","bedtime"]):
		_command("metrics")
		return
	if panel=="locations":
		if key==KEY_ESCAPE:
			_command("back")
		elif key in [KEY_ENTER,KEY_KP_ENTER]:
			_command("move")
		elif key>=KEY_1 and key<KEY_1+Locations.IDS.size():
			_command("place_"+Locations.IDS[key-KEY_1])
		return
	if panel in ["programs","photo"]:
		if key in [KEY_ESCAPE,KEY_G]:
			_command("back")
		elif panel=="photo" and key in [KEY_LEFT,KEY_RIGHT]:
			_command("photo_previous" if key==KEY_LEFT else "photo_next")
		return
	if panel=="career":
		if key in [KEY_ESCAPE,KEY_V] or (key==KEY_B and _career_tab=="public"):
			_command("back")
		elif _career_tab=="public":
			match key:
				KEY_ENTER,KEY_KP_ENTER: _command("compose_post")
				KEY_1: _command("compose_podcast")
				KEY_2: _command("compose_salon")
				KEY_3: _command("compose_hackathon")
		elif key==KEY_B and not _career_tab.begins_with("confirm_"):
			_command("tab_public")
		return
	if _free_camera() or panel in ["people","agents","pack_look","pack_motion"]:
		if key in [KEY_PLUS,KEY_EQUAL,KEY_KP_ADD,KEY_MINUS,KEY_KP_SUBTRACT]:
			_command("zoom_out" if key in [KEY_MINUS,KEY_KP_SUBTRACT] else "zoom_in")
			return
	if studio.outing:
		match key:
			KEY_E,KEY_ENTER,KEY_KP_ENTER: _command("interact")
			KEY_R,KEY_ESCAPE: _exit_walk()
			KEY_SPACE: _command("clock")
			KEY_C: _command("reset")
			KEY_G: _command("wander")
		return
	if key==KEY_J and current and (panel=="pause" or _free_camera()) and not studio.outing:
		_command("activities")
		return
	if key==KEY_G and current and (panel in ["investors","pause","bedtime"] or _free_camera()):
		_command("programs")
		return
	if panel=="people":
		match key:
			KEY_ESCAPE,KEY_P: _command("back")
			KEY_A: _command("agents")
			KEY_1: _command("people_tab_team")
			KEY_2: _command("people_tab_hire")
			KEY_3: _command("people_tab_space")
			KEY_4: _command("people_tab_world")
			KEY_C:
				if workplace.visible: _location_camera()
		return
	if panel=="policy":
		if key in [KEY_1,KEY_2,KEY_3]:
			_command("start_policy_"+["remote","hybrid","office"][key-KEY_1])
		elif key in [KEY_ESCAPE,KEY_P]:
			_command("back")
		return
	if key==KEY_P and (panel=="new" or (current and (panel in ["pause","agents"] or _free_camera()))):
		_command("policy" if panel=="new" else "people")
		return
	if current and _free_camera() and key in [KEY_R,KEY_W,KEY_UP,KEY_DOWN,KEY_RIGHT,KEY_LEFT]:
		_command("walk")
		return
	if key==KEY_L and (panel in ["pause","new"] or _free_camera()):
		_command("locations")
		return
	if key==KEY_V and current and (panel in ["investors","pause"] or _free_camera()):
		_command("career")
		return
	if key==KEY_K and (panel=="pause" or _free_camera()):
		_command("customize")
		return
	if panel=="pack_motion":
		match key:
			KEY_ESCAPE: _command("back")
			KEY_SPACE: _command("toggle")
			KEY_N,KEY_C: _command("next")
			KEY_LEFT: _player.seek(_player.progress-.01)
			KEY_RIGHT: _player.seek(_player.progress+.01)
		return
	if panel in ["customize","pack_preview","pack_look","questions"]:
		if key==KEY_ESCAPE:
			_command("back")
		elif panel=="pack_look" and key in [KEY_C,KEY_RIGHT]:
			_command("pack_next")
		elif panel=="questions" and key in [KEY_1,KEY_2,KEY_3,KEY_4]:
			_command("answer%d"%(key-KEY_1))
		return
	if panel=="bedtime" and key==KEY_S and sim.cash+sim.night_plan().net>0:
		_command("sleep")
		return
	if panel=="bedtime" and key==KEY_A:
		_command("agents")
		return
	if (key==KEY_H and current and _free_camera()) or (_hud_hidden and key==KEY_ESCAPE):
		_command("toggle_hud")
		return
	if key==KEY_F and (panel=="new" or panel in ["profile","investors"] or (current and _free_camera())):
		_command("profile" if panel=="new" else ("back" if panel else "investors"))
		return
	if current and _free_camera() and key in [KEY_SPACE, KEY_T]:
		_command("clock" if key==KEY_SPACE else "skip_time")
		return
	if panel=="ideas":
		if key==KEY_ESCAPE:
			_command("back")
		return
	if key==KEY_U and (panel in ["new","pause","requests"] or (current and _free_camera())):
		_command("back" if panel=="requests" else "requests")
		return
	if key==KEY_I and (panel=="new" or (current and _free_camera())):
		_command("ideas")
		return
	if panel=="intro":
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_RIGHT]:
			_command("advance")
		elif key==KEY_ESCAPE:
			_command("skip")
		return
	if panel=="new":
		var lineup := Startups.lineup(_track)
		if key>=KEY_1 and key<KEY_1+lineup.size():
			_command(lineup[key-KEY_1])
			return
		if key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			var columns := 2 if ui.size.x<750 else 4
			var step := 1 if key in [KEY_LEFT,KEY_RIGHT] else columns
			if key in [KEY_LEFT,KEY_UP]:
				step = -step
			_command(lineup[posmod(lineup.find(_track)+step,lineup.size())])
			return
	if key==KEY_M and sim.meeting and current and (panel=="agents" or _free_camera()):
		_command("skip_meeting" if panel=="agents" and studio.agents.meeting_pair else "meeting")
		return
	if panel in ["build","live"]:
		match key:
			KEY_ESCAPE: book.handle("leave")
			KEY_ENTER,KEY_KP_ENTER: book.handle("test")
			KEY_Z:
				if panel=="build" and not book._testing:
					book.handle("redo" if Input.is_key_pressed(KEY_SHIFT) else "undo")
			KEY_G:
				if panel=="build" and not book._testing:
					book.handle("trace")
		return
	if panel=="agents":
		var group := Team.room(seat)
		var members: Array = Team.MEMBERS[group]
		if key>=KEY_1 and key<KEY_1+members.size():
			_command("seat%d"%members[key-KEY_1])
			return
		if key in [KEY_Q,KEY_E]:
			group = posmod(group+(1 if key==KEY_E else -1),Team.ROOMS.size())
			_command("seat%d"%Team.MEMBERS[group][0])
			return
		if key==KEY_C:
			_command("recenter")
			return
		if key==KEY_A:
			_command("back")
			return
	if key == KEY_ESCAPE:
		_command("back")
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		if panel == "new":
			_command("start")
		elif panel == "continue" and slots:
			_command("slot0")
		elif panel in ["pause","log","settings","guide","release","agents","profile","investors","bedtime","requests"]:
			_command("back")
		elif not current:
			_command("continue" if slots else "new")
		elif action:
			_command("commit")
	elif key == KEY_N and not panel and not current:
		_command("new")
	elif current and not panel and not action:
		if sim.dilemma():
			if key in [KEY_1,KEY_2]:
				_command("option%d"%(key-KEY_1))
		elif sim.status == "playing":
			if key == KEY_A:
				_command("agents")
			elif key == KEY_C:
				_command("camera")
			elif key >= KEY_1 and key <= KEY_4:
				_command(ACTIONS[key-KEY_1])

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_shortcut(event.keycode)
		return
	if _encounter or _campaign or _flight or _logo_editor or (panel not in ["people","agents","pack_look","pack_motion"] and not _free_camera()):
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragging = true
				_press = event.position
				_moved = false
			elif _dragging:
				_dragging = false
				if not _moved and current and panel not in ["pack_look","pack_motion"]:
					if studio.outing:
						_release_direction = true
						if workplace.visible:
							workplace.tap(event.position)
						else:
							studio.outing.tap(studio.camera,event.position,studio.item_at(event.position))
						_sync_walk()
						return
					if _hud_hidden:
						_command("toggle_hud")
						return
					if panel=="people":
						return
					if workplace.visible:
						_command("people")
						return
					if panel=="agents":
						var desk := studio.agents.pick(event.position)
						if desk>=0:
							_command("seat%d"%desk)
						return
					var item := studio.item_at(event.position)
					if item:
						_command(item)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var step := -.08 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .08
			_zoom(step)
	elif event is InputEventMagnifyGesture:
		_zoom(1.-event.factor)
	elif event is InputEventMouseMotion and _dragging:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_dragging = false
		elif _moved or event.position.distance_to(_press)>4.:
			_moved = true
			if workplace.visible:
				workplace.view().orbit(event.relative)
			elif studio.visiting:
				studio.agents.orbit(event.relative)
			else:
				studio.orbit(event.relative)

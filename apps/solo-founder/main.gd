extends Node
## Keep menus separate from campaign state. Pending stories and endings are
## reconstructed from the save, so neither can be skipped by reloading.
const ACTIONS := ["build","pitch","scale","work"]
const CAMERAS := ["office","desk","bay"]
var studio := preload("res://studio.gd").new()
var sim := preload("res://company.gd").new()
var store := preload("res://saves.gd").new()
var ui := preload("res://ui.gd").new()
var effects := AudioStreamPlayer.new()
var sound := true
var motion := true
var saved := true
var slots := []
var current := ""
var panel := ""
var previous := ""
var action := ""
var camera_index := 0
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
var _track: String = Startups.IDS[0]
var _names := ["Alex",Startups.DEFAULTS[_track]]
var _ideas := Startups.PITCHES.duplicate()
var _intro_step := 0
var _last_meeting := {}
var _show_meeting := false
var _monitor_meeting := false
var seat := 0
var acquired := 0

func _ready() -> void:
	studio.name = "Studio"
	add_child(studio)
	var hud := CanvasLayer.new()
	hud.layer = 2
	add_child(hud)
	hud.add_child(ui)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.command.connect(_command)
	get_viewport().size_changed.connect(redraw)
	add_child(effects)
	effects.stream = _click()
	slots = store.read_saves()
	redraw()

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

func redraw() -> void:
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
			shot = sim.status
		elif sim.dilemma():
			shot = "story"
		elif action:
			shot = action
	studio.focus(shot,sim,motion)
	studio.show_agents(panel=="agents",sim.jobs,seat)
	match panel:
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
		"ideas":
			_board = Brainstorm.new()
			_board.size = ui.size
			ui.add_child(_board)
			if previous=="new":
				_board.open(_track,_ideas,null)
			else:
				_board.open(sim.track,sim.ideas,sim)
			_board.command.connect(func(id: String):
				if id in ["accept_idea","back"]:
					_command(id))
		"new","intro":
			_opening = Opening.new()
			_opening.size = ui.size
			ui.add_child(_opening)
			_opening.command.connect(_command)
			if panel=="new":
				_opening.choose(_names,_track,_ideas)
			else:
				_opening.prologue(sim.founder,sim.name,sim.track,_intro_step,motion)
		"continue": ui.select_save(slots)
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
				ui.office(sim,saved)
				if _monitor_meeting:
					_monitor_meeting = false
					studio.agents.meet(sim.meeting.pair)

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

func _command(id: String) -> void:
	match id:
		"back":
			if panel:
				panel = previous
				previous = ""
			elif action:
				action = ""
			elif current:
				panel = "pause"
			else:
				return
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
		"new":
			_track = Startups.IDS[0]
			_ideas = Startups.PITCHES.duplicate()
			_names = ["Alex",Startups.DEFAULTS[_track]]
			previous = panel
			panel = "new"
		_ when id in Startups.IDS:
			if panel!="new" or _track==id:
				return
			if _opening.company_field.text==Startups.DEFAULTS[_track]:
				_opening.company_field.text = Startups.DEFAULTS[id]
			_track = id
		"advance","skip":
			if panel!="intro":
				return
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
			sim.setup(_opening.founder_field.text,_opening.company_field.text,_track)
			for key in _ideas:
				sim.set_idea(key,_ideas[key])
			_reset_meetings()
			current = store.new_id()
			_intro_step = 0
			panel = "intro"
			previous = ""
			camera_index = 0
			seat = 0
			_save()
		"home":
			current = ""
			action = ""
			panel = ""
			previous = ""
			slots = store.read_saves()
			sim.setup("Alex","PickUp")
			_reset_meetings()
			seat = 0
		"camera":
			camera_index = (camera_index+1)%CAMERAS.size()
		"reset":
			studio.reset()
		"agents","build","live":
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
			var before := sim.customers
			if not sim.launch(book._report.score):
				return
			acquired = sim.customers-before
			panel = "release" if sim.status=="playing" else ""
			_save()
		"pitch","scale","work":
			if not current or not _free_camera():
				return
			action = id
		"commit":
			if not action or not sim.choose(action):
				return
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

func _shortcut(key: int) -> void:
	if panel=="ideas":
		if key==KEY_ESCAPE:
			_command("back")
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
		if key>=KEY_1 and key<KEY_1+Startups.IDS.size():
			_command(Startups.IDS[key-KEY_1])
			return
		if key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			var columns := 2 if ui.size.x<750 else 4
			var step := 1 if key in [KEY_LEFT,KEY_RIGHT] else columns
			if key in [KEY_LEFT,KEY_UP]:
				step = -step
			_command(Startups.IDS[posmod(Startups.IDS.find(_track)+step,Startups.IDS.size())])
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
		elif panel in ["pause","log","settings","guide","release","agents"]:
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
	if panel!="agents" and not _free_camera():
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragging = true
				_press = event.position
				_moved = false
			elif _dragging:
				_dragging = false
				if not _moved and current:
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
			if panel=="agents":
				studio.agents.zoom(step)
			else:
				studio.zoom(step)
	elif event is InputEventMouseMotion and _dragging:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_dragging = false
		elif _moved or event.position.distance_to(_press)>4.:
			_moved = true
			if panel=="agents":
				studio.agents.orbit(event.relative)
			else:
				studio.orbit(event.relative)

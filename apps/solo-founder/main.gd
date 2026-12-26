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
	var names := ["Alex","PickUp"]
	if ui.founder_field:
		names = [ui.founder_field.text,ui.company_field.text]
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
		"new": ui.setup_form(names)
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

func _save() -> void:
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
		"new","continue","pause","guide","settings","log":
			previous = panel
			panel = id
		"sound": sound = not sound
		"motion": motion = not motion
		"full":
			_fullscreen()
			return
		"start":
			sim.setup(ui.founder_field.text,ui.company_field.text)
			current = store.new_id()
			panel = ""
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
		"camera":
			camera_index = (camera_index+1)%CAMERAS.size()
		"reset":
			studio.reset()
		"agents","build","live":
			if not current or not _free_camera() or (id=="live" and not sim.published):
				return
			panel = id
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

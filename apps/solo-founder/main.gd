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
	var names := ["Alex","PickUp"]
	if ui.founder_field:
		names = [ui.founder_field.text,ui.company_field.text]
	ui.clear_view()
	ui.resize_to(get_viewport().get_visible_rect().size)
	var shot: String = "title"
	if current:
		shot = CAMERAS[camera_index]
		if sim.status != "playing":
			shot = sim.status
		elif sim.dilemma():
			shot = "story"
		elif action:
			shot = action
	studio.focus(shot,sim,motion)
	match panel:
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
		"build","pitch","scale","work":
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
			if not id.begins_with("slot"):
				return
			var slot: Dictionary = slots[id.substr(4).to_int()]
			if not sim.restore(slot.company):
				return
			camera_index = 0
			current = slot.id
			saved = true
			panel = ""
			previous = ""
	if sound:
		effects.pitch_scale = .74 if id in ["start","commit","option0","option1"] else 1.
		effects.play()
	redraw()

func _shortcut(key: int) -> void:
	if key == KEY_ESCAPE:
		_command("back")
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		if panel == "new":
			_command("start")
		elif panel == "continue" and slots:
			_command("slot0")
		elif panel in ["pause","log","settings","guide"]:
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
			if key == KEY_C:
				_command("camera")
			elif key >= KEY_1 and key <= KEY_4:
				_command(ACTIONS[key-KEY_1])

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_shortcut(event.keycode)
		return
	if not _free_camera():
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
					var item := studio.item_at(event.position)
					if item:
						_command(item)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			studio.zoom(-.08 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .08)
	elif event is InputEventMouseMotion and _dragging:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_dragging = false
		elif _moved or event.position.distance_to(_press)>4.:
			_moved = true
			studio.orbit(event.relative)

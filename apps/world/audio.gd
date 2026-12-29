extends Node

# Web Audio can stream the music outside the game download. The editor
# plays the same clips directly, with preferences separate from the race.
const PREFS := "user://world-sound.cfg"
const HAZARDS := {"bike":0.31,"tourists":0.62,"photo":0.60,"gull":0.34}
const MEDALS := {"bronze":0.82,"silver":0.96,"gold":1.12}
var web
var song: AudioStreamPlayer
var ambience: AudioStreamPlayer
var weather := ""
var preferences := ConfigFile.new()
var voices: Array[AudioStreamPlayer] = []
var silent := DisplayServer.get_name() == "headless"
var generation := 0

signal triggered(clip: String)

func _ready() -> void:
	if OS.has_feature("web"):
		web = JavaScriptBridge.get_interface("window")
	if web or silent:
		return
	if FileAccess.file_exists(PREFS):
		preferences.load(PREFS)
	song = AudioStreamPlayer.new()
	ambience = AudioStreamPlayer.new()
	add_child(song)
	add_child(ambience)
	_loop(song,"love-this-better-than-la")
	_levels()

func _loop(player: AudioStreamPlayer, clip: String) -> void:
	var track: AudioStreamMP3 = load("res://audio/"+clip+".mp3")
	track.loop = true
	player.stream = track
	player.play()

func begin(time: String) -> void:
	generation += 1
	if web:
		web.worldWeather(time)
	elif not silent and weather != time:
		_loop(ambience,time)
		_levels()
	weather = time

func _level(key: String) -> float:
	if preferences.get_value(key,"muted",false):
		return 0
	return preferences.get_value(key,"level",0.35 if key=="music" else 0.65)

func _levels() -> void:
	song.volume_linear = _level("music")
	ambience.volume_linear = _level("effects") * 0.24
	for player in voices:
		player.volume_linear = _level("effects") * player.get_meta("level")

func _unhandled_key_input(event: InputEvent) -> void:
	if web or silent or not event.pressed or event.echo:
		return
	var key := "effects" if event.shift_pressed else "music"
	match event.keycode:
		KEY_M, KEY_N:
			key = "music" if event.keycode == KEY_M else "effects"
			var mute := _level(key)>0
			preferences.set_value(key,"muted",mute)
			if not mute and _level(key)==0:
				preferences.erase_section_key(key,"level")
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			var change := -0.05 if event.keycode == KEY_BRACKETLEFT else 0.05
			preferences.set_value(key,"level",clampf(_level(key)+change,0,1))
			preferences.set_value(key,"muted",false)
		_:
			return
	_levels()
	preferences.save(PREFS)
	if key == "effects":
		cue("marker",0.42)

func cue(clip: String, level: float, rate := 1.0, delay := 0.0) -> void:
	triggered.emit(clip)
	if web:
		web.worldCue(clip,level,rate,delay)
		return
	if silent or _level("effects")==0:
		return
	if delay > 0:
		var race := generation
		await get_tree().create_timer(delay).timeout
		if generation != race or _level("effects")==0:
			return
	var player := AudioStreamPlayer.new()
	add_child(player)
	voices.append(player)
	player.set_meta("level",level)
	player.volume_linear = level * _level("effects")
	player.pitch_scale = rate
	player.stream = load("res://audio/"+clip+".wav")
	player.finished.connect(func():
		voices.erase(player)
		player.queue_free())
	player.play()

func obstacle(kind: String) -> void:
	if HAZARDS.has(kind):
		cue(kind,HAZARDS[kind])

func stride(before: float, after: float, speed: float) -> void:
	if speed > 0.6 and (before < PI) != (after < PI):
		var left := after < PI
		var pitch := 0.91 + minf(speed,10)*0.019
		cue("left" if left else "right",0.23 if left else 0.12,pitch)

func award(result: Dictionary, delay := 0.0) -> void:
	cue("medal",0.55,MEDALS[result.medal],delay)
	if result.title != "":
		cue("title",0.4,1.0,delay+0.65)
		if result.celebrate:
			cue("medal",0.34,1.5,delay+1.5)
	elif not result.unlocked.is_empty():
		cue("marker",0.32,1.18,delay+0.72)

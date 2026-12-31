extends Node

# The browser handles its own playback. Native runs keep sound only in memory.
const PREFS := "user://world-sound.cfg"
const LIBRARY := "https://audio.glowbom.com/apps/world/"
const TRACKS := {"original":"love-this-better-than-la","nylon":"nylon","instrumental":"instrumental","greece":"greece"}
const WEATHER := ["day","sunset","rain"]
const CLIPS := ["left","right","jump","land","bike","tourists","photo","gull","marker","gear","medal","title"]
var mix: Dictionary
var track_id := ""
var last_crossing := 0
var clips := {}
var retry_at := {}
var defaults: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://starter.json")).config.game.audio
var web
var song: AudioStreamPlayer
var ambience: AudioStreamPlayer
var weather := ""
var weather_clip := ""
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

func _url(clip: String) -> String:
	if mix.get("library",LIBRARY) != LIBRARY:
		return ""
	if clip in CLIPS:
		return LIBRARY+clip+".wav"
	if clip in WEATHER or clip in TRACKS.values():
		return LIBRARY+clip+".mp3"
	return ""

func _stream(clip: String) -> AudioStream:
	var url := _url(clip)
	if silent or url.is_empty():
		return null
	if clips.has(clip):
		return clips[clip]
	# Repeated footsteps must not start extra requests during a slow connection.
	if Time.get_ticks_msec() < retry_at.get(clip,0):
		return null
	var request := HTTPRequest.new()
	request.timeout = 15
	request.max_redirects = 0
	request.body_size_limit = 8*1024*1024
	add_child(request)
	retry_at[clip] = Time.get_ticks_msec()+30000
	var audio: AudioStream
	if request.request(url) == OK:
		var response: Array = await request.request_completed
		if response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200:
			if clip in CLIPS:
				audio = AudioStreamWAV.load_from_buffer(response[3])
			else:
				audio = AudioStreamMP3.load_from_buffer(response[3])
	request.queue_free()
	if audio:
		retry_at.erase(clip)
		if clip in CLIPS:
			clips[clip] = audio
	return audio

# Older setups can omit any mix setting. Never turn a setup value into
# a resource path until it has been matched to a built-in clip.
func _overlay(base: Dictionary, changes: Dictionary) -> void:
	for key in changes:
		if not base.has(key):
			continue
		if base[key] is Dictionary and changes[key] is Dictionary:
			_overlay(base[key],changes[key])
		elif not base[key] is Dictionary:
			base[key] = changes[key]

func configure(settings: Dictionary) -> void:
	mix = defaults.duplicate(true)
	_overlay(mix,settings)
	# Recognize the portable, fixed Greece soundtrack without ever passing
	# an imported URL to the native audio loader.
	var sources: Dictionary = settings.get("sources",{})
	if mix.library == LIBRARY and ["original","nylon","instrumental"].all(
			func(id): return sources.get(id) == LIBRARY+"greece.mp3"):
		mix.mode = "greece"

func begin(time: String, crossing: int) -> void:
	generation += 1
	weather = time
	var background: Dictionary = mix.ambience[time]
	weather_clip = background.clip if background.clip in WEATHER else time
	if web:
		web.worldWeather(crossing,weather_clip,background.volume/100.0)
		return
	var list: Array = mix.playlist
	var choice: String = mix.mode
	if choice == "shuffle":
		if last_crossing == crossing and track_id in list:
			choice = track_id
		else:
			var options := list.duplicate()
			if options.size()>1:
				options.erase(track_id)
			choice = options.pick_random()
	elif choice == "rotate":
		choice = list[(crossing-1)%list.size()]
	if not TRACKS.has(choice):
		choice = "original"
	last_crossing = crossing
	track_id = choice
	if not silent:
		_levels()

func _loop_if_changed(player: AudioStreamPlayer, clip: String) -> void:
	if player.get_meta("clip","") != clip:
		player.stop()
		player.stream = null
		player.set_meta("clip",clip)
	if player.stream or player.volume_linear == 0:
		return
	var track: AudioStreamMP3 = await _stream(clip)
	if track and player.get_meta("clip") == clip and player.volume_linear > 0:
		track.loop = true
		player.stream = track
		player.play()

func _level(key: String) -> float:
	if mix.get("library",LIBRARY) != LIBRARY or preferences.get_value(key,"muted",false):
		return 0
	return preferences.get_value(key,"level",mix[key+"Volume"]/100.0)

func _levels() -> void:
	song.volume_linear = _level("music")
	ambience.volume_linear = _level("effects") * mix.ambience[weather].volume/100.0
	_loop_if_changed(song,TRACKS[track_id])
	_loop_if_changed(ambience,weather_clip)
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
				preferences.set_value(key,"level",0.35 if key=="music" else 0.30)
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			var change := -0.05 if event.keycode == KEY_BRACKETLEFT else 0.05
			preferences.set_value(key,"level",clampf(_level(key)+change,0,1))
			preferences.set_value(key,"muted",false)
		_:
			return
	_levels()
	preferences.save(PREFS)
	if key == "effects":
		cue("marker")

func cue(event: String, speed := 1.0, delay := 0.0) -> void:
	var effect: Dictionary = mix.effects[event]
	var clip: String = effect.clip
	if not clip in CLIPS or effect.volume == 0 or _url(clip).is_empty():
		return
	var level: float = effect.volume/100.0
	var rate: float = effect.pitch * speed
	triggered.emit(clip)
	if web:
		web.worldCue(clip,level,rate,delay)
		return
	if silent or _level("effects")==0:
		return
	var race := generation
	var started := Time.get_ticks_msec()
	var stream := await _stream(clip)
	if not stream or generation != race:
		return
	var elapsed := (Time.get_ticks_msec()-started)/1000.0
	if clip in ["left","right"] and elapsed > 0.18:
		return
	if delay > elapsed:
		await get_tree().create_timer(delay-elapsed).timeout
	if generation != race or _level("effects")==0:
		return
	var player := AudioStreamPlayer.new()
	add_child(player)
	voices.append(player)
	player.set_meta("level",level)
	player.volume_linear = level * _level("effects")
	player.pitch_scale = rate
	player.stream = stream
	player.finished.connect(func():
		voices.erase(player)
		player.queue_free())
	player.play()

func obstacle(kind: String) -> void:
	if kind in ["bike","tourists","photo","gull"]:
		cue(kind)

func stride(before: float, after: float, speed: float) -> void:
	if speed > 0.6 and (before < PI) != (after < PI):
		var left := after < PI
		var pitch := 0.91 + minf(speed,10)*0.019
		cue("left" if left else "right",pitch)

func award(result: Dictionary, delay := 0.0) -> void:
	cue(result.medal,1.0,delay)
	if result.title != "":
		cue("title",1.0,delay+0.65)
		if result.celebrate:
			cue("celebration",1.0,delay+1.5)
	elif not result.unlocked.is_empty():
		cue("unlock",1.0,delay+0.72)

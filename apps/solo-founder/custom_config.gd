extends RefCounted
## The game tree owns decoded pictures and fonts, including in headless runs.
## Only the pack manager installs data.
const SECTIONS := ["profile","team","scene","startups","ventures","business","scenarios","requests","campaigns","story","locations","career","publicity","appearances","workplace","programs","gameplay","office","presentation","ui"]
const KEY := &"solo_founder_content"

static func _state() -> Dictionary:
	var tree := Engine.get_main_loop()
	if not tree.has_meta(KEY):
		tree.set_meta(KEY,{"defaults":{},"sections":{},"images":{},"fonts":{},"cache":{}})
	return tree.get_meta(KEY)

static func defaults(key: String) -> Dictionary:
	var cache: Dictionary = _state().defaults
	if not cache.has(key):
		assert(key in SECTIONS or key=="animations")
		cache[key] = JSON.parse_string(FileAccess.get_file_as_string("res://custom/"+key+".json"))
	return cache[key]

# File names come from the built-in directory. A pack can only select a key
# in this catalog or supply its own JSON, never supply a resource path.
static func catalog() -> Dictionary:
	var cache: Dictionary = _state().defaults
	if not cache.has("models"):
		var library := {}
		for file in DirAccess.get_files_at("res://custom/models"):
			if file.ends_with(".json"):
				var path := "models/"+file
				library[path] = JSON.parse_string(FileAccess.get_file_as_string("res://custom/"+path))
		cache.models = library
	return cache.models

static func model(path: String) -> Dictionary:
	var supplied: Dictionary = _state().sections.get("models",{})
	if supplied.has(path):
		return supplied[path]
	return catalog().get(path,{})

static func model_cache() -> Dictionary:
	return _state().cache

static func section(key: String) -> Dictionary:
	var sections: Dictionary = _state().sections
	if sections.has(key):
		return sections[key]
	return defaults(key)

static func image(path: String, fallback: Texture2D = null) -> Texture2D:
	return _state().images.get(path, fallback)

static func font(path: String) -> Font:
	return _state().fonts.get(path)

static func install(sections: Dictionary, images: Dictionary, fonts := {}) -> void:
	var state := _state()
	state.sections = sections
	state.images = images
	state.fonts = fonts
	state.cache = {}

static func reset() -> void:
	install({}, {})

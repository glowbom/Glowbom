extends RefCounted
## Keep settings on the running game tree. The tree releases decoded pictures
## on shutdown, including in headless runs. Only the pack manager installs data.
const SECTIONS := ["profile","team","scene","startups","story"]
const KEY := &"solo_founder_content"

static func _state() -> Dictionary:
	var tree := Engine.get_main_loop()
	if not tree.has_meta(KEY):
		tree.set_meta(KEY,{"defaults":{},"sections":{},"images":{}})
	return tree.get_meta(KEY)

static func defaults(key: String) -> Dictionary:
	var cache: Dictionary = _state().defaults
	if not cache.has(key):
		assert(key in SECTIONS)
		cache[key] = JSON.parse_string(FileAccess.get_file_as_string("res://custom/"+key+".json"))
	return cache[key]

static func section(key: String) -> Dictionary:
	var sections: Dictionary = _state().sections
	if sections.has(key):
		return sections[key]
	return defaults(key)

static func image(path: String, fallback: Texture2D = null) -> Texture2D:
	return _state().images.get(path, fallback)

static func install(sections: Dictionary, images: Dictionary) -> void:
	var state := _state()
	state.sections = sections
	state.images = images

static func reset() -> void:
	install({}, {})

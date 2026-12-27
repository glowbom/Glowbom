extends RefCounted
## Per installed pack. Cached face resources and colors are invalidated on
## preview, discard and reset by Config.install like the model catalog.
const Config := preload("res://custom_config.gd")
const BARLOW := preload("res://fonts/Barlow-SemiBold.ttf")
const ANTON := preload("res://fonts/Anton-Regular.ttf")

static func face(name: String) -> Font:
	match name:
		"barlow": return BARLOW
		"anton": return ANTON
		"default": return ThemeDB.fallback_font
	return Config.font(name)

static func current(original := false) -> Dictionary:
	var cache := Config.model_cache()
	var key := "ui_original" if original else "ui_active"
	if not cache.has(key):
		var ui := Config.defaults("ui") if original else Config.section("ui")
		var colors := {}
		for id in ui.colors:
			colors[id] = Color(ui.colors[id])
		cache[key] = {"colors":colors, "ui":ui, "body":face(ui.fonts.body), "display":face(ui.fonts.display),
			"fit_text":ui.fonts!=Config.defaults("ui").fonts}
	return cache[key]

# Fixed-height controls need a maximum line height even with unfamiliar metrics.
# Scrolling paragraphs have a natural height and can grow without this bound.
static func fitted(font: Font, pixels: int, height: float) -> int:
	if height>0. and font.get_height(pixels)>height:
		return maxi(10,floori(pixels*height/font.get_height(pixels)))
	return pixels

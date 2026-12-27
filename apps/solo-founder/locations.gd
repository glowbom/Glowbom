extends RefCounted
## The selected slot belongs to the company. Its title, view and menu come
## from the active pack. Empty selection preserves earlier packs' settings.
const Config := preload("res://custom_config.gd")
const Lunch := preload("res://lunch.gd")
const IDS := ["sf","drama","brazil","nyc","london","stockholm","tokyo","singapore","sydney"]
const SELECTION := &"solo_founder_city"

static func select(id: String) -> void:
	Engine.get_main_loop().set_meta(SELECTION,id if id in IDS else "")

static func _selected() -> String:
	return Engine.get_main_loop().get_meta(SELECTION,"")

static func current() -> String:
	var choice := _selected()
	return choice if choice else Config.section("locations").default

static func title(id := "") -> String:
	if id in IDS:
		return Config.section("locations")[id].title
	if not _selected():
		var location: String = Config.section("profile").get("location","")
		if location and location != Config.defaults("profile").location:
			return location
	return Config.section("locations")[current()].title

static func sky_path() -> String:
	var legacy: String = Config.section("scene").get("sky","")
	if not _selected() and legacy:
		return legacy
	return Config.section("locations")[current()].sky

static func framing() -> Vector3:
	var frame: Array = Config.section("locations")[current()].framing
	# Imported scenes authored before location selection expect the original lens.
	if not _selected() and Config.section("scene").get("sky",""):
		frame = Config.defaults("locations").sf.framing
	return Vector3(frame[0],frame[1],frame[2])

static func menu(day: int) -> Dictionary:
	var meals: Array = Config.section("locations")[current()].menu
	return meals[maxi(0,day-1) % meals.size()]

static func _label(value: Variant, limit: int) -> bool:
	return value is String and value.length() <= limit and not value.is_empty() \
		and value.strip_edges() == value and value.strip_escapes() == value

static func validate(data: Dictionary, images: Dictionary) -> String:
	if data.get("default") not in IDS:
		return "Choose a locations.default ID from "+", ".join(IDS)+"."
	for id in IDS:
		var city: Variant = data.get(id)
		if not city is Dictionary or not _label(city.get("title"),36):
			return "Use a title of 1–36 characters for locations."+id+"."
		if not city.get("sky") is String or (city.sky and not images.get(city.sky) is Texture2D):
			return "Use an included image or an empty sky in locations."+id+"."
		if not city.get("framing") is Array or city.framing.size()!=3:
			return "Use [x, y, width] for the panorama framing in locations."+id+"."
		for i in 3:
			var value: Variant = city.framing[i]
			var minimum := .2 if i==2 else 0.
			if not (value is int or value is float) or not is_finite(value) or value<minimum or value>1.:
				return "Use x and y from 0–1 and width from 0.2–1 for locations."+id+".framing."
		if not city.get("menu") is Array or city.menu.is_empty() or city.menu.size() > 31:
			return "List 1–31 lunches in locations."+id+".menu."
		for meal in city.menu:
			if not meal is Dictionary or meal.size()!=3 or not _label(meal.get("name"),42) \
					or meal.get("dish") not in Lunch.DISHES or meal.get("drink") not in Lunch.DRINKS:
				return "Each lunch in "+id+" needs a name (1–42 characters), dish and drink from LOCATIONS.txt."
	return ""

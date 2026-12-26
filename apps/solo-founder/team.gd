extends RefCounted
## Stable roster order also indexes the job assignments in a save.
const Config := preload("res://custom_config.gd")
const IDS := ["pulse", "bruna", "athina", "g", "glowbi", "luiza", "herakles", "calliope", "aristotle", "fernanda", "jessica", "gilberto"]
const BUILTIN_PORTRAITS := [
	preload("res://portraits/Pulse.png"), preload("res://portraits/Bruna.png"),
	preload("res://portraits/Athina.png"), preload("res://portraits/G.png"),
	preload("res://portraits/Glowbi.png"), preload("res://portraits/Luiza.png"),
	preload("res://portraits/Herakles.png"), preload("res://portraits/Calliope.png"),
	preload("res://portraits/Aristotle.png"), preload("res://portraits/Fernanda.png"),
	preload("res://portraits/Jessica.png"), preload("res://portraits/Gilberto.png")
]
const MEMBERS := [[0,1,2,3,4,5], [6,7,8,9], [10,11]]

static var ROOMS: Array:
	get: return Config.section("team").rooms
static var NAMES: Array:
	get:
		var members: Dictionary = Config.section("team").members
		var names := []
		for id in IDS:
			names.append(members[id].name)
		return names

static var PORTRAITS: Array:
	get:
		var members: Dictionary = Config.section("team").members
		var portraits := []
		for i in IDS.size():
			portraits.append(Config.image(members[IDS[i]].portrait, BUILTIN_PORTRAITS[i]))
		return portraits

static var SPECIALTIES: Dictionary:
	get:
		var members: Dictionary = Config.section("team").members
		var specialties := {}
		for i in IDS.size():
			var specialty: String = members[IDS[i]].specialty
			if specialty:
				specialties[i] = specialty
		return specialties

static func room(index: int) -> int:
	return 0 if index < 6 else (1 if index < 10 else 2)

static func tool(index: int) -> String:
	return Config.section("team").members[IDS[index]].tool

static func profile(index: int) -> String:
	return Config.section("team").members[IDS[index]].host

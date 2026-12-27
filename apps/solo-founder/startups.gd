extends RefCounted
## Stable save keys, keyboard order and built-in artwork slots.
const IDS := ["ping", "rides", "inbox", "orbit", "robots", "clips", "bakery", "language"]
const NEW_IDS := ["model","voice","cinema","sketch","service","replay","dex","earth"]
const ALL_IDS := NEW_IDS + IDS
const Config := preload("res://custom_config.gd")

# Read the current pack at use time so a reset immediately restores every card.
static func lineup(track: String) -> Array:
	return Config.section("business").order if track in NEW_IDS else IDS

static func card(track: String) -> Dictionary:
	return Config.section("ventures" if track in NEW_IDS else "startups")[track]

static func column(field: String) -> Dictionary:
	var result := column_new(field)
	for id in IDS:
		result[id] = card(id)[field]
	return result

static func column_new(field: String) -> Dictionary:
	var result := {}
	for id in NEW_IDS:
		result[id] = card(id)[field]
	return result

static var TITLES: Dictionary:
	get: return column("title")
static var DEFAULTS: Dictionary:
	get: return column("company")
static var PITCHES: Dictionary:
	get: return column("pitch")
static var SECTORS: Dictionary:
	get: return column("sector")
static var QUESTIONS: Dictionary:
	get: return column("question")
static var CUSTOMERS: Dictionary:
	get: return column("customer")
static var REQUESTS: Dictionary:
	get: return column("request")
static var PLANS: Dictionary:
	get: return column("plan")

static func pitches() -> Dictionary:
	var empty := {}
	for id in ALL_IDS:
		empty[id] = ""
	return empty

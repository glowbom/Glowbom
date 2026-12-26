extends RefCounted
## Stable save keys, keyboard order and built-in artwork slots.
const IDS := ["ping", "rides", "inbox", "orbit", "robots", "clips", "bakery", "language"]
const Config := preload("res://custom_config.gd")

# Read the current pack at use time so a reset immediately restores every card.
static func column(field: String) -> Dictionary:
	var cards := Config.section("startups")
	var result := {}
	for id in IDS:
		result[id] = cards[id][field]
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
	for id in IDS:
		empty[id] = ""
	return empty

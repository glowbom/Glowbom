extends RefCounted
## Stable roster order also indexes the job assignments in a save.
const NAMES := [
	"Pulse", "Bruna", "Athina", "G", "Glowbi", "Luiza",
	"Herakles", "Calliope", "Aristotle", "Fernanda", "Jessica", "Gilberto",
]
const PORTRAITS := [
	preload("res://portraits/Pulse.png"), preload("res://portraits/Bruna.png"),
	preload("res://portraits/Athina.png"), preload("res://portraits/G.png"),
	preload("res://portraits/Glowbi.png"), preload("res://portraits/Luiza.png"),
	preload("res://portraits/Herakles.png"), preload("res://portraits/Calliope.png"),
	preload("res://portraits/Aristotle.png"), preload("res://portraits/Fernanda.png"),
	preload("res://portraits/Jessica.png"), preload("res://portraits/Gilberto.png")
]
const ROOMS := ["Local AI", "Remote OSS", "ChatGPT Dots"]
const MEMBERS := [[0,1,2,3,4,5], [6,7,8,9], [10,11]]
const LOCAL_TOOLS := ["Hermes", "Hermes", "Hermes", "Claude Code", "Grok Build", "Grok Build"]
const LOCAL_HOSTS := ["Lenovo laptop · Windows / WSL", "Mac", "Omarchy", "MacBook Pro", "Mac", "Mac mini M1 · Omarchy"]
const SPECIALTIES := {0:"Growth", 1:"Operations", 3:"Engineering", 4:"Engineering"}

static func room(index: int) -> int:
	return 0 if index<6 else (1 if index<10 else 2)

static func tool(index: int) -> String:
	match room(index):
		0: return LOCAL_TOOLS[index]
		1: return "Grok Bot"
		_: return "ChatGPT Dots"

static func profile(index: int) -> String:
	return LOCAL_HOSTS[index] if index<6 else ("Remote OSS via Grok Bot" if index<10 else "ChatGPT Dots")

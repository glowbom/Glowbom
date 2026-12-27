extends RefCounted
## Local prompts connect the founder's words to a measurable customer test.
const Startups := preload("res://startups.gd")
static var SEEDS: Dictionary:
	get: return Startups.column("ideas")

static var AUDIENCE: Dictionary:
	get: return CLASSIC_AUDIENCE.merged(Startups.column_new("audiences"))
static var FIRST_TEST: Dictionary:
	get: return CLASSIC_TEST.merged(Startups.column_new("advice"))
static var BUTTONS: Dictionary:
	get:
		var names := CLASSIC_BUTTONS.duplicate()
		for id in Startups.NEW_IDS:
			names[id] = Startups.card(id).demo.action[0]
		return names

const CLASSIC_AUDIENCE := {
	"ping":["New players","Team captains","Ball in hand","Regulars"],
	"rides":["First riders","In a rush","One hand","Frequent fans"],
	"inbox":["New sellers","Drop day","Packing orders","Busy inboxes"],
	"orbit":["Lookouts","On patrol","Radio in hand","Night crews"],
	"robots":["New hires","Rush orders","Box in hand","Shift leads"],
	"clips":["New editors","Live on air","One hand","Daily creators"],
	"bakery":["New visitors","On the train","One hand","Regulars"],
	"language":["New readers","Quick taps","One hand","Fast review"],
}

static func group(idea: String) -> int:
	# The four authored prompts map to four tests even in translated packs.
	for id in Startups.NEW_IDS:
		var index: int = Startups.card(id).ideas.find(idea)
		if index >= 0:
			return index
	var pitch := " "+idea.to_lower()+" "
	for mark in [".", ",", "!", "?", "’", ":", "-"]:
		pitch = pitch.replace(mark, " ")
	for clue in ["one hand","one-hand","thumb","left hand","right hand","stroller","hands full"]:
		if pitch.contains(clue):
			return 2
	for clue in ["regular"," again ","favorite"," review","repeat","every ","same ","daily","usual"]:
		if pitch.contains(clue):
			return 3
	for clue in ["tap","commut"," train","quick"," bus ","rush"," ride ","subway","fast","moving","on the go"]:
		if pitch.contains(clue):
			return 1
	return 0

const CLASSIC_BUTTONS := {
	"ping":"Ping", "rides":"Request",
	"inbox":"Draft", "orbit":"Scan", "robots":"Dispatch", "clips":"Cut", "bakery":"Order", "language":"Reveal",
}
const CLASSIC_TEST := {
	"ping": "Leave room for the group name and the time your players can meet.",
	"rides": "Make the map wide enough to check the suggested car and fare.",
	"inbox": "Show enough of the ticket to check the AI draft against the question.",
	"orbit": "Give the scan room to show both the ridge and the confidence estimate.",
	"robots": "Leave room for the route and the estimated time to the truck.",
	"clips": "Make the frame large enough to check the moment the editor picked.",
	"bakery": "Give the pastry card room for its price and predicted pickup wait.",
	"language": "Make the word card wide enough to read the tutor’s clue and answer.",
}

static func advice(track: String, idea: String) -> String:
	match group(idea):
		1: return "Give the smallest button more space so a hurried tap still lands."
		2: return "Put %s near the bottom of the screen, within reach of a thumb."%BUTTONS[track]
		3: return "Cut extra controls and make the next step easy to find."
		_: return FIRST_TEST[track]

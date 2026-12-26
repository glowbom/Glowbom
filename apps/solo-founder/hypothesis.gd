extends RefCounted
## Local prompts connect the founder's words to a measurable customer test.
const SEEDS := {
	"ping": [
		"Help new players see who is free at the suggested game time.",
		"Pick the largest group and invite them with one tap.",
		"Let the captain approve a time with one hand on the ball.",
		"Match the same teammates even when their schedules change.",
	],
	"rides": [
		"Show new fans why the suggested car has room for their group.",
		"Rank pickups by detour before the crowd hits the rush.",
		"Check the fare with one hand while holding a poster.",
		"Help regular fans find a shorter detour after each show.",
	],
	"inbox": [
		"Show new sellers which shop rule backs up each reply.",
		"Turn a restock question into a checked reply in two taps.",
		"Approve AI drafts with one hand while packing boxes.",
		"Group repeat questions and let sellers check the drafts.",
	],
	"orbit": [
		"Help new lookouts see which heat readings stand out.",
		"Show confidence on a moving patrol truck before anyone sends an alert.",
		"Let a ranger check the scan with one hand on the radio.",
		"Help crews review cloudy images beside clearer scans.",
	],
	"robots": [
		"Show new hires why the robot chose a longer route.",
		"Compare the queue and the detour before dispatching a rush order.",
		"Let the lead approve the faster route with one hand on a box.",
		"Let shift leads review the minutes saved on each route.",
	],
	"clips": [
		"Show new editors why chat and game action point to one play.",
		"Let a streamer approve an automatic highlight with a tap.",
		"Edit a suggested clip with one hand still on the mouse.",
		"Find the best play in each daily stream.",
	],
	"bakery": [
		"Use a queue forecast to help commuters get breakfast before the train.",
		"Offer a quieter pickup to parents ordering with one hand.",
		"Warn regulars when the usual pickup time gets busy.",
		"Help new visitors spot the shortest predicted queue.",
	],
	"language": [
		"Give beginners a clue for the next Spanish word.",
		"Reveal a clue with one quick tap before the bus arrives.",
		"Let travelers practice hard words with one hand.",
		"Help classmates review words they missed before a quiz.",
	],
}
const AUDIENCE := {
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

const BUTTONS := {
	"ping":"Ping", "rides":"Request",
	"inbox":"Draft", "orbit":"Scan", "robots":"Dispatch", "clips":"Cut", "bakery":"Order", "language":"Reveal",
}
const FIRST_TEST := {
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

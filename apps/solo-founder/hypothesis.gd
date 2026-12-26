extends RefCounted
## Local prompts connect the founder's words to a measurable customer test.
const SEEDS := {
	"ping": [
		"Show new players which group is meeting at the court.",
		"Let the captain ping the whole squad with a single tap.",
		"Call the crew with one hand while carrying a basketball.",
		"Get the same friends together for a sunset game every Thursday.",
	],
	"rides": [
		"Help first-time riders see which cars are going their way.",
		"Find a seat in a rush before the crowd leaves the arena.",
		"Request a ride with one hand while holding a merch bag.",
		"Match regular concertgoers heading across the same bridge.",
	],
	"inbox": [
		"Help new sellers catch the difference between a return and an exchange.",
		"Give a shop owner two taps to answer a sold-out size request.",
		"Let sellers reply with one hand while packing orders.",
		"Flag repeat questions so a team can clear a full inbox by noon.",
	],
	"orbit": [
		"Make it easy for new lookouts to spot smoke against dark terrain.",
		"Let a crew on a moving fire truck scan the next ridge.",
		"Let a ranger scan with one hand while holding a radio.",
		"Give night crews a quick way to review areas they already watch.",
	],
	"robots": [
		"Let new hires read a robot’s route before it leaves the dock.",
		"Put a rush delivery on the next robot in one tap.",
		"Send a robot with one hand while carrying a parcel.",
		"Let shift leads review routes for the last truck of the night.",
	],
	"clips": [
		"Show first-time editors the frame where the crowd went wild.",
		"Let streamers cut a clip with a tap between rounds.",
		"Let creators edit with one hand while keeping the other on the mouse.",
		"Give daily streamers a way to collect their best takes before signing off.",
	],
	"bakery": [
		"Help commuters order breakfast before their train arrives.",
		"Help parents order with one hand while pushing a stroller.",
		"Give regulars a fast way to order the same pastry every Friday.",
		"Show new visitors what each pastry looks like before they buy.",
	],
	"language": [
		"Help beginners learn the Spanish words for things they see outside.",
		"Let students learn a word in one quick tap on the bus.",
		"Give travelers a way to practice Spanish with one hand.",
		"Help classmates review tricky words together before a quiz.",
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
	"ping":"Give the group card room to show who’s in before the court fills up.",
	"rides":"Draw a wide route map so people can see the pickup and destination.",
	"inbox":"Leave room on the ticket to read the question and the reply together.",
	"orbit":"Draw a wide satellite tile. Crews need to see the whole ridge.",
	"robots":"Give the route map enough room to show the robot’s destination.",
	"clips":"Make the frame big enough to spot the exact moment to cut.",
	"bakery":"Draw a big pastry card so people can compare the menu at a glance.",
	"language":"Draw a big word card. Leave room for the Spanish and the translation.",
}

static func advice(track: String, idea: String) -> String:
	match group(idea):
		1: return "Give the smallest button more space so a hurried tap still lands."
		2: return "Put %s near the bottom of the screen, within reach of a thumb."%BUTTONS[track]
		3: return "Cut extra controls and make the next step easy to find."
		_: return FIRST_TEST[track]

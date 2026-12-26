extends RefCounted
## Original, offline pitches. IDs are stable save keys. Their order also maps to
## the keyboard shortcuts and the frames of the startup artwork.
const IDS := ["ping", "rides", "inbox", "orbit", "robots", "clips", "bakery", "language"]
const TITLES := {
	"ping": "AI game planner",
	"rides": "AI ride pooling",
	"inbox": "AI reply desk",
	"orbit": "AI fire watch",
	"robots": "AI fleet routing",
	"clips": "AI highlight cuts",
	"bakery": "AI bake planner",
	"language": "AI Spanish tutor",
}
const DEFAULTS := {
	"ping": "Court Call", "rides": "Encore Pool",
	"inbox": "Dropdesk", "orbit": "Ember Orbit", "robots": "Dock Rally",
	"clips": "Peak Reel", "bakery": "PickUp", "language": "Lingo",
}
const PITCHES := {
	"ping": "Find when friends can play. Start a game with one tap.",
	"rides": "Match concert fans by route, seats and detour.",
	"inbox": "Turn shop policies into replies a seller can approve.",
	"orbit": "Find hot spots in satellite images, even on cloudy days.",
	"robots": "Route robots around queues before the truck leaves.",
	"clips": "Find the play that made chat explode and cut a reel.",
	"bakery": "Predict the bakery rush and offer a shorter wait.",
	"language": "Coach students on the Spanish words they forget.",
}
const SECTORS := {
	"ping": "SOCIAL", "rides": "MOBILITY",
	"inbox": "AI SUPPORT", "orbit": "SPACE", "robots": "ROBOTICS",
	"clips": "CREATORS", "bakery": "FOOD", "language": "EDUCATION",
}
# The uncertainty behind each idea shows up before the player commits.
const QUESTIONS := {
	"ping": "Will players trust a suggested game time if their closest friend can’t make it?",
	"rides": "Can you find enough room for a group without sending the car miles out of its way?",
	"inbox": "What will keep an AI draft from promising a refund the shop can’t offer?",
	"orbit": "What tells a ranger to double-check a low-confidence scan?",
	"robots": "When does a longer route beat waiting behind other robots?",
	"clips": "Does a spike in chat belong to the big play or the reaction that followed it?",
	"bakery": "What happens when everyone books the quietest pickup time?",
	"language": "How soon should a tutor bring back a word a student forgot?",
}
const CUSTOMERS := {
	"ping": "JAY   /   TEAM CAPTAIN", "rides": "LIV   /   CONCERTGOER",
	"inbox": "JUNE   /   SNEAKER SHOP OWNER",
	"orbit": "ELI   /   FOREST RANGER",
	"robots": "MINA   /   NIGHT SHIFT LEAD",
	"clips": "RIN   /   STREAMER",
	"bakery": "MAYA   /   BAY BAKERY",
	"language": "SOFÍA   /   SPANISH TEACHER",
}
const REQUESTS := {
	"ping": "The court’s free for half an hour. Find when the most friends can play and let me invite them with one tap.",
	"rides": "Five thousand people just left the concert. Can you find seats going my way without a long detour?",
	"inbox": "We sold out in a minute. Can AI read our shop rules and draft replies I can check before sending?",
	"orbit": "A hiker saw smoke over the ridge. Can you flag heat on the satellite image and tell me how sure you are?",
	"robots": "Our last truck leaves in eight minutes. Should the robot wait in aisle four or take the long way around?",
	"clips": "I landed the trick six hours into my stream. Can you find it from the game action and the chat?",
	"bakery": "My ovens can’t keep up at nine. Can you predict the rush and steer the next order to a quieter pickup?",
	"language": "My students have ten minutes on the bus. Can a tutor tell which Spanish words need another try?",
}
const PLANS := {
	"ping": "I’ll match free time across Jay’s team. Draw a group card and a Ping button. Jay chooses when to invite them.",
	"rides": "I’ll rank cars by spare seats and detour. Draw a route and a Request button so Liv can choose her match.",
	"inbox": "I’ll sort tickets by topic and check the shop policy. Draw the ticket and a button to draft, then send.",
	"orbit": "I’ll compare heat with the surrounding terrain. Draw the tile and a Scan button. Eli decides whether to alert the crew.",
	"robots": "I’ll compare travel and wait times. Draw a route map and a Dispatch button so Mina can send the robot.",
	"clips": "I’ll rank chat spikes against the action. Draw a frame and a Cut button. Rin can check the edit before exporting.",
	"bakery": "I’ll forecast the counter queue. Draw a pastry card and an Order button. Tap the card to try my suggested time.",
	"language": "I’ll remember which words need practice. Draw a word card and a Reveal button. Sofía can try the tutor herself.",
}

static func pitches() -> Dictionary:
	var empty := {}
	for id in IDS:
		empty[id] = ""
	return empty

extends RefCounted
## Original, offline pitches. IDs are stable save keys. Their order also maps to
## the keyboard shortcuts and the frames of the startup artwork.
const IDS := ["ping", "rides", "inbox", "orbit", "robots", "clips", "bakery", "language"]
const TITLES := {
	"ping": "One-tap plans", "rides": "Shared rides",
	"inbox": "Inbox agent", "orbit": "Wildfire watch", "robots": "Robot dispatch",
	"clips": "Clip studio", "bakery": "Bakery pickup", "language": "Spanish flashcards",
}
const DEFAULTS := {
	"ping": "Court Call", "rides": "Encore Pool",
	"inbox": "Dropdesk", "orbit": "Ember Orbit", "robots": "Dock Rally",
	"clips": "Peak Reel", "bakery": "PickUp", "language": "Lingo",
}
const PITCHES := {
	"ping": "Get a pickup game going with one tap. Skip the group chat.",
	"rides": "Match fans leaving a concert so they can split a ride home.",
	"inbox": "Draft AI replies to 500 shoppers on a sneaker drop day.",
	"orbit": "Spot wildfires from space and alert nearby forest crews.",
	"robots": "Race warehouse robots to load the last truck of the night.",
	"clips": "Cut a six-hour stream into a highlight while fans watch.",
	"bakery": "Let commuters skip the line for fresh pastries between trains.",
	"language": "Turn a ten-minute bus ride into a daily Spanish lesson.",
}
const SECTORS := {
	"ping": "SOCIAL", "rides": "MOBILITY",
	"inbox": "AI SUPPORT", "orbit": "SPACE", "robots": "ROBOTICS",
	"clips": "CREATORS", "bakery": "FOOD", "language": "EDUCATION",
}
# The uncertainty behind each idea shows up before the player commits.
const QUESTIONS := {
	"ping": "A whole campus might try it once. What will bring friends back next week?",
	"rides": "Thousands of fans want a ride at once. Can you get enough drivers to show up?",
	"inbox": "Speed sells, but would you trust a bot to promise a refund in your name?",
	"orbit": "Every minute counts. How will a ranger tell a real fire from a false alarm?",
	"robots": "Can the night shift move more orders without racing through crowded aisles?",
	"clips": "Can you find the best ten seconds while everyone is still watching?",
	"bakery": "If everyone skips the line, how will the baker handle a hundred pickups at once?",
	"language": "The ride is short. Can you make a lesson worth coming back to every day?",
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
	"ping": "The court’s free for half an hour. By the time the group chat agrees, it’ll be gone. Can I call everyone in one tap?",
	"rides": "Five thousand people just left the show. Half of us are going across the bridge. Can we split a ride?",
	"inbox": "The drop sold out in a minute. Can AI draft my replies and let me check each one before it goes out?",
	"orbit": "A hiker saw smoke over the ridge. Can you scan the satellite image and get a warning to my crew?",
	"robots": "The truck leaves in eight minutes. I’ve got three robots sitting idle. Can you send one down aisle four?",
	"clips": "I just landed the trick on my last try. Can I cut that moment out of the stream while everyone’s still here?",
	"bakery": "The line’s out the door again. Can people order on the train and just grab their bag?",
	"language": "My students get ten minutes on the bus. Can you help them learn Spanish on the ride?",
}
const PLANS := {
	"ping": "I’ll round up Jay’s friends. Draw a group card and a ping button. Let’s see who shows up.",
	"rides": "I’ll find a driver with empty seats. Draw a route and a request button. Liv needs a match before the crowd clears.",
	"inbox": "I’ll grab a few messages. Draw a ticket and a button to draft a reply. June gets the final say.",
	"orbit": "I’ll get the images. You draw a map and a scan button. Let’s see what’s on the other side of that ridge.",
	"robots": "I’ll find a free robot. Draw the route and a dispatch button. Let’s catch that truck.",
	"clips": "I’ll cue up the landing. Draw a preview and a button to cut the clip. Let’s get it out tonight.",
	"bakery": "I’ll talk to the baker. You draw the first screen. Let’s see if we can get one order through.",
	"language": "I’ll get the first word list. You draw the cards. Let’s try it before the afternoon bus.",
}

static func pitches() -> Dictionary:
	var empty := {}
	for id in IDS:
		empty[id] = ""
	return empty

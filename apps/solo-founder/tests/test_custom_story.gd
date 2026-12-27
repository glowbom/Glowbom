extends SceneTree
## Exercise the same merged dictionaries installed by the ZIP importer.
const StoryPack := preload("res://story_pack.gd")
const Config := preload("res://custom_config.gd")
const Startups := preload("res://startups.gd")
const Company := preload("res://company.gd")
const Hypothesis := preload("res://hypothesis.gd")
const Opening := preload("res://opening.gd")
const Meeting := preload("res://meeting_view.gd")
const Team := preload("res://team.gd")
var failures := 0

func _expect(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ", message)
		failures += 1

func _initialize() -> void:
	var cards := Config.defaults("startups").duplicate(true)
	var story := Config.defaults("story").duplicate(true)
	_expect(StoryPack.validate(cards, story, {}).is_empty(), "Validate built-in content")
	_invalid(cards, story)
	var effects := _decisions(false)
	for id in Startups.IDS:
		for key in story.milestones[id]:
			story.milestones[id][key] = {"title": id + " " + key, "text": "{founder} joined {company} in {location}.",
				"primary": "Option A", "other": "Option B"}
	cards.ping.company = "Night Shift"
	cards.ping.title = "Overtime"
	cards.ping.image = "images/court.png"
	cards.ping.pitch = "Call friends after work."
	cards.ping.ideas[0] = "Invite new night players."
	cards.ping.market.gig = "Paint the court."
	cards.ping.request = "Who can play at {location}?"
	story.prologue.message = "{founder}, {request} 100% %s"
	story.meetings.chats.ping = [["Ready, {second}?", "Yes, {first}!"]]
	story.meetings.welcome.ping = "We play tonight."
	story.meetings.answers[1] = "Count me in."
	var picture := ImageTexture.create_from_image(Image.create(4, 2, false, Image.FORMAT_RGBA8))
	var images := {"images/court.png": picture}
	_expect(StoryPack.validate(cards, story, images).is_empty(), "Accept a rewritten story and picture")
	var profile := Config.defaults("profile").duplicate()
	profile.location = "Harbor Park"
	var team := Config.defaults("team").duplicate(true)
	team.members.pulse.name = "Sol"
	Config.install({"startups": cards, "story": story, "profile": profile, "team": team}, images)
	_expect(Startups.TITLES.ping == "Overtime" and Startups.PITCHES.ping == cards.ping.pitch, "Change title and pitch")
	_expect(Hypothesis.SEEDS.ping[0] == cards.ping.ideas[0], "Change brainstorm suggestions")
	_expect(_decisions(true) == effects and effects.size() == 64, "Preserve all 64 choice effects")
	_intro(picture)
	_meetings()
	Config.reset()
	_expect(Startups.DEFAULTS.ping == "Court Call" and Startups.TITLES.ping != "Overtime", "Restore startup defaults")
	_expect(Config.image(cards.ping.image) == null and Meeting.ANSWERS[1] != "Count me in.", "Release images and meeting overrides")
	if not failures:
		print("Passed custom startup cards, prologue, 32 stories, meetings, validation and reset.")
	quit(1 if failures else 0)

func _invalid(cards: Dictionary, story: Dictionary) -> void:
	var bad := cards.duplicate(true)
	bad.ping.image = "images/missing.jpg"
	_expect(not StoryPack.validate(bad, story, {}).is_empty(), "Reject missing artwork")
	bad = cards.duplicate(true)
	bad.rides.ideas[0] = ["invalid"]
	_expect(not StoryPack.validate(bad, story, {}).is_empty(), "Reject non-string suggestion")
	bad = cards.duplicate(true)
	bad.inbox.pitch = "a".repeat(121)
	_expect(not StoryPack.validate(bad, story, {}).is_empty(), "Reject pitches that cannot be saved")
	for chats in [[], [["one line"]], [[false, "two"]], [["one", "  "]], [["one", "two", "three"]]]:
		bad = story.duplicate(true)
		bad.meetings.chats.orbit = chats
		_expect(not StoryPack.validate(cards, bad, {}).is_empty(), "Reject malformed meeting")
	bad = story.duplicate(true)
	bad.meetings.answers.pop_back()
	_expect(not StoryPack.validate(cards, bad, {}).is_empty(), "Require all teammate replies")
	bad = story.duplicate(true)
	bad.milestones.language["500"].other = ""
	_expect(not StoryPack.validate(cards, bad, {}).is_empty(), "Reject an empty choice")

func _decisions(custom: bool) -> Array:
	var effects := []
	var sim := Company.new()
	for id in Startups.IDS:
		sim.setup("Mia", "Night Shift", id)
		for tier in Company.THRESHOLDS.size():
			sim.milestones = tier
			sim.customers = Company.THRESHOLDS[tier]
			sim.product = mini(3, tier + 1)
			var event := sim._story()
			if custom:
				_expect(event.title == id + " " + str(sim.customers), "Choose the correct edited milestone")
				_expect(event.text == "Mia joined Night Shift in Harbor Park.", "Personalize milestone text")
			for option in event.options:
				if custom:
					_expect(option.title in ["Option A", "Option B"], "Show the edited action label")
				effects.append([option.effect, option.changes])
	return effects

func _intro(picture: Texture2D) -> void:
	var page := Opening.new()
	page.size = Vector2(1280, 720)
	page._frame(page, "ping", Rect2(0, 0, 160, 90))
	page._frame(page, "rides", Rect2(0, 0, 160, 90))
	_expect(page.get_child(0).texture == picture and page.get_child(1).texture is AtlasTexture, "Use custom art or atlas")
	page.prologue("Mia {company}", "Night Shift", "ping", 1, false)
	var found := false
	for label in page.find_children("*", "Label", true, false):
		if label.text == "Mia {company}, Who can play at Harbor Park? 100% %s":
			found = true
	_expect(found, "Render named prologue tokens once and preserve literal percent signs")
	page.free()
	page = Opening.new()
	page.size = Vector2(360, 570)
	page.prologue("Mia", "Night Shift", "ping", 2, false)
	found = false
	for label in page.find_children("*", "Label", true, false):
		if label.text.begins_with("SOL") and label.text.ends_with("NIGHT SHIFT"):
			found = true
		if label.text.contains(Startups.PLANS.ping):
			_expect(label.position.y > 65 and label.get_rect().end.y < 474, "Phone prologue fits above navigation")
	_expect(found, "Use the active teammate's name on a phone")
	page.free()

func _meetings() -> void:
	var sim := Company.new()
	sim.setup("Mia", "", "ping")
	_expect(sim.name == "Night Shift" and Company.MARKETS.ping.gig == "Paint the court.", "Use company and market copy")
	for kind in ["hire", "work"]:
		sim.meeting = {"kind": kind, "track": "ping", "pair": [0, 1], "week": 1, "gain": 2}
		var view := Meeting.new()
		view.size = Vector2(1280, 720)
		view.prepare(sim, null, 0, 0)
		if kind == "hire":
			_expect(view._line == ["Welcome, " + Team.NAMES[1] + ". We play tonight.", "Count me in."], "Welcome the recruit")
		else:
			_expect(view._line == ["Ready, " + Team.NAMES[1] + "?", "Yes, " + Team.NAMES[0] + "!"], "Play the new daily chat")
		view.free()

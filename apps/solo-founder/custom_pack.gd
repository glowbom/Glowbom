extends RefCounted
## Load a complete, validated candidate before changing any live content.
## A pack is always relative to the built-in game, never to the last import.
const Config := preload("res://custom_config.gd")
const Archive := preload("res://pack_archive.gd")
const MotionRules := preload("res://motion_rules.gd")
const ModelRules := preload("res://model_rules.gd")
const ScenePack := preload("res://scene_pack.gd")
const Locations := preload("res://locations.gd")
const Career := preload("res://career.gd")
const Workforce := preload("res://workforce.gd")
const Accelerator := preload("res://accelerator.gd")
const Gameplay := preload("res://gameplay_rules.gd")
const OfficeRules := preload("res://office_rules.gd")
const PresentationRules := preload("res://presentation_rules.gd")
const UiRules := preload("res://ui_rules.gd")
const StoryPack := preload("res://story_pack.gd")
const Team := preload("res://team.gd")
const Startups := preload("res://startups.gd")

var active := {}
var candidate := {}

static func starter() -> PackedByteArray:
	var files := {}
	for name in Archive.DOCUMENTS+Config.catalog().keys():
		var path: String = "res://custom/" + ("START_HERE.txt" if name == "START_HERE.md" else name)
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.is_empty():
			return PackedByteArray()
		files[name] = bytes
	return Archive.encode(files)

# Preserve the accepted assets for a follow-up chat. Always source the
# instructions from the game, including when a returned ZIP omitted them.
func editable() -> PackedByteArray:
	if not active:
		return starter()
	var source_pack := Archive.decode(active.bytes)
	if source_pack.error:
		return active.bytes
	var files: Dictionary = source_pack.files
	for name in Archive.DOCUMENTS:
		if not name.ends_with(".json"):
			var source: String = "START_HERE.txt" if name=="START_HERE.md" else name
			files[name] = FileAccess.get_file_as_bytes("res://custom/"+source)
	# Adding the new reference catalogs must not change a legacy world's starting card.
	if files.has("startups.json") and not files.has("ventures.json"):
		files["profile.json"] = JSON.stringify(active.sections.profile,"  ").to_utf8_buffer()
	for section in ["ventures","business","scenarios","requests","campaigns"]:
		files[section+".json"] = JSON.stringify(active.sections[section],"  ").to_utf8_buffer()
	var paths: Array = active.sections.scene.models.values()
	paths.append_array(OfficeRules.models(active.sections.office))
	for event in active.sections.appearances.events.values():
		for prop in event.objects:
			paths.append(prop.model)
	for item in active.sections.scene.objects:
		paths.append(item.model)
	for person in active.sections.team.members.values():
		paths.append(person.model)
	for path in paths:
		if not files.has(path) and Config.catalog().has(path):
			files[path] = FileAccess.get_file_as_bytes("res://custom/"+path)
	# Include editable templates for bound clips, even for minimal imports.
	var compact := files.duplicate()
	for section in ["locations","career","publicity","appearances","workplace","programs","gameplay","office","presentation","ui"]:
		files[section+".json"] = JSON.stringify(active.sections[section],"  ").to_utf8_buffer()
	files["animations.json"] = JSON.stringify(active.sections.animations,"  ").to_utf8_buffer()
	# Include editable regional models when the archive has room. Larger
	# imports can still reference the built-in copies by their catalog ID.
	var expanded := files.duplicate()
	for path: String in Config.catalog():
		if not files.has(path) and (path.begins_with("models/food_") or path.begins_with("models/drink_")):
			files[path] = FileAccess.get_file_as_bytes("res://custom/"+path)
	var bytes := Archive.encode(files)
	if bytes.is_empty():
		bytes = Archive.encode(expanded)
	if bytes.is_empty():
		bytes = Archive.encode(compact)
	# A pack already at the archive limit can still be backed up as-is.
	return active.bytes if bytes.is_empty() else bytes

static func _text(value: Variant, limit: int, optional := false) -> bool:
	if not value is String or value.length() > limit or value.strip_edges() != value:
		return false
	return (optional or not value.is_empty()) and value.strip_escapes() == value

static func _profile(profile: Dictionary, images: Dictionary) -> String:
	if not _text(profile.founder,25) or not _text(profile.company,25,true):
		return "Use up to 25 characters for the founder and company. Only the company can be blank."
	if not _text(profile.location,36):
		return "Use a location of 1–36 characters."
	if profile.portrait and not images.has(profile.portrait):
		return "Include the founder photo named in profile.portrait."
	if profile.startup not in Startups.ALL_IDS:
		return "Choose a profile.startup ID from ventures.json or startups.json."
	if profile.questions.size() > 3:
		return "Use up to three opening questions."
	for q in profile.questions:
		if not q is Dictionary or q.size() != 2 or not _text(q.get("prompt"),110) or not q.get("choices") is Array:
			return "Each question needs a prompt of 1–110 characters and a choices list."
		if q.choices.size() < 2 or q.choices.size() > 4:
			return "Give each question 2–4 choices."
		for choice in q.choices:
			if not choice is Dictionary or choice.size() < 2 or not _text(choice.get("label"),30):
				return "Each choice needs a label up to 30 characters and a setting."
			for key in choice:
				match key:
					"label": pass
					"startup":
						if not choice.startup is String or choice.startup not in Startups.ALL_IDS:
							return "Use a valid startup ID for each choice."
					"policy":
						if choice.policy not in ["remote","hybrid","office"]:
							return "Choose remote, hybrid or office for a work policy."
					"boom","repeat_founder":
						if not choice[key] is bool:
							return "Use true or false for "+key+"."
					_: return "Unknown choice setting. Use startup, boom, policy or repeat_founder."
	return ""

static func _team(team: Dictionary, images: Dictionary) -> String:
	if team.rooms.size() != Team.MEMBERS.size():
		return "Keep all three office groups in team.rooms."
	for room in team.rooms:
		if not _text(room,18):
			return "Give each room a name of 1–18 characters."
	var names := []
	for id in Team.IDS:
		var member: Dictionary = team.members[id]
		if not _text(member.name,18) or names.has(member.name.to_lower()):
			return "Use a unique name of 1–18 characters for "+id+"."
		names.append(member.name.to_lower())
		if not _text(member.tool,24) or not _text(member.host,44) or not _text(member.specialty,24,true):
			return "Check "+id+"’s tool (1–24), host (1–44) and specialty (0–24 characters)."
		if member.portrait and not images.has(member.portrait):
			return "Include the portrait named in team.members."+id+".portrait."
	return ""

static func _merge(base: Dictionary, patch: Dictionary, path: String) -> String:
	for key in patch:
		var field := (path+"."+str(key)).left(90)
		if not base.has(key):
			return "Unknown field "+field+". Check the starter ZIP."
		if typeof(base[key]) != typeof(patch[key]):
			return "Check the value type of "+field+"."
		if base[key] is Dictionary:
			var issue := _merge(base[key],patch[key],field)
			if issue:
				return issue
		else:
			base[key] = patch[key]
	return ""

static func parse(bytes: PackedByteArray) -> Dictionary:
	var archive := Archive.decode(bytes)
	if archive.error:
		return {"error": archive.error}
	var docs := {}
	var models := {}
	for name: String in archive.files:
		if not name.ends_with(".json"):
			continue
		var data: PackedByteArray = archive.files[name]
		var source := data.get_string_from_utf8()
		if source.to_utf8_buffer() != data:
			return {"error":name+" must be UTF-8 text."}
		var parser := JSON.new()
		if parser.parse(source) != OK:
			return {"error":"Check the JSON in %s at line %d." % [name,parser.get_error_line()]}
		if not parser.data is Dictionary:
			return {"error":"Use a JSON object in "+name+"."}
		if name.begins_with("models/"):
			models[name] = parser.data
		else:
			docs[name.get_basename()] = parser.data
	var manifest: Dictionary = docs.get("manifest",{})
	if manifest.size() != 3 or not manifest.get("format") is String or manifest.format != "solo-founder" \
			or not manifest.get("version") is float or manifest.version != 1.0 or not _text(manifest.get("name"),60):
		return {"error":"Use the starter manifest.json with version 1 and a name of 1–60 characters."}
	var sections := {}
	var changes := []
	for key in Config.SECTIONS:
		var base := Config.defaults(key).duplicate(true)
		if docs.has(key):
			var issue := _merge(base,docs[key],key)
			if issue:
				return {"error":issue}
			if base != Config.defaults(key):
				changes.append("Interface" if key=="ui" else key.capitalize())
		sections[key] = base
	# A catalog-only ZIP written before ventures.json should still open its own cards.
	if docs.has("startups") and not docs.has("ventures") and not docs.get("profile",{}).has("startup"):
		sections.profile.startup = "ping"
	sections.models = models
	if sections.scene.models!=Config.defaults("scene").models or sections.scene.objects or models.keys().any(
		func(path: String): return models[path]!=Config.catalog().get(path)
	) or sections.team.members.values().any(func(person: Dictionary): return not person.model.is_empty()):
		changes.append("3D models")
	var motion: Dictionary = docs.get("animations",{})
	var defaults := Config.defaults("animations")
	if not motion.get("clips",{}) is Dictionary:
		return {"error":"animations.clips must be an object."}
	motion.clips = defaults.clips.merged(motion.get("clips",{}),true)
	sections.animations = defaults.merged(motion,true)
	if sections.animations!=defaults:
		changes.append("Animations")
	var images: Dictionary = archive.images
	var issue := _profile(sections.profile,images)
	if not issue:
		issue = _team(sections.team,images)
	if not issue:
		issue = ScenePack.validate(sections.scene,images)
	if not issue:
		issue = Locations.validate(sections.locations,images)
	if not issue:
		issue = Career.validate(sections.career)
	if not issue:
		issue = preload("res://publicity.gd").validate(sections.publicity)
	if not issue:
		issue = Workforce.validate(sections.workplace,images)
	if not issue:
		issue = Accelerator.validate(sections.programs)
	if not issue:
		issue = UiRules.validate(sections.ui,images,archive.fonts)
	if not issue:
		issue = ModelRules.validate(sections.scene,sections.team,models,images)
	if not issue:
		issue = OfficeRules.validate(sections.office,models,sections.scene)
	if not issue:
		issue = preload("res://appearances.gd").validate(sections.appearances,models)
	if not issue:
		issue = PresentationRules.validate(sections.presentation,images)
	if not issue:
		issue = Gameplay.validate(sections.gameplay)
	if not issue:
		issue = MotionRules.validate(sections.animations,sections.scene,models)
	if not issue:
		issue = StoryPack.validate(sections.startups,sections.story,images)
	if not issue:
		issue = StoryPack.validate_ventures(sections.ventures,images)
	if not issue:
		issue = preload("res://business.gd").validate(sections.business)
	if not issue:
		issue = preload("res://founder_journal.gd").validate(sections.campaigns)
	if not issue:
		issue = preload("res://scenario_rules.gd").validate(sections.scenarios)
	if not issue:
		issue = preload("res://requests.gd").validate(sections.requests)
	if issue:
		return {"error":issue}
	return {"error":"","name":manifest.name,"sections":sections,"images":images,"fonts":archive.fonts,"bytes":bytes,"changes":changes}

func preview(bytes: PackedByteArray) -> String:
	var result := parse(bytes)
	if result.error:
		return result.error
	candidate = result
	Config.install(candidate.sections,candidate.images,candidate.fonts)
	return ""

# Only merge standalone rule patches and interface skins. Preserving raw
# omissions matters when an agent sends just one new price or lesson list.
const RULE_SECTIONS := ["Ventures","Business","Campaigns","Scenarios","Requests","Gameplay","Workplace","Programs","Office","Presentation","Career","Publicity","Appearances"]

func can_combine() -> bool:
	if not active or not candidate or candidate.get("combined",false):
		return false
	var changed: Array = candidate.changes
	return can_combine_ui() or (not changed.is_empty() and changed.all(func(key): return key in RULE_SECTIONS))

func combine() -> String:
	if can_combine_ui():
		return combine_ui()
	if not can_combine():
		return "Choose a standalone set of rules."
	var world := Archive.decode(active.bytes)
	var overlay := Archive.decode(candidate.bytes)
	if world.error or overlay.error:
		return "Unable to reopen the two packs."
	var files: Dictionary = world.files
	for path: String in overlay.files:
		if path.begins_with("images/"):
			if files.has(path) and files[path]!=overlay.files[path]:
				return "Rename the new picture "+path+" to keep your existing image."
			files[path] = overlay.files[path]
		elif path.ends_with(".json") and path.get_basename().capitalize() in RULE_SECTIONS:
			var key := path.get_basename()
			var data: Dictionary = active.sections[key].duplicate(true)
			var patch: Dictionary = JSON.parse_string(overlay.files[path].get_string_from_utf8())
			var problem := _merge(data,patch,key)
			if problem:
				return problem
			files[path] = JSON.stringify(data)
	return _preview_together(files)

func can_combine_ui() -> bool:
	return not active.is_empty() and candidate.get("changes",[])==["Interface"] and not candidate.get("combined",false)

func combine_ui() -> String:
	if not can_combine_ui():
		return "Choose an interface-only pack."
	var world := Archive.decode(active.bytes)
	var overlay := Archive.decode(candidate.bytes)
	if world.error or overlay.error:
		return "Unable to reopen the two packs."
	var files: Dictionary = world.files
	# Fonts only belong to ui.json. Old image assets may also be portraits.
	for path: String in files.keys():
		if path.begins_with("fonts/"):
			files.erase(path)
	for path: String in overlay.files:
		if path.begins_with("images/") and files.has(path) and files[path]!=overlay.files[path]:
			return "Rename the interface image "+path+" to keep your existing image."
		if path.begins_with("images/") or path.begins_with("fonts/") or path in ["ui.json","UI.txt"]:
			files[path] = overlay.files[path]
	return _preview_together(files)

func _preview_together(files: Dictionary) -> String:
	var combined := (str(active.name).left(28)+" + "+str(candidate.name).left(29)).strip_edges()
	files["manifest.json"] = JSON.stringify({"format":"solo-founder","version":1,"name":combined})
	var bytes := Archive.encode(files)
	if bytes.is_empty():
		return "The combined pack exceeds the ZIP limits or has conflicting names."
	var issue := preview(bytes)
	if not issue:
		candidate.combined = true
	return issue

func preview_original() -> void:
	candidate = {}
	Config.reset()

func discard() -> void:
	candidate = {}
	Config.install(active.get("sections",{}),active.get("images",{}),active.get("fonts",{}))

func accept() -> void:
	active = candidate
	candidate = {}

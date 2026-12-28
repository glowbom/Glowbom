extends RefCounted
## The pack describes UI, never executable code, object paths or arbitrary calls.
const Bar := preload("res://action_bar.gd")
const Controls := preload("res://controls.gd")
const SCREENS := ["tasks","goals","opportunity","project","crew","company","funding_menu","view_tools","title","continue","new","profile","intro","questions","studio","walk","agents",
	"ideas","requests","build","live","task","release","story","ending","pause","settings","guide","log",
	"bedtime","night","career","investors","locations","people","policy","programs","photo","activities","metrics"]
const ANCHORS := {
	"top_left":Vector2.ZERO,"top":Vector2(.5,0),"top_right":Vector2.RIGHT,
	"left":Vector2(0,.5),"center":Vector2(.5,.5),"right":Vector2(1,.5),
	"bottom_left":Vector2.DOWN,"bottom":Vector2(.5,1),"bottom_right":Vector2.ONE,
}
const GROUPS := ["@panel","@brand","@menu","@header","@team","@camera","@clock","@bar",
	"@hint","@progress","@inspector","@dialogue","@morning","@tagline","@shift"]
const OPTIONAL := ["agents","people","ideas","meeting","live","walk","camera","reset","zoom_in","zoom_out","toggle_hud"]
const SPARE_KEYS := "BDEGJNOPQSUXYZ567890"

static func _int(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and value>=low and value<=high and int(value)==value

static func _text(value: Variant, limit: int) -> bool:
	return value is String and value.length()<=limit and not value.is_empty() and value.strip_edges()==value and value.strip_escapes()==value

static func _color(value: Variant) -> bool:
	return value is String and value.length() in [7,9] and value.begins_with("#") and Color.html_is_valid(value)

static func _font(value: Variant, fonts: Dictionary) -> bool:
	return value is String and (value in ["barlow","anton","default"] or fonts.has(value))

static func _entry(entry: Variant, extra: bool, images: Dictionary, fonts: Dictionary) -> String:
	if not entry is Dictionary:
		return "Expected an object."
	var screen: Variant = entry.get("screen","studio")
	var target: Variant = entry.get("target")
	if not screen is String or screen not in SCREENS or (extra and screen!="studio"):
		return "Choose a screen from UI.txt. Extra buttons belong to studio."
	if extra:
		if not entry.has("action") or not entry.has("anchor") or not (entry.has("icon") or entry.has("label")):
			return "Give a button an action, anchor and either a label or icon."
	elif not _text(target,48) or (target not in GROUPS and not target.is_valid_identifier()):
		return "Use an action ID or a group from UI.txt as the target."
	for key in entry:
		var v: Variant = entry[key]
		match key:
			"screen": pass
			"target" when not extra: pass
			"viewport":
				if v not in ["all","wide","narrow"]:
					return "Use wide, narrow or all."
			"anchor":
				if not v is String or not ANCHORS.has(v):
					return "Use a named anchor from UI.txt."
			"offset":
				if not v is Array or v.size()!=2 or not _int(v[0],-2400,2400) or not _int(v[1],-2400,2400):
					return "Use [x, y] in logical pixels from -2400 to 2400."
			"scale" when not extra:
				if not _int(v,60,160):
					return "Use a scale from 60 to 160 percent."
			"opacity":
				if not _int(v,20,100):
					return "Use opacity from 20 to 100 percent."
			"hidden" when not extra:
				if not v is bool or screen!="studio" or target not in OPTIONAL+["@team","@camera","@hint"]:
					return "Only optional studio tools and hints can be hidden."
			"action":
				if not v is String or v not in Bar.ACTIONS:
					return "Choose an approved studio action in UI.txt."
				if not extra and (screen!="studio" or target not in OPTIONAL or not entry.has("label") or not entry.has("icon")):
					return "Retarget only optional studio tools. Include the new label and icon."
			"width","height" when extra:
				if not _int(v,44,280 if key=="width" else 96):
					return "Use width 44–280 and height 44–96."
			"primary" when extra:
				if not v is bool: return "Use true or false."
			"label","tip":
				if not _text(v,40 if key=="label" else 100):
					return "Use a short, single-line label or tip."
			"icon":
				if not v is String or (not Controls.PATHS.has(v) and not images.has(v)):
					return "Use a built-in icon or an included PNG or JPEG."
			"foreground","background":
				if not _color(v):
					return "Use #RRGGBB or #RRGGBBAA."
			"font":
				if not _font(v,fonts):
					return "Use barlow, anton, default or an included font."
			"size":
				if not _int(v,11,48): return "Use a text size between 11 and 48."
			_: return "Unknown setting "+str(key).left(42)+"."
	return ""

static func validate(data: Dictionary, images: Dictionary, fonts: Dictionary) -> String:
	for role in ["body","display"]:
		if not _font(data.fonts[role],fonts):
			return "Choose barlow, anton, default or an included font for ui.fonts."+role+"."
		if not _int(data.fonts[role+"_percent"],75,140):
			return "Use a font size from 75 to 140 percent."
	for key in data.colors:
		if not _color(data.colors[key]):
			return "Use #RRGGBB or #RRGGBBAA for ui.colors."+key+"."
	if not _int(data.radius,-1,32) or not _int(data.border,0,4):
		return "Use ui.radius from -1 to 32 and ui.border from 0 to 4."
	if not _text(data.title.first,18) or not _text(data.title.second,18) or (data.title.tagline and not _text(data.title.tagline,64)):
		return "Give each title line 1–18 characters and the tagline up to 64."
	if data.start.camera not in ["office","desk","bay","founder"] or data.start.clock not in ["normal","fast","paused"]:
		return "Choose a starting camera and clock mode from UI.txt."
	if data.get("hud","auto") not in ["auto","focused","expanded"]:
		return "Choose auto, focused or expanded for ui.hud."
	var issue := Bar.validate(data.bar,images)
	if issue: return issue
	var order: Array = preload("res://custom_config.gd").defaults("ui").pause_order.duplicate()
	if "requests" in data.pause_order:
		order.append("requests")
	if "metrics" in data.pause_order:
		order.append("metrics")
	if "activities" in data.pause_order:
		order.append("activities")
	if "programs" not in data.pause_order:
		order.erase("programs") # Original version 1 packs have eight entries.
	if data.pause_order.size()!=order.size() or not order.all(func(key): return key in data.pause_order):
		return "Use each pause_order ID exactly once."
	for list in ["rules","buttons"]:
		var limit := 96 if list=="rules" else 12
		if data[list].size()>limit:
			return "Keep at most %d entries in ui.%s."%[limit,list]
		for i in data[list].size():
			issue = _entry(data[list][i],list=="buttons",images,fonts)
			if issue: return "ui.%s[%d]   %s"%[list,i,issue]
	var keys := []
	for binding in data.shortcuts:
		if not binding is Dictionary or binding.size()!=2 or not _text(binding.get("key"),1) or not SPARE_KEYS.contains(binding.key) or binding.key in keys:
			return "Use each spare studio key at most once. Pick from "+SPARE_KEYS+"."
		if not binding.get("action") is String or binding.action not in Bar.ACTIONS:
			return "Use an approved studio action for ui.shortcuts."
		keys.append(binding.key)
	return ""

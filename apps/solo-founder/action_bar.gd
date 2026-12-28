extends RefCounted
## The studio can rearrange its shortcuts without changing task rules or
## binding a key to a different task. Commands still go through the main UI.
const Controls := preload("res://controls.gd")
const Company := preload("res://company.gd")
const ACTIONS := [
	"build","pitch","scale","work","agents","ideas","requests","investors","career","locations","walk",
	"camera","reset","zoom_in","zoom_out","meeting","live","log","customize","clock","speed",
	"skip_time","toggle_hud","pause","people","programs","activities","metrics","audience","goals","tasks"
]
const TOOLS := {
	"tasks":["Choose task","Compare time and rewards","tasks"],
	"goals":["Goals","Founder paths and stories","guide"],
	"agents":["Agents","Assign overnight jobs","desk"],
	"people":["People","Hiring & workspace","team"],
	"metrics":["Metrics","Study trial cohorts","history"],
	"activities":["Activities","Choose a task","play"],
	"programs":["Accelerators","Apply or meet a mentor","guide"],
	"requests":["Requests","Investor grants","guide"],
	"ideas":["Ideas & pivot","Choose a project","guide"],
	"investors":["Investors","Funding and usage","work"],
	"audience":["Audience","Post or host an event","talk"],
	"career":["Career","Exits and investing","history"],
	"locations":["Move","Choose a city","pin"],
	"walk":["Walk","Explore the room","walk"],
	"camera":["Camera","Change the view","camera"],
	"reset":["Reset camera","Return to center","reset"],
	"zoom_in":["Zoom in","Move closer","new"],
	"zoom_out":["Zoom out","See the room","time"],
	"meeting":["Last meeting","Watch again","talk"],
	"live":["Live app","Try the release","play"],
	"log":["Company log","Recent events","history"],
	"customize":["Customize","Game packs","pen"],
	"clock":["Clock","Pause or resume","play"],
	"speed":["Speed","Change the pace","time"],
	"skip_time":["Advance","Next activity","next"],
	"toggle_hud":["Hide controls","Tap to restore","eye"],
	"pause":["Menu","Pause the game","menu"]
}

static func _text(value: Variant, limit: int) -> bool:
	return value is String and not value.is_empty() and value.length()<=limit \
		and value.strip_edges()==value and value.strip_escapes()==value

static func validate(bar: Dictionary, images := {}) -> String:
	for field in bar:
		if field not in ["items","mode","align","width","show_hint"]:
			return "Unknown ui.bar setting. Check UI.txt."
	if bar.get("mode") not in ["cards","compact","icons"] or bar.get("align") not in ["left","center","right"]:
		return "Choose cards, compact or icons and align ui.bar left, center or right."
	var width: Variant = bar.get("width")
	if not (width is int or width is float) or not is_finite(width) or width<40 or width>100 or int(width)!=width:
		return "Set ui.bar.width to a whole percentage from 40 to 100."
	if not bar.get("show_hint") is bool or not bar.get("items") is Array or bar.items.size()>6:
		return "Use true or false for ui.bar.show_hint and list up to six items."
	var seen := []
	for item in bar.items:
		if not item is Dictionary or not item.get("action") is String or item.action not in ACTIONS or item.action in seen:
			return "Choose a different studio action for each ui.bar item. See UI.txt."
		seen.append(item.action)
		for field in item:
			if field not in ["action","label","icon","primary","hint"]:
				return "Unknown ui.bar item field. Check UI.txt."
		if item.has("icon") and (not item.icon is String or (not Controls.PATHS.has(item.icon) and not images.has(item.icon))):
			return "Pick a ui.bar icon from UI.txt or include the image in images/."
		if not item.get("primary",false) is bool:
			return "Use true or false for the primary button style."
		if (item.has("label") and not _text(item.label,28)) or (item.has("hint") and not _text(item.hint,40)):
			return "Use 1–28 characters for each button label and 1–40 for its hint."
	return ""

static func _card(sim: Company, plans: Array, item: Dictionary) -> Dictionary:
	var id: String = item.action
	var data: Dictionary
	if TOOLS.has(id):
		var tool: Array = TOOLS[id]
		data = {"id":id,"title":tool[0],"effect":tool[1],"icon":tool[2],"disabled":""}
		if id=="activities" and not Company.Config.section("gameplay").activities:
			data.disabled = "No activities in this pack"
		elif id=="live" and not sim.published:
			data.disabled = "Launch an app first"
		elif id=="meeting" and not sim.meeting:
			data.disabled = "No meetings yet"
	else:
		data = plans[ACTIONS.find(id)]
		data.icon = "pen" if id=="build" else id
		if id=="build" and sim.drafts:
			data.effect = "Resume draft"
	data.title = item.get("label",data.title)
	data.icon = item.get("icon",data.icon)
	data.custom_icon = item.has("icon")
	data.primary = item.get("primary",id=="build")
	data.effect = item.get("hint",data.effect)
	return data

static func _tile(ui: Controls, data: Dictionary, rect: Rect2, mode: String, phone: bool) -> void:
	var tile := ui.button(ui,data.id,rect,"","",data.primary)
	tile.set_meta("ui_slot",data.id)
	tile.set_meta("ui_group","bar")
	tile.accessibility_name = data.title
	tile.tooltip_text = data.title+"   /   "+(data.disabled if data.disabled else data.effect)
	# A blocked task still opens its explanation and price in the normal preview.
	if data.disabled and TOOLS.has(data.id):
		tile.disabled = true
		tile.add_theme_stylebox_override("disabled",tile.get_theme_stylebox("normal"))
		tile.modulate.a = .54
		data.effect = data.disabled
	var w := rect.size.x
	var h := rect.size.y
	var ink := ui.INK if data.primary else ui.PAPER
	var accent := ui.INK if data.primary else ui.AMBER
	if mode=="icons":
		ui.icon(tile,data.icon,rect.size*.5,22,accent)
	elif mode=="compact":
		var inset := 41 if w>=146 or data.custom_icon else 6
		if inset>6:
			ui.icon(tile,data.icon,Vector2(22,h*.5),20,accent)
		ui.label(tile,data.title,Rect2(inset,0,w-inset-6,h),16,ink,false,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var centered: bool = w<165 and not data.custom_icon
		var small := phone or w<165
		var tx := 0 if centered else (38 if small else 55)
		var align := HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
		if not centered:
			ui.icon(tile,data.icon,Vector2(22 if small else 28,h*.5),19 if small else 25,accent)
		var key := not small and not TOOLS.has(data.id)
		ui.label(tile,data.title,Rect2(tx,8,w-tx-(25 if key else 0),28),16 if small else 20,ink,false,align)
		var hint := ui.AMBER if data.disabled else ui.MUTED
		if data.primary:
			hint = Color("533610") if ui.AMBER==Color("ffb440") and ui.INK==Color("0b0e13") else ui.INK
		ui.label(tile,data.effect,Rect2(tx,34 if phone else 39,w-tx-2,23),14 if phone else 16,hint,false,align)
		if key:
			ui.label(tile,str(ACTIONS.find(data.id)+1),Rect2(w-24,9,21,20),14,ui.INK if data.primary else ui.MUTED)

static func render(ui: Controls, sim: Company, bar: Dictionary, pad: float) -> Rect2:
	var plans := sim.offers()
	if plans.is_empty():
		return Rect2()
	var items: Array = bar.items
	if items.is_empty():
		items = plans.map(func(a: Dictionary): return {"action":a.id})
	var n := items.size()
	var phone := ui.size.x<750.
	var gap := 9. if phone else 12.
	var max_width := minf(ui.size.x-2.*pad,1112.)
	var width := minf(max_width,maxf(max_width*bar.width/100.,n*46.+(n-1)*gap))
	var factor: float = {"left":0.,"center":.5,"right":1.}[bar.align]
	var x := pad+(ui.size.x-pad*2.-width)*factor
	# Try the requested layout first. Reserve the upper rails and enough
	# space for the lead text and save warning before adding extra rows.
	var rail_end := 0.
	for child in ui.get_children():
		if child is Control:
			rail_end = maxf(rail_end,child.get_rect().end.y)
	var available := ui.size.y-pad-rail_end-94.
	var mode: String = bar.mode
	var cols := n
	var rows := 1
	var h := 0.
	while true:
		h = (67. if phone else 76.) if mode=="cards" else 46.
		var min_width := 130. if mode=="cards" else (104. if mode=="compact" else 46.)
		cols = clampi(floori((width+gap)/(min_width+gap)),1,n)
		if n==4 and mode=="cards" and cols==3:
			cols = 2
		rows = ceili(float(n)/cols)
		if rows==1 or mode=="icons" or rows*(h+gap)-gap<=available:
			break
		mode = "compact" if mode=="cards" else "icons"
	var w := (width-(cols-1)*gap)/cols
	var start := ui.size.y-pad-rows*(h+gap)+gap
	var last_row := (rows-1)*cols
	for i in n:
		var empty := rows*cols-n if i>=last_row else 0
		var left := x+(w+gap)*(i%cols+empty*factor)
		var y := start+(h+gap)*floorf(float(i)/cols)
		_tile(ui,_card(sim,plans,items[i]),Rect2(left,y,w,h),mode,phone)
	return Rect2(x,start,width,ui.size.y-pad-start)

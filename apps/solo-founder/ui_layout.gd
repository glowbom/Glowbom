extends RefCounted
## Apply rules to existing controls after their responsive layout. No pack
## contains a NodePath. IDs are the commands assigned by Controls.button.
const Config := preload("res://custom_config.gd")
const Controls := preload("res://controls.gd")
const Rules := preload("res://ui_rules.gd")
const UiSkin := preload("res://ui_skin.gd")
const CONFIRM := ["deal_pass","deal_collect","deal_accept","deal_close","career_lp_commit","career_lp_pass","commit","publish","accept_round","decline_round","hire","sleep","career_sell","career_pass_offer","finish_for_offer",
	"career_independent","career_close_office","career_office","career_coffee","career_lunch",
	"career_staff_0","career_staff_1","career_staff_2","career_ipo","career_angel","career_fund","career_fund_deal","another","home","move"]

static func _index(parent: Node, nodes: Dictionary) -> void:
	for node in parent.get_children():
		if node is Control:
			if node.has_meta("ui_group"):
				var group: String = "@"+node.get_meta("ui_group")
				if not nodes.has(group): nodes[group] = []
				nodes[group].append(node)
			if node.has_meta("ui_id"):
				var id: String = node.get_meta("ui_id")
				if id=="back" and node.get_parent() is Panel:
					id = "close"
				if node.has_meta("ui_slot"):
					id = "bar_"+id
				if not nodes.has(id): nodes[id] = []
				nodes[id].append(node)
			_index(node,nodes)

static func _place(nodes: Array, entry: Dictionary) -> void:
	if nodes.is_empty() or not (entry.has("anchor") or entry.has("offset") or entry.has("scale")):
		return
	var first: Control = nodes[0]
	var parent := first.get_parent_control()
	# Containers manage row positions and scrolling. Move the card instead.
	if not parent or parent is Container:
		return
	var bounds := Rect2(first.position,first.size*first.scale)
	for node: Control in nodes:
		if node.get_parent()!=parent:
			return
		bounds = bounds.merge(Rect2(node.position,node.size*node.scale))
	if bounds.size.x<=0 or bounds.size.y<=0:
		return
	var factor := minf(float(entry.get("scale",100))/100.,minf(parent.size.x/bounds.size.x,parent.size.y/bounds.size.y))
	var room := (parent.size-bounds.size*factor).max(Vector2.ZERO)
	var at := bounds.position
	if entry.has("anchor"):
		at = room*Rules.ANCHORS[entry.anchor]
	if entry.has("offset"):
		at += Vector2(entry.offset[0],entry.offset[1])
	at = at.clamp(Vector2.ZERO,room)
	for node: Control in nodes:
		var local := node.position-bounds.position
		node.position = (at+local*factor).round()
		node.pivot_offset = Vector2.ZERO
		node.scale *= factor

static func _decorate(view: Controls, node: Control, rule: Dictionary) -> void:
	if rule.has("opacity"): node.modulate.a = rule.opacity/100.
	if rule.has("hidden"): node.visible = not rule.hidden
	if rule.has("tip"): node.tooltip_text = rule.tip
	var id: String = node.get_meta("ui_id","")
	var locked := id in CONFIRM or id.begins_with("people_do_") or id.begins_with("start_policy_") \
		or id.begins_with("start_transport_") or id.begins_with("priority_") or id.begins_with("activity_start_") or id.begins_with("program_") or id.begins_with("photo_")
	if not locked and node is Button and rule.has("action"):
		node.set_meta("ui_action",rule.action)
		node.tooltip_text = rule.get("tip",rule.get("label",rule.action.capitalize()))
	if rule.has("background"):
		var bg := Color(rule.background)
		if node is Button or node is Panel:
			var key := "normal" if node is Button else "panel"
			var box := node.get_theme_stylebox(key).duplicate() as StyleBoxFlat
			if box:
				box.bg_color = bg
				node.add_theme_stylebox_override(key,box)
		elif node is ColorRect:
			node.color = bg
	if not locked and rule.has("label") and node is Button:
		node.accessibility_name = rule.label
		if not rule.has("tip"): node.tooltip_text = rule.label
	var labels := [node] if node is Label else []
	for child in node.get_children():
		if child is Label:
			labels.append(child)
		elif child is TextureRect and child.has_meta("ui_icon"):
			if not locked and rule.has("icon"):
				child.texture = view.icon_texture(rule.icon)
				child.set_meta("ui_icon",rule.icon)
			if not Controls.PATHS.has(child.get_meta("ui_icon")):
				child.modulate = Color.WHITE
			elif rule.has("foreground"):
				child.modulate = Color(rule.foreground)
	for l: Label in labels:
		if not locked and l==labels[0] and rule.has("label"):
			l.text = rule.label
		if rule.has("foreground"): l.add_theme_color_override("font_color",Color(rule.foreground))
		if rule.has("font") or rule.has("size"):
			var font := UiSkin.face(rule.font) if rule.has("font") else l.get_theme_font("font")
			var px := int(rule.get("size",l.get_theme_font_size("font_size")))
			l.add_theme_font_override("font",font)
			l.add_theme_font_size_override("font_size",UiSkin.fitted(font,px,l.size.y))

static func _extra(view: Controls, item: Dictionary, sim: RefCounted) -> void:
	var caption: String = item.get("label","")
	var icon: String = item.get("icon","")
	var rect := Rect2(0,0,item.get("width",160 if caption else 46),item.get("height",46))
	var b := view.button(view,item.action,rect,caption,icon,item.get("primary",false),true)
	b.tooltip_text = caption if caption else item.action.capitalize()
	b.accessibility_name = b.tooltip_text
	if sim:
		b.disabled = (item.action=="meeting" and not sim.meeting) or (item.action=="live" and not sim.published) or (sim.task and item.action in ["tasks","build","pitch","work","scale","ideas"])
		if b.disabled: b.modulate.a = .48
	_place([b],item)
	_decorate(view,b,item)

static func apply(view: Controls, screen: String, sim: RefCounted = null) -> void:
	var ui := Config.section("ui")
	if not ui.rules and not ui.buttons:
		return
	var viewport := "narrow" if view.size.x<750 else "wide"
	var nodes := {}
	for rule: Dictionary in ui.rules:
		if rule.get("screen","studio")!=screen or rule.get("viewport","all") not in ["all",viewport]:
			continue
		if nodes.is_empty(): _index(view,nodes)
		var group: Array = nodes.get(rule.target,[])
		_place(group,rule)
		for node: Control in group:
			_decorate(view,node,rule)
	if screen=="studio":
		for item: Dictionary in ui.buttons:
			if item.get("viewport","all") in ["all",viewport]:
				_extra(view,item,sim)

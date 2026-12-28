extends SceneTree
## Verify the same controls that are drawn and tapped in the studio.
const ActionBar := preload("res://action_bar.gd")
const Company := preload("res://company.gd")
const Config := preload("res://custom_config.gd")
const UI := preload("res://ui.gd")
var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _validation() -> void:
	var bar: Dictionary = Config.defaults("ui").bar
	_check(ActionBar.validate(bar).is_empty(),"Original bar")
	for invalid in [
		{"mode":"giant"},{"unexpected":false},{"align":"hidden"},{"width":39},{"width":100.3},
		{"show_hint":1},{"items":true},{"items":[null]},{"items":[{"action":"career_sell"}]},
		{"items":[{"action":"build","icon":[]}]},{"items":[{"action":"work","label":" "}]},
		{"items":[{"action":"live","hint":"a".repeat(41)}]},{"items":[{"action":"work","primary":1}]},
		{"items":[{"action":"walk"},{"action":"walk"}]},{"items":[{"action":"walk","on_click":"exit"}]},
		{"items":ActionBar.ACTIONS.slice(0,7).map(func(id): return {"action":id})},
	]:
		_check(not ActionBar.validate(bar.merged(invalid,true)).is_empty(),"Reject "+str(invalid))
	var picture := bar.merged({"items":[{"action":"walk","icon":"images/hike.png"}]},true)
	_check(not ActionBar.validate(picture).is_empty(),"Reject missing icon")
	_check(ActionBar.validate(picture,{"images/hike.png":ImageTexture.new()}).is_empty(),"Accept included icon")

func _buttons(ui: UI) -> Array:
	return ui.get_children().filter(func(c): return c.get_meta("ui_group","")=="bar")

func _icons(sim: Company, settings: Dictionary) -> void:
	var texture := ImageTexture.create_from_image(Image.create(8,8,false,Image.FORMAT_RGBA8))
	Config.install({"ui":settings},{"images/custom.png":texture})
	settings.bar.mode = "icons"
	settings.bar.align = "left"
	var ui := UI.new()
	ui.size = Vector2(800,474)
	var received := []
	ui.command.connect(func(id): received.append(id))
	for i in range(0,ActionBar.ACTIONS.size(),6):
		settings.bar.items = ActionBar.ACTIONS.slice(i,i+6).map(func(id): return {"action":id})
		settings.bar.items[0].icon = "images/custom.png"
		ui.office(sim,true)
		var tiles := _buttons(ui)
		_check(tiles[0].position.x==29 and tiles[0].get_child(0).texture==texture,"Left edge and custom icon")
		for tile in tiles:
			_check(tile.get_child_count()==1 and tile.get_child(0) is TextureRect and tile.tooltip_text,"Icon and tooltip")
			tile.pressed.emit()
		ui.clear_view()
	_check(received==ActionBar.ACTIONS,"All whitelisted actions emit their original command")
	ui.free()

func _layouts(sim: Company, settings: Dictionary) -> void:
	sim.published = [[1]]
	sim.hire(1)
	for view in [Vector2(375,580),Vector2(390,844),Vector2(800,474),Vector2(1440,900)]:
		for mode in ["cards","compact","icons"]:
			for width in [40,100]:
				var ui := UI.new()
				ui.size = view
				ui.portrait = view.x<view.y
				settings.bar.mode = mode
				settings.bar.width = width
				settings.bar.align = "right"
				ui.office(sim,false)
				var tiles := _buttons(ui)
				var detail := "%s %s %d"%[view,mode,width]
				_check(tiles.size()==6,"All actions visible "+detail)
				for child in ui.get_children():
					if not child is Control:
						continue
					var rect: Rect2 = child.get_rect()
					_check(Rect2(Vector2.ZERO,view).encloses(rect),"On-screen "+str(child.name)+detail)
					for other in ui.get_children():
						if other is Control and other!=child:
							_check(not rect.intersects(other.get_rect()),"%s overlaps %s "%[child.name,other.name]+detail)
				for tile in tiles:
					_check(not tile.disabled and tile.size.x>=45.99 and tile.size.y>=46,"Usable "+detail)
				ui.free()

func _initialize() -> void:
	_validation()
	var sim := Company.new()
	var ui := UI.new()
	ui.size = Vector2(1440,900)
	ui.office(sim,true)
	_check(_buttons(ui).map(func(b): return str(b.name))==["project","tasks","crew"],"Task choice on a new desk")
	ui.clear_view()
	var expanded := Config.defaults("ui").duplicate(true)
	expanded.hud = "expanded"
	Config.install({"ui":expanded},{})
	ui.office(sim,true)
	_check(_buttons(ui).map(func(b): return str(b.name))==["build","pitch","scale","work"],"Expanded mode retains order")
	_check(ui.get_node("followers").get_meta("ui_action")=="audience","Expanded header opens Audience")
	_check(ui.get_node("build").get_rect()==Rect2(164,795,269,76),"Expanded desktop size and placement")
	ui.clear_view()
	var settings := Config.defaults("ui").duplicate(true)
	Config.install({"ui":settings},{})
	settings.bar.items = [
		{"action":"work","primary":true,"label":"Consult","hint":"Earn cash","icon":"desk"},
		{"action":"live"},{"action":"meeting"},{"action":"build"},{"action":"walk"},{"action":"career"}
	]
	settings.bar.show_hint = false
	ui.office(sim,false)
	var tiles := _buttons(ui)
	_check(tiles[0].accessibility_name=="Consult" and tiles[0].tooltip_text.contains("Earn cash"),"Replace label and hint")
	_check(tiles[1].disabled and tiles[2].disabled,"Unavailable meeting and product")
	_check(not ui.get_children().any(func(c): return c.get_meta("ui_group","")=="hint"),"Hide lead")
	_check(ui.get_children().any(func(c): return c is Label and c.text.contains("temporary")),"Keep save warning")
	var received := []
	ui.command.connect(func(id): received.append(id))
	for tile in tiles:
		if not tile.disabled:
			tile.pressed.emit()
	_check(received==["work","build","walk","career"],"Route by action, independent of order or label")
	ui.free()
	settings.bar.show_hint = true
	_layouts(sim,settings)
	_icons(sim,settings)
	Config.reset()
	if not failures:
		print("Passed studio action validation, dispatch, warnings and responsive layouts.")
	quit(1 if failures else 0)

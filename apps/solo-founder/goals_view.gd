extends RefCounted
## Goal buttons are links to the existing actions. The controller checks
## the current goal list again before dispatching a tap.
const Goals := preload("res://founder_goals.gd")
const ICONS := {"build":"pen","pitch":"growth","scale":"expand","work":"work","people":"team",
	"agents":"desk","programs":"guide","investors":"work","career":"history","skip_time":"play"}

static func _priority(ui, v: VBoxContainer, goal: Dictionary) -> void:
	ui.paragraph(v,goal.title,22)
	ui.paragraph(v,goal.detail,16,ui.MUTED)
	var outcome: String = goal.reward
	if goal.target>1:
		var track: ColorRect = ui.block(v,Rect2(),ui.LINE)
		track.custom_minimum_size.y = 4.
		var fill: ColorRect = ui.block(track,Rect2(),ui.MINT)
		fill.anchor_right = clampf(float(goal.progress)/goal.target,0.,1.)
		fill.anchor_bottom = 1.
		outcome = "%s / %s   ·   %s"%[ui.number(goal.progress),ui.number(goal.target),outcome]
	ui.paragraph(v,outcome,16,ui.MINT)
	ui.row(v,"goal_step_0",goal.button,ICONS.get(goal.action,"next"),true)

static func _paths(ui, v: VBoxContainer, data: Dictionary) -> void:
	ui.paragraph(v,"YOUR PATH",14,ui.AMBER)
	var row: HBoxContainer
	var detail := ""
	var restriction := ""
	for i in data.paths.size():
		if i%2==0:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation",8)
			v.add_child(row)
		var path: Dictionary = data.paths[i]
		var id := "goal_path_"+str(path.id if path.id else "free")
		var active: bool = path.id==data.path
		var b: Button = ui.button(row,id,Rect2())
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not path.eligible
		b.tooltip_text = path.detail if path.eligible else path.reason
		b.accessibility_name = path.title+(". Selected. " if active else ". ")+b.tooltip_text
		var fg: Color = ui.PAPER
		if active:
			fg = ui.MINT
			detail = path.detail
			b.add_theme_stylebox_override("normal",ui.style(ui.PANEL.lerp(ui.MINT,.1),4,ui.MINT))
			ui.icon(b,"check",Vector2(16,23),16,fg)
		elif b.disabled:
			fg = ui.MUTED
			restriction = path.reason
			b.add_theme_stylebox_override("disabled",ui.style(ui.PANEL,4,ui.LINE))
			b.mouse_default_cursor_shape = Control.CURSOR_ARROW
		var label: Label = ui.label(b,path.title,Rect2(25 if active else 5,0,0,46),14 if ui.size.x<360. else 15,fg,false,HORIZONTAL_ALIGNMENT_CENTER)
		label.anchor_right = 1.
		label.offset_right = -5
	ui.paragraph(v,detail,15,ui.MUTED)
	if restriction:
		ui.paragraph(v,restriction,15,ui.MUTED)

static func _other(ui, v: VBoxContainer, goal: Dictionary, index: int) -> void:
	var w := minf(ui.size.x-92.,389.)
	var b: Button = ui.button(v,"goal_step_%d"%index,Rect2(0,0,w,62))
	b.custom_minimum_size.y = 62
	b.accessibility_name = "%s. %s. %s. %s"%[goal.title,goal.detail,goal.reward,goal.button]
	b.tooltip_text = b.accessibility_name
	ui.label(b,goal.title,Rect2(12,4,w-40,28),17)
	ui.label(b,goal.reward,Rect2(12,31,w-20,26),15,ui.MINT)
	ui.icon(b,"next",Vector2(w-14,18),17,ui.MUTED)
	ui.paragraph(v,goal.detail,15,ui.MUTED)

static func menu(ui, sim) -> void:
	var data := Goals.info(sim,sim.journal.path)
	var story: Dictionary = sim.journal.active(sim)
	var height := 486.+140.*maxi(0,data.goals.size()-1)+(60. if story else 0.)
	if ui.size.x<460.:
		height += 80.
	elif sim.week==1 and not sim.product and sim.journal.debut(sim.track):
		height += 56.
	if not data.next:
		height = 360.
	var v: VBoxContainer = ui.panel_frame("Founder goals",height)
	v.add_theme_constant_override("separation",9)
	if story:
		ui.row(v,"opportunity","Story · "+story.title,"talk" if ui.size.x>=360. else "")
	if data.next:
		_priority(ui,v,data.next)
	_paths(ui,v,data)
	if data.goals.size()>1:
		ui.paragraph(v,"OTHER GOALS",14,ui.AMBER)
		for i in range(1,data.goals.size()):
			_other(ui,v,data.goals[i],i)
	if ui.is_inside_tree() and DisplayServer.get_name()!="headless":
		var first: Button = v.find_children("*","Button",true,false)[0]
		if first.is_visible_in_tree():
			first.grab_focus()

extends "res://controls.gd"
## A meeting is a replay of an event already settled in the company ledger.
const Team := preload("res://team.gd")
const Office := preload("res://agent_office.gd")
const Company := preload("res://company.gd")
const StoryPack := preload("res://story_pack.gd")
const Config := preload("res://custom_config.gd")
static var WELCOME: Dictionary:
	get: return Config.section("story").meetings.welcome.merged(Company.Startups.column_new("welcome"))
static var CHATS: Dictionary:
	get: return Config.section("story").meetings.chats.merged(Company.Startups.column_new("chats"))
static var ANSWERS: Array:
	get: return Config.section("story").meetings.answers

var _comparing: String
var _office: Office
var _event: Dictionary
var _line: Array
var _step := -1
var _header: Label
var _body: Label
var _portrait: TextureRect
var _tag: Panel
var _name: Label
var _bottom := 0.
var _top := 0.
var _progress: ColorRect
var _small := false

func prepare(sim: Company, office: Office, top: float, bottom: float) -> void:
	_top = top
	_bottom = bottom
	_office = office
	_event = sim.meeting
	_small = size.x<680
	mouse_filter = MOUSE_FILTER_IGNORE
	var script_text: Dictionary = Config.section("story").meetings
	var names := StoryPack.context(sim.founder, sim.name)
	names.first = Team.NAMES[_event.pair[0]]
	names.second = Team.NAMES[_event.pair[1]]
	_comparing = StoryPack.render(script_text.comparing, names)
	if _event.kind=="hire":
		names.welcome = StoryPack.render(WELCOME[_event.track], names)
		_line = [StoryPack.render(script_text.greeting, names), StoryPack.render(ANSWERS[_event.pair[1]], names)]
	else:
		var lines: Array = CHATS[_event.track]
		var pair: Array = lines[(_event.week+_event.pair[0]*2+_event.pair[1])%lines.size()]
		_line = [StoryPack.render(pair[0], names), StoryPack.render(pair[1], names)]
	var x := 12 if _small else 22
	var skip_rect := Rect2(65,8,137,44) if size.x<800 else Rect2(x,top+10,151,45)
	button(self,"skip_meeting",skip_rect,"Skip meeting","",false,true)
	var w := minf(size.x-24,684.)
	var h := 93. if _small else 94.
	var box := Panel.new()
	box.set_meta("ui_group","dialogue")
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.size = Vector2(w,h)
	box.position = Vector2((size.x-w)*.5,size.y-bottom-h-10.)
	box.add_theme_stylebox_override("panel",style(surface("panel","080e16f2"),7,LINE))
	add_child(box)
	_header = label(box,"",Rect2(18,9,w-36,22),14 if _small else 16,AMBER)
	_body = label(box,"",Rect2(18,31,w-36,54),17 if _small else 21)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_progress = block(box,Rect2(2,h-3,0,3),AMBER)
	_tag = Panel.new()
	_tag.mouse_filter = MOUSE_FILTER_IGNORE
	_tag.size = Vector2(144,44)
	_tag.add_theme_stylebox_override("panel",style(Color("080e16ef"),22,AMBER))
	add_child(_tag)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.size = Vector2.ONE*38
	_portrait.position = Vector2(3,3)
	_portrait.mouse_filter = MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/avatar.gdshader")
	mat.set_shader_parameter("rim",AMBER)
	_portrait.material = mat
	_tag.add_child(_portrait)
	_name = label(_tag,"",Rect2(48,0,96,44),19)
	block(_tag,Rect2(71,44,2,9),AMBER)

func _set_step(step: int) -> void:
	_step = step
	_tag.visible = step in [1,2]
	var pair: Array = _event.pair
	if step==0:
		_header.text = ("WELCOME MEETING" if _event.kind=="hire" else "DAILY MEETING")+"    /    DAY %02d"%_event.week
		_body.text = _comparing
	elif step<=2:
		var who: int = pair[step-1]
		_portrait.texture = Team.PORTRAITS[who]
		_name.text = Team.NAMES[who]
		_header.text = Team.NAMES[who].to_upper()+"    /    "+Team.tool(who)
		_body.text = _line[step-1]
	else:
		_header.text = "MEETING RECAP    /    DAY %02d"%_event.week
		_header.add_theme_color_override("font_color",MINT)
		_progress.color = MINT
		var points: int = _event.gain
		if points==0:
			_body.text = "No extra project points from this meeting."
		else:
			_body.text = "+%d project point%s    ·    Up to $%d in launch savings"%[points,"" if points==1 else "s",points*Company.POINT_VALUE]

func _process(_delta: float) -> void:
	if _office.meeting_pair.is_empty():
		return
	var phase := _office.meeting_phase
	var step := 0 if phase<2./7. else (1 if phase<.5 else (2 if phase<5./7. else 3))
	if step!=_step:
		_set_step(step)
	_progress.size.x = (minf(size.x-24,684.)-4)*phase
	if _tag.visible:
		var head := _office.meeting_anchor(_event.pair[step-1])*size
		_tag.position = Vector2(clampf(head.x-72,6,size.x-150),clampf(head.y-68,_top+5,size.y-_bottom-164))

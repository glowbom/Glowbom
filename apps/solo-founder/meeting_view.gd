extends "res://controls.gd"
## A meeting is a replay of an event already settled in the company ledger.
const Team := preload("res://team.gd")
const Office := preload("res://agent_office.gd")
const Company := preload("res://company.gd")
const WELCOME := {
	"ping":"We have one tap to fill a court.",
	"rides":"Fans need a ride after the encore.",
	"inbox":"June has 500 messages to answer.",
	"orbit":"Rangers are watching the ridge for smoke.",
	"robots":"The last truck leaves in eight minutes.",
	"clips":"Our streamer wants clips while she’s live.",
	"bakery":"Our customers order on a moving train.",
	"language":"Our learners practice on a moving bus.",
}
const CHATS := {
	"ping":[
		["Jay filled the court in two minutes.", "Let’s see who comes back next week."],
		["I sent a ping to the wrong group.", "Can we pin your usual crew at the top?"],
		["A few players arrived after the game.", "Let’s show how long the court is free."],
		["The campus challenge is everywhere.", "I’ll ask who kept the app a week later."],
	],
	"rides":[
		["Fans are waiting at opposite gates.", "Let’s show the pickup point on the map."],
		["Three friends want to stay together.", "We should show available seats."],
		["Everyone requests a ride at the encore.", "I’ll check how many drivers are nearby."],
		["Fans liked splitting the fare.", "Could we show the price per seat too?"],
	],
	"inbox":[
		["June spotted a refund in a draft.", "Good thing she can check it before Send."],
		["A customer is still waiting for a size swap.", "I’ll pin that ticket so we remember."],
		["Our reply sounded a little cold.", "Let’s try a warmer tone on returns."],
	],
	"orbit":[
		["Clouds rolled in over the ridge.", "Let’s check yesterday’s image too."],
		["The lookout missed the second hot spot.", "I’ll try a wider satellite tile."],
		["The ranger is holding a radio.", "Can she reach Scan with one thumb?"],
	],
	"robots":[
		["The driver’s still waiting on one parcel.", "Can we mark that route as a priority?"],
		["The packing aisle is getting crowded.", "I’ll try the slowest speed there."],
		["Two robots arrived at the same dock.", "Let’s compare their routes side by side."],
	],
	"clips":[
		["Fans keep sharing the last lap.", "Can we grab ten seconds of the lead-up?"],
		["I missed the landing on my first cut.", "I’ll try a longer clip."],
		["Rin is still live and needs one hand free.", "Let’s put Cut closer to her thumb."],
	],
	"bakery":[
		["People miss Order when the train lurches.", "Let’s leave more room around the button."],
		["Sam picked the right bag this time.", "Nice. We can use that receipt layout again."],
		["Two pastries look almost identical on a phone.", "I’ll ask for photos of the filling."],
		["The queue runs out the door at eight.", "What if we stagger the pickup times?"],
		["A regular asked for her usual.", "That’s one less tap if we save her favorite."],
		["One hand on the rail, one on the phone.", "Then put Order within reach of a thumb."],
	],
	"language":[
		["The students keep flipping the wrong word.", "Let’s give each card a little space."],
		["They learned el sol before the first stop.", "Tomorrow we’ll start with la luna."],
		["Some kids remember every word by Friday.", "Let’s put the tricky ones first next week."],
		["Luis thought the check mark meant Next.", "What if we label it “Got it” instead?"],
		["Our teacher wants a lesson on food.", "I’ll ask the bakery for a menu in Spanish."],
		["The bus ride is only ten minutes.", "Then let’s save their place after each word."],
	],
}
const ANSWERS := [
	"I’ll find a few more testers.", "I’ll turn those notes into a checklist.",
	"I’ll watch where people get stuck.", "I can reproduce that on my laptop.",
	"I’ll check it on a smaller screen.", "I’ll test the next build on Linux.",
	"I’ll run a test with a bigger group.", "I’ll try a shorter label.",
	"I’ll compare the two layouts.", "I’ll collect the first round of feedback.",
	"I’ll ask what our testers expected.", "I’ll track the taps that miss.",
]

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
	var lines: Array = CHATS[_event.track]
	if _event.kind=="hire":
		var recruit: int = _event.pair[1]
		var question: String = WELCOME[_event.track]
		_line = ["Welcome, %s. %s"%[Team.NAMES[recruit],question],ANSWERS[recruit]]
	else:
		_line = lines[(_event.week+_event.pair[0]*2+_event.pair[1])%lines.size()]
	var x := 12 if _small else 22
	var skip_rect := Rect2(65,8,137,44) if size.x<800 else Rect2(x,top+10,151,45)
	button(self,"skip_meeting",skip_rect,"Skip meeting","",false,true)
	var w := minf(size.x-24,684.)
	var h := 93. if _small else 94.
	var box := Panel.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.size = Vector2(w,h)
	box.position = Vector2((size.x-w)*.5,size.y-bottom-h-10.)
	box.add_theme_stylebox_override("panel",style(Color("080e16f2"),7,LINE))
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
		_header.text = ("WELCOME MEETING" if _event.kind=="hire" else "WEEKLY MEETING")+"    /    WEEK %02d"%_event.week
		_body.text = "%s and %s are comparing notes."%[Team.NAMES[pair[0]],Team.NAMES[pair[1]]]
	elif step<=2:
		var who: int = pair[step-1]
		_portrait.texture = Team.PORTRAITS[who]
		_name.text = Team.NAMES[who]
		_header.text = Team.NAMES[who].to_upper()+"    /    "+Team.tool(who)
		_body.text = _line[step-1]
	else:
		_header.text = "MEETING RECAP    /    WEEK %02d"%_event.week
		_header.add_theme_color_override("font_color",MINT)
		_progress.color = MINT
		var points: int = _event.gain
		if points==0:
			_body.text = "The team had already earned the full $100 launch credit."
		else:
			_body.text = "+%d project point%s    ·    $%d in launch savings"%[points,"" if points==1 else "s",points*Company.POINT_VALUE]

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

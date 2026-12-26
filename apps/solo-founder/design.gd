extends RefCounted
## One freehand gesture describes a control. The same rectangles drive the
## playable prototype, customer tests and release score. Coordinates are 320x480.
const NAMES := {"card":"Pastry card", "order":"Order button", "time":"Pickup time", "save":"Favorite"}
const MARKS := {"card":"Wide box", "order":"Circle", "time":"Horizontal line", "save":"Check mark"}
const BRIEFS := [
	["First order", "I need a way to pick a pastry and place an order.", ["card", "order"]],
	["Morning rush", "I have a train to catch. Can I choose a pickup time?", ["card", "time", "order"]],
	["The regular", "I get the same pastry every day. Let me save it and choose when to collect it.", ["card", "save", "time", "order"]],
	["A bigger menu", "Let me compare two pastries before I book a pickup.", ["card", "card", "time", "order"]],
	["Left hand free", "I carry my coffee in my right hand. Put Order on the left and let me save a favorite.", ["card", "card", "save", "order"]],
	["Last train", "Two choices, favorites and pickup times. I want to order with my right thumb.", ["card", "card", "save", "time", "order"]],
]

static func brief(version: int) -> Dictionary:
	var i := maxi(0,version-1)
	if i >= BRIEFS.size():
		i = 3 + (i-3)%3
	var b: Array = BRIEFS[i]
	return {"title": b[0], "request": b[1], "needs": b[2], "hand": -1 if i==4 else (1 if i==5 else 0)}

static func points(stroke: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(0,stroke.size()-1,2):
		result.append(Vector2(stroke[i],stroke[i+1]))
	return result

static func _shape(path: PackedVector2Array) -> Dictionary:
	if path.size()<2:
		return {}
	var bounds := Rect2(path[0],Vector2.ZERO)
	var length := 0.
	var area := 0.
	var low := path[0]
	for i in path.size():
		bounds = bounds.expand(path[i])
		if path[i].y > low.y:
			low = path[i]
		if i>0:
			length += path[i].distance_to(path[i-1])
		area += path[i].cross(path[(i+1)%path.size()])
	var w := bounds.size.x
	var h := bounds.size.y
	var gap := path[0].distance_to(path[-1])
	var ratio := absf(area)*.5/maxf(1.,w*h)
	var closed := gap < maxf(17.,.37*maxf(w,h)) and ratio > .42
	var kind := ""
	if closed and w>=55 and h>=24 and w>h*1.38:
		kind = "card"
	elif closed and minf(w,h)>=16 and h<w*2.1:
		kind = "order"
	elif w>=46 and gap>=w*.76 and h<=maxf(11.,w*.21) and length < w*1.9:
		kind = "time"
		bounds = Rect2(bounds.position.x,clampf(bounds.get_center().y-18.,0.,444.),w,36)
	elif w>=19 and h>=14 and gap>=w*.68 and low.y-maxf(path[0].y,path[-1].y)>h*.17 and length<w*3.6:
		kind = "save"
	return {"kind":kind,"rect":bounds} if kind else {}

# Allow a rectangle or check drawn in connected segments in either direction.
static func interpret(strokes: Array) -> Array:
	var parts := []
	var unfinished := PackedVector2Array()
	var start := 0
	for i in strokes.size():
		var path := points(strokes[i])
		if path.size()<2:
			continue
		var single := _shape(path)
		var joined := false
		if unfinished.size() and i-start<5 and single.get("kind","") not in ["order","card"]:
			if unfinished[-1].distance_to(path[-1]) < unfinished[-1].distance_to(path[0]):
				path.reverse()
			if unfinished[-1].distance_to(path[0])<14.:
				joined = true
				unfinished.append_array(path)
		if not joined:
			unfinished = path
			start = i
		var shape := _shape(unfinished) if joined else single
		if shape.is_empty():
			continue
		if joined:
			while parts and parts[-1].index >= start:
				parts.pop_back()
		shape.index = start
		shape.last = i
		parts.append(shape)
		if shape.kind in ["order","card"]:
			unfinished = PackedVector2Array()
	return parts

# Count changes players can actually use. An extra doodle or reordering the
# stroke list alone doesn't make another version of the same design.
static func same_layout(a: Array, b: Array) -> bool:
	var before := interpret(a)
	var after := interpret(b)
	if before.size()!=after.size():
		return false
	for part in after:
		var match_index := -1
		for i in before.size():
			var old: Dictionary = before[i]
			if old.kind==part.kind and old.rect.position.distance_to(part.rect.position)<5. and old.rect.end.distance_to(part.rect.end)<5.:
				match_index = i
				break
		if match_index<0:
			return false
		before.remove_at(match_index)
	return true

static func _tap_hits(part: Dictionary, point: Vector2) -> bool:
	var rect: Rect2 = part.rect
	if part.kind=="order":
		return point.distance_to(rect.get_center())<=minf(rect.size.x,rect.size.y)*.5
	return rect.has_point(point)

# Test the same 100 simulated people after every edit. Each cohort has a
# different source of friction. A change can help one group and hurt another.
static func evaluate(strokes: Array, version: int) -> Dictionary:
	var spec := brief(version)
	var parts := interpret(strokes)
	var missing: Array = spec.needs.duplicate()
	var targets := []
	var order: Dictionary = {}
	var counts := {"card":0,"time":0,"save":0,"order":0}
	var crowded := false
	var max_overlap := 0.
	var invalid := ""
	for part in parts:
		counts[part.kind] += 1
		if part.kind in missing:
			missing.erase(part.kind)
			targets.append(part)
		if part.kind=="order":
			order = part
		for other in parts:
			if part.index == other.index:
				continue
			var rect: Rect2 = part.rect
			if rect.grow(6.).intersects(other.rect):
				crowded = true
			max_overlap = maxf(max_overlap,rect.intersection(other.rect).get_area()/rect.get_area())
	if missing:
		invalid = "Draw a %s for %s." % [MARKS[missing[0]].to_lower(),NAMES[missing[0]].to_lower()]
		if counts.card==1 and missing[0]=="card":
			invalid = "Draw a second wide box for another pastry."
	elif counts.order>1 or counts.time>1 or counts.save>1 or counts.card>3:
		invalid = "Too many copies. Keep one of each control and up to three pastries."
	elif max_overlap>.32:
		invalid = "One control covers another. Leave space between them."
	elif spec.hand<0 and order.rect.get_center().x>=145:
		invalid = "Move Order to the left for this customer."
	elif spec.hand>0 and order.rect.get_center().x<=175:
		invalid = "Move Order to the right for this customer."
	var report := {"parts":parts,"counts":counts,"missing":missing,"score":0,"group":[0,0,0,0],"note":invalid,"taps":[]}
	if invalid:
		return report
	var at: Vector2 = order.rect.get_center()
	var reversed_flow := false
	var min_width := 320.
	var min_height := 480.
	for p in targets:
		if p.kind=="card":
			min_width = minf(min_width,p.rect.size.x)
			min_height = minf(min_height,p.rect.size.y)
		if p.kind!="order" and p.rect.get_center().y>at.y:
			reversed_flow = true
	for i in 25:
		# New visitors read from top to bottom and can miss tiny product previews.
		if min_width>=95.+i*4 and min_height>=35.+i*1.7 and (not reversed_flow or i<8):
			report.group[0]+=1
		# Riders on a moving train tap with an increasing radial error.
		var hit := true
		for p in targets:
			var deviation := Vector2.from_angle((i+1)*2.39996)*(6.+i*1.68)
			if p.kind=="time":
				deviation.y *= .35
			var tap: Vector2 = p.rect.get_center()+deviation
			var landed := _tap_hits(p,tap)
			for other in parts:
				if other.index!=p.index and _tap_hits(other,tap):
					landed = false
			report.taps.append({"at":tap,"hit":landed})
			hit = hit and landed
		if hit:
			report.group[1]+=1
		# Thumb reach depends on handedness and grip.
		var hand: int = spec.hand if spec.hand else (-1 if i%2 else 1)
		var grip := Vector2(160+hand*108,451)
		if at.distance_to(grip)<148.+i*9.:
			report.group[2]+=1
		# Regulars scan for the next action. Clutter and crowding slow them down.
		if i>=int(crowded)*7+ceili(max_overlap*55)+maxi(0,parts.size()-targets.size())*3:
			report.group[3]+=1
	var weakest := 0
	for i in 4:
		report.score+=report.group[i]
		if report.group[i]<report.group[weakest]:
			weakest = i
	report.note = [
		"I saw Order before the other controls. Try moving it down." if reversed_flow else "I couldn't read the menu. Give the pastry more space.",
		"I missed a tap on the train. Enlarge the smallest target.",
		"I couldn't reach Order with one hand. Try the lower part of the screen.",
		"I had to look twice. Space out the controls and remove extras."
	][weakest] if report.score<100 else "I could order with one hand on the way to work!"
	return report

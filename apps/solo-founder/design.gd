extends RefCounted
## One freehand gesture describes a control. The same rectangles drive the
## playable prototype, customer tests and release score. Coordinates are 320x480.
const Hypothesis := preload("res://hypothesis.gd")

# Shared gesture IDs keep old drawings compatible. Each product gives the
# shapes its own meaning and the customer asks for a new combination.
const MARKS := {"card":"Wide box", "order":"Circle", "time":"Horizontal line", "save":"Check mark"}
const NAMES := {
	"ping":{"card":"Group card", "order":"Ping", "time":"Free time", "save":"Pin group"},
	"rides":{"card":"Route map", "order":"Request", "time":"Seat count", "save":"Favorite route"},
	"bakery":{"card":"Pastry card", "order":"Order button", "time":"Pickup time", "save":"Favorite"},
	"language":{"card":"Word card", "order":"Reveal / Next", "save":"Got it", "time":"Lesson tabs"},
	"inbox":{"card":"Support ticket", "order":"Draft / Send", "time":"Reply tone", "save":"Pin ticket"},
	"orbit":{"card":"Satellite tile", "order":"Scan / Alert", "time":"Image date", "save":"Watch area"},
	"robots":{"card":"Route map", "order":"Dispatch", "time":"Robot speed", "save":"Priority"},
	"clips":{"card":"Clip frame", "order":"Cut / Export", "time":"Clip length", "save":"Star clip"},
}
const RELEASES := [
	["card","order"], ["card","time","order"], ["card","save","time","order"],
	["card","card","time","order"], ["card","card","save","order"], ["card","card","save","time","order"],
]
const LESSONS := [
	["card","order"], ["card","order","save"], ["card","order","save","time"],
	["card","card","order","save"], ["card","card","order","time"], ["card","card","order","save","time"],
]
const BRIEFS := {
	"ping":[
		["Who’s in?", "The court is free right now. Show my group and let me ping everyone with one tap."],
		["Lunch break", "I’ve got 15 minutes before class. Let me tell my friends how long I’m free."],
		["Home court", "We meet here every day. Let me pin the group and set how long I can stay."],
		["Park or court?", "I can walk to the park or play ball. Show both groups and let me set a time for each."],
		["One more?", "Ball in my right hand. Show two groups, let me pin one and put Ping on the left."],
		["Last light", "Show two groups. Let me pin one, set my free time and ping with my right thumb."],
	],
	"rides":[
		["Last encore", "The show’s over. Show my route home and let me request a ride with other fans."],
		["Plus one", "My friend missed the last train too. Can I request two seats in the same car?"],
		["Friday nights", "I go this way after every show. Let me save the route and pick how many seats I need."],
		["Two ways home", "North Hill or Harbor would work for us. Show both routes and let me pick a seat count."],
		["Arms full", "I’m holding a poster. Show two routes, let me save one and put Request on the left."],
		["Tour finale", "Two routes, favorites and a seat count. Put Request under my right thumb."],
	],
	"bakery":[
		["First order", "I need a way to pick a pastry and place an order."],
		["Morning rush", "I have a train to catch. Can I choose a pickup time?"],
		["The regular", "I get the same pastry every day. Let me save it and choose when to collect it."],
		["A bigger menu", "Let me compare two pastries before I book a pickup."],
		["Left hand free", "I carry my coffee in my right hand. Put Order on the left and let me save a favorite."],
		["Last train", "Two choices, favorites and pickup times. I want to order with my right thumb."],
	],
	"language":[
		["First words", "Show a Spanish word. Let me guess, reveal the English and try the next word."],
		["Got it!", "I know some of these words. Let me mark the ones I remember."],
		["Pick a lesson", "Can I switch topics and keep track of the words I know in each lesson?"],
		["Study partners", "Two of us share a phone. Give us a word each and let us mark what we know."],
		["Left thumb", "Show two words per round, let me switch topics and put Reveal on the left."],
		["Final review", "Two words, lesson tabs and Got it. Put Reveal on the right for my thumb."],
	],
	"inbox":[
		["Drop day", "We sold out in a minute. Show me a ticket and let me review an AI reply before I send it."],
		["Shop voice", "A customer missed the drop. Can I give the draft a warmer tone?"],
		["Back in stock", "Someone missed the last drop. Let me pin their ticket and set the tone of my reply."],
		["Two tickets", "A delivery and a restock question just came in. I need a different tone for each."],
		["Packing rush", "I’m packing boxes. Show two tickets, let me pin one and put Draft on the left."],
		["Last call", "Two tickets left. Let me pin one, choose a tone and send with my right thumb."],
	],
	"orbit":[
		["Smoke report", "A hiker saw smoke. Show a satellite tile I can scan before I alert the crew."],
		["Cloud cover", "Clouds hide the ridge today. Let me scan an image from an earlier date."],
		["Fire watch", "I need to watch this area and compare satellite scans from different days."],
		["Split ridge", "We have two reports. Show both areas so I can pick an image date for each."],
		["Radio check", "My right hand holds the radio. Give me two tiles, a watch button and Scan on the left."],
		["Night shift", "Two areas to watch. I need dated images and Scan within reach of my right thumb."],
	],
	"robots":[
		["First run", "The truck leaves in eight minutes. Show the route and let me dispatch a robot."],
		["Slow zone", "The packing aisle is busy. Let me set the robot’s speed before dispatch."],
		["Rush order", "The last truck leaves in ten minutes. Let me mark a priority run and set its speed."],
		["Twin aisles", "Two routes are open. I need to set a different speed on each one."],
		["Box in hand", "I’m carrying a box. Show two routes, let me flag priority and put Dispatch on the left."],
		["Last pickup", "Show both routes with priority and speed controls. I dispatch with my right thumb."],
	],
	"clips":[
		["Play of the day", "Chat just went wild. Show that moment, cut a highlight and let me export it."],
		["Photo finish", "The best part was the comeback. Let me choose how many seconds to keep."],
		["Best take", "I want to star this moment and choose the length before I export the clip."],
		["Double take", "Two moments made chat explode. Show both and let me cut each to a different length."],
		["Still live", "My right hand is on the mouse. Show two frames, let me star one and put Cut on the left."],
		["Final reel", "Two highlights, stars and a length control. Put Cut under my right thumb."],
	],
}

static func brief(version: int, track := "bakery") -> Dictionary:
	var i := maxi(0,version-1)
	if i>=6:
		i = 3 + (i-3)%3
	var b: Array = BRIEFS.get(track,BRIEFS.bakery)[i]
	var needs: Array = LESSONS[i] if track=="language" else RELEASES[i]
	return {"title":b[0], "request":b[1], "needs":needs, "hand":-1 if i==4 else (1 if i==5 else 0),
		"names":NAMES.get(track,NAMES.bakery)}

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
static func evaluate(strokes: Array, version: int, track := "bakery") -> Dictionary:
	var spec := brief(version,track)
	var action: String = Hypothesis.BUTTONS.get(track,"Order")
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
		match missing[0]:
			"card":
				var prompt := "Draw a second wide box for another %s." if counts.card else "Draw a wide box for a %s."
				invalid = prompt % spec.names.card.to_lower()
			"order": invalid = "Draw a circle for %s." % action
			"time": invalid = "Draw a horizontal line for the %s." % spec.names.time.to_lower()
			"save": invalid = "Draw a check mark for %s." % spec.names.save
	elif counts.order>1 or counts.time>1 or counts.save>1 or counts.card>3:
		invalid = "Keep one of each control and up to three %ss." % spec.names.card.to_lower()
	elif max_overlap>.32:
		invalid = "One control covers another. Leave space between them."
	elif spec.hand<0 and order.rect.get_center().x>=145:
		invalid = "Move %s to the left for this test." % action
	elif spec.hand>0 and order.rect.get_center().x<=175:
		invalid = "Move %s to the right for this test." % action
	var report := {"parts":parts,"counts":counts,"missing":missing,"score":0,"group":[0,0,0,0],"note":invalid,"taps":[]}
	if invalid:
		return report
	var at: Vector2 = order.rect.get_center()
	if track in READABLE_SIZE:
		_grade_interface(report, targets, at, spec.hand, crowded, max_overlap, track, action)
		return report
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

# The smallest readable area depends on the content. Replies need width,
# terrain and video need height, and routes need room in both directions.
const READABLE_SIZE := {
	"ping":Vector2(113,29), "rides":Vector2(135,49),
	"language":Vector2(110,32), "inbox":Vector2(143,33), "orbit":Vector2(112,54),
	"robots":Vector2(127,47), "clips":Vector2(120,50),
}
const READABILITY_HINT := {
	"ping":"Which group am I pinging? Make the card big enough to read the name.",
	"rides":"I can’t tell where the car goes. Give the route map more room.",
	"language":"Give each word a bigger card so I can read both languages.",
	"inbox":"The reply cuts off. Give the ticket more room for the draft.",
	"orbit":"I lost the ridge in that tiny image. Give the tile more space.",
	"robots":"I can’t follow the turns. Draw a bigger route map.",
	"clips":"I can’t see the play. Make the clip frame bigger.",
}
const SUCCESS := {
	"ping":"One tap and the whole group knew where to meet!",
	"rides":"I found a ride home with other fans before I left the venue!",
	"language":"I could read every word and check the English on my own!",
	"inbox":"I could check the draft and send the right reply during the rush!",
	"orbit":"I could read the terrain, scan the tile and alert the crew!",
	"robots":"I traced the route and dispatched the right robot!",
	"clips":"I cut the best moment and exported it before the next round!",
}

# A tap can land on a selector but hit the wrong third. The tap map uses
# the same three regions as the lesson tabs and venture phone settings.
static func _grade_interface(report: Dictionary, targets: Array, button: Vector2, hand: int,
		crowded: bool, overlap: float, track: String, action: String) -> void:
	var names: Dictionary = NAMES[track]
	var smallest := Vector2(320,480)
	var last_card := 0.
	var mark_distance := 0.
	for part in targets:
		var box: Rect2 = part.rect
		if part.kind=="card":
			smallest = smallest.min(box.size)
			last_card = maxf(last_card,box.get_center().y)
		elif part.kind=="save":
			mark_distance = button.distance_to(box.get_center())
	var backwards := last_card>button.y
	var clutter: int = ceili(overlap*52)+int(crowded)*5+(report.parts.size()-targets.size())*3
	var misses := {"card":0,"order":0,"time":0,"save":0}
	for i in 25:
		var needed: Vector2 = READABLE_SIZE[track]+Vector2(4,2)*i
		if smallest.x>=needed.x and smallest.y>=needed.y:
			report.group[0] += 1
		var accurate := true
		var radius := 5.+i*1.55
		if track in ["orbit","robots"]:
			radius += 3. # Gloves make small targets harder to hit.
		for part in targets:
			var target: Rect2 = part.rect
			if part.kind=="time":
				target.size.x /= 3.
				target.position.x += (i%3)*target.size.x
			# Drafts, scans and cuts require a separate confirmation tap.
			var twice: bool = part.kind=="order" and track in ["inbox","orbit","clips"]
			for press in (2 if twice else 1):
				var error := Vector2.from_angle((i+1)*2.39996+press*1.37)*radius
				if part.kind=="time":
					error.y *= .39
				var tap := target.get_center()+error
				var hit := target.has_point(tap) and _tap_hits(part,tap)
				for other in report.parts:
					if other.index!=part.index and _tap_hits(other,tap):
						hit = false
				report.taps.append({"at":tap,"hit":hit})
				if not hit:
					misses[part.kind] += 1
				accurate = accurate and hit
		if accurate:
			report.group[1] += 1
		var side := hand if hand else (-1 if i%2 else 1)
		if button.distance_to(Vector2(160+side*106,438))<128.+i*8.:
			report.group[2] += 1
		# Fast reviewers read downward and alternate the mark and action.
		if i>=clutter+int(backwards)*15 and mark_distance<=135.+i*6.:
			report.group[3] += 1
	var weakest := 0
	for i in 4:
		report.score += report.group[i]
		if report.group[i]<report.group[weakest]:
			weakest = i
	var review := "Separate the controls and take out any extras."
	if backwards:
		review = "Put %s below the %s so I can see it first." % [action,names.card.to_lower()]
	elif mark_distance>135.:
		review = "Move %s closer to %s so I can review faster." % [names.save,action]
	var precision := "I missed a tap. Make the smallest control bigger."
	match misses.find_key(misses.values().max()):
		"time": precision = "I picked the wrong %s. Make the line longer." % names.time.to_lower().trim_suffix(" tabs")
		"save": precision = "I missed %s. Draw a larger check mark." % names.save
		"order": precision = "I missed %s. Draw a larger circle." % action
	report.note = [
		READABILITY_HINT[track], precision,
		"Move %s down so I can reach it with one thumb." % action, review
	][weakest] if report.score<100 else SUCCESS[track]

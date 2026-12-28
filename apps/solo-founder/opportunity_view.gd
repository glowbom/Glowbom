extends RefCounted
## Report the booked terms, including the money already at risk.
const Goals := preload("res://founder_goals.gd")

static func objective(sim, deal: Dictionary) -> String:
	var signed: bool = deal.state!="offer"
	match deal.goal:
		"quality":
			var base: int = deal.baseline if signed else sim.product
			return "Ship v%d or later with a score of %d+."%[base+1,maxi(deal.target,sim.economy.minimum_score)]
		"expand":
			var base: int = deal.baseline if signed else sim.capacity
			return "Increase %s above %s."%[sim.capacity_label(),sim._count(base)]
		"grow":
			var base: int = deal.baseline if signed else sim.customers
			return "Reach %s paying %s. You have %s."%[sim._count(base+int(deal.target)),sim.unit(),sim._count(sim.customers)]
		_: return "Assign an AI agent to Operations for the night."

static func next(sim, deal: Dictionary) -> Dictionary:
	if sim.task or deal.state!="active" or sim.journal.achieved(sim,deal):
		return {}
	match deal.goal:
		"operations": return {"action":"agents","button":"Assign Operations"}
		"quality": return Goals._launch(sim,sim.offers())
		"expand":
			var plan: Dictionary = sim.offers()[2]
			if not plan.disabled and sim.cash > -plan.net:
				return {"action":"scale","button":plan.title}
	return Goals._product(sim,sim.offers())

# A short burst around the result card. Keep it out of the scroll area and
# independent of game randomness so reopening the panel never rerolls events.
static func _celebrate(ui, card: Control) -> void:
	for i in 24:
		var side := 1 if i%2 else -1
		var start := Vector2(card.size.x if side>0 else 0.,36.)
		var paper: ColorRect = ui.block(card,Rect2(start,Vector2(5,10)),[ui.MINT,ui.AMBER,ui.PAPER][i%3])
		var duration := .85+.05*(i%7)
		var t := paper.create_tween().set_parallel()
		t.tween_property(paper,"position:x",start.x+side*(12.+(i*37)%98),duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(paper,"position:y",-30.-(i*13)%65,.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(paper,"position:y",175.+(i*19)%80,duration-.3).set_delay(.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(paper,"rotation",side*(4.+(i%5)),duration)
		t.tween_property(paper,"modulate:a",0.,.42).set_delay(duration-.42)
		t.chain().tween_callback(paper.queue_free)

static func menu(ui,sim,animate := false) -> void:
	var deal: Dictionary = sim.journal.active(sim)
	if not deal:
		ui.paragraph(ui.panel_frame("Stories",230),"No offer today. Check again after a launch.")
		return
	var final: bool = deal.state in ["won","missed"]
	var won: bool = deal.state=="won"
	var heading: String = {"offer":"New opportunity","active":"In progress","won":"Deal won","missed":"Deadline missed"}[deal.state]
	var height := 350 if final else (555 if ui.size.x<460. else 500)
	if deal.credit and deal.state=="offer": height += 64
	var v: VBoxContainer = ui.panel_frame(heading,height)
	var tint: Color = ui.DANGER if deal.state=="missed" else (ui.MINT if won else ui.AMBER)
	ui.paragraph(v,sim.name.to_upper()+"    /    DAY %02d"%sim.week,14,tint)
	ui.paragraph(v,deal.title,22)
	if final:
		if won and animate and ui.is_inside_tree() and DisplayServer.get_name()!="headless":
			_celebrate(ui,v.get_parent().get_parent())
		ui.paragraph(v,deal.win if won else deal.miss,18)
		ui.paragraph(v,("Net gain   +"+ui.money(deal.prize-deal.stake)) if won else (("Lost stake   −"+ui.money(deal.stake)) if deal.stake else "No cash lost"),21,tint)
		if not sim.task:
			if won:
				ui.row(v,"deal_collect","Collect "+ui.money(deal.prize),"check",true)
			else:
				ui.row(v,"deal_close","Back to work","next",true)
		return
	ui.paragraph(v,deal.pitch,17,ui.MUTED)
	ui.paragraph(v,objective(sim,deal),18)
	var unit := "night" if deal.left==1 else "nights"
	if deal.state=="offer":
		if deal.credit:
			ui.paragraph(v,"Day 1 target met   ·   "+ui.money(deal.credit)+" off your stake",16,ui.MINT)
		ui.paragraph(v,"You have %d %s to accept. Finish within %d active %s of signing."%[deal.left,unit,deal.days,"day" if deal.days==1 else "days"],16,ui.MUTED)
		if deal.stake:
			ui.paragraph(v,"Put up %s now. Win %s or lose your stake."%[ui.money(deal.stake),ui.money(deal.prize)],17,ui.AMBER)
		else:
			ui.paragraph(v,"No stake required. Win "+ui.money(deal.prize)+".",17,ui.MINT)
		if not sim.task:
			var can_pay: bool = sim.cash>deal.stake
			var take: Button = ui.row(v,"deal_accept",("Accept for "+ui.money(deal.stake) if deal.stake else "Accept offer") if can_pay else "Keep $1 in reserve","check",can_pay)
			take.disabled = not can_pay
			ui.row(v,"deal_pass","Pass on this offer","close")
	else:
		ui.paragraph(v,"%d %s left   ·   %s at stake   ·   %s prize"%[deal.left,unit,ui.money(deal.stake),ui.money(deal.prize)],16,ui.AMBER)
		var step := next(sim,deal)
		if step:
			ui.row(v,"deal_step",step.button,"next",true)
		elif not sim.task:
			ui.paragraph(v,"On track. Keep this result through tonight to win.",17,ui.MINT)
	if sim.task:
		ui.paragraph(v,"Finish your current task first.",16,ui.MUTED)

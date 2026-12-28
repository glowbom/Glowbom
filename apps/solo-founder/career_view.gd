extends "res://controls.gd"
## Read-only projections from the same simulation that signs the deal.
## Company, personal and fund balances are deliberately labelled separately.
const Company := preload("res://company.gd")
const TABS := {"company":"Company","calls":"Founders","fund":"Portfolio","public":"Audience"}
var _width: float
var _motion := true

func open(sim: Company, tab: String, motion := true) -> void:
	_motion = motion
	var data := sim.career_info()
	var retired := sim.status in ["sold","lost"]
	var confirm := tab.begins_with("confirm_")
	var width := minf(size.x-24.,554.)
	var height := minf(size.y-24.,740.)
	var x := size.x*.055 if size.x>=920 else .5*(size.x-width)
	block(self,Rect2(Vector2.ZERO,size),Color("02050866")).mouse_filter = MOUSE_FILTER_STOP
	var panel := Panel.new()
	panel.set_meta("ui_group","panel")
	panel.position = Vector2(x,(size.y-height)*.5)
	panel.size = Vector2(width,height)
	panel.add_theme_stylebox_override("panel",style(surface("panel","0a1019fa"),6,LINE))
	add_child(panel)
	block(panel,Rect2(0,0,87,3),AMBER)
	var pad := 18. if width<420 else 24.
	_width = width-pad*2.
	label(panel,"CAREER    /    DAY %02d    /    VENTURE %02d"%[data.day,data.venture],Rect2(pad,10,width-79,24),14,AMBER)
	label(panel,sim.founder,Rect2(pad,33,width-85,40),26,PAPER,true)
	var close := "Main menu" if data.sold and not confirm else "Back"
	icon_button(panel,"back",width-61,16,"back" if confirm else "close",close)
	var half := _width*.5
	_stat(panel,pad,half,"PERSONAL CASH",data.wealth,MINT)
	if tab=="fund" and data.fund_size:
		_stat(panel,pad+half,half,"FUND DISTRIBUTIONS" if data.independent else "PAID TO LPs",
			data.gp_paid if data.independent else data.lp_paid,PAPER)
	else:
		_stat(panel,pad+half,half,"PAID TO INVESTORS",data.returned,PAPER)
	var at := 145.
	if not confirm:
		var bw := (_width-18.)/TABS.size()
		var i := 0
		for key: String in TABS:
			var text: String = TABS[key]
			var b := button(panel,"tab_"+key,Rect2(pad+i*(bw+6.),at,bw,42))
			b.accessibility_name = text
			if tab==key:
				b.add_theme_stylebox_override("normal",style(surface("pressed","302618"),4,AMBER))
			label(b,text,Rect2(0,0,bw,42),13 if bw<84 else (15 if bw<112 else 17),AMBER if tab==key else PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
			i+=1
		at+=56.
	var end := height-15.
	if retired and not confirm:
		end -= 62.
		var half_w := half-4.
		button(panel,"career_advance",Rect2(pad,end+8,half_w,48),"Next day","",false,true)
		button(panel,"another",Rect2(pad+half+4,end+8,half_w,48),"Start company","",true,true)
	elif tab=="company" and data.can_finish_for_offer:
		end -= 96.
		block(panel,Rect2(pad,end,_width,1),LINE)
		var finish := sim.clock.finish_time(sim.task.id,sim.task.start,sim.task_hours())
		label(panel,sim.task_title(),Rect2(pad,end+5,_width-125,30),16)
		label(panel,"Ends at "+finish,Rect2(pad+_width-125,end+5,125,30),16,MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
		button(panel,"finish_for_offer",Rect2(pad,end+40,_width,48),"Finish task & review","next",true,true)
	elif tab=="company" and data.can_sell:
		end -= 62.
		block(panel,Rect2(pad,end,_width,1),LINE)
		var left := half+4. if data.can_pass_offer else 0.
		if data.can_pass_offer:
			button(panel,"tab_confirm_pass_offer",Rect2(pad,end+8,half-4.,48),"Decline offer","",false,true)
		button(panel,"tab_confirm_sell",Rect2(pad+left,end+8,_width-left,48),"Review sale","",true,true)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(pad,at)
	scroll.size = Vector2(_width+8.,end-at)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",11)
	scroll.add_child(body)
	match tab:
		"company": _company(body,sim,data)
		"calls": _meeting(body,data)
		"fund": _portfolio(body,data)
		"public": preload("res://public_view.gd").fill(body,sim,_width,command)
		"confirm_sell","confirm_pass_offer","confirm_ipo","confirm_fund","confirm_independent","confirm_close_office","confirm_lp_commit": _confirmation(body,data,tab)
	if not confirm and tab!="public" and data.news and (tab!="company" or data.exits or not data.offer):
		_divider(body)
		paragraph(body,data.news,16,MINT)
	if tab=="company" and sim.accelerator.album:
		_action(body,"program_album","Acceptance photos","camera")
	if not confirm and not retired:
		_action(body,"back","Return","back")

func _stat(panel: Control, x: float, width: float, title: String, amount: int, tint: Color) -> void:
	label(panel,title,Rect2(x,79,width-4,20),12,MUTED)
	var px := clampi(floori((width-10.)*23./FACE.get_string_size(money(amount),HORIZONTAL_ALIGNMENT_LEFT,-1,23).x),13,23)
	label(panel,money(amount),Rect2(x,97,width-4,33),px,tint)

func _divider(v: Control) -> void:
	var line := block(v,Rect2(),LINE)
	line.custom_minimum_size.y = 1

func _action(v: Control, id: String, title: String, glyph: String, primary := false) -> void:
	var b := button(v,id,Rect2(0,0,_width-7,47),title,glyph,primary,true)
	b.custom_minimum_size.y = 47

func _payout(v: Control, receipt: Dictionary) -> void:
	paragraph(v,money(receipt.price),30)
	paragraph(v,"You receive "+money(receipt.founder),20,MINT)
	paragraph(v,"Investors receive "+money(receipt.investors),17)

func _company(v: Control, sim: Company, d: Dictionary) -> void:
	if d.sold:
		paragraph(v,"EXIT CLOSED    /    "+d.receipt.name.to_upper(),15,AMBER)
		paragraph(v,d.receipt.buyer,22)
		_payout(v,d.receipt)
		if d.receipt.raised:
			paragraph(v,"%.2f× the %s invested in this company."%[float(d.receipt.investors)/d.receipt.raised,money(d.receipt.raised)],16,MUTED)
	elif sim.status=="lost":
		paragraph(v,"COMPANY CLOSED",15,AMBER)
		paragraph(v,"Your personal cash and portfolio remain with you.")
	else:
		paragraph(v,"PUBLIC MARKET" if d.is_public else "PRIVATE COMPANY",15,AMBER)
		paragraph(v,"%s    /    %s"%[sim.name,money(sim.valuation)],22)
		paragraph(v,"You own %.1f%%    ·    %s in company cash"%[d.founder,money(sim.cash)],17,MUTED)
		_divider(v)
		if d.offer:
			var bid: Dictionary = d.offer
			if d.is_public:
				paragraph(v,"SALE OF ORIGINAL SHARES",15,AMBER)
				paragraph(v,"You and your original investors can sell your stakes together. Public shareholders keep theirs.",16,MUTED)
			else:
				var deadline := "EXPIRES WHEN YOU SLEEP" if bid.days==1 else "%d DAYS LEFT"%bid.days
				paragraph(v,"BUYOUT    /    "+deadline,15,AMBER)
				paragraph(v,bid.buyer+" wants to buy the company.",18)
			_payout(v,bid)
			if not d.is_public and sim.valuation>0:
				var delta := 100.*(float(bid.price)/sim.valuation-1.)
				var comparison := "%.1f%% %s today's valuation."%[absf(delta),"above" if delta>0 else "below"]
				paragraph(v,"The price is locked at today's valuation." if is_zero_approx(delta) else "Fixed offer   /   "+comparison,16,MUTED)
			if d.lockup:
				paragraph(v,"Shares unlock in %d day%s."%[d.lockup,"s" if d.lockup!=1 else ""],17,AMBER)
			elif not d.can_sell and not d.can_finish_for_offer:
				paragraph(v,"Return to the studio to resolve the pending decision.",16,MUTED)
		else:
			paragraph(v,"ACQUISITIONS",15,AMBER)
			paragraph(v,d.offer_hint if d.offer_hint else "A buyer will review your numbers tonight.")
		if sim.status=="playing" and (d.offer or d.is_public):
			var inbox := "Product metrics" if d.is_public else "Funding & product metrics"
			if sim.funding_info().state=="offer":
				inbox = "Compare funding offer"
			_action(v,"inbox",inbox,"history")
		if not d.is_public:
			_divider(v)
			paragraph(v,"INITIAL PUBLIC OFFERING",15,AMBER)
			if d.ipo_reason:
				paragraph(v,d.ipo_reason)
			else:
				paragraph(v,"Raise %s for the company. Your stake falls to %.1f%%."%[money(d.ipo_cash),d.ipo_after])
				_action(v,"tab_confirm_ipo","Review IPO","next",not d.offer)
		if not d.exits:
			return
	if d.lp.invite:
		_action(v,"tab_confirm_lp_commit","LP invitation   ·   %dd left"%d.lp.invite.days,"work")
	_divider(v)
	paragraph(v,"TRACK RECORD    /    %d EXIT%s"%[d.exits,"S" if d.exits>1 else ""],15,AMBER)
	paragraph(v,"Your returns open doors with investors in the next venture." if d.proven else "Pay investors back or sell a bootstrapped company for $1M to build credibility.",17,MUTED)
	if d.deal:
		_action(v,"tab_calls","Meet "+d.deal.founder,"talk",true)
	if d.sold:
		_action(v,"tab_fund","Manage your fund" if d.fund_size else "Explore fund options","work")

func _meeting(v: Control, d: Dictionary) -> void:
	if not d.deal:
		paragraph(v,"FOUNDER CALLS",15,AMBER)
		paragraph(v,"After your first exit, founders will pitch you. Ask about customers and costs before you invest." if not d.exits else "No new calls right now. Check back tomorrow.")
		paragraph(v,"%d warm introductions saved. Build your audience and host events to meet more founders."%d.leads,16,MUTED)
		_action(v,"tab_public","Grow your audience","talk")
		return
	var call: Dictionary = d.deal
	paragraph(v,"%s    /    %d DAY%s LEFT"%[call.name.to_upper(),call.days,"S" if call.days!=1 else ""],15,AMBER)
	paragraph(v,call.founder,23)
	paragraph(v,"“"+call.pitch+"”",19)
	if d.warm:
		paragraph(v,"Warm introduction   ·   +%d pp chance of profit"%d.intro_bonus,16,MINT)
	if call.answer:
		paragraph(v,"You    /    "+call.question,16,MINT)
		paragraph(v,"“"+call.answer+"”",18)
	elif d.can_ask:
		var ask := button(v,"career_ask",Rect2(0,0,_width-7,65))
		ask.accessibility_name = call.question
		ask.custom_minimum_size.y = 65
		icon(ask,"talk",Vector2(24,32),20,MINT)
		var text := label(ask,call.question,Rect2(46,0,_width-68,65),16)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_conversation(v,d)
	_divider(v)
	paragraph(v,"Outcome in %d day%s. You could lose the full investment."%[call.hold,"s" if call.hold!=1 else ""],16,MUTED)
	if d.can_angel:
		_action(v,"career_angel","Invest "+money(d.check)+" personally","work",true)
	if d.can_fund_deal:
		_action(v,"career_fund_deal","Invest "+money(d.ticket)+" from fund","work",not d.can_angel)
	if not d.can_angel and not d.can_fund_deal:
		paragraph(v,"Finish your current task first." if not d.can_pass_deal else ("Six investments are outstanding. Wait for a result." if d.portfolio.size()>=6 else "Personal checks require "+money(d.check)+". Check your portfolio for fund options."),16,AMBER)
	if d.can_pass_deal:
		_action(v,"career_pass_deal","Pass on this deal","close")
	paragraph(v,"%d warm introductions in reserve. Each brings another pitch after a check or a pass."%d.leads,15,MUTED)
	if not d.fund_size:
		_action(v,"tab_fund","Explore fund options","work")

func _conversation(v: Control, d: Dictionary) -> void:
	var labels := {"video":"Video call","coffee":"Coffee","lunch":"Lunch","visit":"Office visit"}
	if d.meeting:
		var note: String = labels[d.meeting]+" completed"
		if d.boost:
			note += "   ·   +%d pp chance of profit"%d.boost
		if d.cut:
			note += "   ·   Faster result"
		if d.meeting=="coffee":
			note += "   ·   Warm introduction"
		paragraph(v,note,16,MINT)
		if d.profit_chance>=0:
			paragraph(v,"Analyst estimate   /   %d%% chance of profit"%d.profit_chance,17)
		return
	var blocked: String = d.meetings.video.blocked
	if blocked:
		paragraph(v,blocked,16,MUTED)
		return
	paragraph(v,"MEET ONCE TODAY    /    PERSONAL CASH",14,AMBER)
	var notes := {"video":"Review pitch","coffee":"Warm intro","lunch":"Up to %dd sooner"%d.lunch_days,
		"visit":"+%d pp profit odds"%d.visit_bonus if d.office else "Needs office"}
	var grid := GridContainer.new()
	grid.columns = 2
	v.add_child(grid)
	var width := (_width-14.)*.5
	for id: String in labels:
		var item: Dictionary = d.meetings[id]
		var text: String = labels[id]+(" · "+money(item.cost) if item.cost else "")
		var b := button(grid,"career_"+id,Rect2(0,0,width,62))
		b.custom_minimum_size = Vector2(width,62)
		b.disabled = not item.blocked.is_empty()
		var note: String = item.blocked if b.disabled and id!="visit" else notes[id]
		b.accessibility_name = text+" · "+note
		b.tooltip_text = item.blocked if b.disabled else b.accessibility_name
		label(b,text,Rect2(4,4,width-8,26),16,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
		label(b,note,Rect2(4,30,width-8,24),14,MUTED if b.disabled else MINT,false,HORIZONTAL_ALIGNMENT_CENTER)
		if b.disabled:
			b.modulate.a = .62
	if d.analyst:
		paragraph(v,"Your analyst will estimate the odds and add %d percentage points after any meeting."%d.analyst,15,MUTED)

func _portfolio(v: Control, d: Dictionary) -> void:
	var received: Array = d.settlements.filter(func(row): return row.day==d.day)
	if received:
		paragraph(v,"TODAY’S RESULTS",15,AMBER)
		for row in received:
			_receipt(v,row,true)
		_divider(v)
	if d.exits:
		_lp_summary(v,d.lp)
	if d.fund_size:
		paragraph(v,d.fund_name.to_upper()+"    /    "+("INDEPENDENT" if d.independent else "LP FUND"),15,AMBER)
		paragraph(v,money(d.fund)+" left to invest",23)
		paragraph(v,"%s committed    ·    %s per check"%[money(d.fund_size),money(d.ticket)],16,MUTED)
		_progress(v,d)
		if d.deal:
			_action(v,"tab_calls","Meet "+d.deal.founder,"talk",true)
		_office(v,d)
	else:
		_options(v,d)
	_divider(v)
	paragraph(v,"DIRECT INVESTMENTS    /    %d PROFITABLE DEAL%s"%[d.wins,"S" if d.wins!=1 else ""],15,AMBER)
	if not d.portfolio:
		paragraph(v,"No outstanding checks to founders.",17,MUTED)
	for p in d.portfolio:
		paragraph(v,"%s    /    %s"%[p.name,money(p.amount)],19)
		paragraph(v,"%s    ·    Result in %d day%s"%["Fund" if p.vc else "Personal",p.due,"s" if p.due!=1 else ""],16,MUTED)
	if d.deal and not d.fund_size:
		_action(v,"tab_calls","Meet "+d.deal.founder,"talk")
	if d.settlements.size()>received.size():
		_divider(v)
		paragraph(v,"RECENT RESULTS",15,AMBER)
		for row in d.settlements:
			if row.day!=d.day:
				_receipt(v,row,false)

func _lp_summary(v: Control, lp: Dictionary) -> void:
	if lp.invite:
		var offer: Dictionary = lp.invite
		paragraph(v,"LP INVITATION    /    %d DAY%s LEFT"%[offer.days,"S" if offer.days>1 else ""],15,AMBER)
		paragraph(v,"%s invites you to invest %s in %s."%[offer.manager,money(offer.commitment),offer.name],17)
		_action(v,"tab_confirm_lp_commit","Review invitation","next",true)
	elif lp.holding:
		var stake: Dictionary = lp.holding
		paragraph(v,"LIMITED PARTNER    /    "+stake.name.to_upper(),15,AMBER)
		paragraph(v,"%s committed   ·   %s received"%[money(stake.amount),money(stake.paid)],18)
		paragraph(v,"%s reports the %s result in %d day%s."%[stake.manager,"final" if stake.stage else "first",stake.due,"s" if stake.due>1 else ""],16,MUTED)
	elif lp.wait:
		paragraph(v,"Next LP invitation in %d day%s."%[lp.wait,"s" if lp.wait>1 else ""],16,MUTED)
	if lp.last:
		var last: Dictionary = lp.last
		var tint := MINT if last.net>0 else (DANGER if last.net<0 else PAPER)
		var net := "Break-even" if not last.net else money(absi(last.net))+(" profit" if last.net>0 else " loss")
		paragraph(v,"Day %d   ·   %s   ·   %s"%[last.day,last.name,net],17,tint)
		paragraph(v,"You invested %s and received %s. Manager carry was %s."%[money(last.amount),money(last.paid),money(last.fee)],15,MUTED)
	if lp.invite or lp.holding or lp.last or lp.wait:
		_divider(v)

func _lp_terms(v: Control, d: Dictionary) -> void:
	var offer: Dictionary = d.lp.invite
	if not offer:
		paragraph(v,"This invitation has closed.")
		return
	paragraph(v,"Join "+offer.name+" as a limited partner",22)
	paragraph(v,"%s    ·    %d day%s left"%[offer.manager,offer.days,"s" if offer.days>1 else ""],16,MINT)
	paragraph(v,"“"+offer.pitch+"”",18)
	_divider(v)
	paragraph(v,"Pay %s from personal cash today. %s chooses two investments. Results arrive in %d and %d days."%[
		money(offer.commitment),offer.manager,offer.first_day,offer.hold],17)
	paragraph(v,"Each check has a %d%% chance to return %.2f×. Otherwise it returns %.2f×. The manager keeps %d%% of profit after your capital comes back."%[
		offer.chance,offer.upside_pct/100.,offer.downside_pct/100.,offer.carry_pct],16,MUTED)
	if offer.can_sign:
		paragraph(v,"Personal cash left    ·    "+money(d.wealth-offer.commitment),16,MINT)
		_action(v,"career_lp_commit","Commit "+money(offer.commitment),"check",true)
	elif offer.can_pass:
		paragraph(v,"You need "+money(offer.commitment-d.wealth)+" more personal cash.",16,AMBER)
	else:
		paragraph(v,"Finish your current task or decision to respond.",16,MUTED)
	if offer.can_pass:
		_action(v,"career_lp_pass","Pass on this invitation","close")

func _receipt(v: Control, row: Dictionary, fresh: bool) -> void:
	var card := VBoxContainer.new()
	v.add_child(card)
	var tint := DANGER if row.gross<row.amount else (MINT if row.gross>row.amount else PAPER)
	paragraph(card,"%s    /    %d×    ·    %s"%[row.name,roundi(float(row.gross)/row.amount),"Fund" if row.vc else "Angel"],18,tint)
	paragraph(card,"Day %d   ·   %s invested   ·   %s returned"%[row.day,money(row.amount),money(row.gross)],16,MUTED)
	var split := money(row.owner)+" to you"
	if row.lp:
		split += "    ·    "+money(row.lp)+" to LPs"
	paragraph(card,split,17)
	if _motion and fresh:
		card.modulate.a = .15
		card.create_tween().tween_property(card,"modulate:a",1.,.48)

func _progress(v: Control, d: Dictionary) -> void:
	var paid: int = d.gp_paid if d.independent else d.lp_paid
	var target: int = d.fund_size if d.independent else d.fund_size-d.commitment
	paragraph(v,"Gross returns "+money(d.fund_returned)+"    ·    Your share "+money(d.gp_paid),16)
	if target<=0:
		return
	var fraction := float(paid)/target
	var caption := "Your capital" if d.independent else "LP capital"
	paragraph(v,"%s returned    ·    %s of %s   (%.2f×)"%[caption,money(paid),money(target),fraction],16,MINT)
	var track := block(v,Rect2(),LINE)
	track.custom_minimum_size.y = 7.
	var fill := block(track,Rect2(),MINT)
	fill.anchor_bottom = 1.
	var to := minf(1.,fraction)
	if _motion and to>0:
		fill.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(fill,"anchor_right",to,.6)
	else:
		fill.anchor_right = to

func _options(v: Control, d: Dictionary) -> void:
	paragraph(v,"MANAGE ONE FUND    /    "+d.fund_name.to_upper(),15,AMBER)
	paragraph(v,"Raise from partners   ·   "+money(d.target),21)
	paragraph(v,"Invest %s of your own cash alongside outside investors. Write %s checks."%[money(d.commitment),money(d.ticket)],17)
	if d.fund_reason:
		paragraph(v,d.fund_reason,16,MUTED)
	else:
		_action(v,"tab_confirm_fund","Review fund terms","next",true)
	_divider(v)
	paragraph(v,"Independent   ·   "+money(d.self_target),21)
	paragraph(v,"Fund the entire pool yourself. Keep every distribution and bear each loss. Checks are "+money(d.self_ticket)+".",17)
	if d.independent_reason:
		paragraph(v,d.independent_reason,16,MUTED)
	else:
		_action(v,"tab_confirm_independent","Review independent fund","next",true)

func _office(v: Control, d: Dictionary) -> void:
	_divider(v)
	paragraph(v,"FUND OFFICE    /    PERSONAL CASH",15,AMBER)
	if not d.office:
		paragraph(v,"Host founders and hire your own team. Rent is %s today and every day you keep the office."%money(d.office_rent),16)
		if d.active and d.wealth>=d.office_rent:
			_action(v,"career_office","Open fund office","desk")
		elif d.active:
			paragraph(v,"Save enough personal cash for rent.",16,MUTED)
		else:
			paragraph(v,"Finish your task first.",16,MUTED)
		return
	paragraph(v,"Rent and payroll   ·   "+money(d.upkeep)+"/day",19)
	if d.active:
		_action(v,"career_tour","Visit the fund office","desk")
	paragraph(v,"Pay today when hiring and again each morning. If you can’t cover the bill, the team disbands and your office closes.",15,MUTED)
	for p in d.staff+d.candidates:
		var employed: bool = p in d.staff
		_divider(v)
		var row := HBoxContainer.new()
		v.add_child(row)
		var portrait := TextureRect.new()
		portrait.texture = preload("res://candidate_portraits.gd").texture(p)
		portrait.custom_minimum_size = Vector2(51,51)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(portrait)
		var nameplate := VBoxContainer.new()
		nameplate.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(nameplate)
		paragraph(nameplate,p.name+"   ·   "+p.role,17)
		paragraph(nameplate,("On staff   ·   " if employed else "")+money(p.cost)+"/day",16,MINT if employed else MUTED)
		var effects := ["Reports the odds and adds %d percentage points to profit chances after each meeting.",
			"Brings %d warm introduction%s each morning."%[p.bonus,"s" if p.bonus>1 else ""],
			"New checks settle up to %d day%s sooner."%[p.bonus,"s" if p.bonus>1 else ""]]
		paragraph(v,effects[0]%p.bonus if p.slot==0 else effects[p.slot],16)
		if d.active and employed:
			_action(v,"career_dismiss_"+str(p.slot),"Release "+p.name,"close")
		elif d.active and d.wealth>=p.cost:
			_action(v,"career_staff_"+str(p.slot),"Hire "+p.name,"team")
		elif d.active:
			paragraph(v,"Not enough personal cash.",15,MUTED)
	if d.active:
		_action(v,"tab_confirm_close_office","Close the fund office","close")

func _confirmation(v: Control, d: Dictionary, tab: String) -> void:
	paragraph(v,"REVIEW TERMS",15,AMBER)
	match tab:
		"confirm_lp_commit":
			_lp_terms(v,d)
		"confirm_pass_offer":
			paragraph(v,"Decline "+money(d.offer.price)+" from "+d.offer.buyer+"?",23)
			paragraph(v,"You keep the company. You won’t be able to reopen this offer.")
			_action(v,"career_pass_offer","Confirm decline","close",true)
		"confirm_sell":
			paragraph(v,"Exit through "+d.offer.buyer,23)
			_payout(v,d.offer)
			if not d.is_public and d.raised:
				paragraph(v,"Investors receive their investment back or their ownership share, whichever is larger, up to the sale price.",16,MUTED)
			paragraph(v,"You leave this company permanently. Only your proceeds travel with you to your next venture.")
			_action(v,"career_sell","Sign and exit","check",true)
		"confirm_ipo":
			paragraph(v,"List your company",23)
			paragraph(v,"Issue %d%% of the company for %s. The cash goes to the company. Your stake changes from %.1f%% to %.1f%%."%[d.ipo_equity,money(d.ipo_cash),d.founder,d.ipo_after])
			paragraph(v,"Private offers end. Keep operating for %d days before selling shares. Market value will move with retention."%d.ipo_days,17,MUTED)
			_action(v,"career_ipo","Go public","check",true)
		"confirm_fund":
			paragraph(v,"Open a "+money(d.target)+" fund",23)
			paragraph(v,"Commit %s personally. Partners supply %s. Fund money can only back other founders."%[money(d.commitment),money(d.target-d.commitment)])
			paragraph(v,"Limited partners (LPs) share each distribution with you. Once the fund returns its principal, you also earn %d%% of their profit."%d.carry,17,MUTED)
			_action(v,"career_fund","Commit and raise","check",true)
		"confirm_independent":
			paragraph(v,"Manage your own capital",23)
			paragraph(v,"Transfer "+money(d.self_target)+" from personal cash. The fund will write checks of "+money(d.self_ticket)+".")
			paragraph(v,"No outside partners. Distributions go directly to you. The capital stays in the fund until invested. You can manage one fund in this career.",17,MUTED)
			_action(v,"career_independent","Open independent fund","check",true)
		"confirm_close_office":
			paragraph(v,"Close "+d.fund_name+"’s office?",23)
			paragraph(v,"The team leaves and daily expenses stop tomorrow. Today’s charges stay paid. Your holdings and uninvested cash remain in the fund.")
			_action(v,"career_close_office","Close and release staff","close",true)
	_action(v,"back","Cancel","back")

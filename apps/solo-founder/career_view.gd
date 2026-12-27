extends "res://controls.gd"
## Read-only projections from the same simulation that signs the deal.
## Company, personal and fund balances are deliberately labelled separately.
const Company := preload("res://company.gd")
const TABS := {"company":"Company","calls":"Founders","fund":"Portfolio"}
var _width: float

func open(sim: Company, tab: String) -> void:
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
	_stat(panel,pad+half,half,"PAID TO INVESTORS",data.returned,PAPER)
	var at := 145.
	if not confirm:
		var bw := (_width-12.)/3.
		var i := 0
		for key: String in TABS:
			var text: String = TABS[key]
			var b := button(panel,"tab_"+key,Rect2(pad+i*(bw+6.),at,bw,42))
			b.accessibility_name = text
			if tab==key:
				b.add_theme_stylebox_override("normal",style(surface("pressed","302618"),4,AMBER))
			label(b,text,Rect2(0,0,bw,42),15 if bw<112 else 17,AMBER if tab==key else PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
			i+=1
		at+=56.
	var end := height-15.
	if retired and not confirm:
		end -= 62.
		var half_w := half-4.
		button(panel,"career_advance",Rect2(pad,end+8,half_w,48),"Next day","",false,true)
		button(panel,"another",Rect2(pad+half+4,end+8,half_w,48),"Start company","",true,true)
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
		"confirm_sell","confirm_ipo","confirm_fund": _confirmation(body,data,tab)
	if not confirm and data.news and (tab!="company" or data.exits or not data.offer):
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
		if sim.status=="playing" and (d.offer or d.is_public):
			var inbox := "Product metrics" if d.is_public else "Funding & product metrics"
			if sim.funding_info().state=="offer":
				inbox = "Compare funding offer"
			_action(v,"inbox",inbox,"history")
		_divider(v)
		if d.offer:
			var bid: Dictionary = d.offer
			if d.is_public:
				paragraph(v,"SALE OF ORIGINAL SHARES",15,AMBER)
				paragraph(v,"You and your original investors can sell your stakes together. Public shareholders keep theirs.",16,MUTED)
			else:
				paragraph(v,"ACQUISITION    /    %d DAY%s LEFT"%[bid.days,"S" if bid.days!=1 else ""],15,AMBER)
				paragraph(v,bid.buyer+" wants to buy the company.",18)
			_payout(v,bid)
			if not d.is_public and sim.valuation>0:
				var delta := 100.*(float(bid.price)/sim.valuation-1.)
				var comparison := "%.1f%% %s today's valuation."%[absf(delta),"above" if delta>0 else "below"]
				paragraph(v,"The price is locked at today's valuation." if is_zero_approx(delta) else "Fixed offer   /   "+comparison,16,MUTED)
			if d.lockup:
				paragraph(v,"Shares unlock in %d day%s."%[d.lockup,"s" if d.lockup!=1 else ""],17,AMBER)
			elif d.can_sell:
				_action(v,"tab_confirm_sell","Review sale","next",true)
			else:
				paragraph(v,"Finish your current task or decision to respond.",16,MUTED)
			if d.can_pass_offer:
				_action(v,"career_pass_offer","Decline offer","close")
		else:
			paragraph(v,"ACQUISITIONS",15,AMBER)
			paragraph(v,d.offer_hint if d.offer_hint else "A buyer will review your numbers tonight.")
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
	_divider(v)
	paragraph(v,"TRACK RECORD    /    %d EXIT%s"%[d.exits,"S" if d.exits>1 else ""],15,AMBER)
	paragraph(v,"Your returns open doors with investors in the next venture." if d.proven else "Pay investors back or sell a bootstrapped company for $1M to build credibility.",17,MUTED)
	if d.deal:
		_action(v,"tab_calls","Meet "+d.deal.founder,"talk",true)

func _meeting(v: Control, d: Dictionary) -> void:
	if not d.deal:
		paragraph(v,"FOUNDER CALLS",15,AMBER)
		paragraph(v,"After your first exit, founders will pitch you. Ask about customers and costs before you invest." if not d.exits else "No new calls right now. Check back tomorrow.")
		return
	var call: Dictionary = d.deal
	paragraph(v,"%s    /    %d DAY%s LEFT"%[call.name.to_upper(),call.days,"S" if call.days!=1 else ""],15,AMBER)
	paragraph(v,call.founder,23)
	paragraph(v,"“"+call.pitch+"”",19)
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
	_divider(v)
	paragraph(v,"Outcome in %d days. You could lose the full investment."%call.hold,16,MUTED)
	if d.can_angel:
		_action(v,"career_angel","Invest "+money(d.check)+" personally","work",true)
	if d.can_fund_deal:
		_action(v,"career_fund_deal","Invest "+money(d.ticket)+" from fund","work",not d.can_angel)
	if not d.can_angel and not d.can_fund_deal:
		paragraph(v,"Finish your current task first." if not d.can_pass_deal else ("Six investments are outstanding. Wait for a result." if d.portfolio.size()>=6 else "Personal checks require "+money(d.check)+". Check your portfolio for fund options."),16,AMBER)
	if d.can_pass_deal:
		_action(v,"career_pass_deal","Pass on this deal","close")

func _portfolio(v: Control, d: Dictionary) -> void:
	paragraph(v,"VENTURE FUND",15,AMBER)
	if d.fund_size:
		paragraph(v,money(d.fund)+" left to invest",23)
		paragraph(v,"%s raised    /    %s returned to the fund"%[money(d.fund_size),money(d.fund_returned)],17)
	else:
		paragraph(v,"Raise "+money(d.target),23)
		paragraph(v,"Commit %s of your cash. Write checks of %s on behalf of your partners."%[money(d.commitment),money(d.ticket)])
		if d.fund_reason:
			paragraph(v,d.fund_reason,16,MUTED)
		else:
			_action(v,"tab_confirm_fund","Review fund terms","next",true)
	_divider(v)
	paragraph(v,"HOLDINGS    /    %d PROFITABLE DEAL%s"%[d.wins,"S" if d.wins!=1 else ""],15,AMBER)
	if not d.portfolio:
		paragraph(v,"No investments outstanding.",17,MUTED)
	for p in d.portfolio:
		paragraph(v,"%s    /    %s"%[p.name,money(p.amount)],19)
		paragraph(v,"%s    ·    Result in %d day%s"%["Fund" if p.vc else "Personal",p.due,"s" if p.due!=1 else ""],16,MUTED)
	if d.deal:
		_action(v,"tab_calls","Meet "+d.deal.founder,"talk")

func _confirmation(v: Control, d: Dictionary, tab: String) -> void:
	paragraph(v,"REVIEW TERMS",15,AMBER)
	match tab:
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
			paragraph(v,"Your stake earns its share of distributions. After the fund returns its principal, you also earn 20% of your partners’ profits.",17,MUTED)
			_action(v,"career_fund","Commit and raise","check",true)
	_action(v,"back","Cancel","back")

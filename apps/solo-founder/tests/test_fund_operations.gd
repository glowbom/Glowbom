extends SceneTree
## Investment scenarios operate directly on the same sale, career clock and
## ZIP boundary as the game. Never touch a player's save.
const Company := preload("res://company.gd")
const Config := preload("res://custom_config.gd")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const Sketch := preload("res://tests/test_design.gd")
var failures := 0

func _check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",why)

func _roundtrip(s: Company) -> void:
	var data := s.to_dict()
	var view := s.career_info()
	_check(s.restore(JSON.parse_string(JSON.stringify(data))),"Restore JSON")
	_check(data==s.to_dict() and view==s.career_info(),"Fixed checks, hires, conversations and views")

func _sale(n := 500) -> Company:
	var s := Company.new()
	s.setup("Luna","Second Sunset","ping")
	s.product = 2
	s.rating = 95
	s.published = [Sketch.CARD,Sketch.BUTTON,Sketch.SLOT]
	s.customers = n
	s.capacity = 500
	s.milestones = 3 if n==500 else 2
	s.career.check_buyers(s)
	_check(s.career_action("sell"),"Exit")
	return s

func _terms() -> void:
	var s := _sale(25)
	var before: int = s.career_info().wealth
	_check(not s.career_action("fund") and s.career_action("independent"),"Self-fund even without LP track record")
	var d := s.career_info()
	_check(d.independent and d.fund_size==100000 and d.ticket==25000 and d.wealth==before-100000,"Founder pays for entire pool")
	_check(not s.career_action("fund") and not s.career_action("independent"),"One fund")
	_check(s.career_action("fund_deal"),"Independent check")
	var due: int = s.career_info().portfolio[0].due
	_roundtrip(s)
	for i in due:
		_check(s.career_action("advance"),"Advance investor day")
	d = s.career_info()
	_check(d.lp_paid==0 and d.gp_paid==d.fund_returned and d.wealth==before-100000+d.fund_returned,"All proceeds to independent manager")
	_check(d.settlements.size()==1 and d.settlements[0].gross==d.gp_paid and d.fund==75000,"No double payment or recycling")
	_roundtrip(s)
	var rules := Config.defaults("career").duplicate(true)
	rules.investing.commitment_bps = 500
	rules.investing.carry_percent = 25
	for row in rules.founders:
		row.chance = 100
		row.hold = 2
	Config.install({"career":rules},{})
	var lp := _sale()
	var start: int = lp.career_info().wealth
	_check(lp.career_action("fund") and lp.career_info().commitment==50000,"Custom LP commitment")
	for i in 4:
		_check(lp.career_action("fund_deal") and lp.career_action("advance"),"LP check")
		_roundtrip(lp)
	Config.reset()
	_check(lp.career_action("advance"),"Final payout")
	d = lp.career_info()
	var expected := roundi(.05*d.fund_returned+.95*.25*maxi(0,d.fund_returned-1000000))
	_check(d.gp_paid==expected and d.wealth==start-50000+expected and d.carry==25,"Agreed carry survives pack changes")
	var paid := 0
	for receipt in d.settlements:
		paid += receipt.lp
		_check(receipt.lp+receipt.owner==receipt.gross,"No money lost to rounding")
	_check(paid==d.lp_paid and d.lp_paid+d.gp_paid==d.fund_returned,"Net LP distributions balance")
	_roundtrip(lp)
	var older := lp.to_dict()
	older.career.erase("desk")
	_check(lp.restore(older) and lp.career_info().carry==20 and lp.career_info().commitment==17000,"Legacy LP contract")

func _meetings() -> void:
	var s := _sale()
	var wealth: int = s.career_info().wealth
	_check(not s.career_action("visit") and not s.career_action("office"),"No office before fund")
	_check(s.career_action("video") and s.career_info().deal.answer and s.career_info().wealth==wealth,"Video reveals answer")
	_check(not s.career_action("coffee") and not s.career_action("ask"),"No meeting replay")
	_roundtrip(s)
	_check(s.career_action("pass_deal") and not s.career_info().deal,"Pass with no introduction")
	_check(s.career.introduce(2)==2 and s.career_info().warm and s.career_info().leads==1,"Fill idle pitch from introduction")
	_check(not s.career_action("video") and s.career_action("advance"),"One conversation per day")
	_check(s.career_action("coffee") and s.career_info().leads==2 and s.career_info().wealth==wealth-20,"Coffee expense and introduction")
	var old: String = s.career_info().deal.name
	_check(s.career_action("pass_deal") and s.career_info().deal.name!=old and s.career_info().intro_bonus==5,"Next pitch immediately")
	_check(s.career_action("advance") and s.career_action("ask"),"Review before lunch")
	var days: int = s.career_info().deal.hold
	_check(s.career_action("lunch") and s.career_info().deal.hold==days-1 and s.career_info().wealth==wealth-80,"Lunch cuts hold")
	_check(s.career_action("angel") and s.career_info().portfolio[0].due==days-1,"Lock effective hold")
	_check(s.career.introduce(100)==12 and s.career.introduce(-4)==0 and s.career.introduce(1)==0,"Bound introductions")
	_check(not s.career.pay_personal(-1) and not s.career.pay_personal(wealth),"Bound personal costs")
	_roundtrip(s)

func _team() -> void:
	var s := _sale()
	var cash := s.cash
	_check(s.career_action("fund") and not s.career_action("staff_0"),"Open fund before hiring")
	var wealth: int = s.career_info().wealth
	for action in ["office","staff_0","staff_1","staff_2"]:
		_check(s.career_action(action) and not s.career_action(action),"Charge once for "+action)
		_roundtrip(s)
	var d := s.career_info()
	_check(d.office and d.staff.size()==3 and d.upkeep==405 and d.wealth==wealth-405 and d.fund==1000000 and s.cash==cash,"Upkeep isolated from fund and startup")
	_check(s.career_action("visit") and s.career_info().boost==15 and s.career_info().profit_chance==100,"Visit and analyst")
	_check(s.career_action("angel") and s.career_info().portfolio[0].due==2,"Operator cuts time")
	_check(s.career_action("advance") and s.career_info().warm and s.career_info().wealth==wealth-810-10000,"Pay and scout on investor day")
	_check(s.career_action("dismiss_0") and not s.career_action("dismiss_0") and s.career_info().upkeep==310,"Release staff")
	_check(s.next_venture("Next","rides",false) and s.career_info().office,"Team survives another startup")
	_check(s.rest() and s.career_info().settlements.size()==1,"Portfolio and office progress overnight")
	_roundtrip(s)
	_check(s.career.pay_personal(s.career_info().wealth) and s.rest(),"Pay down personal balance")
	_check(not s.career_info().office and s.career_info().staff.is_empty() and s.career_info().wealth==0 and s.career_info().fund==1000000,"Close office without spending LP capital")
	_roundtrip(s)

func _validation() -> void:
	var s := _sale()
	_check(s.career_action("fund") and s.career_action("office"),"Lease")
	var saved := s.to_dict()
	for patch in [{"leads":-1},{"team":{"0":{}}},{"rent":"0"},{"independent":true},{"meeting":"video"},{"settlements":[{}]}]:
		var copy := saved.duplicate(true)
		copy.career.desk.merge(patch,true)
		_check(not s.restore(copy) and s.to_dict()==saved,"Reject forged details")
	for setting in [{"independent_checks":7},{"carry_percent":106},{"staff":[]},{"office_rent":-12},{"commitment_bps":0}]:
		var bad := Pack.parse(Archive.encode({"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json"),
			"career.json":JSON.stringify({"investing":setting})}))
		_check(not bad.error.is_empty(),"Reject "+str(setting))
	var good := Pack.parse(Archive.encode({"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json"),
		"career.json":'{"investing":{"fund_name":"Sunrise","independent_size":400000,"visit_bonus":21}}'}))
	_check(good.error.is_empty() and good.sections.career.investing.fund_name=="Sunrise","Patch fund settings")

func _initialize() -> void:
	_terms()
	_meetings()
	_team()
	_validation()
	if not failures:
		print("Passed independent capital, LP distributions, office costs, hires, pitch meetings, warm introductions, ZIPs and saves.")
	quit(int(failures>0))

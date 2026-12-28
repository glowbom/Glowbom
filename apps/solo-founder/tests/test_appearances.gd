extends SceneTree
## Exercise the calendar through the same company, save and ZIP paths as the game.
const Company := preload("res://company.gd")
const Config := preload("res://custom_config.gd")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const DESIGNS := preload("res://tests/test_company.gd").DESIGNS
var failures := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _reload(sim: Company) -> void:
	var saved := sim.to_dict()
	_check(sim.restore(JSON.parse_string(JSON.stringify(saved))) and sim.to_dict()==saved,"Round-trip bookings, releases and feed")

func _blocked(sim: Company, kind: String) -> void:
	var saved := sim.to_dict()
	_check(not sim.appearances.reason(sim,kind).is_empty() and not sim.appearances.publish(sim,kind,["work"],"proof")
		and sim.to_dict()==saved,"Block %s without charging, posting or advancing the calendar"%kind)

func _releases() -> void:
	var sim := Company.new()
	sim.setup("Sam","Vista","ping")
	_blocked(sim,"launch")
	_blocked(sim,"update")
	for index in 2:
		var kind := "launch" if index==0 else "update"
		sim.drafts = DESIGNS[index].duplicate(true)
		_check(sim.launch(sim.Design.evaluate(sim.drafts,index+1,sim.track).score),"Start building")
		_blocked(sim,kind)
		_blocked(sim,"podcast")
		_check(sim.finish_task() and sim.appearances.release_kind(sim)==kind,"Ship before announcing")
		if sim.dilemma():
			_blocked(sim,"post")
			_check(sim.decide(1),"Resolve milestone")
		var saved := sim.to_dict()
		_check(not sim.appearances.publish(sim,kind,[],"demo") and not sim.appearances.publish(sim,kind,["hunt"],"bad")
			and sim.to_dict()==saved,"Invalid selections leave the announcement available")
		var report := sim.appearances.publish(sim,kind,["hunt","forum"],"demo")
		var version := "Vista v%d"%(index+1)
		_check(report.text.contains(version) and sim.history[0].contains(version) and report.trials>0,"Record the confirmed version")
		_reload(sim)
		_blocked(sim,kind)
		_check(sim.rest() and sim.history[0].contains("%d social trials"%report.trials),"Reconcile social trials in the day report")
		_check(sim.pivot("rides"),"Pause a released product")
		_reload(sim)
		var forged := sim.to_dict()
		forged.appearances.releases.ping += 1
		_check(not sim.restore(forged),"Reject future releases for a parked product")
		_check(sim.pivot("ping") and sim.appearances.release_kind(sim)=="","Returning to a product keeps its release history")
		_blocked(sim,kind)

func _announcements() -> void:
	var sim := Company.new()
	sim.setup("Jo","Vista")
	_blocked(sim,"acceptance")
	_blocked(sim,"demo_day")
	_check(sim.assign(0,"contract") and sim.program_action("apply_3") and sim.rest(),"Earn an accelerator offer")
	_blocked(sim,"acceptance")
	_check(sim.program_action("accept"),"Sign before posting")
	var acceptance := sim.appearances.publish(sim,"acceptance",["short"],"story")
	_check(acceptance.text.contains(sim.program_info().current.name) and acceptance.text.contains(sim.name) and not acceptance.trials,"Personal announcement names batch and startup")
	_check(not sim.appearances.publish(sim,"acceptance",["short"],"demo","company"),"Only one admission announcement across accounts")
	_reload(sim)
	_check(sim.program_action("mentor_0") and sim.finish_task() and sim.rest(),"Progress toward Demo Day")
	sim.drafts = DESIGNS[0].duplicate(true)
	_check(sim.launch(sim.Design.evaluate(sim.drafts,1,sim.track).score) and sim.finish_task(),"Build before announcing")
	var launch := sim.appearances.publish(sim,"launch",["hunt","short"],"demo","company")
	_check(launch.text.begins_with("You can now") and launch.text.contains(sim.Startups.card(sim.track).first_action),"Company leads with the specific user benefit")
	_blocked(sim,"launch")
	_reload(sim)
	_check(sim.appearances.repost_source(sim).text==launch.text,"Reopen original after reload")
	var saved := sim.to_dict()
	_check(not sim.appearances.publish(sim,"repost",["forum"],"story") and not sim.appearances.publish(sim,"repost",["short","hunt"],"demo","company") and sim.to_dict()==saved,"Quote requires founder and original channels")
	var quote := sim.appearances.publish(sim,"repost",["short","hunt"],"demo")
	_check(quote.trials>0 and quote.views>0 and sim.publicity.pending==launch.trials+quote.trials,"Founder adds incremental traffic before the release decision")
	var stats := sim.publicity.info(sim.career.day)
	_check(stats.company_followers==launch.gained and stats.founder_followers==acceptance.gained+quote.gained and stats.recent[1].shared,"Credit each account once")
	_reload(sim)
	_blocked(sim,"repost")
	_check(sim.decide(1) and sim.program_action("mentor_1") and sim.finish_task(),"Meet Demo Day goals")
	_blocked(sim,"demo_day")
	_check(sim.program_action("demo"),"Present the demo")
	var demo := sim.appearances.publish(sim,"demo_day",["work"],"proof","company")
	_check(demo.text.contains("Demo Day") and demo.text.contains("%d paying"%sim.customers),"A company Demo Day post uses actual paying customers")
	_check(sim.appearances.publish(sim,"repost",["work"],"story").views>0,"Share a second announcement on the same day")
	_reload(sim)
	_blocked(sim,"demo_day")
	_blocked(sim,"repost")
	var bad := sim.to_dict()
	bad.appearances.milestones.demo_day = sim.career.day+1
	_check(not sim.restore(bad),"Reject future announcements")

func _preview_day() -> void:
	var row: Dictionary = Config.defaults("programs").programs[3].duplicate(true)
	row.demo = {"version":0,"customers":0,"sessions":1,"cash":1200,"introduction":false}
	var docs := {"manifest.json":FileAccess.get_file_as_string("res://custom/manifest.json"),
		"programs.json":JSON.stringify({"programs":[row]}),
		"appearances.json":JSON.stringify({"posts":{"company_acceptance":{"proof":"Joined {program} with {company}."}}}),
		"publicity.json":JSON.stringify({"kinds":{"acceptance":{"reach":210},"repost":{"trial":75}}})}
	var pack := Pack.new()
	var issue := pack.preview(Archive.encode(docs))
	_check(not issue,"Custom prelaunch batch "+issue)
	if issue:
		return
	pack.accept()
	var sim := Company.new()
	_check(sim.assign(0,"contract") and sim.program_action("apply_0") and sim.rest() and sim.program_action("accept"),"Join custom accelerator")
	var joined := sim.appearances.publish(sim,"acceptance",["work"],"proof","company")
	_check(joined.text=="Joined %s with %s."%[row.name,sim.name],"Custom admission copy uses signed terms")
	_check(sim.program_action("mentor_0") and sim.finish_task() and sim.program_action("demo"),"Graduate before launch")
	var demo := sim.appearances.publish(sim,"demo_day",["hunt"],"demo","company")
	_check(demo.text.contains("first look") and not demo.trials and not sim.publicity.pending,"Pre-launch announcement invites testers")
	Config.reset()
	_reload(sim)

func _founder() -> void:
	var sim := Company.new()
	sim.setup("Sam","Vista","ping")
	sim.cash = 8000
	_blocked(sim,"salon")
	_blocked(sim,"hackathon")
	var show := sim.appearances.publish(sim,"podcast",["short"],"story")
	var event: Dictionary = Config.section("appearances").events.podcast
	_check(show.attending==int(event.base_guests)+int(show.views/5) and show.trials==0 and sim.cash==8000,"Episode listeners include the show's audience")
	_check(sim.career_info().leads==show.leads and show.leads>=event.introductions,"Founder introductions are saved before an exit")
	_check(sim.appearances.publish(sim,"post",["work"],"proof").text.contains("Vista"),"Ordinary post has a separate slot")
	var recent: Array = sim.publicity.info(1).recent
	_check(recent.size()==2 and recent[0].kind=="post" and recent[1].text==show.text and sim.history[1].contains(event.title),"Feed and history keep both entries")
	_reload(sim)
	_blocked(sim,"post")
	_blocked(sim,"podcast")
	for i in int(event.cooldown):
		_check(sim.rest(),"Advance founder calendar")
		if i+1<event.cooldown:
			_blocked(sim,"podcast")
	_check(sim.appearances.publish(sim,"podcast",["work"],"proof").day==sim.career.day,"Podcast opens on the advertised day")
	_check(sim.rest(),"Advance to a free day")
	sim.clock.elapsed = sim.clock.BEDTIME+1
	_blocked(sim,"post")

func _investor() -> void:
	var sim := Company.new()
	sim.setup("Sam","Vista","ping")
	sim.product = 2
	sim.rating = 95
	sim.published = DESIGNS[1].duplicate(true)
	sim.customers = 35
	sim.capacity = 500
	sim.milestones = 2
	sim.career.check_buyers(sim)
	_check(sim.appearances.publish(sim,"update",["hunt"],"demo","company") and sim.career_action("sell"),"Sell after an announcement")
	_check(not sim.appearances.repost_source(sim) and sim.publicity.info(1).company_followers>0,"A former founder cannot repost for a sold business")
	var company_cash := sim.cash
	var owner: int = sim.career_info().wealth
	var event: Dictionary = Config.section("appearances").events.hackathon
	_check(sim.publicity.info(1).followers<event.followers,"An exit unlocks sponsorship without a big audience")
	var invite := sim.appearances.publish(sim,"hackathon",["forum"],"proof")
	_check(invite.attending>=event.base_guests and invite.attending<=event.seats and not invite.trials,"Invite founders without marketing the sold business")
	_check(sim.cash==company_cash and sim.career_info().wealth==owner-event.cost,"Use personal proceeds for sponsorship")
	_check(invite.leads>=event.introductions and sim.appearances.last.leads==invite.leads,"Record event introductions")
	var available: int = sim.career_info().leads
	_check(sim.career_action("pass_deal") and sim.career_info().warm and sim.career_info().leads==available-1,"A new pitch uses one warm introduction")
	_reload(sim)
	_blocked(sim,"salon")
	_blocked(sim,"launch")
	_check(sim.appearances.publish(sim,"post",["short"],"story").text.contains("Selling Vista"),"Switch to the investor's voice")
	for i in int(event.cooldown):
		_check(sim.career_action("advance"),"Advance investor calendar")
		if i+1<event.cooldown:
			_blocked(sim,"hackathon")
	_check(not sim.appearances.reason(sim,"hackathon"),"Hackathon can be sponsored again")
	_check(sim.career.pay_personal(sim.career_info().wealth-int(event.cost)+1),"Leave one dollar short")
	_blocked(sim,"hackathon")
	_check(sim.appearances.publish(sim,"salon",["work"],"story") and sim.next_venture("Second","ping",false),"Choose a smaller event before restarting")
	_check(not sim.publicity.info(sim.career.day).company_followers and not sim.appearances.repost_source(sim),"Fresh audience without sales from an earlier venture")
	_check(not sim.appearances.releases and sim.appearances.last.kind=="salon","Reset product announcements, keep the founder's bookings")
	_blocked(sim,"podcast")
	_reload(sim)

func _saves() -> void:
	var sim := Company.new()
	var old := sim.to_dict()
	old.appearances.erase("milestones")
	_check(sim.restore(old) and not sim.appearances.milestones,"Legacy calendar gains empty accelerator posts")
	old.erase("appearances")
	_check(sim.restore(old) and not sim.appearances.last,"Old saves get an empty calendar")
	_check(not sim.appearances.publish(sim,"podcast",["photo"],"demo").is_empty(),"Book the first episode")
	_check(sim.rest(),"Advance past the original appearance")
	var snapshot := sim.to_dict()
	for invalid in [["dates","unknown",1],["dates","podcast",3],["dates","salon",1],["dates","salon",2],
			["last","cost",-1],["last","attending",0],["last","kind","salon"],["last","leads",13],["last","title","a\nb"],
			["releases","unknown",1],["releases","ping",1.5],["releases",sim.track,1],["releases","rides",1]]:
		var bad := snapshot.duplicate(true)
		bad.appearances[invalid[0]][invalid[1]] = invalid[2]
		_check(not sim.restore(bad) and sim.to_dict()==snapshot,"Reject damaged calendar atomically "+str(invalid))
	for missing in ["last","dates"]:
		var bad := snapshot.duplicate(true)
		bad.appearances[missing] = {}
		_check(not sim.restore(bad) and sim.to_dict()==snapshot,"Reject incomplete booking history")

func _packs() -> void:
	var starter := Pack.starter()
	var files: Dictionary = Archive.decode(starter).files
	_check(files.has_all(["appearances.json","APPEARANCES.txt","publicity.json","PUBLICITY.txt"]),"Include the rules and instructions")
	var pack := Pack.new()
	var issue := pack.preview(starter)
	_check(not issue,"Load the actual starter ZIP "+issue)
	if issue:
		return
	pack.accept()
	var patch := {"seconds":0,"accent":"#cda768","meetings":{"video":"Pitch room"},"events":{"salon":{
		"title":"Soup Club","answers":{"story":"We met over soup."},"followers":0,"cost":71,"cooldown":2,
		"base_guests":4,"seats":4,"objects":[{"model":"models/lantern.json","position":[1.,0.,2.]}]}}}
	var overlay := {"manifest.json":files["manifest.json"],"appearances.json":JSON.stringify(patch)}
	_check(not pack.preview(Archive.encode(overlay)) and pack.can_combine() and not pack.combine(),"Merge a partial venue into the starter")
	pack.accept()
	overlay["appearances.json"] = JSON.stringify({"seconds":2.75,"events":{"salon":{"cost":95}}})
	_check(not pack.preview(Archive.encode(overlay)) and not pack.combine(),"Overlay timing and price without replacing the venue")
	pack.accept()
	var rules := Config.section("appearances")
	_check(rules.seconds==2.75 and rules.accent==patch.accent and rules.meetings.video=="Pitch room"
		and rules.events.salon.objects==patch.events.salon.objects and rules.events.podcast==Config.defaults("appearances").events.podcast,"Retain prior and built-in settings")
	var exported := Pack.parse(pack.editable())
	_check(not exported.error and exported.sections.appearances==rules,"Re-export merged appearance settings")
	var sim := Company.new()
	_check(sim.setup_work("office") and sim.work_action("hire_0"),"Book desks and payroll")
	var bills := sim.offices.cost(sim.week)
	sim.cash = bills+95
	_blocked(sim,"salon")
	sim.cash += 1
	var dinner := sim.appearances.publish(sim,"salon",["work"],"story")
	_check(dinner.text.contains("We met over soup.") and dinner.attending==4 and sim.cash==bills+1 and sim.appearances.last.cost==95,"Honor stage capacity, answer, price and payroll")
	_blocked(sim,"podcast")
	sim.cash = 8000
	_check(sim.rest(),"Advance to the next day")
	_blocked(sim,"salon")
	_check(sim.rest() and not sim.appearances.reason(sim,"salon"),"Honor the new cooldown")
	for bad in [{"seconds":-1},{"seconds":20.1},{"accent":"cyan"},{"meetings":{"office":" "}},{"posts":{"investor":{"proof":"x".repeat(191)}}},
			{"events":{"salon":{"unknown":1}}},{"events":{"salon":{"objects":[{"model":"models/missing.json","position":[0,0,0]}]}}},
			{"events":{"salon":{"seats":3}}},{"events":{"podcast":{"cooldown":0}}},{"events":{"hackathon":{"cost":1.5}}}]:
		overlay["appearances.json"] = JSON.stringify(bad)
		_check(not pack.preview(Archive.encode(overlay)).is_empty() and Config.section("appearances")==rules,"Reject invalid ZIP without replacing the venue "+str(bad))
	Config.reset()
	_reload(sim)
	_check(sim.appearances.last.title=="Soup Club","Remember the original event after removing a pack")

func _launch_week() -> void:
	var pack := Pack.new()
	var issue := pack.preview(FileAccess.get_file_as_bytes("res://dist/Launch Week.zip"))
	_check(not issue,"Open Launch Week with the in-game importer. "+issue)
	if issue:
		return
	pack.accept()
	var sim := Company.new()
	sim.setup("Alex","Vista","ping")
	var dinner := sim.appearances.publish(sim,"salon",["forum"],"story")
	_check(dinner and dinner.subject=="The First Table" and not dinner.repost and sim.cash==1940,"First Table invitation on day one")
	_check(sim.rest(),"Wake up on sprint day")
	var sprint := sim.appearances.publish(sim,"hackathon",["forum"],"proof")
	_check(sprint and sprint.repost and sprint.rows[0].name=="Demo Room" and sprint.rows[0].streak==2,"Earn the advertised day-two repost")
	_check(sim.career_info().self_target==50000,"Apply the investment rules with the same ZIP")
	Config.reset()
	_reload(sim)

func _initialize() -> void:
	_launch_week()
	_releases()
	_announcements()
	_preview_day()
	_founder()
	_investor()
	_saves()
	_packs()
	if not failures:
		print("Passed release announcements, event calendars, introductions, expenses, save validation and ZIP overlays.")
	quit(int(failures>0))

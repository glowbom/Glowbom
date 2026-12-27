extends SceneTree
## Exercise lease commitments, artwork, unlocks and progress across products.
const Company := preload("res://company.gd")
const Pack := preload("res://custom_pack.gd")
const Archive := preload("res://pack_archive.gd")
const Fixture := preload("res://tests/test_company.gd")
const MARK := [[0,37,46,98,156],[2,23,108]]
var failures := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _zip(lease: Dictionary, office := {}, files := {}) -> PackedByteArray:
	return Archive.encode(files.merged({"manifest.json":FileAccess.get_file_as_bytes("res://custom/manifest.json"),
		"workplace.json":JSON.stringify({"headquarters":lease}),"office.json":JSON.stringify(office)}))

func _packs() -> void:
	for lease in [{"logo":"images/absent.jpg"},{"rent":401},{"points":11},{"min_people":5},{"setup":-1},{"require_launch":"yes"}]:
		_check(not Pack.parse(_zip(lease)).error.is_empty(),"Reject invalid lease "+str(lease))
	for flight in [{"seconds":14},{"retreat":{"short":""}},{"retreat":{"lat":103.}},{"color":"clear"}]:
		_check(not Pack.parse(_zip({},{"flight":flight})).error.is_empty(),"Reject invalid flight "+str(flight))
	_check(not Pack.parse(_zip({},{"hq":{"accent":"bad"}})).error.is_empty(),"Validate room accent")
	var pack := Pack.new()
	var logo := Image.create_empty(40,25,false,Image.FORMAT_RGBA8)
	logo.fill(Color.RED)
	var data := _zip({"min_people":0,"require_launch":false,"setup":300,"rent":22,"logo":"images/mark.png"},
		{"flight":{"seconds":0},"hq":{"accent":"#123456"}},{"images/mark.png":logo.save_png_to_buffer()})
	_check(not pack.preview(data),"Import custom logo, flight and rent settings")
	var sim := Company.new()
	sim.setup("Alex","Sol")
	_check(sim.work_action("hq") and sim.cash==1700 and sim.work_info().rent==22 and sim.night_plan().people_points==0,"Open a custom solo HQ")
	var mark := preload("res://hq_logo.gd").company_mark(sim)
	_check(mark.get_image().get_pixel(256,256)==Color.RED,"Use imported artwork")
	Company.Config.reset()
	_check(sim.work_info().rent==22,"Keep the agreed rent")

func _initialize() -> void:
	var sim := Company.new()
	sim.setup("Alex","Sunrise","ping")
	sim.cash = 25000
	sim.clock.elapsed = 60.
	_check(not sim.work_action("hq"),"Wait for first launch")
	sim.drafts = Fixture.DESIGNS[0].duplicate(true)
	_check(sim.launch(sim.Design.evaluate(sim.drafts,1,sim.track).score) and sim.finish_task() and sim.decide(1),"Ship")
	_check(sim.work_action("hire_0") and not sim.work_action("hq"),"Require local hires")
	_check(sim.pivot("rides") and sim.work_action("hire_2"),"Keep a parked release")
	var cost: int = sim.work_info().quotes.hq.total
	sim.cash = 600+cost
	_check(not sim.work_action("hq") and sim.cash==600+cost,"Reserve payroll and rent")
	sim.cash = 25000
	var previous: int = sim.night_plan().people_points
	_check(sim.work_action("hq") and not sim.work_action("hq") and sim.cash==24400,"Pay once")
	_check(sim.work_info().rent==65 and sim.work_info().policy=="office" and sim.offices.headquarters()=="sf","Open a dedicated floor")
	_check(sim.night_plan().people_points==5 and previous==6,"Office engineer and one HQ point")
	sim.logo = MARK.duplicate(true)
	_check(sim.visit("drama") and sim.work_action("hire_2") and sim.work_action("hire_1"),"Staff another branch")
	_check(not sim.work_action("hq") and sim.night_plan().people_points==5,"Only one HQ, still contributes while away")
	var state := sim.to_dict()
	_check(sim.restore(JSON.parse_string(JSON.stringify(state))) and sim.logo==MARK and sim.offices.headquarters()=="sf","Restore offscreen HQ and drawing")
	var bad := state.duplicate(true)
	bad.workplace = state.network.away.sf
	_check(not sim.restore(bad),"Reject a second HQ")
	bad = state.duplicate(true)
	bad.logo = [[4,12,17]]
	_check(not sim.restore(bad) and sim.logo==MARK,"Reject invalid stroke atomically")
	_check(sim.visit("sf") and sim.work_action("policy_hybrid") and sim.rest(),"Hybrid day")
	_check(sim.night_plan().rent==65 and sim.night_plan().people_points==4,"Remote day pays fixed rent without the extra point")
	_check(sim.work_action("policy_remote") and sim.offices.headquarters()=="" and sim.work_info().rent==65,"Release HQ without erasing committed rent")
	_check(sim.visit("drama") and sim.work_action("hq") and sim.logo==MARK,"Reopen in a second city with same mark")
	state.erase("logo")
	_check(sim.restore(state) and not sim.logo,"Read earlier save")
	sim.logo = MARK.duplicate(true)
	sim.setup("Alex","Fresh start")
	_check(not sim.logo and not sim.offices.headquarters(),"New venture resets sign and lease")
	_packs()
	if not failures:
		print("Passed headquarters eligibility, costs, shifts, relocations, artwork, flight settings, ZIPs and saves.")
	quit(int(failures>0))

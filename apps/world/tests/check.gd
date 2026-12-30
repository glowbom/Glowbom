extends SceneTree

const Animal = preload("res://animal.gd")

var failed := false

func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := preload("res://world.tscn").instantiate()
	root.add_child(game)
	var heard: Array[String] = []
	game.sound.triggered.connect(func(clip): heard.append(clip))
	check(game.sound.weather=="day" and game.sound.track_id=="original","Start with the original song by day")
	check(is_equal_approx(game.sound._level("effects"),0.30),"Quieter effects for new players")
	var library := "https://audio.glowbom.com/apps/world/"
	check(game.sound.mix.library == library,"Start with the hosted audio library")
	for file in ["love-this-better-than-la","nylon","instrumental","day","sunset","rain"]:
		check(game.sound._url(file)==library+file+".mp3","Hosted audio loop "+file)
	for clip in ["left","right","jump","land","marker","medal","title","gear","bike","photo","tourists","gull"]:
		check(game.sound._url(clip)==library+clip+".wav","Hosted effect "+clip)
	check(game.sound._url("../marker").is_empty(),"Only named sounds can be requested")
	for disabled in ["off","local","https://example.org/"]:
		game.sound.configure({"library":disabled})
		game.sound.cue("marker")
		check(game.sound._url("day").is_empty() and heard.is_empty(),"No sound from "+disabled)
	game.sound.configure({})
	check(game.sound._url("day")==library+"day.mp3","Legacy setups inherit hosted audio")
	check(game.sound.retry_at.is_empty(),"Headless gameplay must not contact an audio host")
	for frame in 30:
		await physics_frame
		if game.body.is_on_floor():
			break
	check(game.targets.size() == 3, "Expected three landmarks")
	check(game.visited == 0, "The trail must start unexplored")
	check(game.body.is_on_floor(), "Player should land by the fort")
	var origin: Vector3 = game.body.position
	game.jumping = true
	await physics_frame
	await physics_frame
	check(game.body.position.y > origin.y, "Jump failed")
	check(heard.count("jump")==1,"Cue one jump per takeoff")
	game._respawn()
	await physics_frame
	game.set_physics_process(false)
	# Drive the real capsule through the hairpin, stair flights, tower detours,
	# north underpass and last climb. No teleporting between checkpoints.
	var dt := 1.0 / Engine.physics_ticks_per_second
	game._drive(Vector2.RIGHT, false, dt)
	check(not game.guiding, "Sideways movement must release the camera")
	game._respawn()
	var previous := 0.0
	var progress := 0
	var underpass := false
	for i in 12000:
		game._drive(Vector2.UP, i%500<400, dt)
		game._progress(dt)
		if absf(game.body.position.x) < 1 and game.body.position.z < -282 and game.body.position.y < 16:
			underpass = true
		if progress != game.visited:
			progress = game.visited
			check(progress in [1,3,7], "Sights should be reachable in route order")
		if game.distance_along > game.trail.length - 0.4:
			break
		if i%90 == 89:
			if game.distance_along - previous < 1:
				check(false,"Walk stopped at %s after %.1f m" % [game.body.position, game.distance_along])
				break
			previous = game.distance_along
	check(underpass,"The path should cross under the north end")
	check(game.body.position.distance_to(game.trail.VIEW)<0.6,"The walk must end at Battery Spencer")
	check(game.visited == 7, "The walk must reach all three sights")
	for point in game.targets:
		var hit := root.world_3d.direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(point + Vector3.UP * 2, point - Vector3.UP))
		check(not hit.is_empty() and absf(hit.position.y-point.y) < 0.15, "Marker must be walkable")
	# The very same world and collision shapes must also work in reverse,
	# with weather, stamina, purchases and medals enabled.
	var race = game.career
	check(not race.result.is_empty(),"Complete the first timed crossing")
	if race.result.is_empty():
		quit(1)
		return
	print("First crossing %.2fs, %s" % [race.clock,race.result.medal])
	check(race.records.size()==1 and race.points>=race.rules.points.finish,"Award one finish")
	check(race.entries.is_empty() and race.weather.time=="day","Begin without encounters")
	check("left" in heard and "right" in heard,"Both shoes follow the runner")
	check(heard.count("marker")==3 and heard.count("medal")==1,"One cue per marker and medal")
	var balance: int = race.points
	game._action("buy")
	check(race.look.shorts and race.owned==1 and race.points==balance-race.rules.upgrades[0].price,"Buy shorts")
	check(not race.buy() and heard.count("gear")==1,"One purchase cue per result")
	var resumed = game.Career.new(game.setup, JSON.parse_string(JSON.stringify(race.snapshot())))
	check(resumed.result.purchased==race.result.purchased and resumed.owned==1,"Resume a paid result")
	game._action("next")
	check(race.reverse and game.config.time=="sunset","Return from the overlook at sunset")
	check(game.visited==0 and race.clock==0 and race.result.is_empty(),"Fresh timer and sights")
	for i in 8:
		game._drive(Vector2.ZERO,false,dt)
		game._progress(dt)
	check(game.sound.track_id=="nylon","Second crossing uses nylon guitar")
	check(game.sound.weather=="sunset" and heard.count("marker")==3,"Change ambience without a pickup at spawn")
	check(race.clock==0 and game.visited==4,"Wait for movement before timing")
	_cross(game,dt,2)
	check(game.body.position.distance_to(game.START)<1,"Return past the fence to Fort Point")
	game._action("buy")
	game._action("next")
	check(not race.reverse and game.rain!=null and race.grip<1,"Third crossing is slick")
	game._drive(Vector2.UP,true,dt)
	game._drive(Vector2.ZERO,false,dt)
	check(game.slide.length()>0,"Wet ground preserves momentum")
	_cross(game,dt,3)
	check(game.sound.track_id=="instrumental","Third crossing uses the instrumental")
	check(game.sound.weather=="rain" and heard.count("title")==1,"First title in rain")
	check(race.title=="5K Runner" and race.result.get("title")=="5K Runner","Unlock the first title")
	game._action("next")
	check(game.sound.track_id=="original","Loop the music playlist")
	check(game.config.time=="day" and race.entries.size()>0,"Fourth crossing adds a cyclist")
	_cross(game,dt,4)
	check(heard.count("bike")==race.hit.size(),"Each bike penalty triggers once")
	heard.clear()
	for actor in race.rules.characters:
		game.sound.obstacle(actor.type)
	check(heard==["bike","tourists","photo","gull"],"Every kind of obstacle has its own cue")
	game.load_world(game.setup,game._save_state())
	game._progress(0)
	check(not heard.has("medal"),"Opening a saved result must stay quiet")
	game.sound.configure({"mode":"shuffle","playlist":["nylon","instrumental"],
		"effects":{"jump":{"volume":0},"land":{"clip":"gull"}}})
	game.sound.begin("rain",1)
	var first_song: String = game.sound.track_id
	game.sound.begin("rain",2)
	check(first_song!=game.sound.track_id and game.sound.track_id!="original","Shuffle a short playlist without repeats")
	heard.clear()
	game.sound.cue("jump")
	game.sound.cue("land")
	check(heard==["gull"],"A remix can mute and reassign a cue")
	game.sound.configure({})
	game.sound.begin("day",1)
	check(game.sound.track_id=="original" and game.sound.mix.effects.land.clip=="land","Old setups restore the full mix")
	_test_rules(game)
	_test_routes(game,dt)
	_test_east(game,dt)
	_test_heroes(game,dt)
	game.set_physics_process(true)
	var other = JSON.parse_string(FileAccess.get_file_as_string("res://example.json"))
	game.load_world(other.config, {})
	await physics_frame
	check(game.config.district == "Sun Bay" and game.visited == 0, "Preview should have its own state")
	other.config.time = "rain"
	game.load_world(other.config, {})
	await physics_frame
	check(game.rain != null, "Rainy night should create a shower")
	var starter = JSON.parse_string(FileAccess.get_file_as_string("res://starter.json"))
	game.load_world(starter.config, {"x":0,"y":15,"z":-286,"yaw":1.6,"visited":3})
	await physics_frame
	await physics_frame
	check(game.visited == 3 and absf(game.body.position.y-15.0)<0.1, "Restore below the upper deck")
	game.body.position.y = -6
	await physics_frame
	await physics_frame
	check(game.body.position.distance_to(game.START) < 1, "Return to start failed")
	check(game.visited == 3, "Returning must preserve collected sights")
	if not failed:
		print("Golden Gate walk, markers, jump, preview, progress and recovery passed.")
	quit(1 if failed else 0)

func _test_routes(game,dt: float) -> void:
	var setup: Dictionary = game.setup.duplicate(true)
	setup.game.erase("routes")
	var legacy = game.Career.new(setup,{"records":[{"time":152,"medal":"silver"},{"time":160,"medal":"silver"}]})
	check(legacy.suggested()=="city" and legacy.best.bridgeBack==160,"Upgrade old bridge records")
	check(not legacy.allowed("full"),"Both city directions are needed")
	game.load_world(setup, {"career":legacy.snapshot()})
	game._action("course:city")
	for course in ["city","cityBack","full","fullBack"]:
		var race = game.career
		if race.course != course:
			check(false,"Expected course "+course+", got "+race.course)
			return
		check(race.entries.is_empty(),"The first tour should be quiet")
		check(game.town.gate.disabled,"Open the park connection")
		check(race.gold < race.rules.routes[race.route].gold,"Medal targets tighten")
		var last: float = game.distance_along
		var mask: int = (1 << game.targets.size()) - 1
		var resumed := false
		for tick in 32000:
			game._drive(Vector2.UP,true,dt)
			game._progress(dt)
			if race.route=="full" and race.split>0 and not resumed and game.body.position.x>46:
				var saved := {"x":game.body.position.x,"y":game.body.position.y,"z":game.body.position.z,
					"yaw":game.yaw,"visited":game.visited,"guiding":game.guiding,"bridgeLeg":game.bridge_leg,
					"career":race.snapshot()}
				game.load_world(setup, JSON.parse_string(JSON.stringify(saved)))
				check(absf(game.career.split-race.split)<0.000001 and game.career.course==course,"Restore the split and course")
				race = game.career
				resumed = true
			if not race.result.is_empty():
				break
			if tick%180 == 179:
				if absf(game.distance_along-last)<1:
					check(false,"%s stopped at %s after %.1f m, markers %d" % [course,game.body.position,game.distance_along,game.visited])
					return
				last = game.distance_along
		check(not race.result.is_empty() and game.visited==mask,"Collect every marker on "+course)
		check(race.records.size()==race.crossing and race.best.has(course),"One record per finish")
		if race.route=="full":
			check(resumed and race.split>0 and race.split<race.clock,"One clock with a Fort Point split")
		print("%s, %.1f m, %.2fs, split %.2fs" % [course,game.trail.length,race.clock,race.split])
		game._action("buy")
		game._action("next:"+race.suggested())
	check(game.career.course=="full" and not game.career.entries.is_empty(),"Add encounters on later runs")
	var offset: float = game.encounters._entries.front().offset
	var obstacle: int = game.encounters.update_run(dt,game.trail.at(offset),offset,0,[])
	check(obstacle==0 and game.career.collect(obstacle)>0,"A later full run can meet the cyclist")
	check(game.career.result.is_empty(),"An obstacle never ends the run")
	game._action("replay",3)
	check(game.career.course=="city" and game.career.entries.is_empty(),"Replay the original quiet route")
	game._action("course:bridge")
	check(not game.town.gate.disabled and not game.streets,"The bridge alone stays lightweight")
	var remix: Dictionary = setup.duplicate(true)
	remix.game.routes.city.unlock = 0
	remix.game.routes.city.gold = 224
	remix.game.routes.city.silver = 250
	remix.game.routes.quietFirst = false
	remix.game.characters[0].first = 1
	var fresh = game.Career.new(remix)
	check(fresh.select_course("cityBack") and fresh.gold==224 and not fresh.entries.is_empty(),"Remix city timing, unlock and traffic")
	check(not fresh.select_course("full"),"A city preview cannot bypass the full run unlock")

func _test_east(game, dt: float) -> void:
	var setup: Dictionary = game.setup.duplicate(true)
	for key in ["bay","waterfront","both","bayLandmarks"]:
		setup.game.routes.erase(key)
	setup.game.routes.city.name = "My hill"
	var old := {"records":[{"time":180,"medal":"silver"},{"time":148,"medal":"silver"}]}
	game.load_world(setup,{"career":old})
	var race = game.career
	check(race.rules.routes.city.name=="My hill" and race.rules.routes.bay.name=="City to Bay","Extend legacy route settings")
	check(race.allowed("bay") and not race.allowed("waterfront") and not race.allowed("both"),"Unlock only the first east route")
	game._action("course:bay")
	for course in ["bay","waterfront","both","bothBack","waterfrontBack","bayBack"]:
		if race.course!=course:
			check(false,"Expected "+course+", got "+race.course)
			return
		check(race.entries.is_empty() and race.quiet,"First visit should be clear in each direction")
		check(game.targets.size()==race.display().markers,"HUD marker count "+course)
		var last: float = game.distance_along
		var mask := 0
		var dock := false
		var fork := false
		var restored := false
		for tick in 43000:
			game._drive(Vector2.UP,true,dt)
			game._progress(dt)
			var p: Vector3 = game.body.position
			if p.distance_to(game.Trail.Wharf.PIER)<1:
				dock = true
			if p.distance_to(game.Trail.Streets.FORK)<1.6:
				fork = true
			if game.visited!=mask:
				var next: int = mask+1 if not race.reverse else (1 << (game.targets.size()-1))
				if race.reverse and mask:
					next = (mask & -mask) >> 1
				mask |= next
				check(game.visited==mask,"Collect in order on "+course)
			if not restored and race.route=="both" and race.mason>0 and race.split>0 and p.x>55:
				var save := {"x":p.x,"y":p.y,"z":p.z,"yaw":game.yaw,"visited":game.visited,
					"guiding":true,"bridgeLeg":game.bridge_leg,"career":race.snapshot()}
				game.load_world(setup,JSON.parse_string(JSON.stringify(save)))
				check(is_equal_approx(game.career.mason,race.mason) and is_equal_approx(game.career.split,race.split) and
					game.body.position.distance_to(p)<0.1,"Restore both splits and position")
				race = game.career
				restored = true
			if not race.result.is_empty():
				break
			if tick%180==179:
				if absf(game.distance_along-last)<1:
					check(false,"%s stopped at %s after %.1f m, mask %d" % [course,p,game.distance_along,mask])
					return
				last = game.distance_along
		check(not race.result.is_empty() and mask==(1<<game.targets.size())-1,"Finish "+course)
		check(dock and fork,"Pass the sea lions and fork on "+course)
		if race.route=="both":
			check(restored and (race.mason>race.split)==race.reverse,"Splits occur in travel order")
		if race.route=="waterfront":
			check(race.mason>0 and race.split==0,"Time the junction once")
		print("%s, %.1f m, %.2fs, Fort Mason %.2fs, Fort Point %.2fs" % [course,game.trail.length,race.clock,race.mason,race.split])
		if course=="bay":
			check(race.suggested()=="waterfront" and not race.allowed("both"),"Waterfront comes next")
		if course=="waterfront":
			check(race.suggested()=="both" and race.display().allowed.size()==10,"Keep Full run locked until City is complete")
		game._action("buy")
		game._action("next:"+{"bothBack":"waterfrontBack","waterfrontBack":"bayBack"}.get(course,race.suggested()))
	check(not race.entries.is_empty(),"Encounters on return visits")
	game._action("replay",3)
	check(race.course=="bay" and race.quiet and race.records.size()==8,"Quiet replay preserves the journey")
	for tick in 80:
		game._drive(Vector2.UP,false,dt)
		game._progress(dt)
	var before: Vector3 = game.body.position
	var saved: Dictionary = race.snapshot().duplicate(true)
	game._action("free:bay")
	check(game.body.position.distance_to(game.Trail.Streets.FORK)<0.2,"Free Run begins at the fork")
	for place in ["bay","city","view","bay"]:
		game._action("free:"+place)
		var start: Vector3 = game.body.position
		var length: float = game.trail.length
		var end: Vector3 = game.trail.at(length if not game.career.reverse else 0)
		for tick in 800:
			game._drive(Vector2.UP,true,dt)
			game._progress(dt)
		check(game.body.position.distance_to(start)>20,"Explore toward "+place)
		check(game.career.clock==0 and game.targets.is_empty() and game.career.entries.is_empty(),"Free Run pauses races")
		check(end=={"bay":game.Trail.Embarcadero.BAY,"view":game.Trail.VIEW,"city":game.Trail.Streets.POINTS.back()}[place],"Guide to "+place)
	game._action("resume")
	check(game.body.position.distance_to(before)<0.1 and game.career.snapshot()==saved,"Resume the same run after exploring")

func _cross(game, dt: float, number: int) -> void:
	var last: float = game.distance_along
	var order := 4 if game.career.reverse else 0
	for i in 15000:
		game._drive(Vector2.UP,true,dt)
		game._progress(dt)
		if game.career.reverse and order != game.visited:
			order = game.visited
			check(order in [4,6,7],"Collect markers in reverse")
		if not game.career.result.is_empty():
			break
		if i%180 == 179:
			if absf(game.distance_along-last)<1:
				check(false,"Crossing %d stuck at %s, offset %.1f" % [number,game.body.position,game.distance_along])
				break
			last = game.distance_along
	check(game.visited==7 and game.career.records.size()==number,"Finish crossing %d" % number)
	print("Crossing %d, %s, %.2fs" % [number,game.config.time,game.career.clock])

func _test_heroes(game,dt: float) -> void:
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://starter.json")).config
	for key in ["hero","animation","movement"]:
		legacy.game.erase(key)
	game.load_world(legacy,{})
	check(game.config.game.hero.model=="human" and game.avatar.backpack,"Keep the original traveler for old races")
	check(game.movement.acceleration==0 and game.movement.braking==0,"Old races keep instantaneous controls")
	var original_jump := _jump_height(game,dt)
	check(original_jump>0.9 and original_jump<1.1,"Keep original takeoff and landing")
	var custom := legacy.duplicate(true)
	custom.game.hero = {"model":"robot","accessory":"scarf","width":1.2}
	custom.game.animation = {"armSwing":0,"idle":0}
	custom.game.movement = {"acceleration":0.4,"braking":0.3,"turnSpeed":0.5}
	game.load_world(custom,{})
	check(game.avatar._robot and not game.avatar.backpack and is_equal_approx(game.avatar.scale.x,1.2),"Build a custom robot")
	check(game.config.game.animation.idle==0 and game.movement.gravity==19,"Complete a partial runner without losing zeroes")
	var before: float = game.yaw
	game._look(Vector2(40,0))
	check(is_equal_approx(absf(angle_difference(before,game.yaw)),0.1),"Turn speed changes steering")
	for i in 6:
		game._drive(Vector2.UP,true,dt)
	var sprint: float = game.slide.length()
	check(sprint>0 and sprint<game.career.rules.runSpeed,"Accelerate toward running pace")
	game._drive(Vector2.ZERO,false,dt)
	check(game.slide.length()>0 and game.slide.length()<sprint,"Brake after release")
	game._respawn()
	check(game.slide==Vector3.ZERO and game.drive_speed==0,"Clear momentum on return")
	custom.game.hero.model = "dragon"
	game.load_world(custom,{})
	check(game.avatar is Animal and game.avatar.wings.size()==2 and game.avatar.shoes.size()==4,"Build dragon wings and four feet")
	var example: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://cat-runner.json")).config
	game.load_world(example,{})
	check(game.avatar is Animal and not game.avatar.dragon and game.avatar.shoes.size()==4,"Run on four paws")
	check(_jump_height(game,dt)>original_jump*1.25,"Cat Runner jumps higher")
	game.load_world(example,{})
	_cross(game,dt,1)
	game._action("buy")
	check(game.avatar.shorts and game.avatar.shoes.size()==4,"Rebuild cat with purchased gear once")
	game._action("next")
	check(game.avatar is Animal and game.career.reverse,"Keep the cat on the return crossing")
	print("Runner selection, jumps, momentum and Cat Runner crossing passed.")

func _jump_height(game,dt: float) -> float:
	for i in 10:
		game._drive(Vector2.ZERO,false,dt)
	var floor_y: float = game.body.position.y
	var apex := floor_y
	game.jumping = true
	for i in 100:
		game._drive(Vector2.ZERO,false,dt)
		apex = maxf(apex,game.body.position.y)
		if game.body.is_on_floor():
			break
	check(game.body.is_on_floor(),"Finish the jump on the trail")
	return apex-floor_y

func _test_rules(game) -> void:
	var race = game.Career.new(game.setup)
	check(not race.buy() and not race.advance() and not race.retry(1),"No unearned advancement")
	# Simulate a long career without changing the route for interactive players.
	for i in 51:
		race.clock = 300.0
		race.finish()
		if i==25:
			check(race.result.celebrate and race.title=="Marathon Runner","Celebrate the marathon")
		if i==49:
			check(race.title=="Ultra Runner","Continue after the marathon")
		var earned: int = race.points
		race.finish()
		check(earned==race.points,"A finish can only be paid once")
		race.buy()
		race.advance()
	check(race.look.shirt and race.look.shoes and not race.look.backpack,"Equip the runner")
	check(race.records[0].medal=="bronze" and race.retry(1),"Replay an earned medal")
	race.clock = 100
	race.finish()
	check(race.records[0].medal=="gold" and race.result.improved and race.records.size()==51,
		"Replay improves bronze to gold without advancing the journey")
	race.retry(1)
	race.clock = 200
	race.finish()
	check(race.records[0].time==100 and race.result.best==100,"Keep a faster time")
	race.advance()
	check(race.crossing==52 and not race.replay,"Continue after a replay")
	var custom: Dictionary = game.setup.duplicate(true)
	custom.game.titles = [{"name":"Sprinter","crossings":1,"celebrate":true}]
	custom.game.upgrades = [{"name":"Swift","price":1,"speed":1,"stamina":2,"grip":0.2,"look":{"capColor":"#dcdcdc"}}]
	custom.game.characters = [{"type":"photo","name":"Snapshot","first":1,"count":2,"seconds":6,"color":"#aaeeff"}]
	custom.game.weather.reverse()
	custom.game.medals.gold = 110
	custom.game.points.finish = 200
	var remix = game.Career.new(custom)
	remix.clock = 111
	check(remix.collect(0)==6 and remix.collect(0)==0 and remix.clock==117,"Charge an encounter once")
	remix.finish()
	check(remix.result.celebrate and remix.title=="Sprinter" and remix.result.medal=="silver","Use the remixed rules")
	check(remix.points>200 and remix.buy() and remix.look.capColor=="#dcdcdc","Use a new upgrade entry")
	remix.advance()
	check(remix.weather.time=="rain" and remix.grip>0.38,"Use remixed weather and equipment")

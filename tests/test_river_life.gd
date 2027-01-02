extends "test_expedition.gd"
## Use the actual streamed terrain, river residents and main health handler.
const Country := preload("res://forest/country.gd")
const H := preload("res://fauna/habitats.gd")
const River := preload("res://fauna/river_life.gd")
const STEP := 1. / 30.
var river: River
var player
var heard: Array[String] = []


func tick(frames: int):
	for i in frames:
		world.wildlife._seconds += STEP
		session._physics_process(STEP)
		river._physics_process(STEP)


func bank_stealth(a: River.Resident) -> void:
	var flora = world.flora
	var bank := preload("res://forest/flora.gd").new()
	world.flora = bank
	var original := a.transform
	var height: float = player.camera.position.y
	var zone := 15.5 if a.hippo else 5.6
	var near := Vector3.FORWARD * zone * .48
	var far := Vector3.FORWARD * zone * .8
	a.transform = Transform3D(Basis.IDENTITY, Vector3.UP * .23)
	var origin := a.position
	player.set_height(player.EYE)
	check(river._notices(a, origin + far, far.length(), zone), "Visible on bank " + a.label())
	player.set_height(player.LOW)
	check(not river._notices(a, origin + far, far.length(), zone), "Lower silhouette " + a.label())
	check(river._notices(a, origin + near, near.length(), zone), "Visible close on bare bank " + a.label())
	bank.plant(bank.PLUME, origin + near, 1., 0.)
	bank.finish(flora)
	check(not river._notices(a, origin + near, near.length(), zone), "Hidden by grass " + a.label())
	world.wildlife.footfall(origin + near, "sand")
	var soft := river._loudness
	world.wildlife.footfall(origin + near, "litter")
	check(soft > 0. and river._loudness > soft, "Surface sound reaches " + a.label())
	river.footfall(origin + near, .22)
	check(not river._notices(a, origin + near, near.length(), zone), "Quiet step " + a.label())
	river.footfall(origin + near, 1.)
	check(river._notices(a, origin + near, near.length(), zone), "Walking audible through grass " + a.label())
	river.footfall(origin + far, 1.)
	check(not river._notices(a, origin + far, far.length(), zone), "Distant step " + a.label())
	river.footfall(origin + far, 2.25)
	check(river._notices(a, origin + far, far.length(), zone), "Distant sprint " + a.label())
	river._loudness = 0.
	check(river._notices(a, far, far.length(), zone), "Wading remains risky " + a.label())
	check(river._notices(a, origin + Vector3.BACK, 1., zone), "Close contact " + a.label())
	a.transform = original
	player.set_height(height)
	world.flora = flora
	bank.free()


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	player = world.player
	river = world.river_life
	river.warning.connect(func(label): heard.append(label))
	for node in [player, river, world.wildlife, session]:
		node.set_physics_process(false)
	world.shoals.set_process(false)
	world.clock.set_hour(12.)
	world.wildlife.population_seed = 61283
	check(Country.LIMIT == 6000., "12 km sides")
	var daily := river.crocodiles(61283, 0)
	check(daily == river.crocodiles(61283, 0), "Same-day crocodile sites hold")
	check(daily != river.crocodiles(61283, 1), "Sites change by day")
	var coverage := {}
	var amount := 0
	for day in 120:
		var sites := river.crocodiles(61283, day)
		amount += sites.size()
		coverage.merge(sites, true)
	check(coverage.size() == 30 and amount > 900 and amount < 1800, "Rare along all reaches")
	check(world.BENDS.size() == 4, "Distinct pools")
	for i in world.BENDS.size():
		var z: float = world.BENDS[i]
		river._stream(Vector3(world.river_x(z), 0., z))
		var pod := river.active.filter(func(a): return a.hippo)
		check(pod.size() == River.SIZES[i], "Stream one pod at a time")
		for a in pod:
			check(a.home == z and absf(z - a.position.z) < 42., "Pod travels together")
			if a.young:
				check(a.mother and not a.mother.young and a.position.distance_to(a.mother.position) < 4., "Calf beside adult")
			check(a.position.y >= world.surface_point(a.position).y - .001, "No subterranean residents")
	river._stream(Vector3(3500, 0, 0))
	check(river.active.is_empty(), "No distant simulation")
	var place: Vector2 = Country.LANDMARKS["Reed Pool"]
	tap(KEY_I)
	tap(KEY_F2)
	tap(KEY_H)
	check(world.inventory.visible and Vector2(player.position.x, player.position.z).distance_to(place) < 1., "Tools visit Reed Pool")
	tap(KEY_I)
	await physics_frame
	await physics_frame
	river._stream(player.position)
	var adult := river.active[0]
	bank_stealth(adult)
	var old := adult.position
	var target := river._routine(adult)
	world.wildlife._seconds += 62.
	check(river._routine(adult).distance_to(target) > 6., "Group moves with forest time")
	player.position = world.surface_point(old + Vector3.RIGHT * 3.8)
	check(river.risk_at(player.position) > .6, "Drinking site near adult is dangerous")
	tap(KEY_I)
	tick(51)
	check(player.health.points == 100 and heard.is_empty(), "Menu safety")
	tap(KEY_I)
	tick(15)
	check("Hippopotamus" in heard and player.health.points == 100, "Display before charge")
	tick(44)
	check(player.health.points == 21, "Hippo contact through expedition")
	tick(156)
	check(player.health.rescued and player.position == player.START, "Group response and rescue")
	tick(9)
	check(not world.wildlife.defence_enabled, "No follow-up in camp")
	player.health.restore(100)
	var home: float = daily.values()[0]
	player.position = Vector3(world.river_x(home), 0., home)
	world.stream_ground(player.position)
	await physics_frame
	river._stream(player.position)
	var croc := river.active[0]
	bank_stealth(croc)
	check(not croc.hippo and river.active.size() == 1, "Solitary crocodile")
	var x: float = world.river_x(home)
	croc.position = Vector3(x, -.49, home)
	croc.rotation.y = 0.
	croc.appetite = 0.
	river._cooldown = 0.
	player.position = world.surface_point(croc.position + Vector3.FORWARD * 3.4)
	tick(38)
	check("Nile crocodile" in heard and player.health.points == 70 and session.pull.active, "Warning, lunge and struggle")
	check(croc.state == River.RETREAT, "Contact ends ambush")
	var during: Vector3 = player.position
	tick(15)
	check(player.position.distance_to(during) > .3, "Pulled by the retreating resident")
	for i in 175:
		session._physics_process(STEP)
		if not session.pull.active:
			break
	check(player.position == player.START and player.health.rescued, "Rescue after the pull")
	player.position = Vector3(x, .2, home)
	world.stream_ground(player.position)
	player.set_flight(true)
	var hp: int = player.health.points
	tick(100)
	check(player.health.points == hp, "Flight safety")
	world.shoals._process(0.)
	var count: int = world.shoals.fish.size()
	check(count > 0, "Channel shoal")
	if count:
		var at: Vector3 = world.shoals.fish[0].position
		croc.position = at + Vector3.BACK * 1.27
		croc.rotation.y = 0.
		croc.appetite = 1.
		croc.calm = 0.
		croc.state = River.REST
		river._feed(croc)
		check(croc.state == River.FISH, "Hungry crocodile finds fish")
		river._snap(croc)
		check(world.shoals.fish.size() == count - 1 and croc.appetite == 0., "One fish feeds one predator")
		croc.state = River.REST
		croc.calm = 0.
		river._feed(croc)
		check(croc.state == River.REST, "Sated crocodile leaves shoal alone")
	var wild = world.wildlife
	# Let a real bank visitor hear the ambush. Moving away from the
	# original bearing must save it. A later close contact can succeed.
	var shore: Vector3 = world.surface_point(Vector3(x + world.half_width(home) + .35, 0., home))
	var visitor = wild.Animal.new()
	wild.add_child(visitor)
	check(visitor.setup(world, H.HOG, shore, 5417, 0), "Ground visitor by the water")
	if visitor.rig:
		wild.active.append(visitor)
		visitor.position = shore
		croc.position = shore - Vector3.RIGHT * 3.8
		croc.position.y = -.47
		croc.rotation.y = -PI * .5
		croc.appetite = 1.
		croc.calm = 0.
		river._feed(croc)
		check(croc.state == River.AMBUSH and croc.food == shore, "Opportunity at water")
		river._neighbours()
		check(visitor._memory > 0., "Approaching reptile alarms a drinking animal")
		visitor.position += Vector3.BACK * 5.
		croc.position += Vector3.RIGHT * 2.6
		river._snap(croc)
		check(not visitor.dead and croc.appetite == 1., "A rush can miss")
		croc.state = River.AMBUSH
		croc.position = visitor.position - Vector3.RIGHT * 1.27
		river._snap(croc)
		check(visitor.dead and visitor not in wild.active and croc.appetite == 0., "Natural predation retires a resident")
	# A formerly dry site now lies near the centre of a hippo pool.
	var bank = wild.Site.new()
	bank.kind = H.BUFFALO
	bank.index = 877
	bank.anchor = Vector3(world.river_x(355.), .13, 355.)
	wild._shore_home(bank)
	check(bank.anchor.y > 0., "Flooded dry-land home moved to shore")
	var dry: Vector3 = bank.anchor
	wild._shore_home(bank)
	check(bank.anchor == dry, "Restoring the same site is stable")
	bank.kind = H.SITATUNGA
	wild._shore_home(bank)
	check(absf(absf(bank.anchor.x - world.river_x(355.)) - world.half_width(355.)) < 1., "Wader prefers the edge")
	bank.kind = H.EPULU
	wild._shore_home(bank)
	check(bank.anchor.y < -.29, "Fish need swimming depth")
	wild._explore(Vector2i(54, -56))
	var far := false
	for site in wild.sites:
		if site.index >= 4600:
			wild._settle(site, 1)
			if not site.family.is_empty():
				far = true
				break
	check(far and wild.valid_state(wild.save_state()), "Save includes new ring families")
	if not failures:
		print("PASS four pods, daily crocodile range, healthy retreats, water risk, fish predation and saves")
	quit(1 if failures else 0)

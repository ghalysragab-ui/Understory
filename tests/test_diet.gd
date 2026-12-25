extends SceneTree
## Synthetic patches isolate preference and accessibility from population,
## movement and encounter chance. Run with --headless --path game --script ../tests/test_diet.gd.
const F := preload("res://fauna/forage.gd")
const H := preload("res://fauna/habitats.gd")
const Diet := preload("res://fauna/diet.gd")
const Flora := preload("res://forest/flora.gd")
const Timber := preload("res://forest/trees.gd")
const Canopy := preload("res://forest/river_trees.gd")
const Litter := preload("res://forest/litter.gd")
const EMPTY := Vector3(-11., 1., -17.)
const SHOOTS := Vector3(-5.02, 1., 1.)
const BROAD := Vector3(-0.01, 1., 0.)
const GRASS := Vector3(6., 1., 0.)
const ROOT := Vector3(11., 1., 0.)
const DRIFT := Vector3(-11., 1., -1.)
const SHORE := Vector3(15., 0.006, 2.)
const POOL := Vector3(14.9, -0.032, 2.)
var failures := 0


class Shower:
	func wetness_at(q: Vector2) -> float:
		return 1. if q.y > 4. else 0.


class Habitat:
	extends Node3D
	var wildlife := {"foraging": F.new(), "active": []}
	var flora := Flora.new()
	var litter := Litter.new()
	var boughs := preload("res://forest/boughs.gd").new()
	var clock := {"day": 0}
	var weather := Shower.new()

	func river_x(_z: float) -> float:
		return 10.

	func half_width(_z: float) -> float:
		return 5.

	func gap(x: float, _z: float) -> bool:
		return x > 3. and x < 9.

	func grove(x: float, z: float) -> bool:
		return x < -9. and absf(z) < 3.


class Clearing:
	var weather := {"rain": 0.}
	var clock := {"hour": 12.}


var world := Habitat.new()


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)


func score(kind: int, p: Vector3) -> float:
	return Diet.food_at(world, kind, p)


func branch(kind: int, p: Vector3, tree: int) -> float:
	return Diet.canopy_food(world, kind, p, tree)


func run():
	root.add_child(world)
	world.add_child(world.flora)
	world.add_child(world.litter)
	world.flora.plant(Flora.ROSETTE, SHOOTS, 1., 0.)
	world.flora.plant(Flora.PADDLE, BROAD, 1., 0.)
	world.flora.plant(Flora.TUSSOCK, GRASS, 1., 0.)
	world.flora.plant(Flora.GINGER, ROOT, 1., 0.)
	world.flora.finish()
	world.add_child(world.wildlife.foraging)
	world.wildlife.foraging.setup(world)
	for i in 5:
		world.litter._centers.append(Vector2(DRIFT.x, DRIFT.z) + Vector2.from_angle(i) * 0.09)
		world.litter._rest(i)
	test_plants()
	test_forest_mammals()
	test_banks()
	test_branches()
	test_litter()
	test_crop_fall()
	test_targets()
	test_prey()
	test_mock()
	if failures == 0:
		print("PASS land diets, targeted food, perches, water, depletion, recovery and prey cues")
	quit(1 if failures else 0)


func test_plants():
	check(score(H.OKAPI, BROAD) > score(H.OKAPI, SHOOTS), "Okapi prefers raised leaves")
	check(score(H.OKAPI, BROAD + Vector3.RIGHT * 0.04) > 0.7, "Food lost across a bin boundary")
	check(score(H.OKAPI, BROAD + Vector3.UP * 3.) == 0., "Food reached through a cliff")
	check(score(H.BONGO, SHOOTS) > score(H.BONGO, GRASS), "Bongo seeks low browse")
	check(score(H.DUIKER, SHOOTS) > score(H.DUIKER, EMPTY), "Peters' duiker ignores shoots")
	check(
		score(H.YELLOW_BACK, BROAD) > score(H.YELLOW_BACK, GRASS),
		"Yellow-backed duiker ignores broadleaves"
	)
	check(score(H.GRASS_MOUSE, GRASS) > score(H.GRASS_MOUSE, SHOOTS), "Grass mouse ignores seed heads")
	check(score(H.BUFFALO, GRASS) > score(H.BUFFALO, BROAD), "Buffalo ignores grass")
	for k in [H.HOG, H.PORCUPINE]:
		check(score(k, ROOT) > score(k, EMPTY), "Missing root reward for %s" % H.IDS[k])
	for k in [H.HOG, H.IBIS, H.SHREW]:
		check(
			score(k, EMPTY + Vector3.BACK * 25.) > score(k, EMPTY),
			"Local moisture ignored by %s" % H.IDS[k]
		)


func test_forest_mammals():
	check(score(H.ELEPHANT, BROAD) > score(H.ELEPHANT, EMPTY), "Elephant ignores raised browse")
	check(score(H.GIANT_HOG, GRASS) > score(H.GIANT_HOG, ROOT), "Giant hog ignores grazing")
	check(score(H.SITATUNGA, GRASS) > score(H.SITATUNGA, EMPTY), "Sitatunga ignores sedges")
	check(score(H.SITATUNGA, SHORE) == 0., "Sitatunga eats bare mud")
	check(score(H.MONGOOSE, SHORE) > score(H.MONGOOSE, GRASS), "Mongoose ignores wet bank")
	check(score(H.MONGOOSE, POOL + Vector3.DOWN) == 0., "Mongoose feeds underwater")
	check(score(H.PANGOLIN, ROOT) == 0., "Pangolin eating a root without a colony")
	check(score(H.CANE_RAT, GRASS) > score(H.CANE_RAT, BROAD), "Cane rat ignores grasses")
	check(score(H.BLACK_FRONT, SHOOTS) > score(H.BLACK_FRONT, GRASS), "Black-fronted duiker ignores shoots")
	check(score(H.BAY, SHOOTS) > score(H.BAY, EMPTY), "Bay duiker ignores shoots")


func test_banks():
	check(score(H.WATER_RAT, SHORE) > score(H.WATER_RAT, POOL), "Water rat misses the wet lip")
	check(score(H.HERON, POOL) > score(H.HERON, SHORE), "Heron misses shallow pool")
	for k in [H.HERON, H.WATER_RAT]:
		check(score(k, POOL + Vector3.DOWN) == 0., "Deep river bed reachable")
		check(score(k, SHORE + Vector3.RIGHT * 20.) == 0., "Dry ground has aquatic prey")
	check(score(H.MOUSE, POOL) == 0., "Seeds collected underwater")


func test_branches():
	var tip := SHORE + Vector3.UP * 3.
	for k in [H.HORNBILL, H.TURACO, H.BLACK_CASQUE]:
		check(
			branch(k, tip, Timber.MUSANGA) > branch(k, tip, Timber.MBAU),
			"Fruit preference missing for %s" % H.IDS[k]
		)
	check(
		branch(H.SQUIRREL, tip, Timber.MBAU) > branch(H.SQUIRREL, tip, Timber.SAPLING),
		"Squirrel ignores seeds"
	)
	check(
		branch(H.OWL, tip, Timber.MBAU) > branch(H.OWL, tip + Vector3.UP * 6., Timber.MBAU),
		"Owl ignores low perch"
	)
	check(branch(H.OWL, tip + Vector3.RIGHT * 20., Timber.MUSANGA) == 0., "Owl fishes inland")
	var initial := branch(H.TURACO, tip, Timber.MUSANGA)
	world.clock.day = 8
	check(initial != branch(H.TURACO, tip, Timber.MUSANGA), "No crop turnover")
	world.clock.day = 0
	check(initial == branch(H.TURACO, tip, Timber.MUSANGA), "Unstable crop")


func test_litter():
	var drifts := {}
	for k in [H.SHREW, H.MOUSE, H.RAT, H.GUINEAFOWL, H.PEAFOWL]:
		drifts[k] = score(k, DRIFT)
	# As during a footfall, blades in flight leave the resting index.
	world.litter._loose.clear()
	for k in drifts:
		check(drifts[k] > score(k, DRIFT), "Litter disturbance ignored by %s" % H.IDS[k])


func test_crop_fall():
	var store: F = world.wildlife.foraging
	for kind in [Canopy.FIG, Canopy.OIL, Timber.MUSANGA, Timber.MBAU]:
		var prototype
		if kind in [Canopy.FIG, Canopy.OIL]:
			prototype = Canopy.new(512)
			prototype.grow(kind)
		else:
			prototype = Timber.new(511)
			prototype.tree(kind)
		var center := Vector3(44. + kind * 10., 1., 5.)
		while kind == Timber.MBAU and absi(hash(center)) % 3 != 0:
			center.z += 1.
		world.boughs.register(kind, Transform3D(Basis.IDENTITY, center), prototype)
		store._cells.clear()  # New stand replaces any earlier view of the empty test square.
		var food: int = {
			Canopy.FIG: F.FIG, Canopy.OIL: F.PALM, Timber.MUSANGA: F.MUSANGA, Timber.MBAU: F.POD
		}[kind]
		var found := false
		for item in store.nearby(center, 4.):
			if item.food != food:
				continue
			found = true
			var eaters := [H.DUIKER, H.BLUE_DUIKER, H.BAY, H.CHEVROTAIN, H.CHIMP, H.LHOEST]
			if food == F.POD:
				eaters = [H.MOUSE, H.GUINEAFOWL, H.PLUMED, H.LHOEST]
			for k in eaters:
				check(score(k, item.at) > .28, "Inaccessible food under crown " + H.IDS[k])
				check(Diet.food_name(world, k, item.at) == F.NAMES[food], "Misidentified tree crop")
			check(Diet.food_name(world, H.PANGOLIN, item.at) != F.NAMES[food], "Pangolin ate fruit")
		check(found, "Missing fallen crop " + F.NAMES[food])
		check(score(H.BLUE_DUIKER, center) == 0., "Fruit inferred under an empty trunk")
		if kind == Canopy.FIG:
			for k in [H.BLACK_CASQUE, H.TURACO, H.HORNBILL, H.SQUIRREL]:
				var options := Diet.targets(world, k, center, 16.)
				check(not options.is_empty(), "No real canopy targets")
				check(Diet.canopy_name(world, k, options[0], kind) == "ripe fig", "Missing canopy food")
		store._draw_near(center)
		check(store._batches[food].visible_instance_count > 0, "Missing mesh batch")
		var bite: Vector3 = Diet.targets(world, H.LHOEST, center, 4.)[0]
		var name := Diet.food_name(world, H.LHOEST, bite)
		var before := store._batches[food].visible_instance_count
		store.spend(bite, name)
		store._draw_near(center)
		check(store._batches[food].visible_instance_count == before - 1, "Visible crop was not spent")
		check(Diet.food_name(world, H.LHOEST, bite) == "", "Spent crop offered again")
		check(not Diet.targets(world, H.LHOEST, center, 4.).has(bite), "Spent target retained")
		store._process(150.)
		check(Diet.food_name(world, H.LHOEST, bite) == name, "Crop did not recover")


func test_targets():
	# Isolate minor food sources in a single, otherwise empty square.
	var store: F = world.wildlife.foraging
	var origin := Vector3(-54., 1., -42.)
	var items := store.cell_items(F.key(origin))
	for item in F.GRASS:
		var at := origin + Vector3(item % 3 * 1.1, 0., floori(item / 3.) * 1.1)
		items.append(F.Patch.new(at, item, .38))
	check(Diet.food_name(world, H.PANGOLIN, items[F.TERMITE].at) == "termites", "Colony ignored")
	check(Diet.food_name(world, H.CUSIMANSE, items[F.ANTS].at) == "ants in deadwood", "Ant gallery ignored")
	check(Diet.food_name(world, H.PORCUPINE, items[F.FUNGI].at) == "forest mushrooms", "Mushrooms ignored")
	check(Diet.food_name(world, H.OLIVE_IBIS, SHORE) == "aquatic invertebrates", "Olive ibis ignores shore")
	check(Diet.food_name(world, H.CANE_RAT, GRASS) == "grass and sedges", "No sedge grazing")
	for k in H.IDS.size():
		check(Diet.food_name(world, k, EMPTY) == "", "Feed on bare soil: " + H.IDS[k])
		if k in H.CANOPY or k in H.CLIMBERS or k in H.AQUATIC:
			continue
		if k in [H.COBRA, H.VIPER, H.MAMBA, H.GREEN_SNAKE, H.PYTHON]:
			check(not Diet.PREY[k].is_empty(), "No hunting diet " + H.IDS[k])
			continue
		var found := false
		for spot in [origin, GRASS, SHOOTS, BROAD, SHORE]:
			var options := Diet.targets(world, k, spot, 4.)
			check(options.size() <= 8, "Unbounded candidate list")
			for at in options:
				check(at.distance_to(spot) <= 4.001, "Target outside range")
				if Diet.food_name(world, k, at) != "":
					found = true
		check(found, "No suitable foraging target: " + H.IDS[k])
	for k in [H.GOLDEN_CAT, H.LEOPARD]:
		for marker in [F.HOOF, F.TRACK]:
			check(Diet.food_name(world, k, items[marker].at) == "", "Eating tracks")
		check(Diet.food_name(world, k, items[F.CACHE].at) == "cached rodent", "Ignored cache")
	store.spend(SHORE, "aquatic invertebrates")
	check(score(H.WATER_RAT, SHORE) == 0., "No waterline depletion")
	store._process(24.)
	check(score(H.WATER_RAT, SHORE) > .5, "No waterline recovery")


func test_prey():
	var p := EMPTY + Vector3.RIGHT * 3.
	world.wildlife.active.append({"kind": H.BAY, "position": p, "branches": null})
	check(Diet.targets(world, H.LEOPARD, EMPTY, 4.).is_empty(), "Prey located without sight")
	check(
		Diet.food_name(world, H.LEOPARD, p) == "" and score(H.LEOPARD, p) == 0.,
		"Living prey counted as a meal"
	)
	check(Diet.prey(H.LEOPARD, H.BAY), "Missing leopard prey")
	check(not Diet.prey(H.GOLDEN_CAT, H.BAY), "Small cat pursuing bay duiker")
	check(Diet.prey(H.GOLDEN_CAT, H.BAY,true), "Young duiker excluded")
	check(not Diet.prey(H.LEOPARD,H.HOG) and Diet.prey(H.LEOPARD,H.HOG,true), "Hog age ignored")
	check(not Diet.prey(H.GENET,H.RAT) and Diet.prey(H.GENET,H.MOUSE), "Genet prey scale")
	check(Diet.preference(H.MONGOOSE,H.WATER_RAT)>Diet.preference(H.MONGOOSE,H.MOUSE), "Bank preference")
	check(not Diet.prey(H.CHIMP,H.LHOEST) and Diet.prey(H.CHIMP,H.LHOEST,true), "Chimp prey")
	check(not Diet.prey(H.LEOPARD, H.ELEPHANT), "Elephant treated as ordinary prey")


func test_mock():
	# No river, no plants, dictionary rain and a clock without a calendar.
	var mock := Clearing.new()
	var dry := Diet.food_at(mock, H.SHREW, EMPTY)
	mock.weather.rain = 1.
	check(Diet.food_at(mock, H.SHREW, EMPTY) > dry, "Dictionary rain fallback")
	for k in H.IDS.size():
		var s := Diet.food_at(mock, k, EMPTY)
		var c := Diet.canopy_food(mock, k, EMPTY, Timber.DISTANT)
		check(s >= 0. and s <= 1. and c >= 0. and c <= 1., "Invalid mock score for %s" % H.IDS[k])

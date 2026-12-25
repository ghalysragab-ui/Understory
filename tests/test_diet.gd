extends SceneTree
## Synthetic patches isolate preference and accessibility from population,
## movement and encounter chance. Run with --headless --path game --script ../tests/test_diet.gd.
const H := preload("res://fauna/habitats.gd")
const Diet := preload("res://fauna/diet.gd")
const Flora := preload("res://forest/flora.gd")
const Timber := preload("res://forest/trees.gd")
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
	for i in 5:
		world.litter._centers.append(Vector2(DRIFT.x, DRIFT.z) + Vector2.from_angle(i) * 0.09)
		world.litter._rest(i)
	test_plants()
	test_banks()
	test_branches()
	test_litter()
	test_crop_fall()
	test_mock()
	if failures == 0:
		print(
			"PASS 20 species, rooted plants, settled litter, wet soil, river depths, tree crops and perches"
		)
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
	check(
		score(H.GRASS_MOUSE, GRASS) > score(H.GRASS_MOUSE, SHOOTS), "Grass mouse ignores seed heads"
	)
	check(score(H.BUFFALO, GRASS) > score(H.BUFFALO, BROAD), "Buffalo ignores grass")
	for k in [H.HOG, H.PORCUPINE]:
		check(score(k, ROOT) > score(k, EMPTY), "Missing root reward for %s" % H.IDS[k])
	for k in [H.HOG, H.IBIS, H.SHREW]:
		check(
			score(k, EMPTY + Vector3.BACK * 25.) > score(k, EMPTY),
			"Local moisture ignored by %s" % H.IDS[k]
		)


func test_banks():
	check(score(H.WATER_RAT, SHORE) > score(H.WATER_RAT, POOL), "Water rat misses the wet lip")
	check(score(H.HERON, POOL) > score(H.HERON, SHORE), "Heron misses shallow pool")
	for k in [H.HERON, H.WATER_RAT]:
		check(score(k, POOL + Vector3.DOWN) == 0., "Deep river bed reachable")
		check(score(k, SHORE + Vector3.RIGHT * 20.) == 0., "Dry ground has aquatic prey")
	check(score(H.MOUSE, POOL) == 0., "Seeds collected underwater")


func test_branches():
	var tip := SHORE + Vector3.UP * 3.
	for k in [H.HORNBILL, H.TURACO]:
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
	var pod_patch := EMPTY + Vector3.RIGHT * 9.
	var before_fruit := score(H.DUIKER, EMPTY)
	var before_seeds := score(H.MOUSE, pod_patch)
	for kind in [Timber.MUSANGA, Timber.MBAU]:
		var prototype := Timber.new(511)
		prototype.tree(kind)
		var center := EMPTY if kind == Timber.MUSANGA else pod_patch
		world.boughs.register(kind, Transform3D(Basis.IDENTITY, center), prototype)
	check(score(H.DUIKER, EMPTY) > before_fruit, "Missing fruit under pioneer crown")
	check(score(H.MOUSE, pod_patch) > before_seeds, "Missing pod fall below mbau")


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

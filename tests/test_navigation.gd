extends SceneTree
## Small physics fixtures isolate path choice from random encounters.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Timber := preload("res://forest/trees.gd")
var failures := 0


class Field:
	extends "res://forest/stand.gd"
	var clock := {"hour": 12., "day": 0}
	var weather := {"rain": 0.}

	func height_at(_x: float, _z: float) -> float:
		return 0.30

	func path_distance(_x: float, _z: float, _original := false) -> float:
		return 8.


var field := Field.new()


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		if failures < 12:
			push_error(label)


func resident(kind: int, point: Vector3) -> Animal:
	var a := Animal.new()
	field.add_child(a)
	a.forest = field
	a.kind = kind
	a.position = point
	a.home = point
	a._rng.seed = 3719
	a._ray.collision_mask = 1
	a._ray.hit_from_inside = true
	return a


func run():
	root.add_child(field)
	field.add_child(field.flora)
	field.box_at(Vector3(0, -0.2, 0), Vector3(100, 1, 100))
	# A pocket faces away from the goal. Going around requires backtracking.
	field.box_at(Vector3(0, 1.3, 0), Vector3(2.2, 2, 0.12))
	for sign_x in [-1., 1.]:
		field.box_at(Vector3(sign_x * 1.05, 1.3, 1.), Vector3(0.12, 2, 2))
		field.box_at(Vector3(10. + sign_x * 0.24, 1.3, 0), Vector3(0.12, 2, 1))
	# An obstruction thinner than a travel step, above ankle height.
	field.box_at(Vector3(6., 0.335, 0), Vector3(0.1, 0.013, 0.009))
	field.box_at(Vector3(15., 1.31, 0), Vector3(1.2, 0.1, 0.06))
	await physics_frame
	await physics_frame
	detour(false)
	detour(true)
	clearance()
	check_corridors()
	flight()
	if not failures:
		print("PASS dead end, short route memory, swept clearance, growth, low branches and wings")
	quit(1 if failures else 0)


func detour(incremental: bool):
	var a := resident(H.PORCUPINE, Vector3(0., 0.3, 1.2))
	a.home = Vector3(0., 0.3, -1.43)
	a.state = Animal.RETURNING
	a.nav.incremental = incremental
	a._choose(false)
	if incremental:
		check(a.nav.pending != null, "Expected a multi-tick search")
		complete(a)
	check(a._target.z > a.position.z, "Did not back out of pocket")
	check(a.nav.expanded > 0 and a.nav.expanded <= a.nav.SEARCH_LIMIT, "Unbounded path search")
	var outside := false
	var last := a.position
	for i in 1800:
		if a.state != Animal.RETURNING:
			break
		a._age += 1. / 30.
		a.nav.advance(a)
		a._travel(1. / 30.)
		outside = outside or absf(a.position.x) > 1.23
		check(not a._blocked(a.position), "Detour clips the barrier")
		check(last.distance_to(a.position) < 0.016, "Teleported out of pocket")
		last = a.position
	check(outside and a.position.distance_to(a.home) < 0.65, "Did not complete detour")
	a.free()


func clearance():
	var a := resident(H.MOUSE, Vector3(6., 0.3, 0.06))
	var beyond := Vector3(6., 0.3, -0.06)
	check(not a._blocked(beyond), "Clear endpoint refused")
	check(not a._step_clear(beyond, a.position, 0.12), "Skipped thin raised obstacle")
	a.free()
	var hog := resident(H.HOG, Vector3(10., 0.3, 1.))
	hog.size = 0.58
	check(hog.nav.corridor(hog, hog.position, Vector3(10., 0.3, -1.)), "Young hog misses gap")
	hog.size = 1.
	check(not hog.nav.corridor(hog, hog.position, Vector3(10., 0.3, -1.)), "Adult squeezes through")
	var low := Vector3(15., 0.3, 0.)
	check(not hog._blocked(low), "Hog refused high clearance")
	var bongo := resident(H.BONGO, Vector3(15., 0.3, 1.))
	check(bongo._blocked(low), "Head passes through overhead wood")
	var other := resident(H.HOG, Vector3(-10., 0.3, 0.))
	hog.position = other.position + Vector3.LEFT
	hog.group = [other]
	hog.rig = Node3D.new()
	hog.add_child(hog.rig)
	check(hog._blocked(other.position + Vector3.RIGHT * 1.5, hog.position), "Skipped a neighbour")
	hog.position = other.position + Vector3.LEFT * 0.5
	check(not hog._blocked(hog.position + Vector3.LEFT * 0.2, hog.position), "Cannot separate")
	other.free()
	hog.free()
	bongo.free()


# The original forward scan is the reference for every candidate path.
# Each individual sweep must still move forward even when tested last.
func forward_scan(a: Animal, start: Vector3, end: Vector3) -> bool:
	var count := maxi(1, ceili(start.distance_to(end) / .48))
	var prev := start
	for i in count:
		var next := a._floor(start.lerp(end, (i + 1.) / count))
		var distance := Vector2(next.x - prev.x, next.z - prev.z).length()
		if not a._step_clear(next, prev, distance):
			return false
		prev = next
	return true


func check_corridors():
	for kind in [H.MOUSE, H.PORCUPINE, H.HOG, H.BONGO]:
		var a := resident(kind, Vector3.ZERO)
		for size in [.58, 1., .83]:
			a.size = size
			for x in [0., 1.05, 6., 10., 15., 18.]:
				for z in [-2.35, -.55, .22, .97, 2.41]:
					var start := Vector3(x, .30, z)
					var end := Vector3(x, .30, -.77 * z)
					var expected := forward_scan(a, start, end)
					check(a.nav.corridor(a, start, end) == expected, "Changed path at %s" % start)
		a.free()


func flight():
	var owl := resident(H.OWL, Vector3(22., 3., 1.))
	var end := Vector3(22., 3., -5.)
	check(owl._clear_flight(end), "Clear flight refused")
	# Registered wood without a physics collider, off the body centreline.
	var wood := Timber.new(548)
	wood.radius = 0.18
	wood.stem = PackedVector3Array([Vector3(3., 0., 0.), Vector3(3., 6., 0.)])
	var mid := owl._swoop(owl.position, end, 0.5) + Vector3.UP * 0.25
	wood._span(Vector3(0.44, 0., 0.), Vector3(1.45, 0., 0.), 0.04, 0.04)
	field.boughs.register(Timber.SAPLING, Transform3D(Basis.IDENTITY, mid), wood)
	check(not owl._clear_flight(end), "Open wing crosses an indexed branch")
	check(owl._clear_flight(end + Vector3.LEFT * 3.), "Lateral escape refused")
	# A lone branch has nowhere to fly, but room to move along it.
	owl.branches = Animal.Branches.new()
	owl.branches.support = field.boughs.nearby(mid, 1.)[0]
	owl.branches.limb = 0
	owl.position = owl.branches.support.sample(0, 0.13)
	owl._threat = owl.position + Vector3.LEFT
	check(owl.branches.choose(owl, true), "No second launch position")
	check(owl._arc == 0. and owl._target.distance_to(owl.position) > 0.2, "Unsafe launch")
	var tree_at := Vector3(-17., 1.31, 0.)
	field.boughs.register(Timber.SAPLING, Transform3D(Basis.IDENTITY, tree_at), wood)
	var okapi := resident(H.OKAPI, Vector3(-16., 0.3, 0.))
	check(okapi._blocked(okapi.position), "Indexed low limb ignored")
	okapi.free()
	owl.free()


func complete(a: Animal):
	for tick in 16:
		if not a.nav.pending:
			break
		var before := a.nav.expanded
		a.nav.advance(a)
		check(a.nav.expanded - before <= a.nav.PER_TICK, "Search exceeded per-tick budget")
	check(a.nav.pending == null, "Search did not finish")

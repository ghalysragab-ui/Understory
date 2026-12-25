extends SceneTree
## Controlled river and single-bough encounters. No changes to spawn rolls.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const Boughs := preload("res://forest/boughs.gd")
const Timber := preload("res://forest/trees.gd")
const Swim := preload("res://fauna/swimming.gd")
const FAR := Vector3(400., 4., 400.)
const DT := 1. / 30.
var traces: Array[Vector4] = []
var failures := 0


class Bank:
	extends Node3D
	var clock := {"hour": 10., "day": 0}
	var weather := {"rain": 0.}
	var wildlife := {"active": []}
	var boughs := Boughs.new()

	func height_at(x: float, _z: float) -> float:
		return clampf(absf(x) - 4., -.85, .25)

	func river_x(_z: float) -> float:
		return 0.

	func half_width(_z: float) -> float:
		return 4.


var bank := Bank.new()


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		if failures < 10:
			push_error(label)


func swimmer(k: int) -> Animal:
	var a := Animal.new()
	bank.add_child(a)
	check(a.setup(bank, k, Vector3.ZERO, 123 + k, 0), "No swimmer " + H.IDS[k])
	a.position = Vector3(0., -.48, 0.)
	a.home = a.position
	a.rotation = Vector3.ZERO
	a._hunger = .27
	return a


func run():
	root.add_child(bank)
	await physics_frame
	await physics_frame
	for k in H.AQUATIC:
		if k in H.FISH:
			shoal(k)
		else:
			surface(k)
	wood()
	await obstacles()
	if not failures:
		print("PASS breathing, alarm dive, shoal food, depletion, submerged roots, perch memory, overhead alarm and fishing gaze")
	quit(1 if failures else 0)


func surface(k: int):
	var a := swimmer(k)
	var water := a.swimmer
	water.surface_at = a._age
	var saw_breath := false
	var returned := false
	for i in 240:
		a.tick(DT, FAR, 0., 1., traces)
		check(water.fits(a, a.position), "Animal breached surface or bed")
		if water.air_leg == Swim.BREATH:
			saw_breath = true
			check(absf(a.position.y + water._margin(a)) < .005, "Held breath too deep")
		if saw_breath and water.air_leg == Swim.SUBMERGED:
			returned = true
			break
	check(returned and a.position.y < -.3, "No trip to surface and back " + H.IDS[k])
	# A mouthful already in progress may finish before the next trip.
	water.surface_at = a._age
	for i in 60:
		a.tick(DT, FAR, 0., 1., traces)
		if water.air_leg == Swim.ASCENDING:
			break
	check(water.air_leg == Swim.ASCENDING, "No second ascent")
	var here := a.position
	a.awareness.cue(a, here + Vector3.RIGHT, a.awareness.STEP, false)
	a.tick(DT, FAR, 0., 1., traces)
	check(a.position == here and water.air_leg == Swim.ASCENDING, "Lost route on faint cue")
	for i in 90:
		a.tick(DT, FAR, 0., 1., traces)
		if a.position.y > here.y:
			break
	check(a.position.y > here.y, "Did not resume ascent")
	a._notice(a.position + Vector3.UP)
	a.tick(DT, FAR, 0., 1., traces)
	check(water.air_leg == Swim.SUBMERGED and a.state == a.WATCH, "Alarm failed to interrupt breath")
	a.free()


func shoal(k: int):
	var a := swimmer(k)
	var b := swimmer(k)
	a.group = [a, b]
	a.state = a.FORAGE
	a._hunger = .86
	b.position.x += 1.12
	var neutral := a.swimmer._school(a)
	b._feeding = .62
	check(a.swimmer._school(a).x > neutral.x + .65, "No interest in feeding neighbour")
	a.state = a.FLEE
	var danger := a.swimmer._school(a)
	b._feeding = 0.
	check(danger == a.swimmer._school(a), "Followed food during alarm")
	a.state = a.REST
	a.position.y = -.85 * a.swimmer.stratum
	a._supply = a.swimmer.supply(a, a.position)
	for i in 33:
		a._age += DT
		a.swimmer.graze(a, DT)
	check(a.swimmer.supply(a, a.position) < .01, "Did not exhaust feeding patch")
	a._age += 18.
	check(a.swimmer.supply(a, a.position) > .5, "Patch never recovered")
	check(is_inf(a.swimmer.surface_at), "Fish has a breathing timer")
	a.free()
	b.free()


func obstacles():
	var log_barrier := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.4, .72, .09)
	collision.shape = box
	log_barrier.add_child(collision)
	log_barrier.position = Vector3(0., -.42, -.24)
	bank.add_child(log_barrier)
	await physics_frame
	await physics_frame
	var a := swimmer(H.EPULU)
	a._hunger = .16
	a.state = a.FORAGE
	a.swimmer.bearing = Vector3.FORWARD
	a.swimmer.reconsider = 2.
	a._wait = 6.
	var deflected := false
	for frame in 105:
		a.tick(DT, FAR, 0., 1., traces)
		deflected = deflected or a.swimmer.snag_until > a._age
		check(not a._blocked(a.position), "Swam into submerged root")
	check(deflected and a.position.length() > .67, "Kept trying a blocked bearing")
	a.free()
	log_barrier.free()


func wood():
	var bird := Animal.new()
	bank.add_child(bird)
	bird.forest = bank
	bird.kind = H.FISH_EAGLE
	bird.branches = Animal.Branches.new()
	var moves := bird.branches
	var oak := Timber.new(771)
	oak.radius = .14
	oak.stem = PackedVector3Array([Vector3.ZERO, Vector3(0., 5., 0.)])
	oak._span(Vector3(.8, 1.7, 0.), Vector3(2.5, 1.7, 0.), .04, .04)
	bank.boughs.register(Timber.SAPLING, Transform3D.IDENTITY, oak)
	moves.support = bank.boughs.nearby(Vector3.ZERO, 4.)[0]
	moves.limb = 0
	bird.position = moves.support.sample(0, .09)
	var original := bird.position
	check(moves.choose(bird, false), "Could not shift along wood")
	bird.position = bird._target
	check(not moves.choose(bird, false), "Paced back to the first footing on an isolated limb")
	bird._age += 61.
	check(moves.choose(bird, false), "Permanent ban on previously used perch")
	check(bird._target.distance_to(original) < .25, "Perch memory did not fade")
	var high := original + Vector3.UP
	var low := original + Vector3.DOWN
	var above := original + Vector3.UP * 4.
	var below := original + Vector3.DOWN * 4.
	var base := Vector3.ZERO
	check(
		moves._shelter(H.GUEREZA, original, low, base, above)
		> moves._shelter(H.GUEREZA, original, high, base, above),
		"Climbed toward overhead alarm"
	)
	check(
		moves._shelter(H.GUEREZA, original, low, base, below)
		< moves._shelter(H.GUEREZA, original, high, base, below),
		"Descended toward threat below"
	)
	var fish := swimmer(H.EPULU)
	fish.position = bird.position + Vector3.FORWARD
	fish.position.y = -.58
	bank.wildlife.active = [bird, fish]
	bird._hunger = .8
	moves.watch(bird)
	check(bird.mind.inspection <= 0., "Watched deep fish through murky water")
	fish.position.y = -.17
	bird._age += 3.
	bird.awareness.cue(bird, bird.position + Vector3.LEFT, bird.awareness.STEP, false)
	moves.watch(bird)
	check(bird.mind.inspection <= 0., "Food interrupted listening")
	bird._age += 3.
	moves.watch(bird)
	check(bird.mind.inspection > 0. and bird.mind.needs.glance == fish.position, "Ignored visible fish")
	bank.wildlife.active.clear()
	fish.free()
	bird.free()

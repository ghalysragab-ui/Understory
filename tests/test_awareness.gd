extends SceneTree
## Controlled, repeatable signals. No changes to the playable population seed.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const F := preload("res://fauna/forage.gd")
const Flora := preload("res://forest/flora.gd")
const FAR := Vector3(400., 3., 400.)
const LEAVES := Vector3(28., .4, 16.)
const AT := Vector3(20., .4, 8.)
var traces: Array[Vector4] = []
var failures := 0


class Clearing:
	extends Node3D
	var flora := Flora.new()
	var wildlife := {"foraging": F.new(), "active": []}
	var clock := {"hour": 12., "day": 0}
	var weather := {"rain": 0.}

	func _ready():
		add_child(flora)
		flora.plant(Flora.ROSETTE, LEAVES, 1., 0.)
		flora.finish()
		add_child(wildlife.foraging)
		wildlife.foraging.setup(self)

	func height_at(_x: float, _z: float) -> float:
		return .4

	func path_distance(_x: float, _z: float) -> float:
		return 3.


var field := Clearing.new()


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)


func resident(k: int, at := AT) -> Animal:
	var a := Animal.new()
	field.add_child(a)
	check(a.setup(field, k, at, 862, 0), "Setup")
	a.position = at
	a.home = at
	a.rotation.y = 0.
	a._wait = 12.
	a._scan = 0.
	a._supply = 0.
	a.temper = 1.
	a.awareness.initialise(a)
	return a


func run():
	root.add_child(field)
	await physics_frame
	await physics_frame
	signals()
	approach()
	chase()
	bed()
	regrowth()
	if not failures:
		print("PASS isolated and repeated steps, approach, attention, interrupted chase, shelter and regrowth")
	quit(1 if failures else 0)


func signals():
	var a := resident(H.DUIKER)
	var where: Vector3 = AT + Vector3.RIGHT * H.HEAR[a.kind] * .91
	a.hear(where, 1.)
	a.tick(.1, FAR, 0., 1., traces)
	check(a.awareness.pausing(a) and a.alarm > .4 and a.rotation.y < 0., "No visible listening")
	check(a._memory == 0. and a.state == a.REST, "One weak cue started a full alarm")
	for i in 60:
		a.tick(.05, FAR, 0., 1., traces)
	check(not a.awareness.pausing(a) and a.alarm == 0., "Unconfirmed alarm persisted")
	a.hear(where, 1.)
	a.tick(.23, FAR, 0., 1., traces)
	a.hear(where, 1.)
	check(a.state == a.WATCH and a._memory > 0., "Did not connect two close-spaced steps")
	a.free()
	# A motionless scent trace must not act like a series of fresh footsteps.
	var hog := resident(H.HOG)
	var scent: Array[Vector4] = [Vector4(AT.x + 2.35, AT.y, AT.z, 1.)]
	for i in 30:
		hog.tick(.1, FAR, 0., 1., scent)
	check(hog._memory == 0. and not hog.awareness.pausing(hog), "Repeated scent caused panic")
	hog.free()


func approach():
	var a := resident(H.CHIMP)
	var eye := AT + Vector3.UP * 1.65 + Vector3.FORWARD * 5.
	for i in 30:
		a.tick(.1, eye, 0., 1., traces)
	check(a.state == a.REST and a.alarm < .01, "Stared at a stationary observer forever")
	for i in 6:
		a.tick(.2, eye + Vector3.BACK * .28 * (i + 1), 1.4, 1., traces)
	check(a.state in [a.WATCH, a.FLEE], "Missed a real approach")
	a.free()
	var b := resident(H.CHIMP)
	for i in 6:
		b.tick(.2, eye + Vector3.FORWARD * .28 * (i + 1), 1.4, 1., traces)
	check(b._memory == 0., "Confused receding and approaching visitors")
	b.hear(AT + Vector3.FORWARD * 10.4, 1.)
	check(b.state == b.WATCH, "Did not combine sight and hearing in the same sector")
	b.free()


func chase():
	var prey := resident(H.DUIKER)
	var cat := resident(H.LEOPARD, AT + Vector3.FORWARD * 3.)
	field.wildlife.active = [cat, prey]
	cat.mind.hunt.quarry = prey
	cat.mind.hunt.rushing = true
	prey.mind.observe(prey)
	check(prey.awareness.pursuer == cat, "Forgot a threatening cat")
	cat.position += Vector3.RIGHT * .55
	prey._age += .4
	prey.awareness.check_chase(prey)
	check(prey._threat == cat.position, "Failed to recheck pursuer")
	var last := prey._threat
	cat.position += Vector3.LEFT * 30.
	prey._age += .4
	prey.awareness.check_chase(prey)
	check(prey._threat == last, "Updated the cat beyond sight range")
	cat.free()
	prey.awareness.check_chase(prey)
	prey.free()
	field.wildlife.active.clear()


func bed():
	var a := resident(H.MOUSE, LEAVES + Vector3.BACK * 1.4)
	a._phase = 0.
	field.clock.hour = 23.
	check(not a.mind.needs.find_rest(a), "Nocturnal mouse sought a daytime retreat at night")
	field.clock.hour = 12.
	check(a.mind.needs.find_rest(a) and a.mind.goal.is_equal_approx(LEAVES), "Missed real shelter")
	a._depart(false)
	for i in 180:
		a.tick(.05, FAR, 0., 1., traces)
		if a.state == a.REST and a.mind.needs.pause > 0.:
			break
	check(a.position.distance_to(LEAVES) < .6, "Did not reach cover")
	a.hear(a.position, .9)
	check(a.state == a.WATCH, "Ignored nearby danger while resting")
	a.free()


func regrowth():
	var a := resident(H.BONGO, LEAVES + Vector3.BACK * 5.)
	a._hunger = .94
	a._depart(false)
	for i in 540:
		a.tick(.05, FAR, 0., 1., traces)
		if not a._bites.is_empty():
			break
	check(a.mind._memory.is_equal_approx(LEAVES), "Remembered feet instead of feeding spot")
	check(a.mind._recent(a, LEAVES) and not field.wildlife.foraging.available(LEAVES), "No depletion")
	var record := a.mind.save(a)
	var b := resident(H.BONGO)
	b.mind.restore(record, b, 15.)
	check(b.mind._recent(b, LEAVES), "Patch became ready too early on reload")
	var delay: float = F.COOLDOWN[F.SHOOT] + .1
	field.wildlife.foraging._process(delay)
	b.mind.restore(record, b, delay)
	check(not b.mind._recent(b, LEAVES) and field.wildlife.foraging.available(LEAVES), "Never renewed")
	b.position = LEAVES + Vector3.BACK * 12.
	b._hunger = .9
	b.mind.plan(b)
	check(b.mind.purpose == b.Mind.APPROACH and b.mind.goal.is_equal_approx(LEAVES), "Lost feeding site")
	b.mind.cancel()
	b._hunger = .2
	b.mind.plan(b)
	check(b.mind.backtrack_cost(b, b.position) > 1., "Missing search history")
	b._age += 25.
	check(b.mind.backtrack_cost(b, b.position) == 0., "Old route never reopened")
	a.free()
	b.free()

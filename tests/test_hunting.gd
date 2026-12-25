extends SceneTree
## Real pursuit, capture, hunger, feeding and interruption on a level forest floor.
const Animal := preload("res://fauna/animal.gd")
const Party := preload("res://fauna/party.gd")
const H := preload("res://fauna/habitats.gd")
const F := preload("res://fauna/forage.gd")
const Flora := preload("res://forest/flora.gd")
const FAR := Vector3(400, 3, 400)
const START := Vector3(8., 0.4, 10.)
const Wildlife := preload("res://fauna/wildlife.gd")
var traces: Array[Vector4] = []
var failures := 0


class Clearing:
	extends Node3D
	var flora := Flora.new()
	var wildlife := Wildlife.new()
	var weather := {"rain": 0.}
	var clock := {"hour": 12., "day": 0}

	func _ready():
		add_child(flora)
		add_child(wildlife)
		wildlife.set_physics_process(false)
		wildlife.add_child(wildlife.voices)
		wildlife.forest = self
		wildlife.foraging = F.new()
		flora.finish()
		add_child(wildlife.foraging)
		wildlife.foraging.setup(self)

	func height_at(_x: float, _z: float) -> float:
		return 0.4

	func path_distance(_x: float, _z: float) -> float:
		return 3.


var wood := Clearing.new()


func _initialize():
	run.call_deferred()


func check(ok: bool, msg: String):
	if not ok:
		failures += 1
		push_error(msg)


func resident(kind: int, at: Vector3, calf := false) -> Animal:
	var a := Animal.new()
	a.young = calf
	wood.add_child(a)
	var active: Array = wood.wildlife.active
	check(a.setup(wood, kind, at, 7213 + active.size(), 0), "setup")
	a.home = at
	a.position = at
	a._target = at
	a._wait = 2.
	a._hunger = .96
	a._scan = .05
	a.rotation.y = 0.
	a._supply = a._suitability(at, -a.basis.z)
	active.append(a)
	return a


func run():
	root.add_child(wood)
	await physics_frame
	await physics_frame
	for k in [H.LEOPARD, H.GOLDEN_CAT, H.GENET, H.CIVET, H.MONGOOSE]:
		pursuit(k)
	duel()
	escape()
	stale()
	foraging_group()
	await blocked()
	if failures == 0:
		print(
			"PASS hunting • selection, acceleration, escape, obstruction, interrupted meals, hunger, remains and chimpanzee cooperation"
		)
	quit(1 if failures else 0)


func clear():
	wood.wildlife.active.clear()
	wood.wildlife.clear_remains(false)


func pursuit(k: int):
	var a := resident(k, START)
	var kind := H.BAY if k == H.LEOPARD else (H.RAT if k == H.GOLDEN_CAT else H.MOUSE)
	var b := resident(kind, START + Vector3.FORWARD * (2.65 if k == H.LEOPARD else 1.31))
	var meals: Array[String] = []
	a.feeding_started.connect(func(): meals.append(a.mind.meal))
	a._hunger = .1
	a.mind.observe(a)
	check(a.mind.hunt.quarry == null, "Hunting while full")
	a._hunger = .96
	a._age += 1.
	a.mind.observe(a)
	check(a.mind.hunt.rushing, "No pursuit for " + H.IDS[k])
	var peak := 0.
	for i in 100:
		a.tick(1. / 30., FAR, 0., 1., traces)
		peak = maxf(peak, a.speed)
		if b.dead or not a.mind.hunt.rushing:
			break
	check(peak > H.PACE[k] * 2., "No acceleration")
	check(b.dead and b.life.lost and b not in wood.wildlife.active, "No capture " + H.IDS[k])
	if not b.dead:
		clear()
		return
	check(a.position.distance_to(b.position) < a._reach() + .29, "Reached too far")
	check(a.mind.hunt.body == b and meals == [H.IDS[kind]], "No actual caught animal")
	check(not wood.wildlife.capture(a, b), "Repeated capture")
	for i in 42:
		wood.wildlife._feeding_sites(1. / 30.)
		a.tick(1. / 30., FAR, 0., 1., traces)
	var pose = wood.wildlife.meals[b]
	check(a._feeding > .88 and a._hunger < .9 and pose._body.is_visible_in_tree()
			and not b.rig.visible, "No visible meal")
	var hunger := a._hunger
	if k == H.LEOPARD:
		for i in 175:
			a.tick(1. / 30., FAR, 0., 1., traces)
		check(a.mind.meal.is_empty() and a._hunger < .2, "Did not finish large meal")
		var state := a.mind.save(a)
		var copy := resident(k, START)
		copy.mind.restore(state, copy)
		check(copy.mind.hunt.rest > 30. and copy._hunger == a._hunger, "Lost recovery on stream")
	else:
		if k == H.GENET:
			a._notice(START + Vector3.RIGHT)
		else:
			wood.wildlife._feeding_sites(11.)
		a.tick(1. / 30., FAR, 0., 1., traces)
		check(a.mind.meal.is_empty() and a._hunger >= hunger, "Ate after interruption")
	clear()


func escape():
	var a := resident(H.LEOPARD, START)
	var b := resident(H.BAY, START + Vector3.FORWARD * 3.)
	var alternative := resident(H.GUINEAFOWL, START + Vector3.RIGHT * 1.7)
	a.mind.observe(a)
	check(a.mind.hunt.quarry == b, "Ignored more profitable visible prey")
	b._notice(a.position)
	b._depart(true)
	for i in 90:
		b.tick(1. / 30., FAR, 0., 1., traces)
		a.tick(1. / 30., FAR, 0., 1., traces)
		if a.mind.hunt.rest > 0.:
			break
	check(
		not b.dead and not alternative.dead and a.mind.hunt.rest > 0. and a._hunger >= .96,
		"Chase should fail without nutrition"
	)
	a.mind.observe(a)
	check(a.mind.hunt.quarry == null, "Immediate retry")
	clear()


func stale():
	var a := resident(H.LEOPARD, START)
	var b := resident(H.BAY, START + Vector3.FORWARD * 2.)
	a.mind.observe(a)
	wood.wildlife.active.erase(b)
	b.free()
	a.tick(1. / 30., FAR, 0., 1., traces)
	check(not a.mind.hunt.seen.is_finite(), "Held freed target")
	clear()


func foraging_group():
	var a := resident(H.CHIMP, START)
	var b := resident(H.CHIMP, START + Vector3.RIGHT * 1.6)
	var child := resident(H.CHIMP, START + Vector3.BACK, true)
	var monkey := resident(H.LHOEST, START + Vector3.FORWARD * 2., true)
	a.mind.observe(a)
	check(a.mind.hunt.quarry == null, "Solitary chimp hunting")
	var party := Party.new()
	party.start([a, b, child])
	monkey.mind.observe(monkey)
	check(monkey.state == monkey.REST, "Ordinary chimp was treated as a threat")
	for i in 60:
		a._age += 25.
		a.mind.update(a, 25.)
		a.mind.observe(a)
		if a.mind.hunt.rushing:
			break
	check(
		a.mind.hunt.quarry == monkey and b.mind.hunt.quarry == monkey and not child.mind.hunt.rushing,
		"No adult recruitment"
	)
	monkey._age += 1.
	monkey.mind.observe(monkey)
	check(monkey.state == monkey.WATCH, "No warning on pursuit")
	clear()


func blocked():
	var a := resident(H.LEOPARD, START)
	var b := resident(H.BAY, START + Vector3.FORWARD * .64)
	a.mind.observe(a)
	var obstacle := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(2., .3, .13)
	obstacle.add_child(shape)
	obstacle.position = START + Vector3.FORWARD * .32 + Vector3.UP * .14
	wood.add_child(obstacle)
	await physics_frame
	await physics_frame
	a.mind.update(a, .033)
	check(a.mind.hunt.rushing and not b.dead, "Captured through solid object")
	a._age += 4.
	a.mind.update(a, 4.)
	check(a.mind.hunt.rest > 0. and not b.dead, "Exhaustion deadline")
	clear()


func duel():
	var caught := 0
	var escaped := 0
	for i in 20:
		var a := resident(H.LEOPARD, START)
		var b := resident(H.BAY, START + Vector3.FORWARD * (2.4 + .11 * i))
		a._rng.seed = 1234 + i
		b._rng.seed = 291 + i
		b.rotation.y = .2 * i
		var peak := 0.
		for frame in 120:
			a.tick(1. / 30., FAR, 0., 1., traces)
			b.tick(1. / 30., FAR, 0., 1., traces)
			peak = maxf(peak, b.speed)
			if b.dead or a.mind.hunt.rest > 0.:
				break
		if b.dead and peak > 0.:
			caught += 1
		if not b.dead and peak > 0.:
			escaped += 1
		clear()
	print("Duel ", caught, " moving catches, ", escaped, " escapes")
	check(caught > 0 and escaped > 0, "Expected both successes and escapes with moving prey")

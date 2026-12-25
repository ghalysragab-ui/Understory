extends SceneTree
## Test real steering, feeding and vigilance in a small, controlled clearing.
const Animal := preload("res://fauna/animal.gd")
const Party := preload("res://fauna/party.gd")
const H := preload("res://fauna/habitats.gd")
const F := preload("res://fauna/forage.gd")
const Flora := preload("res://forest/flora.gd")
const FAR := Vector3(400, 3, 400)
const LEAVES := Vector3(28., 0.4, 16.)
var traces: Array[Vector4] = []
var failures := 0


class Clearing:
	extends Node3D
	var flora := Flora.new()
	var wildlife := {"foraging": F.new(), "active": []}
	var weather := {"rain": 0.}
	var clock := {"hour": 12., "day": 0}

	func _ready():
		add_child(flora)
		flora.plant(Flora.ROSETTE, LEAVES, 1., 0.)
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
	a._wait = 0.1
	a.rotation.y = 0.
	a._supply = a._suitability(at, -a.basis.z)
	active.append(a)
	return a


func run():
	root.add_child(wood)
	await physics_frame
	await physics_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for k in [H.BONGO, H.BUFFALO, H.GIANT_HOG, H.HOG, H.ELEPHANT, H.CHIMP, H.LHOEST]:
		for i in 24:
			check(Party.count(k, rng) > 1, "Social species alone")
	for k in [H.BAY, H.OKAPI, H.LEOPARD, H.YELLOW_BACK]:
		check(Party.count(k, rng, true) == 1, "Forced a solitary animal into a herd")
	herd()
	feeding()
	stalk()
	if not failures:
		print(
			"PASS leader waits, juvenile catches up, rotating lookout, alarm relay, targeted feeding, depletion, sight and stalking"
		)
	quit(1 if failures else 0)


func herd():
	var at := Vector3(8., 0.4, 6.)
	var guide := resident(H.BONGO, at)
	var adult := resident(H.BONGO, at + Vector3.RIGHT * 2.5)
	var calf := resident(H.BONGO, at + Vector3.BACK * 9., true)
	var party := Party.new()
	party.start([guide, adult, calf])
	guide._age = 0.
	check(party.lookout(guide) and not party.lookout(adult), "First adult watches")
	guide._age = 4.5
	check(party.lookout(adult) and not party.lookout(calf) and not party.lookout(guide), "Watch changes")
	check(calf.size < guide.size and party.separated(calf), "Smaller straggler")
	check(guide.mind.waiting_for_party(guide), "Guide noticed missing calf")
	var initial := calf.position
	for i in 390:
		for a in party.members:
			a.tick(1. / 30., FAR, 0., 1., traces)
		if i == 48:
			check(guide.position == at, "Guide left too soon")
		if not party.separated(calf):
			break
	check(calf.position.distance_to(initial) > 3.5 and not party.separated(calf), "Calf failed to catch up")
	adult._notice(adult.position + Vector3.RIGHT * 2.1)
	check(guide._warning_in > 0. and calf._warning_in > 0., "No warning")
	for i in 35:
		for a in party.members:
			a.tick(1. / 30., FAR, 0., 1., traces)
	check(calf._memory > 0. and guide._memory > 0., "Companions ignored alarm")
	wood.wildlife.active.clear()


func feeding():
	var a := resident(H.BONGO, LEAVES + Vector3.BACK * 5.)
	a._hunger = 0.96
	var food: Array[String] = []
	a.feeding_started.connect(func(): food.append(a.mind.meal))
	a._depart(false)
	check(a.mind.goal.is_equal_approx(LEAVES), "Did not identify reachable plants")
	for i in 720:
		a.tick(1. / 30., FAR, 0., 1., traces)
		if not a._bites.is_empty():
			break
	check(food == ["tender shoots"], "Wrong or repeated meal: " + str(food))
	check(not a._bites.is_empty() and a._bites[0].distance_to(LEAVES) < 0.4, "Muzzle missed")
	check(not wood.wildlife.foraging.available(LEAVES), "Another mouthful left")
	var copy := resident(H.BONGO, a.position)
	copy.mind.restore(a.mind.save(a), copy)
	check(
		copy._hunger == a._hunger and copy._bites == a._bites and copy.mind._memory == a.mind._memory,
		"Lost feeding history"
	)
	wood.wildlife.active.clear()


func stalk():
	var cat := resident(H.LEOPARD, Vector3(8., 0.4, 8.))
	cat._hunger = 0.9
	var prey := resident(H.BAY, cat.position + Vector3.FORWARD * 4.)
	var bystander := resident(H.BUFFALO, prey.position + Vector3.LEFT * 2.)
	cat.mind.observe(cat)
	cat._depart(false)
	check(cat.mind.purpose == cat.Mind.STALK and cat._target.z < cat.position.z, "Ignored nearby duiker")
	prey.rotation.y = PI
	prey.mind.observe(prey)
	bystander.mind.observe(bystander)
	check(prey.state == prey.WATCH and bystander.state == bystander.REST, "Wrong threat response")
	cat._age += 1.
	cat.mind.observe(cat)
	check(cat._target == cat.position, "Kept moving while watched")
	var known := cat.mind._found_prey
	prey.position += Vector3.RIGHT * 32.
	cat._age += 1.
	cat.mind.observe(cat)
	check(cat.mind._found_prey == known, "Tracked unseen animal")
	cat._age += 4.
	cat.mind.plan(cat)
	check(cat.mind.purpose != cat.Mind.STALK, "Never gave up search")

extends SceneTree
## Fixed encounters on a shallow bank, including conditions that should
## suppress a behaviour. No seed overrides in the playable scene.
const Animal := preload("res://fauna/animal.gd")
const Party := preload("res://fauna/party.gd")
const H := preload("res://fauna/habitats.gd")
const FAR := Vector3(500., 5., 500.)
var traces: Array[Vector4] = []
var failures := 0


class Shore:
	extends Node3D
	var flora := preload("res://forest/flora.gd").new()
	var wildlife := preload("res://fauna/wildlife.gd").new()
	var weather := {"rain": 0., "temperature": 24.}
	var clock := {"hour": 12., "day": 0}

	func _ready():
		add_child(flora)
		flora.finish()
		add_child(wildlife)
		wildlife.set_physics_process(false)
		wildlife.add_child(wildlife.voices)
		wildlife.forest = self
		wildlife.foraging = preload("res://fauna/forage.gd").new()
		add_child(wildlife.foraging)
		wildlife.foraging.setup(self)

	func height_at(x: float, _z: float) -> float:
		return clampf(.5 * (absf(x) - 4.), -.8, .4)

	func river_x(_z: float) -> float:
		return 0.

	func half_width(_z: float) -> float:
		return 4.

	func path_distance(_x: float, _z: float) -> float:
		return 3.


var wood := Shore.new()


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	if not ok:
		failures += 1
		if failures < 15:
			push_error(message)


func resident(kind: int, at: Vector3) -> Animal:
	var a := Animal.new()
	wood.add_child(a)
	var active := wood.wildlife.active
	check(a.setup(wood, kind, at, 1713 + active.size(), 0), "Placement " + H.IDS[kind])
	a.position = at
	a._target = at
	a.home = at
	a.rotation.y = 0.
	a._hunger = .21
	a._wait = 2.
	a._supply = a._suitability(at, -a.basis.z)
	active.append(a)
	return a


func clear():
	for a in wood.wildlife.active:
		a.free()
	wood.wildlife.active.clear()
	wood.wildlife.clear_remains(false)


func run():
	root.add_child(wood)
	await physics_frame
	await physics_frame
	motives()
	alert()
	ambush()
	fishing()
	shallow_water()
	clear()
	if not failures:
		print(
			"PASS drinking, basking, crowding, witnessed alarm, threat ranking, ambush, waders and shoal safety"
		)
	quit(1 if failures else 0)


func motives():
	var ox := resident(H.BUFFALO, Vector3(7., .4, 0.))
	ox.mind.needs.thirst = .97
	ox.mind.plan(ox)
	check(ox.mind.purpose == ox.Mind.DRINK, "Thirsty buffalo ignored a safe bank")
	var goal := ox.mind.goal
	check(goal.is_finite() and goal.x < 5.2 and goal.x > 4., "Unsafe drinking spot")
	var record := ox.mind.save(ox)
	ox.mind.needs.thirst = 0.
	ox.mind.restore(record, ox)
	check(is_equal_approx(ox.mind.needs.thirst, .97), "Thirst forgotten on reload")
	ox._depart(false)
	var reached := false
	for frame in 450:
		ox.tick(.033, FAR, 0., 1., traces)
		if ox.mind.needs.thirst < .13:
			reached = true
			break
	check(reached and absf(ox.position.x - 4.) < 1.55, "Did not walk to water and drink")
	clear()
	var monitor := resident(H.MONITOR, Vector3(7., .4, 0.))
	monitor.mind.needs.warmth = .08
	monitor.mind.plan(monitor)
	check(monitor.mind.purpose == monitor.Mind.BASK, "Cool monitor ignored open sun")
	monitor.mind.cancel()
	wood.weather.rain = .88
	monitor.mind.plan(monitor)
	check(monitor.mind.purpose != monitor.Mind.BASK, "Basking in a storm")
	wood.weather.rain = 0.
	clear()


func alert():
	var deer := resident(H.DUIKER, Vector3(10., .4, 5.))
	var neighbour := resident(H.WHITE_BELLY, Vector3(10.5, .4, 5.))
	deer.mind.observe(deer)
	check(deer.mind.needs.crowd.x < 0., "Ignores a crowded patch")
	neighbour.position = Vector3(10., .4, 3.)
	neighbour.state = neighbour.FLEE
	neighbour.speed = 7.
	deer._age += 1.
	deer.mind.observe(deer)
	check(deer.mind.needs.wary_until > deer._age, "Ignored a neighbouring alarm")
	check(deer.state == deer.REST and deer._memory == 0., "Inferred an unseen threat")
	var cat := resident(H.LEOPARD, Vector3(10., .4, 1.))
	resident(H.LEOPARD, Vector3(11., .4, 3.))
	cat.mind.hunt.rushing = true
	cat.mind.hunt.quarry = deer
	wood.wildlife.active.reverse()
	deer._age += 1.
	deer.mind.observe(deer)
	check(deer.state == deer.WATCH and deer._threat == cat.position, "Missed a more urgent pursuer")
	clear()


func ambush():
	var snake := resident(H.VIPER, Vector3(8., .4, 3.))
	var mouse := resident(H.MOUSE, Vector3(8., .4, 1.))
	snake._hunger = .97
	snake.mind.observe(snake)
	check(
		snake.mind.hunt.quarry == null and snake.mind.inspection > 0., "Viper chased distant prey"
	)
	mouse.position.z = 2.67
	snake._age += 1.
	snake.mind.observe(snake)
	check(snake.mind.hunt.quarry == mouse and snake.mind.hunt.rushing, "No strike in range")
	clear()


func fishing():
	var bird := resident(H.GOLIATH, Vector3(4., .0, 2.))
	var fish := resident(H.EPULU, Vector3(3.6, -.099, 1.65))
	bird.mind.observe(bird)
	check(not bird.mind.hunt.seen.is_finite(), "Full heron still hunts")
	bird._hunger = .9
	bird._age += 1.
	bird.mind.observe(bird)
	check(bird.mind.hunt.quarry == fish and bird.mind.hunt.rushing, "No bill strike")
	# A fast fish can escape during the head turn.
	fish.position = Vector3(1.4, -.39, 1.95)
	for i in 35:
		bird.tick(.033, FAR, 0., 1., traces)
	check(not fish.dead and bird.position.x >= 3.9, "Remote capture or swimming heron")
	clear()


func shallow_water():
	var shoal := []
	for i in 5:
		shoal.append(resident(H.TAIL_STRIPE, Vector3(2., -.23, i * .52)))
	Party.new().start(shoal)
	var first: Animal = shoal[0]
	var averted: Vector3 = first.swimmer._school(first)
	check(averted.length_squared() > .01, "Shoal has no influence")
	first._notice(Vector3(.1, -.19, -.1))
	var fled := false
	var feeding := false
	for frame in 610:
		for a in shoal:
			a.tick(.05, FAR, 0., 1., traces)
			fled = fled or (a != first and a.state == a.FLEE)
			feeding = feeding or a._feeding > .05
			check(a.swimmer.fits(a, a.position), "Fish breached surface, bank or bed")
	check(fled, "No shoal warning")
	check(first.position.distance_to(first.home) > .6, "Stationary fish")
	check(feeding, "Shoal never grazed")

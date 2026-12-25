extends SceneTree
## Godot headless fixture. No encounters or spawning probabilities measured.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const Flora := preload("res://forest/flora.gd")
const FAR := Vector3(200, 2, 200)
const DT := 1. / 30.
var failures := 0
var empty: Array[Vector4] = []


class Clearing:
	extends Node3D
	var flora := Flora.new()
	var clock := {"hour": 12.}
	var weather := {"rain": 0.}

	func _ready():
		add_child(flora)
		flora.plant(Flora.ROSETTE, Vector3(11., 0.3, 10.), 0.75, 0.)
		flora.plant(Flora.PADDLE, Vector3(7., 0.3, 13.), 1., 0.)
		flora.finish()
		var trunk := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var wood := BoxShape3D.new()
		wood.size = Vector3(1.36, 3., 0.44)
		shape.shape = wood
		trunk.add_child(shape)
		trunk.position = Vector3(10., 1.5, 11.2)
		add_child(trunk)

	func height_at(_x: float, _z: float) -> float:
		return 0.30

	func path_distance(_x: float, _z: float) -> float:
		return 1.


var wood := Clearing.new()


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	if not ok:
		failures += 1
		if failures < 10:
			push_error(message)


func resident(kind: int, at: Vector3, member := 0) -> Animal:
	var animal := Animal.new()
	wood.add_child(animal)
	check(animal.setup(wood, kind, at, 6801 + member, member), "Resident setup")
	animal.home = at
	animal.position = at
	return animal


func run():
	root.add_child(wood)
	await physics_frame
	await physics_frame
	test_retreat()
	test_group()
	test_pursuit()
	test_cutoff()
	test_open_ground()
	test_running_visitor()
	test_shelter()
	test_streamed_memory()
	if failures == 0:
		print(
			"PASS extended escape, pursuit, cover, crouch, alarm persistence, recovery and regrouping"
		)
	quit(1 if failures else 0)


func test_retreat():
	var animal := resident(H.DUIKER, Vector3(10., 0.3, 10.))
	var small := resident(H.MOUSE, Vector3(11., 0.3, 10.))
	var bird := resident(H.IBIS, animal.home)
	check(not bird._clear_flight(Vector3(10., 0.3, 14.)), "Took flight through trunk")
	check(bird._clear_flight(Vector3(14., 0.3, 10.)), "Missed open flight corridor")
	var threat := Vector3(10., 0.3, 8.)
	small._notice(threat)
	animal._notice(threat)
	check(small._cover(small.position) > 0.5, "Rosette hides a mouse")
	check(animal._cover(small.position) < 0.1, "Duiker stands above rosette")
	check(animal._cover(Vector3(10., 0.3, 12.)) == 1., "Trunk provides cover")
	check(animal._cover(Vector3(7., 0.3, 13.)) > 0.5, "Paddle foliage provides cover")
	var memory := animal._memory
	var states := []
	var farthest := 0.
	var recheck_yaw := Vector2(INF, -INF)
	var turns := 0
	var last := animal.rotation.y
	for i in 2100:
		animal.tick(DT, FAR, 0., 1., empty)
		check(not animal._blocked(animal.position), "Moved into a trunk")
		check(animal.position.distance_to(threat) > 1.8, "Ran towards remembered threat")
		if i == 8:
			check(
				animal._threat == threat and animal._memory < memory,
				"Lost contact follows last evidence"
			)
		if animal.state == Animal.SHELTER:
			check(animal.alarm > 0.99 and animal.speed == 0., "Feeding while hidden")
		if animal.state == Animal.RECHECK:
			recheck_yaw.x = minf(recheck_yaw.x, animal.rotation.y)
			recheck_yaw.y = maxf(recheck_yaw.y, animal.rotation.y)
		if animal.state == Animal.RETURNING:
			check(animal.speed <= H.PACE[animal.kind] * animal.size, "Hasty return")
		if animal.state == Animal.FLEE and absf(angle_difference(last, animal.rotation.y)) > 0.01:
			turns += 1
		last = animal.rotation.y
		farthest = maxf(farthest, animal.position.distance_to(animal.home))
		if states.is_empty() or states[-1] != animal.state:
			states.append(animal.state)
		if animal.state == Animal.REST:
			break
	check(
		(
			states
			== [
				Animal.WATCH,
				Animal.FLEE,
				Animal.SHELTER,
				Animal.RECHECK,
				Animal.RETURNING,
				Animal.REST
			]
		),
		"Incomplete alarm sequence %s" % [states]
	)
	check(farthest > 4. and turns > 2, "Retreat ended at first obstacle")
	check(recheck_yaw.y - recheck_yaw.x > 0.6, "No scan before return")
	check(animal.position.distance_to(animal.home) > 2., "Returned to a disturbed feeding site")
	check(
		animal._avoidance(animal.home) > animal._avoidance(animal.position),
		"Forgot the unsafe area"
	)
	animal._age += 60.
	check(animal._avoidance(animal.home) == 0., "Avoided a safe area forever")
	check(animal._memory <= 0. and animal._threat == Vector3.ZERO, "Stale memory persisted")


func test_group():
	var a := resident(H.GUINEAFOWL, Vector3(30., 0.3, 10.))
	var b := resident(H.GUINEAFOWL, Vector3(31.2, 0.3, 10.), 1)
	a.group = [a, b]
	b.group = a.group
	b.leader = a
	a._notice(a.position + Vector3.FORWARD * 1.4)
	check(b.state == Animal.REST, "Instant group alarm")
	var stagger := -1
	var both_returned := false
	var left_cover := false
	for i in 1800:
		for animal: Animal in [a, b]:
			animal.tick(DT, FAR, 0., 1., empty)
		if stagger < 0 and b.state == Animal.WATCH:
			stagger = i
			check(b._threat != a._threat, "Shared exact threat position")
		if a.state == Animal.RETURNING or b.state == Animal.RETURNING:
			left_cover = true
		check(a.position.distance_to(b.position) > 0.29, "Overlapping flock members")
		if (
			left_cover
			and a.state in [Animal.REST, Animal.FORAGE]
			and b.state in [Animal.REST, Animal.FORAGE]
		):
			both_returned = true
			break
	check(stagger > 2 and stagger < 26, "Missing delayed companion warning")
	check(both_returned and a.position.distance_to(b.position) < 2.6, "Flock failed to regroup")


func test_pursuit():
	var animal := resident(H.RAT, Vector3(40., 0.3, 20.))
	animal.hear(animal.position + Vector3.FORWARD * 0.35, 1.)
	var renewed := false
	var first := Vector3.ZERO
	for i in 400:
		animal.tick(DT, FAR, 0., 1., empty)
		if animal.state == Animal.SHELTER:
			if renewed:
				break
			first = animal.position
			animal.hear(first + Vector3.RIGHT * 0.22, 1.)
			check(animal.state == Animal.WATCH, "Ignored pursuit into shelter")
			renewed = true
	check(renewed and first.distance_to(animal.position) > 1., "No second retreat")
	check(animal._pressure > 0., "No reaction to repeated pursuit")
	var refuge := animal.position
	for i in 900:
		animal.tick(DT, FAR, 0., 1., empty)
		if animal.state == Animal.REST:
			break
	check(animal.position.distance_to(refuge) < 0.1, "Pursued rat retraced its escape")


# A fresh disturbance directly ahead must interrupt a partly completed leg,
# even if the old endpoint is farther away than the new disturbance.
func test_cutoff():
	var animal := resident(H.DUIKER, Vector3(60., 0.3, 20.))
	animal._notice(animal.position + Vector3.FORWARD * 1.4)
	for i in 60:
		animal.tick(DT, FAR, 0., 1., empty)
		if animal.speed > 1.:
			break
	check(animal.state == Animal.FLEE, "Cutoff fixture needs a running animal")
	var approach := animal.position + animal.position.direction_to(animal._target) * 0.92
	animal._notice(approach)
	var nearest := INF
	for i in 120:
		animal.tick(DT, FAR, 0., 1., empty)
		nearest = minf(nearest, animal.position.distance_to(approach))
	check(
		nearest > 0.80 and animal.position.distance_to(approach) > 4.,
		"Ran through an approaching threat"
	)


func test_open_ground():
	# A single brief disturbance carries the animal beyond one short sprint.
	for kind in [H.MOUSE, H.RAT, H.GUINEAFOWL, H.HOG, H.DUIKER]:
		var a := resident(kind, Vector3(-70., 0.3, -80.))
		a._notice(a.position + Vector3.FORWARD)
		var old_range: float = H.BURST[kind] * H.ENDURANCE[kind] * a.size * a.temper * 0.82
		for i in 450:
			a.tick(DT, FAR, 0., 1., empty)
			if a.state == Animal.SHELTER:
				break
		var distance := a.home.distance_to(a.position)
		print(H.IDS[kind], " single alarm %.1f m" % distance)
		check(a.state == Animal.SHELTER, "No shelter for " + H.IDS[kind])
		check(distance > old_range * 1.70, "Short escape for " + H.IDS[kind])
		check(a._pressure == 0., "Single alarm treated as a chase")
		a.free()


func test_running_visitor():
	var a := resident(H.DUIKER, Vector3(-70., 0.3, -80.))
	a.rotation.y = 0.
	var runner := a.position + Vector3.FORWARD * 5.
	var renewed := false
	var in_cover := false
	for i in 750:
		if i % 10 == 0:
			a.hear(runner, 2.25)
		a.tick(DT, runner + Vector3.UP * 1.57, 6.3, 1., empty)
		runner = runner.move_toward(a.position, 6.3 * DT)
		if a.state == Animal.SHELTER:
			in_cover = true
		if in_cover and a.state == Animal.FLEE:
			renewed = true
		check(
			a.state not in [Animal.REST, Animal.FORAGE, Animal.RETURNING],
			"Forgot a pursuing runner"
		)
		check(a._feeding == 0., "Ate while under pursuit")
	check(renewed and a._pressure > 0.75, "No renewed escape when runner caught up")
	check(a.position.distance_to(a.home) > 120., "Did not open a sustained lead")
	var last := a._threat
	var quiet := 0.
	for i in 1800:
		a.tick(DT, FAR, 0., 1., empty)
		quiet += DT
		if a.state == Animal.REST:
			break
		if a._memory > 0.:
			check(a._threat == last, "Updated hidden runner without evidence")
	check(quiet > 2.2 * H.RECOVER[a.kind], "Too quick to trust safety after a chase")
	check(a.state == Animal.REST and a._memory == 0. and a._pressure == 0., "Permanent panic")
	print(
		(
			"Chased duiker %.1f m from home, rested after %.1f s of quiet"
			% [a.position.distance_to(a.home), quiet]
		)
	)
	a.free()


func test_shelter():
	# The same tree masks both head and body rays. No evidence crosses
	# it unless the visitor gets close enough to be heard.
	var a := resident(H.DUIKER, Vector3(10., 0.3, 13.))
	var last := Vector3(10., 0.3, 7.)
	a._notice(last)
	a.state = Animal.FLEE
	a._rest()
	var memory := a._memory
	var hidden := Vector3(10., 0.3, 9.)
	for i in 90:
		a.tick(DT, hidden + Vector3.UP * 1.58, 6.3, 1., empty)
	a.hear(hidden, 0.22)
	check(a._threat == last and a._memory < memory - 2.9, "Saw or heard through a shelter")
	# At nine metres a low, quiet passer-by can slip past a wary animal.
	a.rotation.y = -PI * 0.5
	var side := a.position + Vector3.RIGHT * 9.
	a._sense(side + Vector3.UP * 1.02, 0.75 * 0.32, 1., empty)
	a.hear(side, 0.22)
	check(a._threat == last and a.state == Animal.SHELTER, "Crouch gave away the visitor")
	a._sense(side + Vector3.UP * 1.57, 6.3, 1., empty)
	check(a.state == Animal.WATCH and a._pressure > 0.4, "Missed reacquired runner")
	a.free()
	var close := resident(H.DUIKER, Vector3(-20., 0.3, -10.))
	close._sense(close.position + Vector3(0., 1.02, -0.6), 0.75 * 0.32, 1., empty)
	check(close.state == Animal.WATCH, "Crouch grants invisibility at arm's length")
	close.free()


func test_streamed_memory():
	var a := resident(H.DUIKER, Vector3(-70., 0.3, -80.))
	a._notice(a.position + Vector3.FORWARD)
	for i in 72:
		a.tick(DT, FAR, 0., 1., empty)
	a._notice(a.position + Vector3.FORWARD * 2., false, true)
	var data := a.save_alarm()
	check(data.run > 1. and a._pressure > 0., "No active pursuit in snapshot")
	var fresh := resident(H.DUIKER, a.position)
	fresh.restore_alarm(data, 0.7)
	check(fresh.state == Animal.WATCH and fresh._threat == a._threat, "Forgot danger on reload")
	check(is_equal_approx(fresh._memory, a._memory - 0.7), "Offscreen time ignored")
	check(fresh._pressure == a._pressure and fresh._avoidance(a.home) > 0., "Lost threat history")
	for i in 30:
		fresh.tick(DT, FAR, 0., 1., empty)
	check(
		fresh.state == Animal.FLEE and fresh.position.distance_to(a.position) > 1.,
		"Stopped after reload"
	)
	var safe := resident(H.DUIKER, a.position)
	safe.restore_alarm(data, data.run + 2.)
	check(safe.state == Animal.SHELTER and safe._memory > 0., "Restarted old escape")
	var late := resident(H.DUIKER, a.position)
	late.restore_alarm(data, data.memory + 1.)
	check(late.state == Animal.REST and late.save_alarm().is_empty(), "Stale danger after reload")
	for individual in [a, fresh, safe, late]:
		individual.free()

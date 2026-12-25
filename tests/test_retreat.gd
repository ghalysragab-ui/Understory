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
	if failures == 0:
		print("PASS grounded escape, vegetation cover, memory, alarm renewal, group warning and regrouping")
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
				animal._threat == threat and animal._memory < memory, "Lost contact follows last evidence"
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
			== [Animal.WATCH, Animal.FLEE, Animal.SHELTER, Animal.RECHECK, Animal.RETURNING, Animal.REST]
		),
		"Incomplete alarm sequence %s" % [states]
	)
	check(farthest > 4. and turns > 2, "Retreat ended at first obstacle")
	check(recheck_yaw.y - recheck_yaw.x > 0.6, "No scan before return")
	check(animal.position.distance_to(animal.home) > 2., "Returned to a disturbed feeding site")
	check(animal._avoidance(animal.home) > animal._avoidance(animal.position), "Forgot the unsafe area")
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
		nearest > 0.80 and animal.position.distance_to(approach) > 4., "Ran through an approaching threat"
	)

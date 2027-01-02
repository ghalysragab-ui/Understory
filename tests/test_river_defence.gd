extends "test_river_life.gd"
## Exercise the real river scoring adapter and the two phases of a rush.


func impact(a, portion: float) -> void:
	var adapter = session.river
	var item: Dictionary = session.ledger.river_item(a.family)
	adapter.notes.subject = a
	adapter._key = a.family.key()
	adapter._kind = a.family.kind
	adapter._max_hp = Trade.max_health(item.grams, item.kind)
	adapter._apply_score(session, adapter._max_hp * portion, -1)


func until_state(a: River.Resident, state: int, frames: int) -> void:
	for i in frames:
		if a.state == state:
			return
		river._move(a, STEP, player.position, true)
	check(a.state == state, a.label() + " expected state %d, got %d" % [state, a.state])


# Start with a committed rush and a sidestep. The same resident must slow
# along its old heading, warn again, physically turn, and make another pass.
func repeat_charge(a: River.Resident) -> void:
	var hp: int = player.health.points
	var calls := heard.size()
	var committed := a.heading
	until_state(a, River.BRAKE, 70)
	check(a.heading == committed and a.speed > 0., "Dodge must leave the old heading intact")
	var past := a.position
	river.disturbed(a, false)
	check(a.state == River.BRAKE, "Repeated disturbances must not skip braking")
	until_state(a, River.DISPLAY, 24)
	check(a.speed == 0. and (a.position - past).dot(committed) > .5, "Slow to a stop after passing")
	check(heard.size() == calls + 1 and a.wait >= .5, "One full warning before a new pass")
	check((-a.basis.z).dot(committed) > .9, "No instant about-face")
	until_state(a, River.CHARGE, 30)
	var facing: Vector3 = (player.position - a.position).slide(Vector3.UP).normalized()
	check(a.heading.dot(committed) < -.25 and (-a.basis.z).dot(facing) > .98, "Turn back toward the visitor")
	check(player.health.points == hp and not session.pull.active, "No contact during dodge or turn")


func sidestep(a: River.Resident) -> void:
	for i in 36:
		if a.lock_gap == INF:
			break
		river._move(a, STEP, player.position, true)
	check(a.state == River.CHARGE and a.lock_gap == INF, "Each return has a committed finish")
	player.position += a.heading.cross(Vector3.UP) * 3.5


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	player = world.player
	river = world.river_life
	for node in [player, river, world.wildlife, session]:
		node.set_physics_process(false)
	world.shoals.set_process(false)
	world.wildlife.population_seed = 61283
	world.clock.set_hour(12.)
	world.wildlife.defence_enabled = true
	river.warning.connect(func(label): heard.append(label))
	var home: float = world.BENDS[0]
	var pool := Vector3(world.river_x(home), 0., home)
	player.position = pool + Vector3.FORWARD * 12.
	world.stream_ground(player.position)
	await physics_frame
	river._stream(pool)
	var adult := river.active[0]
	adult.position = pool
	adult.rotation.y = 0.
	river._cooldown = 6.
	adult.withdraw(4.)
	impact(adult, .05)
	check(adult.state == River.DISPLAY and heard.size() == 1, "Direct incident interrupts retreat and cooldown")
	river._move(adult, STEP, player.position, true)
	var remaining := adult.wait
	impact(adult, .05)
	check(adult.wait == remaining and heard.size() == 1, "Repeated incident restarted display")
	for i in 32:
		if adult.state == River.CHARGE:
			break
		river._move(adult, STEP, player.position, true)
	check(adult.state == River.CHARGE and player.health.points == 100, "Readable warning before contact")
	player.position.x += 1.5
	for i in 5:
		river._move(adult, STEP, player.position, true)
	check(adult.heading.x > .08, "No early adjustment")
	for i in 30:
		if adult.lock_gap == INF:
			break
		river._move(adult, STEP, player.position, true)
	check(adult.speed > 8.8 and adult.lock_gap == INF, "No faster committed finish")
	player.position.x -= 6.
	repeat_charge(adult)
	sidestep(adult)
	repeat_charge(adult)
	var warnings := heard.size()
	until_state(adult, River.RETREAT, 50)
	check(player.health.points == 21 and heard.size() == warnings, "A landed return ends the sequence")
	player.health.restore(100)
	var mother := river.active[2]
	var calf := river.active[3]
	player.position = pool + Vector3.FORWARD * 9.
	mother.position = pool
	calf.position = pool + Vector3.RIGHT * 2.
	impact(calf, .05)
	check(calf.state == River.RETREAT and calf.refuge.is_finite(), "Calf failed to flee")
	check(mother.state == River.DISPLAY, "Nearby mother did not protect the calf")
	mother.withdraw(2.)
	impact(calf, 1.)
	check(calf not in river.active and mother.state == River.DISPLAY, "Missing response to the loss of a calf")
	river._move(mother, STEP, player.position, false)
	check(mother.state == River.RETREAT, "Inactive walk cancels the response")
	world.wildlife.defence_enabled = false
	river.disturbed(mother, false)
	check(mother.state == River.RETREAT, "Disabled defence permits no rush")
	world.wildlife.defence_enabled = true
	home = river.crocodiles(61283, world.clock.day).values()[0]
	pool = Vector3(world.river_x(home), 0., home)
	player.position = pool + Vector3.FORWARD * 9.
	world.stream_ground(player.position)
	await physics_frame
	river._stream(pool)
	var croc := river.active[0]
	croc.position = pool
	croc.state = River.FISH
	impact(croc, .05)
	check(not croc.hippo and croc.state == River.DISPLAY and croc.food == Vector3.INF,
		"Crocodile failed to interrupt feeding")
	player.position += Vector3.FORWARD * 9.
	river._move(croc, STEP, player.position, true)
	check(croc.state == River.RETREAT and not session.pull.active, "Distant visitor ends response")
	player.position = pool + Vector3.FORWARD * 8.
	river.disturbed(croc, false)
	check(croc.state == River.DISPLAY, "New incident resumes the warning")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6., 5., .5)
	shape.shape = box
	wall.add_child(shape)
	wall.position = (croc.position + player.position) * .5
	world.add_child(wall)
	await physics_frame
	river._move(croc, STEP, player.position, true)
	check(croc.state == River.RETREAT, "Obstruction during warning must cancel the rush")
	wall.free()
	river.disturbed(croc, false)
	until_state(croc, River.CHARGE, 30)
	sidestep(croc)
	repeat_charge(croc)
	sidestep(croc)
	until_state(croc, River.BRAKE, 60)
	warnings = heard.size()
	player.position = croc.position + Vector3.FORWARD * 13.
	river._move(croc, STEP, player.position, true)
	check(croc.state == River.RETREAT and heard.size() == warnings and not session.pull.active,
		"Leaving range during braking prevents another pass")
	world.shoals._stream(pool)
	check(not world.shoals.fish.is_empty(), "School for splash test")
	if not world.shoals.fish.is_empty():
		var fish = world.shoals.fish[0]
		impact(fish, .02)
		var neighbour: Vector3 = fish.position + Vector3.RIGHT
		check(world.shoals._disturbance(neighbour, player.position) == Vector3.RIGHT,
			"A splash should startle nearby fish")
	if not failures:
		print("PASS river response, repeated dodges, return charges, exits, calf protection, pod loss, barriers and shoals")
	quit(int(failures > 0))

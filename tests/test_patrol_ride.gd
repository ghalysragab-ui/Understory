extends "test_park_watch.gd"
## Run the real title, input and Continue paths with isolated in-memory saves.
const CAR := Vector3(-13., 0., 9.)
const FUNDS := 12000
var cargo_at: Vector3
var cargo_id: String
var starting_xp: int


func check_cargo() -> void:
	var book: Trade = session.ledger
	check(book.cart_tier() == 1 and not book.pushing and book.cart_at.is_equal_approx(cargo_at),
		"The player's original cart moved or changed")
	check(book.cart_count() == 1 and book.cargo()[0].id == cargo_id and book.cart_mass() == 74000.,
		"Original cargo changed")
	check(book.credits == FUNDS and book.xp == starting_xp and book.bribes_paid == 0,
		"Vehicle transfer changed progress or funds")


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 4:
		await physics_frame
	bind_session()
	var book: Trade = session.ledger
	book.credits = FUNDS
	starting_xp = book.xp
	var cargo := specimen(H.HOG, 74000.)
	cargo_id = cargo.id
	book.tracks.append({"at": book.cart_at, "loaded": true, "item": cargo, "ready": true,
		"points": PackedVector3Array(), "progress": 1., "wear": 0., "left": 0.})
	session.haul.refresh()
	cargo_at = book.cart_at
	var spot: Vector3 = world.surface_point(CAR)
	var forward := Vector3(-8., 0., -2.).normalized()
	player.position = world.surface_point(spot - forward * 1.6)
	team.arrange_car(spot, forward)
	park.advance(0., false)
	var chassis: Node3D = park.fleet.visual(0)
	check(is_instance_valid(chassis), "Missing patrol vehicle")
	for i in 4:
		tap(KEY_Z)
		check(not player.driving and park.rides.cars.is_empty(), "Occupied vehicle was available")
		team.apply_points(0, i, team.MAX_HP, -1)
		park.advance(0., false)
	check(team.vacant(0) and "Take patrol car" in park.ride_prompt(), "No transfer prompt")
	tap(KEY_Z)
	var id: int = park.rides.active
	check(id >= team.COUNT and player.driving and session.haul.in_patrol, "Z did not board the car")
	if id < 0:
		quit(1)
		return
	check(not team.vacant(0) and park.fleet.visual(id) == chassis and not park.fleet.visual(0),
		"Original vehicle duplicated or replaced")
	check_cargo()
	# Use normal movement for the driver while keeping the other patrols staged.
	player.set_physics_process(true)
	key(KEY_W, true)
	for frame in 15:
		await physics_frame
	key(KEY_W, false)
	for frame in 10:
		await physics_frame
	player.set_physics_process(false)
	var driven: Vector3 = session.haul.patrol_at
	check(driven.distance_to(spot) > .1, "Vehicle did not move")
	check_cargo()
	tap(KEY_P)
	var revision: int = session.saves.revision
	var saved: Dictionary = session.saves.latest(world, book)
	if saved.get("revision") != revision:
		check(false, "New vehicle checkpoint was rejected")
		quit(1)
		return
	check(saved.park.rides.active == id
		and saved.park.rides.cars[id].at.is_equal_approx(driven), "Active ride was not saved")
	var bad: Dictionary = saved.park.duplicate(true)
	bad.rides.active = id + 1
	check(not Watch.valid(bad), "Missing active car accepted")
	bad.rides.active = id
	bad.rides.cars[id].yaw = INF
	check(not Watch.valid(bad), "Nonfinite heading accepted")
	await load_game()
	tap(KEY_ENTER)
	bind_session()
	check(session.active and not session.saves.damaged and player.driving and session.haul.in_patrol
		and park.rides.active == id and session.haul.patrol_at.is_equal_approx(driven),
		"Continue did not restore the driver's seat")
	for member in team.members(0):
		check(member.hp == 0., "Same-day Continue restored a defeated member")
	check_cargo()
	tap(KEY_Z)
	check(not player.driving and park.rides.active == -1 and "Drive patrol car" in park.ride_prompt(),
		"Z did not park beside the car")
	var parked: Dictionary = session.saves.latest(world, session.ledger)
	check(parked.park.rides.active == -1 and parked.park.rides.cars[id].at.is_equal_approx(driven),
		"Parked vehicle checkpoint")
	tap(KEY_Z)
	check(player.driving and park.rides.active == id and park.rides.cars.size() == 1,
		"Remount duplicated or lost the car")
	var day: int = world.clock.day
	world.clock.set_hour(23.999)
	world.clock.toggle_cycle()
	world.clock.advance(1.)
	park.advance(0., false)
	check(team.day == day + 1 and not team._units[0].taken, "Midnight did not redeploy the crew")
	for member in team.members(0):
		check(member.mounted and member.hp == team.MAX_HP, "Incomplete replacement team")
	check(park.rides.active == id and park.rides.cars.size() == 1
		and park.rides.cars[id].at.is_equal_approx(driven), "New shift reclaimed the independent ride")
	check_cargo()
	world.clock.set_hour(12.)
	# The other crews have random routes. Isolate this one for repeatable input.
	for group in team.COUNT:
		if group != 1:
			team.arrange_car(driven + Vector3.RIGHT * (300. + 40. * group), forward, group)
	team.arrange(player.position - forward * 4., forward, 1)
	var current_hp: int = player.health.points
	park.advance(DT, true)
	check(park.theft_chase and team.pursuing == 1 and player.health.points == current_hp,
		"Seeing the driver should start pursuit without immediate HP loss")
	for frame in 24:
		park.advance(DT, true)
	check(player.health.points == current_hp and not park._contacts.is_empty()
		and park.theft_chase and team.pursuing == 1, "Repeated observation changed HP")
	var chase: Dictionary = park.snapshot()
	check(Watch.valid(chase) and chase.theft_chase and chase.rides.active == id, "Unsaveable pursuit")
	chase.awaiting_bribe = true
	check(not Watch.valid(chase), "Pursuit and a conflicting payment offer accepted together")
	var partial := false
	for frame in 250:
		park.advance(DT, true)
		if player.health.rescued or park.awaiting_bribe:
			break
		partial = partial or player.health.points < current_hp
	check(partial and player.health.rescued, "Normal patrol contacts did not lead to recovery")
	check(player.position == player.START and player.health.points == 50 and not player.driving
		and park.rides.active == -1 and park.rides.cars[id].secured, "Defeat failed to secure the patrol car")
	check(not park.theft_chase and not park.awaiting_bribe and not session.bribe_panel.visible,
		"Vehicle pursuit opened a payment decision or did not clear")
	check("Patrol car pursuit" in player.health.message, "Wrong recovery notice")
	var after: Trade = session.ledger
	check(after.bribes_paid == 0 and after.credits == 0 and after.cart_count() == 0
		and after.xp == starting_xp, "Defeat losses or preserved progression incorrect")
	session._process(.62)
	var recovered: Dictionary = session.saves.latest(world, after)
	check(recovered.position == player.START and recovered.park.rides.active == -1
		and not recovered.park.theft_chase, "Recovery did not clear the saved pursuit")
	if not failures:
		print("PASS patrol vehicle transfer, driving, cargo, Continue, midnight, pursuit and recovery")
	quit(int(failures > 0))

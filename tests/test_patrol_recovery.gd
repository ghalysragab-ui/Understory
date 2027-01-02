extends "test_patrol_ride.gd"
## One walk, three outcomes from the same isolated midnight checkpoint.
const OWNER := 2
var facing := Vector3(-8., 0., -2.).normalized()
var ride := -1
var parked_at: Vector3


func available() -> bool:
	return park.rides.cars.has(ride) and not park.rides.cars[ride].get("secured", false)


func nearest_owner() -> float:
	var distance := INF
	for person in team.members(OWNER):
		if person.hp > 0. and not person.mounted:
			distance = minf(distance, person.position.distance_to(parked_at))
	return distance


func reload_walk() -> void:
	await load_game()
	tap(KEY_ENTER)
	bind_session()
	check(session.active and not session.saves.damaged, "Valid Continue after vehicle search")


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for frame in 4:
		await physics_frame
	bind_session()
	session.ledger.credits = FUNDS
	var spot: Vector3 = world.surface_point(CAR)
	player.position = world.surface_point(spot - facing * 1.6)
	for group in team.COUNT:
		team.arrange_car(spot + Vector3.RIGHT * (300. + 40. * group), facing, group)
	team.arrange_car(spot, facing, OWNER)
	for i in team.CREW:
		team.apply_points(OWNER, i, team.MAX_HP, -1)
	park.advance(0., false)
	tap(KEY_Z)
	ride = park.rides.active
	if ride < team.COUNT or not player.driving:
		check(false, "Could not take the defeated crew's car")
		quit(1)
		return
	player.set_physics_process(true)
	key(KEY_W, true)
	for frame in 15:
		await physics_frame
	key(KEY_W, false)
	for frame in 10:
		await physics_frame
	player.set_physics_process(false)
	parked_at = session.haul.patrol_at
	check(parked_at.distance_to(spot) > .1, "Missing movement before save")
	tap(KEY_P)
	var saved: Dictionary = session.saves.latest(world, session.ledger)
	check(saved.park.rides.cars[ride].get("owner") == OWNER, "Driving lost the original crew")
	var copy: Dictionary = saved.park.duplicate(true)
	copy.rides.cars[ride].owner = team.COUNT
	check(not Watch.valid(copy), "Accepted invalid car owner")
	copy.rides.cars[ride].erase("owner")
	check(Watch.valid(copy), "Rejected an older save without ownership")
	copy.rides.cars[ride].secured = true
	check(not Watch.valid(copy), "Accepted a secured car with an active driver")
	await reload_walk()
	for frame in 60:
		park.advance(DT, true)
	check(team.pursuing < 0 and team.members(OWNER).all(func(m): return m.hp == 0.),
		"Defeated crew returned before midnight")
	var day: int = world.clock.day
	world.clock.set_hour(23.999)
	world.clock.toggle_cycle()
	world.clock.advance(1.)
	park.advance(0., false)
	check(team.day == day + 1 and team.members(OWNER).all(func(m): return m.hp == team.MAX_HP),
		"Crew missing on the next day")
	check("missing car" in panel._note, "No overnight search notice")
	check(available() and park.rides.active == ride and park.rides.cars[ride].get("owner") == OWNER,
		"Midnight reset the car or its owner")
	world.clock.set_hour(12.)
	tap(KEY_P)
	var midnight := memory.duplicate()
	await occupied(OWNER)
	memory = midnight.duplicate()
	await reload_walk()
	await occupied(1)
	memory = midnight
	await reload_walk()
	await parked()
	if not failures:
		print("PASS original crew, midnight, driver pursuit, physical recovery, remount rules and Continue")
	quit(int(failures > 0))


func occupied(group: int) -> void:
	if group != OWNER:
		team.arrange_car(parked_at + Vector3.RIGHT * 320., facing, OWNER)
	team.arrange_car(parked_at - facing * 5., facing, group)
	var initial: int = player.health.points
	var hurt := false
	for frame in 360:
		park.advance(DT, true)
		if frame == 24:
			check(team.pursuing == group and park.theft_chase and player.health.points == initial,
				"Crew %d must pursue the driver before making contact" % group)
			if group == OWNER:
				tap(KEY_P)
				await reload_walk()
				check(team.pursuing == OWNER and park.theft_chase and park.chase_car == ride
					and park.rides.active == ride and player.health.points == initial,
					"Continue lost the active pursuit or applied a contact early")
		if player.health.rescued or park.awaiting_bribe:
			break
		if not (available() and player.driving and park.rides.active == ride):
			check(false, "Crew reclaimed an occupied vehicle")
			break
		hurt = hurt or player.health.points < initial
	check(hurt and player.health.rescued and player.position == player.START and not park.awaiting_bribe,
		"Driver returned to camp without a full defeat or was offered a bribe")
	check(not available() and park.rides.active == -1 and not player.driving,
		"Victorious crew %d did not recover the car" % group)
	session._process(.62)
	var saved: Dictionary = session.saves.latest(world, session.ledger)
	check(saved.position == player.START and saved.park.rides.active == -1
		and saved.park.rides.cars.get(ride, {"secured": true}).get("secured", false),
		"Defeat did not save the vehicle recovery")


func parked() -> void:
	tap(KEY_Z)
	check(not player.driving and park.rides.active == -1 and park.rides.cars[ride].get("owner") == OWNER,
		"Parking lost the owner")
	# An unrelated crew stands beside the car while the original crew is far away.
	team.arrange(parked_at - facing * 1.8, facing, 0)
	team.arrange_car(parked_at + Vector3.RIGHT * 320., facing, OWNER)
	for frame in 120:
		park.advance(DT, true)
	check(available() and team.pursuing == -1, "Unrelated or distant crew claimed a parked car")
	team.arrange_car(parked_at + Vector3.RIGHT * 300., facing, 0)
	team.arrange_car(parked_at - facing * 10., facing, OWNER)
	park.advance(0., false)
	check(available(), "Zero-time update reclaimed a car")
	var closest := INF
	for frame in 900:
		park.advance(DT, true)
		closest = minf(closest, nearest_owner())
		if not available():
			break
		if frame == 45:
			tap(KEY_P)
			await reload_walk()
			check(available() and park.rides.cars[ride].get("owner") == OWNER,
				"Continue interrupted a search or took a parked car")
	check(closest < 3. and not available(), "Original crew failed to walk up to the parked car")
	check("reclaimed" in panel._note, "No recovery notice")
	check(team.pursuing < 0 and player.health.points == 100, "Locating an empty car pursued the player")
	tap(KEY_Z)
	check(not player.driving and park.ride_prompt().is_empty(), "Recovered vehicle could be remounted")
	tap(KEY_P)
	await reload_walk()
	check(not available() and park.ride_prompt().is_empty(), "Continue made a recovered car available")

extends "test_ranger_patrols.gd"
## Exercise an offscreen trip on the real trail network, independent of art.
const Rides := preload("res://forest/patrol_rides.gd")
const SEED := 1027
const OWNER := 7
const OBSERVER := Vector3(5300., .5, 5400.)


func run() -> void:
	var field := Field.new()
	root.add_child(field)
	var p := Patrols.new()
	field.add_child(p)
	await physics_frame
	p.configure(field, SEED)
	var first := p._units[1].sample(300.) + Vector3.UP * .5
	var stop := p._units[0].sample(130.) + Vector3.UP * .5
	p.follow_car(OWNER, first)
	var u := p._units[OWNER]
	check(u.mode == Patrols.TRACKING and u.detour.size() > 2, "Missing long-distance route")
	var start := u.at
	p.tick(5., OBSERVER, 6)
	check(u.enabled and u.at.distance_to(start) > 5. and u.at.distance_to(start) < 40., "Invalid travel speed or shift change")
	var last := u.at
	p.follow_car(OWNER, stop)
	check(u.origin == stop and u.at == last and u.focus == stop, "Moving car did not update route in place")
	p.tick(4., OBSERVER, 6)
	var data: Dictionary = bytes_to_var(var_to_bytes(p.snapshot()))
	check(Patrols.valid(data), "Invalid long-distance checkpoint")
	var midway := u.at
	p.configure(field, SEED)
	p.restore(data)
	u = p._units[OWNER]
	check(u.mode == Patrols.TRACKING and u.at.is_equal_approx(midway) and u.focus == stop, "Continue shifted the crew")
	data.groups[OWNER].detour[1] = Vector2.INF
	check(not Patrols.valid(data), "Invalid trail vertex accepted")
	check(not p.reached_car(OWNER, stop), "Remote recovery")
	for frame in 5000:
		p.follow_car(OWNER, stop)
		p.tick(1. if u.crew.is_empty() else DT, OBSERVER, 6)
		if p.reached_car(OWNER, stop):
			break
	check(u.mode == Patrols.RECOVERING and p.reached_car(OWNER, stop), "Crew failed to drive then approach on foot")
	check(not p.get_child_count(), "Distant trip materialized rigs")
	p.finish_recovery(OWNER)
	p.tick(DT, OBSERVER, 6)
	check(u.mode == Patrols.DRIVING and Patrols.valid(p.snapshot()), "Failed to resume patrol")
	# An occupied car keeps moving even after the crew starts walking.
	p.arrange_car(stop - Vector3.RIGHT * 12., Vector3.RIGHT, OWNER)
	p.follow_car(OWNER, stop)
	p.tick(DT, OBSERVER)
	p.pursue(OWNER)
	p.resume_tracking(stop)
	check(u.mode == Patrols.RECOVERING and p.pursuing < 0 and u.focus == stop, "Lost driver interrupted nearby search")
	p.follow_car(OWNER, first)
	check(u.mode == Patrols.RETURNING, "Distant moving car left crew stranded on foot")
	p.tick(DT, OBSERVER)
	p.follow_car(OWNER, first)
	check(u.mode == Patrols.TRACKING and u.focus == first, "Crew failed to resume the road search")
	p.pursue(OWNER)
	p.resume_tracking(first)
	check(u.mode == Patrols.RETURNING and p.pursuing < 0, "Crew failed to return to its car after a distant pursuit")
	check_records(p)
	if not failures:
		print("PASS long-distance tracking, reroute, offscreen approach, recovery, ownership and Continue")
	quit(int(failures > 0))


func check_records(p: Patrols) -> void:
	var rides := Rides.new()
	var old := {"active": -1, "cars": {9: {"at": HERE, "yaw": 0.}}}
	var groups: Array = p.snapshot().groups
	groups[3].taken = true
	rides.restore(old, groups)
	check(rides.owner(9) == 3, "Missing single known owner from earlier save")
	groups[1].taken = true
	rides.restore(old, groups)
	check(rides.owner(9) == -1, "Guessed a crew from an ambiguous save")
	rides.cars[9].owner = 3
	rides.cars[10] = {"at": HERE, "yaw": 1., "owner": 3}
	rides.cars[11] = {"at": HERE, "yaw": 2., "owner": 4}
	check(rides.searches(HERE, 200.) == {3: 9, 4: 11}, "Conflicting crew assignments")
	check(rides.reclaim(9) and not rides.reclaim(9), "Repeated reclaim")
	check(rides.searches(HERE, 200.) == {3: 10, 4: 11}, "Second stolen car forgotten")
	rides.searches(OBSERVER, 200.)
	check(not rides.cars.has(9) and rides.cars.size() == 2, "Recovered car retention")

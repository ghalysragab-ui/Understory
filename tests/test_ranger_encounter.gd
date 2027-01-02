extends "test_park_watch.gd"
## Exercise the regular game input and HUD in an isolated walk.
const Ring := preload("res://forest/ranger_ring.gd")
const Zones := preload("res://fauna/inner_zones.gd")
const PROBES := [Vector2(-.3, -.3), Vector2(.3, -.3), Vector2(-.3, .3), Vector2(.3, .3), Ring.GEM, Vector2(0., -1.75)]


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 3:
		await physics_frame
	bind_session()
	session.set_process(false)
	session.encounter.set_process(false)
	var book: Trade = session.ledger
	book.credits = 50000
	book.xp = Trade._threshold(64)
	var original_xp := book.xp
	var spot: Vector3 = world.surface_point(Vector3(-13., 0., 9.))
	player.position = spot
	var forward := Vector3(-8., 0., -2.).normalized()
	team.arrange(spot - forward*4., forward)
	park.advance(0., false)
	var first: Dictionary = team.members(0)[0]
	var previous: Dictionary = team.snapshot()
	var e = session.encounter
	var seen := {}
	var equipment := 0
	session.equip(1)
	for i in PROBES.size():
		var expected := i if i < 5 else -1
		check(Ring.color(PROBES[i]) == expected, "Token color %d" % expected)
		inspect_token(first.art, PROBES[i])
		var person: Dictionary = park.subject(1., null)
		if person.is_empty():
			check(false, "No subject for token %d" % expected)
			continue
		var color := Ring.color(person.token)
		seen[color] = true
		check(color == expected, "Projected color %d gave %d" % [expected, color])
		check(person.group == 0 and person.member == 0, "Wrong model")
		# Passive view and HUD refresh never spend an effect.
		panel._refresh = 0.
		panel._process(.1)
		check(panel._ranger and team.condition(0, 0).hp == 100., "Passive HUD")
		e.cooldown = 0.
		player.hunt_requested.emit(true)
		e.charge = .4
		player.hunt_requested.emit(false)
		check(e.last_zone == expected, "HUD color %d" % expected)
		var state = team.condition(0, 0)
		var factor: float = Zones.FACTORS[expected] if expected >= 0 else 1.
		var score: float = e.event_points(.4, book.stats(1)[2], person.framing)
		check(is_equal_approx(state.hp, maxf(0., 100. - factor * score)), "Immediate score %d" % expected)
		check(state.left > 0., "No timed effect")
		if i == 1:
			panel._refresh = 0.
			panel._process(.1)
			await shot("status", "patrol")
		team.restore(previous)
		park.advance(0., false)
	check(seen.size() == 6, "All five colors and ordinary events")
	for id in Trade.GEAR:
		if not book.owns(id):
			check(book.buy(id), "Purchase %d" % id)
		session.equip(id)
		inspect_token(first.art, PROBES[0])
		e.cooldown = 0.
		player.hunt_requested.emit(true)
		if e.charge >= 0.:
			e.charge = 1.
		player.hunt_requested.emit(false)
		var state = team.condition(0, 0)
		check(e.cooldown > 0. and state.hp < 100., "Equipment %d" % id)
		var after: Dictionary = state.snapshot()
		player.hunt_requested.emit(true)
		player.hunt_requested.emit(false)
		check(after == state.snapshot(), "Duplicate %d" % id)
		for i in range(1, 4):
			check(team.condition(0, i).hp == 100., "Unrelated teammate")
		team.restore(previous)
		park.advance(0., false)
		equipment += 1
	check(book.tracks.is_empty() and book.records.is_empty() and book.xp == original_xp, "No wildlife entries or rewards")
	for i in 4:
		team.apply_points(0, i, 100., -1)
	park.advance(0., false)
	check(not park.subject(1., null), "Inactive member selected")
	check(park.patrols.vacant(0), "Unclaimed vehicle")
	check(session.save() and Watch.valid(park.snapshot()), "Saved full crew")
	world.clock.day += 1
	park.advance(0., false)
	check(not team.vacant(0) and team.condition(0, 0).hp == 100., "Calendar reset")
	if not failures:
		print("PASS %d equipped items, six results, passive HUD, cooldown, independent HP and calendar respawn" % equipment)
	quit(int(failures > 0))


func inspect_token(model: Node3D, at: Vector2) -> void:
	var camera: Camera3D = player.camera
	var origin := Ring.center(model)
	camera.look_at(origin)
	for i in 2:
		camera.look_at(origin + (camera.global_basis.x * at.x + camera.global_basis.y * at.y) * Ring.RADIUS)

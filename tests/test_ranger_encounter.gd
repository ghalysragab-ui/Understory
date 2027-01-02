extends "test_park_watch.gd"
## Exercise the regular game input and HUD in an isolated walk.
const Ring := preload("res://forest/ranger_ring.gd")
const Zones := preload("res://fauna/inner_zones.gd")
const PROBES := [Vector2(-.3, -.3), Vector2(.3, -.3), Vector2(-.3, .3), Vector2(.3, .3), Vector2.ZERO, Vector2(0., -1.75)]


func run() -> void:
	var sample := Vector2(0., 2.1)
	var strand := Ring.pearls(sample)
	for sign_y in [-1., 1.]:
		check(Ring.color(Vector2(.34, sign_y * 1.39), sample, strand) == -1, "Obsolete fixed yellow token")
	check(Ring.color(sample + Vector2.RIGHT * .32, sample, strand) == Zones.YELLOW and
		Ring.color(sample + Vector2.RIGHT * .34, sample, strand) == -1, "Yellow enlargement")
	check(Ring.color(Vector2(.99, 0.), sample, strand) == 1 and
		Ring.color(Vector2(1.01, 0.), sample, strand) == -1, "Unchanged disc radius")
	for x in range(-8, 9):
		check(Ring.color(Vector2(.1 * x, .3), sample, strand) == Zones.RED, "Continuous upper red half")
		check(Ring.color(Vector2(.1 * x, -.3), sample, strand) == int(x > 0), "Pink and blue below red")
	for pearl in strand:
		check(Ring.color(pearl, sample, strand) == Zones.YELLOW, "Missing yellow pearl")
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
		var expected: int = [0, 1, 2, 2, 4, -1][i]
		if expected == Zones.YELLOW:
			var head: MeshInstance3D = first.art._head
			player.camera.look_at(head.to_global(Zones.head_center(head.mesh)))
		else:
			inspect_token(first.art, PROBES[i])
		var person: Dictionary = park.subject(1., null)
		if person.is_empty():
			check(false, "No subject for token %d" % expected)
			continue
		var color := Ring.color(person.token, person.gem, Ring.pearls(person.gem))
		if expected == Zones.YELLOW:
			check(person.token.distance_to(person.gem) < .001, "Projected yellow center")
		seen[color] = true
		check(color == expected, "Projected color %d gave %d" % [expected, color])
		check(person.group == 0 and person.member == 0, "Wrong model")
		# Passive view and HUD refresh never spend an effect.
		panel._refresh = 0.
		panel._process(.1)
		check(panel._ranger and team.condition(0, 0).hp == team.MAX_HP, "Passive HUD")
		e.cooldown = 0.
		player.hunt_requested.emit(true)
		e.charge = .4
		player.hunt_requested.emit(false)
		check(e.last_zone == expected, "HUD color %d" % expected)
		check(team.pursuing == 0 and park.remembered == 0 and park._cooldown[0] == 0.,
			"Immediate crew response to an accepted ranger hit")
		check(e.zone_title == ["Pink zone", "Blue zone", "Heartshot", "Heartshot", "Headshot", ""][i],
			"Ranger event title %d" % i)
		var state = team.condition(0, 0)
		var factor: float = Zones.FACTORS[expected] if expected >= 0 else 1.
		var score: float = e.event_points(.4, book.stats(1)[2], person.framing)
		check(is_equal_approx(state.hp, maxf(0., team.MAX_HP - factor * score)), "Immediate score %d" % expected)
		check(state.left > 0., "No timed effect")
		if i in [1, 3, 4]:
			panel._refresh = 0.
			panel._process(.1)
			await shot("status" if i == 1 else e.zone_title.to_lower(), "patrol")
		park.end_chase()
		team.restore(previous)
		park.advance(0., false)
	check(seen.size() == 5 and not seen.has(Zones.MINT), "Four ranger colors and ordinary events")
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
		check(e.cooldown > 0. and state.hp < team.MAX_HP, "Equipment %d" % id)
		check(team.pursuing == 0, "Missing crew response for item %d" % id)
		var after: Dictionary = state.snapshot()
		player.hunt_requested.emit(true)
		player.hunt_requested.emit(false)
		check(after == state.snapshot(), "Duplicate %d" % id)
		for i in range(1, 4):
			check(team.condition(0, i).hp == team.MAX_HP, "Unrelated teammate")
		park.end_chase()
		team.restore(previous)
		park.advance(0., false)
		equipment += 1
	# A fresh hit can end a paid departure even when the first member
	# withdraws immediately. The remaining three must still respond.
	session.equip(1)
	team.apply_points(0, 0, team.MAX_HP - .1, -1)
	team.dismiss(0)
	inspect_token(first.art, PROBES[0])
	e.cooldown = 0.
	e.attempt(1.)
	check(team.condition(0, 0).hp == 0. and team.pursuing == 0 and not team.dismissed(0),
		"Survivors did not respond to a new incident during departure")
	park.end_chase()
	team.restore(previous)
	park.advance(0., false)
	check(book.tracks.is_empty() and book.records.is_empty() and book.xp == original_xp, "No wildlife entries or rewards")
	for i in 4:
		team.apply_points(0, i, team.MAX_HP, -1)
	park.advance(0., false)
	check(not park.subject(1., null), "Inactive member selected")
	check(park.patrols.vacant(0), "Unclaimed vehicle")
	check(session.save() and Watch.valid(park.snapshot()), "Saved full crew")
	world.clock.day += 1
	park.advance(0., false)
	check(not team.vacant(0) and team.condition(0, 0).hp == team.MAX_HP, "Calendar reset")
	if not failures:
		print("PASS %d equipped items, centered yellow, upper red half, popup labels, passive HUD, cooldown, independent HP and calendar respawn" % equipment)
	quit(int(failures > 0))


func inspect_token(model: Node3D, at: Vector2) -> void:
	var camera: Camera3D = player.camera
	var origin := Ring.center(model)
	camera.look_at(origin)
	for i in 2:
		camera.look_at(origin + (camera.global_basis.x * at.x + camera.global_basis.y * at.y) * Ring.RADIUS)

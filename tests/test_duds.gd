extends "test_pantry.gd"
## Two reproducible streams exercise both outcomes without changing the
## random generator used by the forest. Saves stay in the test's memory.
# First rolls are exactly 5 and 6 in Godot 4.7.2, either side of the cutoff.
const DUD_SEED := 39
const POWER_SEED := 28


func check_colours(player) -> void:
	var caps := Caps.new()
	for kind in Caps.NAMES.size():
		player.health.restore(31)
		player.stamina = .2
		player.exhausted = true
		var name: String = Caps.NAMES[kind]
		caps.clear_carried()
		caps._rolls.seed = DUD_SEED
		var site := {"kind": kind, "id": kind + 1}
		check(caps.harvest(site, player, 0.), name + " eaten in place")
		check(caps.last_dud and caps.trip_left == 60., name + " dud in place")
		check(not caps.has(kind) and not caps.harvest(site, player, 0.), name + " no power or repeat")
		check(player.health.points == 31 and player.stamina == .2 and player.exhausted, name + " no instant benefit")
		caps.clear_carried()
		caps._rolls.seed = DUD_SEED
		var state := caps._rolls.state
		site.id += 100
		check(caps.harvest(site, player, 0., true), name + " packed")
		check(caps.trip_left == 0. and caps._rolls.state == state, name + " storing does not roll")
		check(caps.eat(kind, player) and caps.last_dud and not caps.has(kind), name + " dud from pouch")
		state = caps._rolls.state
		check(not caps.eat(kind, player) and caps._rolls.state == state, name + " no reroll on empty pouch")
		check(player.health.points == 31 and player.stamina == .2 and player.exhausted, name + " no instant pouch benefit")
		caps._rolls.seed = POWER_SEED
		caps.pouch[kind] = 1
		check(caps.eat(kind, player) and not caps.last_dud and caps.has(kind), name + " normal power can still start")
		check(caps.trip_left == 60., "Successful bite does not clear a trip")
		caps.advance(2., player.health)
		var powers := caps.remaining.duplicate()
		caps._rolls.seed = DUD_SEED
		caps.pouch[kind] = 1
		check(caps.eat(kind, player) and caps.trip_left == 60. and caps.remaining == powers, "Dud refreshes only hallucinations")
		# Check each colour against a different reproducible sequence.
		caps._rolls.seed = 301 + kind
		var duds := 0
		for bite in 10000:
			caps.pouch[kind] = 1
			caps.eat(kind, player)
			duds += int(caps.last_dud)
		check(abs(duds - 500) < 100, "%s had %d duds in 10,000" % [name, duds])
	player.health.restore(100)
	player.stamina = 1.
	player.exhausted = false


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	freeze()
	check_colours(world.player)
	stand(Vector2(0., 27.65), -.13)
	var caps: Caps = world.player.caps
	caps._rolls.seed = DUD_SEED
	tap(KEY_F)
	check(caps.picked.has(1) and caps.trip_left == 60. and not caps.vision(), "F consumes the Moonbell without night vision")
	check("Hallucinations" in panel._note and "Night vision" not in panel._note and "less motion" not in panel._note, "Dud notice replaces bonus")
	var saved: Dictionary = session.saves.latest(world, session.ledger)
	check(saved.caps == caps.snapshot(), "Immediate autosave after a dud")
	for value in [NAN, INF, -1., 60.1, 9, "5"]:
		var broken := saved.duplicate(true)
		broken.caps.trip_left = value
		check(not session.saves._valid(broken, world, session.ledger), "Invalid trip duration rejected")
	saved.caps.erase("trip_left")
	check(session.saves._valid(saved, world, session.ledger), "Older seven-colour save still works")
	tap(KEY_I)
	session._physics_process(15.)
	tap(KEY_I)
	check(caps.trip_left == 60., "Inventory pauses hallucinations")
	var previous := Engine.time_scale
	Engine.time_scale = .2
	session._physics_process(.2)
	Engine.time_scale = previous
	check(is_equal_approx(caps.trip_left, 59.), "One real second during slow motion")
	check(session.save(), "Mid-effect save")
	await load_game()
	tap(KEY_ENTER)
	freeze()
	caps = world.player.caps
	check(is_equal_approx(caps.trip_left, 59.) and not caps.vision(), "Continue restores the remaining effect")
	caps._rolls.seed = DUD_SEED
	stash(Caps.HEAL)
	world.player.health.restore(41)
	tap(KEY_I)
	tap(KEY_C)
	tap(KEY_ENTER)
	check(caps.pouch[Caps.HEAL] == 0 and caps.trip_left == 60. and "Roseheart dud" in panel._note, "Enter eats the stored dud")
	check(not caps.has(Caps.HEAL) and world.player.health.points == 41, "No healing after a dud")
	check(session.saves.latest(world, session.ledger).caps == caps.snapshot(), "Pouch consumption saves the new timer")
	for frame in 3599:
		check(not caps.advance(DT, world.player.health), "No early expiry")
	check(caps.advance(DT, world.player.health) and caps.trip_left == 0., "Hallucinations expire after exactly 60 seconds")
	check(not caps.advance(DT, world.player.health) and not caps.snapshot().has("trip_left"), "No residual timer or repeat expiry")
	if not failures:
		print("PASS all seven dud rates, both eating routes, refresh, 60 real seconds, pause, expiry and Continue")
	quit(int(failures > 0))

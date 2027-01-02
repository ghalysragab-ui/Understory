extends "test_expedition.gd"
## UI, position and input all go through the real expedition. Only this
## SceneTree's memory is used for saves. The slot is reopened after harvest.
const Caps := preload("res://forest/caps.gd")
const Glade := preload("res://forest/glade_lights.gd")
const DT := 1. / 60.


func cluster(id: int) -> Dictionary:
	for c in world.forest_lights.clusters:
		if c.id == id:
			return c
	return {}


func stand(at: Vector2, pitch := -.61) -> void:
	var p = world.player
	p.position = world.floor_point(at.x, at.y)
	p.rotation.y = 0.
	p.camera.rotation.x = pitch
	world.stream_ground(p.position)
	world.forest_lights.update_patches(p.position)
	world.minimap._process(.21)
	world._process(0.)
	panel._process(.11)


func freeze():
	for actor in [world.player, session, world.wildlife, world.river_life]:
		actor.set_physics_process(false)
	session.set_process(false)
	world.clock.cycling = false


func approach(kind: int):
	var point: Vector2 = Glade.BANKS[kind]
	stand(point + Vector2.DOWN * .83)
	var expected := kind + 1
	if session.nearby_cap().get("id", -1) != expected:
		stand(point + Vector2.DOWN * .35, -1.15)
	check(session.nearby_cap().get("id", -1) == expected, "Reachable " + Caps.NAMES[kind])
	check(panel._pickup.contains(Caps.NAMES[kind]), "Prompt " + Caps.NAMES[kind])
	tap(KEY_F)
	check(cluster(expected).is_empty(), "Picked colony hidden")
	check(world.player.caps.has(kind), "Power active " + Caps.NAMES[kind])


func run():
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	freeze()
	world.weather.select_preset(5)
	world.clock.select_preset(3)
	world.clock.advance(3.)
	var caps: Caps = world.player.caps
	caps._rolls.seed = 1 # Normal powers. The dud cases run separately.
	var store = session.saves
	var ledger = session.ledger
	var old: Dictionary = store.latest(world, ledger)
	old.erase("caps")
	old.erase("stun")
	check(store._valid(old, world, ledger), "Older walk opens")
	check(session.nearby_cap().is_empty(), "No remote pickup")
	tap(KEY_F)
	check(panel.trading and not caps.picked, "Desk still has priority")
	tap(KEY_ESCAPE)
	tap(KEY_SLASH)
	tap(KEY_LEFT)
	check(session.controls.page == 3, "Mushroom guide in both directions")
	await shot("guide", "caps")
	tap(KEY_ESCAPE)
	stand(Vector2(0., 27.65), -.13)
	check(session.nearby_cap().get("id", -1) == 1, "Walk straight off landing to first Moonbell")
	world.player.rotation.y = PI
	check(session.nearby_cap().is_empty(), "Cannot reach behind your back")
	world.player.rotation.y = 0.
	world.player.flying = true
	check(session.nearby_cap().is_empty(), "No picking in flight")
	world.player.flying = false
	stand(Glade.BANKS[0] + Vector2.DOWN * 1.13, -.77)
	await shot("pick", "caps")
	stand(Vector2(0., 27.65), -.13)
	var moon := cluster(1)
	tap(KEY_F)
	check(caps.vision() == 1 and session.instruments._mode == 1 and session.instruments._lens.visible, "Blue gives night vision without kit")
	check(not cluster(1) and not caps.harvest(moon, world.player, 0.), "No repeat harvest")
	check(ledger.vision == 0 and ledger.kit.is_empty(), "Temporary sight leaves ownership alone")
	check(store.latest(world, ledger).caps.picked.has(1), "Immediate harvest autosave")
	stand(Vector2(0., 27.65), -.16)
	await shot("night", "caps")
	tap(KEY_I)
	session._physics_process(15.)
	session.instruments._process(.1)
	check(caps.remaining[0] == 90. and not session.instruments._lens.visible, "Read pack with clear vision and paused timer")
	tap(KEY_I)
	session.instruments._process(.1)
	check(session.instruments._lens.visible, "Return to night vision without kit")
	session._physics_process(5.)
	check(caps.remaining[0] == 85., "Five walking seconds")
	approach(Caps.HEAT)
	check(caps.vision() == 2 and not caps.has(Caps.NIGHT) and session.instruments._mode == 2, "Orange replaces blue")
	stand(Glade.BANKS[1] + Vector2.DOWN, -.28)
	await shot("heat", "caps")
	approach(Caps.FOCUS)
	var e = session.encounter
	check(e.deep_focus and e.breath == ledger.breath_max() * 2., "Full reserve doubles")
	# The keyboard path into the game can leave the desktop mouse free.
	# Click to capture it exactly as a player would before using focus.
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		click(root.get_visible_rect().get_center())
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Pointer captured for focus")
	tap(KEY_E)
	key(KEY_SHIFT, true)
	session._process(.1)
	check(Engine.time_scale == .2 and e.steady, "One-fifth time on Shift")
	session._physics_process(.2)
	check(is_equal_approx(caps.remaining[Caps.FOCUS], 89.), "Cap timer ignores slow time")
	e.update_focus(5.89, true)
	check(e.steady and is_equal_approx(e.breath, .01), "Six seconds at level one")
	e.update_focus(.01, true)
	check(not e.steady and Engine.time_scale == 1., "Clean exhaustion")
	key(KEY_SHIFT, false)
	e.update_focus(12., false)
	tap(KEY_E)
	approach(Caps.QUIET)
	check(is_equal_approx(world.player.noise_gain(), .5), "Walking half as loud")
	key(KEY_C, true)
	check(is_equal_approx(world.player.noise_gain(), .11), "Crouched footstep")
	key(KEY_C, false)
	world.player.exhausted = true
	world.player.stamina = 0.
	approach(Caps.ENERGY)
	check(not world.player.exhausted and world.player.stamina == 1., "Refills stamina")
	world.player._endurance(12., Vector3.FORWARD * 70., true, false)
	check(world.player.stamina == 1., "Sprinting uses no stamina")
	world.player.health.restore(23)
	approach(Caps.HEAL)
	check(world.player.health.points == 43, "Immediate twenty HP")
	session._physics_process(2.25)
	check(world.player.health.points == 45, "One HP each second even before ordinary healing")
	check(caps.picked.size() == 6 and caps.remaining.count(0.) == 2, "Five effects coexist")
	await shot("powers", "caps")
	tap(KEY_P)
	var data: Dictionary = store.latest(world, ledger)
	check(data.caps == caps.snapshot(), "Save timers and removed colonies")
	var malformed := data.duplicate(true)
	for fault in [NAN, -1., 91., "test", 12]:
		malformed.caps.remaining[2] = fault
		check(not store._valid(malformed, world, ledger), "Reject damaged timer")
	malformed = data.duplicate(true)
	malformed.caps.remaining[0] = 20.
	check(not store._valid(malformed, world, ledger), "Reject simultaneous vision modes")
	malformed = data.duplicate(true)
	malformed.caps.picked[-42] = 0.
	check(not store._valid(malformed, world, ledger), "Invalid colony ID")
	store.restore(old, world, ledger)
	check(not caps.picked and caps.remaining.count(0.) == Caps.NAMES.size(), "No effects in older save")
	await load_game()
	tap(KEY_ENTER)
	freeze()
	caps = world.player.caps
	caps._rolls.seed = 1
	e = session.encounter
	check(caps.snapshot() == data.caps, "Continue restores all six colonies and exact remaining time")
	check(session.instruments._mode == 2 and e.breath == 6., "Continue restores sight and breath")
	stand(Vector2(0., 27.65))
	check(not cluster(1), "Continue cannot duplicate harvested cluster")
	tap(KEY_K)
	check(not caps.vision() and session.instruments._mode == 0, "K ends borrowed vision")
	world.clock.elapsed_days += .99
	session._physics_process(.1)
	check(not cluster(1), "No early regrowth")
	world.clock.elapsed_days += .02
	session._physics_process(.1)
	check(cluster(1) == moon and caps.picked.is_empty(), "Exact location regrows after one forest day")
	tap(KEY_E)
	key(KEY_SHIFT, true)
	e.update_focus(2., true)
	caps.remaining[Caps.FOCUS] = .25
	session._physics_process(.05)
	check(is_equal_approx(e.breath, 2.) and e.steady and Engine.time_scale == .4, "Expiry mid-breath restores speed and remaining fraction")
	key(KEY_SHIFT, false)
	e.update_focus(DT, false)
	tap(KEY_E)
	check(Engine.time_scale == 1., "Normal time restored on release")
	session.ledger.kit.append(Trade.NIGHT)
	session.ledger.vision = 1
	approach(Caps.HEAT)
	check(session.instruments._mode == 2 and session.ledger.vision == 1, "Temporarily override owned goggles")
	session._physics_process(100.)
	check(session.instruments._mode == 1 and caps.remaining.count(0.) == Caps.NAMES.size(), "Previous goggles return on expiry")
	check(world.player.noise_gain() == 1. and world.player.health.points <= 100, "Normal gait and capped health")
	if not failures:
		print("PASS all six real pickups, timed powers, unscaled Shift, expiry, gear, validation, Continue and regrowth")
	quit(int(failures > 0))

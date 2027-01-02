extends "test_river_access.gd"
## Use the normal walk and observation UI. Freeze elapsed encounter time
## to compare the immediate score with the displayed change in health.
const Animal := preload("res://fauna/animal.gd")
const Zones := preload("res://fauna/inner_zones.gd")
const ARROWS := [KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT]
var colored_events := 0


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	world.wildlife.population_seed = 61283
	freeze()
	session.encounter.set_process(false)
	for index in 5:
		for base: float in [0., 7., 31.25, 100.]:
			var adjusted: float = session.encounter.zone_score(base, index)
			check(is_equal_approx(adjusted, base * [1.25, 1.25, 2.50, 1.10, 3.00][index]), "Scale %d" % index)
			check(session.encounter.zone_time > 0. and session.encounter.last_zone == index, "Feedback %d" % index)
			check(session.encounter.zone_title == ["Pink zone", "Blue zone", "Heart shot", "Mint zone", "Headshot"][index],
				"Wildlife label %d" % index)
	for index in [-1, 5, 99]:
		check(session.encounter.zone_score(19.5, index) == 19.5 and session.encounter.zone_time == 0., "Unmodified base outside zones")
		check(session.encounter.zone_title.is_empty(), "Stale popup after ordinary event")
	configured_power()
	timed_effects()
	await forest()
	if not failures:
		for kind in [River.HIPPO, River.NILE, 0, 1, 2]:
			await swimmer(kind)
	check(book.valid(book.snapshot(world.inventory.slots)), "Valid save after zone events")
	check(colored_events > 0, "No colors registered on active models")
	print("Colored events ", colored_events)
	if not failures:
		print("PASS hidden zones, primary input, arrows, camera, saves, forest and five river residents")
	quit(int(failures > 0))


# The reference values precede the global power reduction. Keep this
# check independent of the production scale and the live player's loadout.
func configured_power() -> void:
	var reference := {1: 39, 2: 56, 3: 75, 4: 108, 10: 65, 11: 82,
		20: 47, 21: 60, 22: 63, 23: 95, 24: 85, 25: 89,
		26: 90, 27: 118, 28: 103, 29: 106, 30: 133, 31: 116}
	var ledger := Trade.new()
	var count := 0
	for id in Trade.GEAR:
		for rank in 4:
			ledger.ranks[id] = rank
			for mode in Trade.MODE.size():
				ledger.modes[id] = mode
				for option in Trade.AMMO.size():
					ledger.ammo[id] = option
					var old: float = reference[id] + rank * 6 + [0, -13, 0][mode] + [0, -9, 18][option]
					var power: float = ledger.stats(id)[2]
					check(power == old * .75, "Power %d/%d/%d/%d" % [id, rank, mode, option])
					var score: float = session.encounter.event_points(.5, power, .8)
					check(is_equal_approx(score, old * .75 * .65), "Apply reduction once")
					count += 1
	check(count == 648, "All power settings")
	print("Checked %d power settings" % count)


func timed_effects() -> void:
	for kind: int in [Animal.H.GORILLA, River.BASE]:
		var baseline := {"item": {"kind": kind}, "progress": .15}
		Trade.Bleeding.begin(baseline, 0., 0., 1.)
		for color in [-1, 0, 1, 2, 3, 4]:
			var t := {"item": {"kind": kind}, "progress": .15}
			Trade.Bleeding.begin(t, 0., 0., Zones.rate_factor(color))
			var rate: float = baseline.loss_rate * [.5, 2., 2., 2., 1., 1.][color + 1]
			check(is_equal_approx(t.loss_rate, rate) and t.health == baseline.health, "Independent timer rate")
			Trade.Bleeding.advance(t, .75)
			check(is_equal_approx(t.health, baseline.health - .75 * rate), "Elapsed-time scaling")
			t.progress = .2
			Trade.Bleeding.begin(t, .15, 0., Zones.rate_factor(color))
			var fresh := {"item": {"kind": kind}, "progress": .2}
			Trade.Bleeding.begin(fresh, 0., 0., Zones.rate_factor(color))
			check(is_equal_approx(t.loss_rate, fresh.loss_rate), "No multiplier stacking")


func sample() -> void:
	for i in 8:
		panel._process(.1)
	panel._duration = 0.
	panel.queue_redraw()


func check_arrows() -> void:
	var before := book.snapshot(world.inventory.slots)
	var hp: int = player.health.points
	var energy: float = player.stamina
	for code in ARROWS:
		tap(code)
	check(before == book.snapshot(world.inventory.slots), "On-foot arrow keys leave the ledger unchanged")
	check(player.health.points == hp and player.stamina == energy, "Arrows grant no recovery")


func checkpoint() -> Trade:
	check(session.save(), "Save live encounter")
	var data: Dictionary = session.saves.latest(world, book)
	var restored := Trade.new()
	var slots: Array[StringName] = []
	restored.restore(data.trade, slots)
	return restored


func normal_event(in_river: bool) -> float:
	var encounter = session.encounter
	encounter.cooldown = 0.
	var count := book.tracks.size()
	var status := book.river_hp.duplicate(true)
	primary(true)
	# Keep a live forest record available for the save/restore checks.
	for i in (36 if in_river else 4):
		encounter.update_focus(.1, false)
	check(book.tracks.size() == count and book.river_hp == status, "Holding input alone is passive")
	var energy: float = encounter.charge
	primary(false)
	var framing: float = session.river.notes.framing if in_river else encounter.focus
	var base: float = encounter.event_points(energy, book.stats(book.equipped)[2], framing)
	var index: int = encounter.last_zone
	check(index >= -1 and index < Zones.FACTORS.size(), "Known zone or base result")
	check((encounter.zone_time > 0.) == (index >= 0), "Feedback only for hidden zones")
	if index < 0 or index >= Zones.FACTORS.size():
		return base
	colored_events += 1
	return base * Zones.FACTORS[index]


func forest() -> void:
	player.position = world.floor_point(-30.8, .47)
	world.stream_ground(player.position)
	world.weather.select_preset(5)
	world._process(0.)
	await physics_frame
	await physics_frame
	var a := Animal.new()
	world.wildlife.add_child(a)
	var spot: Vector3 = world.floor_point(-33.54, .47)
	if not a.setup(world, Animal.H.GORILLA, spot, 913, 0):
		check(false, "Place forest resident")
		return
	a.position = a._floor(spot)
	a.rotation.y = -PI * .5 + .56
	world.wildlife.active.append(a)
	player.camera.look_at(session.encounter._centre(a))
	sample()
	if panel._target.get("kind") != a.kind:
		check(false, "Missing forest sighting")
		return
	check(book.xp == 0 and book.tracks.is_empty() and book.sightings.has(a.kind), "Passive sighting")
	check_arrows()
	await shot("forest", "zones")
	tap(KEY_ENTER)
	var fov: float = player.camera.fov
	tap(KEY_UP)
	check(session.camera.raised and player.camera.fov < fov and book.tracks.is_empty(), "Camera owns zoom")
	tap(KEY_ENTER)
	player.body.hide()
	session.encounter.set_process(false)
	tap(KEY_SLASH)
	tap(KEY_RIGHT)
	check(session.controls.visible and session.controls.page == 1 and book.tracks.is_empty(), "Help owns navigation")
	tap(KEY_ESCAPE)
	sample()
	var item := Trade.Value.describe(a)
	var expected := normal_event(false)
	print("Forest event ", session.encounter.last_zone, " scaled points ", expected)
	var trail: Dictionary = session.encounter.track_for(item.id)
	if not trail:
		check(false, "Missing forest HP record")
		return
	var loss: float = Trade.max_health(item.grams, item.kind) * (1. - trail.health)
	check(is_equal_approx(loss, expected) and book.xp == 0, "Forest zone scaling")
	check(a.rig.coat_mark != null, "Cosmetic stamp remains independent")
	var baseline := {"item": trail.item, "progress": trail.progress}
	Trade.Bleeding.begin(baseline, 0., 0., 1.)
	check(session.encounter.last_zone == 2 and is_equal_approx(trail.loss_rate, baseline.loss_rate * 2.), "Red event timer")
	var remaining: float = trail.health
	primary(true)
	primary(false)
	check(remaining == trail.health, "No duplicate forest event")
	panel._process(.1)
	await shot("forest-result", "zones")
	var saved := checkpoint()
	check(saved.tracks.size() == 1 and saved.tracks[0].health == remaining, "Forest HP round trip")


func swimmer(kind: int) -> void:
	# The fixture freezes the encounter timer across staged visits.
	session.encounter.zone_time = 0.
	var resident = find_resident(kind)
	var label: String = River.NAMES[kind]
	if not resident:
		check(false, "Place " + label)
		return
	var id: int = resident.family.key()
	var fish := kind < River.HIPPO
	var at: Vector3 = resident.position
	var offset := Vector3(.09, .31, .15) if fish else Vector3(2.3, 1.6, -.8)
	if not fish:
		at.y += (1.34 if kind == River.HIPPO else .5) * resident.rig.scale.y
	if kind == River.HIPPO:
		offset = Vector3(-3.8, 1.6, -1.45)
		resident.rotation.y = .33
		world.stream_ground(at + offset)
	player.position = at + offset - Vector3.UP * player.EYE
	player.camera.global_position = at + offset
	player.camera.look_at(at)
	var prior := book.xp
	sample()
	if session.river.notes.subject != resident:
		check(false, "Missing river sighting " + label)
		return
	check(book.xp == prior and not book.river_hp.has(id), "Passive river observation " + label)
	check_arrows()
	if kind == River.HIPPO:
		await shot("river", "zones")
	var maximum: float = session.river._max_hp
	var expected := normal_event(true)
	print(label, " event ", session.encounter.last_zone, " scaled points ", expected)
	var score := book.xp
	var loss := book.river_loss(id, world.clock.elapsed_days)
	primary(true)
	primary(false)
	check(score == book.xp and loss == book.river_loss(id, world.clock.elapsed_days), "No duplicate event " + label)
	if maximum <= expected:
		check(book.river_taken.has(id) and book.xp > prior, "Single award " + label)
	else:
		check(is_equal_approx(loss, expected) and prior == score, "River zone scaling " + label)
		check("%d / %d HP" % [ceili(maximum - loss), ceili(maximum)] in session.river.prompt(session), "Remaining HP " + label)
	if kind == River.HIPPO:
		panel._process(.1)
		await shot("river-result", "zones")
		check(checkpoint().river_hp == book.river_hp, "River HP round trip")

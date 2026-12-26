extends "test_dev_panel.gd"
## Use real placements and panel input. Keep the forest date held while
## previewing only the temporary families.
const H := preload("res://fauna/habitats.gd")


func run() -> void:
	var world = load("res://walk.tscn").instantiate()
	var wild = world.wildlife
	wild.population_seed = 5481
	root.add_child(world)
	menu = world.inventory
	panel = menu.tools
	var dev = world.developer
	dev._random.seed = 5481
	for i in 3:
		await physics_frame
	check(dev.preview_guest_day() == "", "Guest preview disabled by default")
	tap(KEY_I)
	tap(KEY_F2)
	check(panel.shown and dev.enabled, "Entered developer tools")
	dev.set_hour(12.5)
	var stamp: float = world.clock.elapsed_days
	var day: int = world.clock.day
	var wild_families: Dictionary = wild.save_state().families
	tap(KEY_J)
	check(dev.count == 0 and not panel.status.is_empty(), "Empty preview has feedback")
	panel._select(H.LEOPARD)
	button(panel.SPAWN)
	check(dev.count == 1 and wild.guest_families.size() == 1, "Single animal registered once")
	button(panel.CLEAR)
	check(wild.guest_families.is_empty(), "Cleared single family")

	world.player.rotation.y = 0.
	panel._select(H.GORILLA)
	button(panel.GROUP)
	check(dev.count >= 3 and wild.guest_families.size() == 1, "One gorilla troop and no duplicate guide")
	if failures:
		quit(1)
		return
	var troop = wild.guest_families[0]
	var parents := {}
	for a in wild.guests:
		check(a in troop.residents and a.life in troop.family and a.staged, "Placed family registered")
		if not a.young:
			parents[a.life.individual] = a.female
	check(true in parents.values() and false in parents.values(), "Male and female adults")
	var count: int = dev.count
	var conceived := false
	var newborn
	for i in 180:
		if i == 0:
			button(panel.FAMILY_DAY)
		else:
			tap(KEY_J)
		if troop.nest.due >= 0.:
			conceived = true
		for guest in wild.guests:
			if guest.life.mother >= 0:
				newborn = guest
				break
		if newborn:
			print("Placed gorilla birth on preview day ", i + 1, "   ", panel.status)
			break
	check(conceived and newborn != null and dev.count == count + 1, "Pregnancy followed by a birth")
	if newborn:
		check(newborn.young and newborn.staged and newborn in wild.active, "Active staged juvenile")
		check(newborn in troop.residents and newborn.life in troop.family, "Child joins family")
		check(newborn.party == wild.guests[0].party and newborn.leader == wild.guests[0]
			and newborn in wild.guests[0].group, "Troop keeps its leader and recruits the newborn")
		check(parents.get(newborn.life.mother) == true and parents.get(newborn.life.father) == false,
			"Child linked to placed adults")
		check(troop.nest.rest_until > 0. and troop.nest.due < 0., "Rest period after birth")
		var maturity: float = newborn.maturity
		tap(KEY_J)
		check(newborn.maturity > maturity and dev.count == count + 1, "Young grow during rest")
	check(not panel.status.is_empty(), "Preview reports progress")
	check(stamp == world.clock.elapsed_days and day == world.clock.day and dev.hour == 12.5,
		"Preview leaves forest time unchanged")
	check(wild_families == wild.save_state().families, "Temporary guests stay out of the saved roster")
	var placed: Array = wild.guests.duplicate()
	button(panel.DISABLE)
	check(wild.guest_families.is_empty() and dev.count == 0, "Disable retires placed families")
	for a in placed:
		check(a not in wild.active and a.is_queued_for_deletion(), "No surviving temporary body")
	if not failures:
		print("PASS family registration, placement preview, offspring, forest isolation and cleanup")
	quit(1 if failures else 0)

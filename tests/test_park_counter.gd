extends "test_starter_barrow.gd"
## Run the real input, HUD, inventory and two-generation Continue flow with
## an isolated save. No debug input or placement is added to release builds.
const Watch := preload("res://forest/park_watch.gd")


func freeze() -> void:
	session.set_physics_process(false)
	world.player.set_physics_process(false)
	world.clock.set_hour(14.)
	world.weather.select_preset(5)


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 4:
		await physics_frame
	freeze()
	session.equip(0)
	var p = world.player
	var watch: Watch = session.park
	var book: Trade = session.ledger
	var spot: Vector3 = world.surface_point(Vector3(-13., 0., 9.))
	p.position = spot
	var facing := Vector3(-8., 0., -2.).normalized()
	p.look_at(spot - facing)
	watch.patrols.arrange(spot - facing*4., facing)
	check(not watch.counter(), "No action outside pursuit")
	watch._pursue(0, spot)
	watch.advance(.01, true)
	await process_frame
	await process_frame
	check(session.park_meter.visible and session.park_meter._hp.count(300) == 4, "Four live bars")
	await shot("start", "counter")
	p.stamina = .1
	tap(KEY_TAB)
	check(watch.patrols.members(0)[0].hp == 300, "Blocked on low stamina")
	p.stamina = 1.
	tap(KEY_TAB)
	tap(KEY_TAB)
	check(watch.patrols.members(0).all(func(m): return m.hp == 250), "One counter despite double tap")
	check(is_equal_approx(p.stamina, .84), "Single stamina debit")
	watch.advance(.1, true)
	await process_frame
	await shot("partial", "counter")
	check(session.save(), "Save mid-pursuit")
	await load_game()
	tap(KEY_ENTER)
	freeze()
	watch = session.park
	p = world.player
	book = session.ledger
	check(watch.patrols.members(0).all(func(m): return m.hp == 250), "HP across Continue")
	check(watch.counter_delay > 0. and not watch.counter(), "Cooldown across Continue")
	for remaining in [200, 150, 100, 50, 0]:
		for i in 31:
			watch.advance(1. / 60., true)
		tap(KEY_TAB)
		for m in watch.patrols.members(0):
			check(m.hp == remaining, "Independent crew HP after counter")
	check(watch.patrols.vacant(0) and watch.patrols.pursuing == -1, "Car left behind")
	check(book.bribes_paid == 0 and book.credits == 100, "Counter costs no credits")
	await process_frame
	await process_frame
	check(not session.park_meter.visible, "No lingering counter prompt")

	book.credits = 50000
	book.xp = 1900
	check(book.buy(Trade.REINFORCEMENT) and book.expand_house(), "Vehicle and cabin upgrades")
	check(book.buy(Trade.NIGHT) and book.buy(Trade.LONGVIEW), "Field gear")
	book.vision = 1
	book.shortwing = true
	book.zoom_by_item[Trade.LONGVIEW] = 2
	book.supplies.count = [3, 2, 1, 1, 1]
	book.supplies.vest = true
	p.caps.pouch.fill(2)
	p.caps.remaining[0] = 30.
	p.caps.trip_left = 41.
	var stored := specimen(H.HOG, 67000.)
	stored.part = -1
	book.trophies.append(stored)
	book.mounts[0] = 0
	book.pack.append(specimen(0, 100.))
	var loose := place(H.SITATUNGA, 66000., Vector3.LEFT * 2.)
	var loaded := place(H.CHIMP, 34000., Vector3.BACK)
	loaded.loaded = true
	book.cart_at = spot - facing
	book.equipped = 0
	book.pushing = true
	session.haul.refresh()
	watch.patrols.arrange(spot - facing*4., facing, 1)
	watch._pursue(1, spot)
	var credits := book.credits
	session.park_contact(10)
	check(book.credits == credits and book.owns(1) and book.cart_count() == 1, "No loss before defeat")
	session.park_contact(120)
	check(watch.awaiting_bribe and not watch.counter() and book.credits == credits, "Decision blocks counter")
	tap(KEY_ESCAPE)
	check(book.credits == 0 and not book.owns(1) and not book.owns(Trade.LONGVIEW), "Gear and wallet cleared")
	check(book.pack.is_empty() and not book.pushing and book.cart_count() == 0, "Bag and cargo cleared")
	check(book.tracks.size() == 1 and book.tracks[0].item.id == loose.item.id, "Unattached world state kept")
	check(book.hotbar.count(0) == 6 and not book.shortwing and book.zoom_by_item.is_empty(), "Loadout cleared")
	check(book.kit.is_empty() and book.supplies.count.count(0) == 5 and not book.supplies.vest, "Supplies cleared")
	check(p.caps.pouch.count(0) == 7 and p.caps.remaining.count(0.) == 7 and p.caps.trip_left == 0., "Mushrooms and hallucinations cleared")
	check(p.position == p.START and p.health.points == 50, "Camp")
	check(book.valid(book.snapshot(book.slots)), "Loss is a valid save")
	# The fixture pauses physics. Advance the normal camp recovery past
	# the brief fade while the reason for returning is still on screen.
	p.health.advance(1.5, true)
	panel.queue_redraw()
	check(p.health.points == 65 and p.health.remaining < 2.75, "Camp recovery clears the fade")
	await shot("defeat", "counter")
	await load_game()
	tap(KEY_ENTER)
	book = session.ledger
	check(book.credits == 0 and book.hotbar.count(0) == 6 and not book.owns(1), "No restored loot on Continue")
	check(book.cart_tier() == 2 and book.house == 2 and book.xp == 1900, "Vehicle, home and XP survive")
	check(book.trophies.size() == 1 and book.mounts[0] == 0, "Cabin trophy kept")
	tap(KEY_F)
	check(session.purchase(1) and book.credits == 0 and book.hotbar[0] == 1, "Free desk reclaim")
	if not failures:
		print("PASS ranger HP, counter, cooldown, defeat loss, retained property, Continue and reclaim")
	quit(int(failures > 0))

extends "test_hauling.gd"
## Exercise real input, collision, map guidance, autosaves, and desk rewards.


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 6:
		await physics_frame
	var book: Trade = session.ledger
	var ui = session.atlas_book
	tap(KEY_I)
	var bag = world.inventory
	check(bag.visible, "Pack opened")
	tap(KEY_A)
	check(ui.visible and not ui.levels and not bag.is_processing_input(), "Atlas from pack")
	await shot("trails","atlas")
	tap(KEY_UP)
	check(ui.current == 7, "Arrow navigation")
	tap(KEY_ENTER)
	check(book.atlas.active < 0 and ui.visible, "Locked route")
	await shot("crown","atlas")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(not ui.visible and bag.visible and bag.is_processing_input(), "Return to inventory")
	tap(KEY_I)
	check(book.atlas.active == 0 and world.minimap._places(true).any(func(pin): return pin.kind == world.minimap.TRAIL), "First trail pinned")
	var cash := book.credits
	await shot("walk","atlas")
	tap(KEY_F1)
	check(ui.visible and ui.current == 0, "Direct shortcut")
	click(ui._origin + ui.APPLY.get_center()*ui._zoom)
	check(book.atlas.active < 0 and ui.visible, "Click pauses")
	tap(KEY_ENTER)
	await stop(0)
	check(book.atlas.step[0] == 1 and not book.xp, "First observation")
	if "--capture" not in OS.get_cmdline_user_args():
		if not await resume_walk():
			quit(1)
			return
		book = session.ledger
		ui = session.atlas_book
		check(book.atlas.active == 0 and book.atlas.step[0] == 1, "Continue on trail")
	await stop(1)
	await stop(2)
	check(book.atlas.active == -1 and book.atlas.done(0), "Walk finished")
	check(session.trail_display.hung == 1, "Copper loop medal awarded")
	check(book.xp == 150 and book.level() == 2 and book.credits == cash + 45, "Walk pay")
	tap(KEY_F1)
	click(ui._origin + ui.LEVELS.get_center()*ui._zoom)
	check(ui.levels, "Mouse opens levels")
	await shot("levels","atlas")
	for i in 2:
		tap(KEY_ENTER)
	check(book.credits == cash + 60 and book.atlas.claimed == 2, "Claim once")
	tap(KEY_LEFT)
	check(ui.spread == ui.CHAPTERS - 1, "Browse final rewards")
	await shot("master","atlas")
	tap(KEY_ESCAPE)
	if "--capture" not in OS.get_cmdline_user_args():
		if not await resume_walk():
			quit(1)
			return
		book = session.ledger
		check(session.trail_display.hung == 1, "Cabin medal persists")
		check(book.atlas.claimed == 2 and not book.claim_levels(), "No second claim after Continue")
		check(not book.atlas.select(0, world.clock.day), "Come back tomorrow")
		world.clock._add_days(1)
		check(book.atlas.select(0, world.clock.day), "Fresh day")
	if not failures:
		print("PASS Atlas walk, pack, checkpoints, modal controls, levels, map and grants")
	quit(1 if failures else 0)


func stop(index: int) -> void:
	var trail = session.ledger.atlas
	var player = world.player
	var site: Vector2 = trail.STOPS[0][index][1]
	player.position = world.surface_point(Vector3(site.x,0,site.y)) + Vector3.UP*.2
	player.velocity = Vector3.ZERO
	if index == 1:
		key(KEY_C, true)
	for i in 32:
		await physics_frame
		if player.is_on_floor():
			break
	check(player.is_on_floor(), "Solid ground at stop %d" % index)
	for i in 24:
		if trail.active != 0 or trail.step[0] > index:
			break
		session._follow_trail(.2, session._on_foot())
		if i == 6 and index == 1:
			await shot("observe","atlas")
		await physics_frame
	if index == 1:
		key(KEY_C, false)
	check(trail.active != 0 or trail.step[0] > index, "Reach stop %d, position %s, velocity %s, dwell %.2f" % [index,player.position,player.velocity,trail.dwell])

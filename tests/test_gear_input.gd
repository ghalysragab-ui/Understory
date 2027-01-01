extends "test_encounter.gd"
## Exercise the input and presentation paths for each unlocked design.
## No wildlife is needed to check the two types of arcade input.


func run() -> void:
	root.add_child(field)
	book.start([&"trail_map"])
	book.xp = Trade._threshold(Trade.MAX_LEVEL - 1)
	book.credits = 40000
	field.add_child(game)
	game.setup(field, book)
	game.feedback.connect(func(s): feedback.append(s))
	await physics_frame
	for id in Trade.GEAR:
		equip(id)
		check(game.art._holding and game.art._showing.x == id, "Equipped art %d" % id)
		game.toggle_aim()
		game.update_focus(.3, false)
		var style := Trade.archetype(id)
		var options := Trade.zoom_options(id)
		if options.is_empty():
			check(is_equal_approx(field.player.camera.fov, Encounter.BOW_FOV[style]), "Bow %d" % id)
		else:
			var visible := tan(deg_to_rad(field.player.camera.fov * .5))
			check(is_equal_approx(tan(deg_to_rad(33.5)) / visible, options[0]), "Default zoom %d" % id)
		var held := style in [1, 2, 10]
		var previous := feedback.size()
		game.primary(true)
		check((game.charge == 0.) == held, "Press %d" % id)
		check(feedback.size() == previous + int(not held), "Immediate action %d" % id)
		game.update_focus(1.2, false)
		game.primary(false)
		check(feedback.size() == previous + 1 and game.charge < 0., "One action %d" % id)
		game._cue()
		check(game._sounds.has(id), "Audio %d" % id)
	equip(0)
	check(not game.art.visible and not game.aiming and not game.steady, "Free hands")
	for i in 12:
		await process_frame
		OS.delay_msec(20)
	field.free()
	if not failures:
		print("PASS all 18 gear designs, input feedback, focus, cues and stowing")
	quit(int(failures > 0))

extends "test_photo_safari.gd"
## Start with an original six-print album. Use the main camera, actual clock,
## weather, resident fish and staged wildlife to earn both later lenses and a set.


func run() -> void:
	images = "--capture" in OS.get_cmdline_user_args()
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	world.wildlife.population_seed = 61283
	for i in 4:
		await physics_frame
	cam = session.camera
	p = world.player
	book = session.saves.album
	p.set_physics_process(false)
	world.wildlife.set_physics_process(false)
	world.river_life.set_physics_process(false)
	world.developer.set_enabled(true)
	world.developer._random.seed = 2819
	var blank := Image.create(480, 270, false, Image.FORMAT_RGB8)
	blank.fill(Color("103642"))
	var photo := Album.develop(blank)
	for id in Album.ROUTE:
		book.keep(id, 0, 8., "", photo)
	book.submit(0)
	var start_cash: int = session.ledger.credits
	tap(KEY_ENTER)
	await move_to(book.place(Album.RIDGE, 0), 1, 5)
	p.rotation.y = -1.26
	await expose(Album.RIDGE)
	await shoal()
	await animal(H.GORILLA, Album.FAMILY, 2, 3)
	check(session.ledger.xp == 0 and book.count() == 6, "No XP until filing new prints")
	await file(9, 6)
	await animal(H.HOG, Album.SHOWER, 2, 2)
	await animal(H.MOUSE, Album.TINY, 2, 4)
	await animal(H.CIVET, Album.NIGHT, 4, 2)
	await file(12, 7)
	check(session.gallery.hung == 63 and book.paid == 63, "Extra prints leave all six gallery positions intact")
	check(book.rank() == "Master of Ituri", "Master photographer")
	await animal(H.HORNBILL, Album.DAWN, 1, 2)
	await file(12, 7)
	await animal(H.GORILLA, Album.NOON, 2, 2)
	await progress(Album.NOON, "light-set")
	await animal(H.HOG, Album.DUSK, 3, 2)
	await animal(H.CIVET, Album.STARS, 4, 2)
	check(book.due() == 185 and book.due_xp() == 110, "Three new prints and one final set bonus")
	await progress(Album.STARS, "set-ready")
	await file(12, 7)
	tap(KEY_ENTER)
	check(session.ledger.xp == 650 and session.ledger.credits == start_cash + 795, "Folio and light set fees and XP")
	check(book.rank() == "Keeper of light" and book.sets == 1, "Final rank and repeatable set")
	if not failures and await resume_walk():
		book = session.saves.album
		check(session.gallery.hung == 63 and book.sets == 1 and book.count() == 12, "Reload a completed set")
		check(book.due() == 0 and book.due_xp() == 0 and book.available(Album.NOON, 0), "Fresh set and no extra fees")
		check(session.ledger.xp == 650 and session.ledger.credits == start_cash + 795, "Continue rewards")
		session.show_fieldwork(Album.FAMILY)
		await shot("master", "safari")
		session.board.select(Album.DAWN)
		await shot("another-set", "safari")
	if not failures:
		print("PASS specialist folio, lenses 8× and 10×, light set stamps, combined fees and Continue")
	quit(int(failures > 0))


func progress(id: int, label: String) -> void:
	tap(KEY_F)
	session.board.select(id)
	check(session.board.visible and session.board._photo != null, "Proof of " + Album.TITLES[id])
	await shot(label, "safari")
	tap(KEY_ENTER)


func animal(kind: int, id: int, time: int, zoom: int) -> void:
	await move_to(Vector2(0., 31.), time, 8 if id == Album.SHOWER else 5)
	if id == Album.NIGHT:
		p.camera.position.y = p.LOW
	print(world.developer._place(kind, false))
	var guests: Array = world.wildlife.guests
	if guests.is_empty():
		check(false, H.NAMES[kind] + " placement")
		return
	p.camera.look_at(session.encounter._centre(guests.front()))
	cam.zoom(zoom)
	await expose(id)
	world.developer.clear_spawned()


func shoal() -> void:
	world.shoals.set_process(false)
	var point := Vector2(world.river_x(24.), 24.)
	await move_to(point, 2, 5)
	var schools = world.shoals
	schools._process(0.)
	for fish in schools.fish:
		if fish.kind != 1:
			continue
		var at: Vector3 = fish.position + Vector3(0., 1.7, .55)
		p.position = at - Vector3.UP * p.EYE
		p.camera.look_at(fish.position)
		cam.zoom(2)
		await expose(Album.SHOAL)
		return
	check(false, "No resident fish")

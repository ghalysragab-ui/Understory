extends "test_hauling.gd"
## Stage the six scenes in a live forest, verify the viewfinder against the
## residents, then submit three at a time. With --capture use real exposures.
const Album := preload("res://fieldwork.gd")
var images := false
var cam
var p
var book: Album


func run() -> void:
	images = "--capture" in OS.get_cmdline_user_args()
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 5:
		await physics_frame
	cam = session.camera
	p = world.player
	book = session.saves.album
	var original: int = session.ledger.credits
	p.set_physics_process(false)
	world.wildlife.set_physics_process(false)
	world.river_life.set_physics_process(false)
	world.developer.set_enabled(true)
	world.developer._random.seed = 2819
	tap(KEY_ENTER)
	var hall: Vector2 = Album.PLACES[Album.HALL]
	await move_to(hall, 1, 5)
	p.rotation.y = 1.5
	await expose(Album.HALL)
	await portrait(H.GORILLA, Album.PORTRAIT)
	await move_to(Album.PLACES[Album.RAIN], 2, 8)
	p.rotation.y = -1.18
	await expose(Album.RAIN)
	await file(3, 4)
	await portrait(H.HORNBILL, Album.BIRD)
	var pond: Vector2 = Album.PLACES[Album.POND]
	await move_to(pond + Vector2(0., 15.), 4, 5)
	p.camera.look_at(Vector3(pond.x, .15, pond.y))
	await expose(Album.POND)
	await move_to(Album.PLACES[Album.POD], 3, 5)
	world.river_life._stream(p.position)
	var hippo = null
	for adult in world.river_life.active:
		if adult.hippo and not adult.young:
			if not hippo or p.position.distance_to(adult.position) < p.position.distance_to(hippo.position):
				hippo = adult
	check(hippo != null, "Resident pod at Reed Pool")
	if hippo:
		var at: Vector3 = hippo.global_position + Vector3.UP * 1.34
		p.camera.look_at(at)
		cam.zoom(2)
		await expose(Album.POD)
	await file(6, 5)
	check(session.ledger.credits == original + 335 and session.ledger.xp == 310, "Fees and XP for six filed prints")
	check(book.paid == 63 and session.gallery.hung == 63 and book.due() == 0, "Six commissions on cabinet")
	if not failures and await resume_walk():
		check(session.gallery.hung == 63 and session.saves.album.count() == 6, "Saved gallery")
		check(session.ledger.xp == 310 and session.ledger.credits == original + 335 and session.saves.album.lens_limit() == 5, "Saved 6× lens and fees")
		world.developer.set_enabled(false)
		tap(KEY_X)
		world.player.position = session.lodge.to_global(Vector3(0., 0., 1.26))
		world.player.rotation.y = session.lodge.rotation.y
		world.player.camera.rotation.x = -.31
		panel._refresh = 0.
		panel._duration = 0.
		world.minimap._refresh = 0.
		session.camera.invalidate()
		await shot("complete", "safari")
	if not failures:
		print("PASS six real locations and subjects, 4.5× and 6× camera, 335 credits, cabin and Continue")
	quit(int(failures > 0))


func move_to(at: Vector2, time: int, sky: int) -> void:
	cam.zoom(-10)
	p.position = world.floor_point(at.x, at.y) + Vector3.UP * .02
	p.camera.position.y = p.EYE
	p.rotation.y = 0.
	p.camera.rotation = Vector3(-.1, 0., 0.)
	world.clock.select_preset(time)
	world.clock.advance(3.)
	world.weather.select_preset(sky)
	world.weather._elapsed = 8.
	world.stream_ground(p.position)
	for tick in 4:
		await physics_frame


func portrait(kind: int, id: int) -> void:
	await move_to(Vector2(0., 31.), 2, 5)
	if id == Album.PORTRAIT:
		p.camera.position.y = p.LOW
	print(world.developer._place(kind, false))
	var guests: Array = world.wildlife.guests
	if guests.is_empty():
		check(false, H.NAMES[kind] + " placement")
		return
	var animal = guests.front()
	p.camera.look_at(session.encounter._centre(animal))
	cam.zoom(2 if id == Album.PORTRAIT else 3)
	await expose(id)
	world.developer.clear_spawned()


func expose(id: int) -> void:
	book.pinned = id
	cam.invalidate()
	cam._frame()
	print(Album.TITLES[id], " > ", Album.TITLES[cam._job], " · ", cam._subject)
	check(cam._job == id, Album.TITLES[id] + " in frame")
	if cam._job != id:
		return
	if images:
		cam._delay = 0.
		session._hunt(true)
		session._hunt(false)
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
		if book.prints.has(id):
			var out := ProjectSettings.globalize_path("res://../build/shots/safari/")
			DirAccess.make_dir_recursive_absolute(out)
			var file := FileAccess.open(out + str(id) + ".jpg", FileAccess.WRITE)
			file.store_buffer(book.prints[id].jpeg)
	else:
		var frame := Image.create(480, 270, false, Image.FORMAT_RGB8)
		frame.fill(Color.from_hsv(id / 6., .45, .63))
		book.keep(id, world.clock.day, world.clock.hour, cam._subject, Album.develop(frame, id))
	check(book.pending(id), "Unpaid " + Album.TITLES[id])


func file(expected_count: int, lens: int) -> void:
	var xp: int = session.ledger.xp
	var reward := book.due_xp()
	tap(KEY_ENTER)
	p.camera.rotation = Vector3.ZERO
	p.position = p.START
	tap(KEY_F)
	check(panel.trading and book.count() == expected_count, "Submit at camp")
	check(session.ledger.xp == xp + reward and book.due_xp() == 0, "Photo XP only on filing")
	tap(KEY_F)
	tap(KEY_ENTER)
	for i in 8:
		tap(KEY_UP)
	check(cam._lens == lens, "New zoom setting after hand-in")
	if expected_count == 6:
		tap(KEY_ENTER)
		await physics_frame

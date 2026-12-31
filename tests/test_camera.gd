extends "test_hauling.gd"
## Exercise real modal input, resizing, focus handover, saves and payment.
## --capture on a display additionally checks pixels from the actual shutter.
const Album := preload("res://fieldwork.gd")


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 4:
		await physics_frame
	var cam = session.camera
	var p = world.player
	var board = session.board
	var album: Album = session.saves.album
	var start_fov: float = p.camera.fov
	var start_cash: int = session.ledger.credits
	check(session.active and album.prints.is_empty(), "New fieldwork")
	var flags: Array = world.minimap._places(true)
	check(flags.any(func(pin): return pin.kind == world.minimap.PHOTO), "Photo pin on the map")
	await shot("camp", "fieldwork")
	tap(KEY_I)
	tap(KEY_F)
	check(board.visible and world.inventory.visible and not p.is_processing_input(), "Fieldwork from pack")
	for i in Album.FREE + 1:
		check(board.current == i, "Browse %d" % i)
		tap(KEY_DOWN)
	tap(KEY_RIGHT)
	check(board.current == Album.RIDGE and not board._can_track(), "Preview specialist page")
	tap(KEY_F)
	check(album.pinned == Album.HALL, "Cannot pin a locked assignment")
	await shot("folio", "fieldwork")
	click(board._origin + board._tab_box(2).get_center() * board._zoom)
	check(board.current == Album.DAWN, "Clickable light page")
	await shot("lights", "fieldwork")
	tap(KEY_RIGHT)
	tap(KEY_F)
	check(album.pinned == -1, "Unpin current task")
	tap(KEY_F)
	check(album.pinned == Album.HALL, "Pin")
	await shot("board", "fieldwork")
	tap(KEY_ENTER)
	check(cam.raised and not p.body.visible and p.is_processing_input() and not world.inventory.visible, "Use camera")
	for i in 7:
		tap(KEY_UP)
	check(p.camera.fov < 25. and cam._lens == 3, "Bounded zoom")
	for i in 5:
		tap(KEY_DOWN)
	check(is_equal_approx(p.camera.fov, start_fov), "Reset zoom")
	tap(KEY_ESCAPE)
	check(not cam.raised and p.body.visible and is_equal_approx(p.camera.fov, start_fov), "Return to walk")
	tap(KEY_Z)
	tap(KEY_ENTER)
	check(not cam.raised and session.ledger.pushing, "Occupied hands")
	tap(KEY_Z)
	tap(KEY_ENTER)
	tap(KEY_UP)
	tap(KEY_I)
	check(world.inventory.visible and not cam.raised and is_equal_approx(p.camera.fov, start_fov), "Pack stows camera")
	var pack = world.inventory
	click(pack._origin + pack.FIELDWORK.get_center() * pack._zoom)
	check(board.visible and not pack.is_processing_input(), "Clickable inventory shortcut")
	tap(KEY_ESCAPE)
	check(pack.is_processing_input() and not board.visible, "Hand input back to inventory")
	tap(KEY_I)
	p.position = world.floor_point(-22., 12.) + Vector3.UP * .025
	p.rotation.y = 1.34
	p.camera.rotation.x = -.1
	tap(KEY_ENTER)
	cam._frame()
	check(cam._job == Album.HALL, "At Mbau Hall")
	if "--capture" in OS.get_cmdline_user_args():
		await shot("camera", "fieldwork")
		var old_mask: int = root.canvas_cull_mask
		session._hunt(true)
		session._hunt(false)
		# The first post-draw signal finishes the exposure. Check feedback
		# on the following frame, after the readback callback has run.
		await process_frame
		await RenderingServer.frame_post_draw
		await shot("receipt", "fieldwork")
		check(old_mask == root.canvas_cull_mask and album.prints.has(0), "Shutter returns the canvas")
		if album.prints.has(0):
			var image := Image.new()
			check(image.load_jpg_from_buffer(album.prints[0].jpeg) == OK and image.get_size() == Album.SIZE,
				"Readable print from the scene")
			check(not image.is_invisible() and image.get_pixel(0,0) != image.get_pixel(246, 173), "Scene colour")
	else:
		var frame := Image.create(480, 270, false, Image.FORMAT_RGB8)
		frame.fill(Color("199749"))
		album.keep(0, world.clock.day, world.clock.hour, "Mbau Hall", Album.develop(frame))
	tap(KEY_F)
	check(board.visible and not cam.raised and board.current == 0 and board._photo != null, "Photo on fieldwork page")
	await shot("print", "fieldwork")
	tap(KEY_ESCAPE)
	check(session.save() and album.due() == 30 and session.ledger.credits == start_cash, "Unpaid away from camp")
	var slot: Dictionary = session.saves.latest(world, session.ledger)
	var old := slot.duplicate(true)
	old.erase("album")
	check(session.saves._valid(old, world, session.ledger), "Previous edition remains valid")
	var broken := slot.duplicate(true)
	broken.album.pinned = 100
	check(not session.saves._valid(broken, world, session.ledger), "Invalid pin rejected")
	if not await resume_walk():
		quit(1)
		return
	album = session.saves.album
	check(session.ledger.xp == 0 and album.due() == 30 and album.prints.size() == 1, "Unpaid print after Continue")
	tap(KEY_F)
	check(session.ledger.credits == start_cash, "Cannot cash away from camp")
	tap(KEY_R)
	tap(KEY_F)
	check(panel.trading and album.due() == 0 and session.ledger.credits == start_cash + 30, "Desk pays once")
	check(session.ledger.xp == Album.XP[0] and session.gallery.hung == 1 and session.gallery.mesh != null, "Cabin gallery")
	tap(KEY_F)
	tap(KEY_F)
	check(session.ledger.credits == start_cash + 30 and session.ledger.xp == Album.XP[0], "No repeat payment")
	tap(KEY_F)
	if "--capture" in OS.get_cmdline_user_args():
		world.player.position = session.lodge.to_global(Vector3(-1.5, 0., 1.18))
		world.player.rotation.y = session.lodge.rotation.y + .09
		world.player.camera.rotation.x = -.33
		await shot("cabin", "fieldwork")
	check(session.saves.latest(world, session.ledger).album.paid == 1, "Paid print saved")
	if not failures:
		print("PASS camera, pin, album, modal input, Continue, desk payment and cabin gallery")
	quit(int(failures > 0))

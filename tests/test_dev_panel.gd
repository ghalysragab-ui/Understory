extends "test_inventory.gd"
## Exercise real input events against the same inventory and developer APIs.
## godot --headless --path game --fixed-fps 30 --script ../tests/test_dev_panel.gd
var panel


func press(at: Vector2) -> void:
	click(at, true)
	click(at, false)


func button(id: int, offset := Vector2.ZERO) -> void:
	press(panel.BOX[id].get_center() + offset)


func run() -> void:
	var world = load("res://walk.tscn").instantiate()
	world.wildlife.population_seed = 5481
	root.add_child(world)
	menu = world.inventory
	panel = menu.tools
	var dev = world.developer
	dev._random.seed = 5481
	for i in 3:
		await physics_frame
	tap(KEY_I)
	check(not dev.enabled and not panel.shown, "Tools start disabled")
	tap(KEY_ENTER)
	press(menu.DEVELOPER.get_center())
	check(dev.enabled and panel.shown and menu.held == -1, "Enabled and canceled pending move")
	check(menu.slots[0] == menu.MAP and menu.slots.count(menu.MAP) == 1, "Inventory kept its map")
	button(panel.FLIGHT)
	check(dev.flying, "Flight enabled")
	tap(KEY_W)
	tap(KEY_SPACE)
	tap(KEY_C)
	tap(KEY_Q)
	tap(KEY_T)
	tap(KEY_Y)
	check(world.player.keys.is_empty() and not world.player.pending_jump, "Player shortcuts blocked")
	check(dev.cycling and dev.month == 1, "World shortcuts blocked")
	var center: Vector2 = panel.BOX[panel.TIME].get_center()
	click(center, true)
	drag(center - Vector2(59, 0))
	click(center - Vector2(59, 0), false)
	check(not dev.cycling and dev.hour == 6., "Dragged clock to 06:00 and held")
	button(panel.TIME, Vector2(145, 0))
	check(dev.hour == 6.25, "Quarter-hour step")
	button(panel.TEMPERATURE)
	check(not dev.automatic_temp and dev.temperature == 26., "Manual temperature")
	button(panel.TEMPERATURE, Vector2(145, 0))
	check(dev.temperature == 26.5, "Temperature step")
	button(panel.MONTH, Vector2(-145, 0))
	check(dev.month == 12 and panel._season() == "Drier season", "Wrap from January to December")
	for i in 4:
		button(panel.MONTH, Vector2(145, 0))
	check(dev.month == 4 and panel._season() == "First rains", "Month and season change")
	for page in 25:
		for row in mini(5, dev.names.size() - page * 5):
			button(panel.SPECIES, Vector2(0, (row - 2) * panel.ROW))
			check(panel.kind == page * 5 + row, "Species selection")
		button(panel.PAGE, Vector2(54, 0))
	check(panel.kind == (dev.names.size() - 1) % panel.PAGE_SIZE, "Last page wraps to first")
	button(panel.PAGE, Vector2(-54, 0))
	check(panel.kind == dev.names.size() - 1, "Last species selected")
	button(panel.PAGE, Vector2(54, 0))
	for i in 7:
		button(panel.PAGE, Vector2(54, 0))
	button(panel.SPECIES, Vector2(0, 2 * panel.ROW))
	check(panel.kind == 39, "Leopard selected")
	if "--capture" in OS.get_cmdline_user_args():
		if DisplayServer.get_name() == "headless":
			check(false, "Capture needs a rendering display")
		else:
			for i in 2:
				await RenderingServer.frame_post_draw
			var out := ProjectSettings.globalize_path("res://../build/shots/")
			DirAccess.make_dir_recursive_absolute(out)
			check(
				root.get_texture().get_image().save_png(out + "developer.png") == OK,
				"Saved developer tools"
			)
	button(panel.SPAWN)
	check(not panel.status.is_empty(), "Spawn feedback")
	check(dev.count == 1 and world.wildlife.guests[0].kind == 39, "Selected animal spawned")
	button(panel.CLEAR)
	check(dev.count == 0, "Cleared staged animals")
	button(panel.GROUP)
	check(dev.count == 1 and world.wildlife.guests[0].young, "Young leopard alone")
	var cub = world.wildlife.guests[0]
	var first_size: float = cub.size
	button(panel.GROW)
	check(cub.young and cub.size > first_size, "Grow cub")
	for i in 3:
		button(panel.GROW)
	check(not cub.young and not cub.rig.juvenile and not dev.can_grow(), "Cub reached adulthood")
	button(panel.CLEAR)
	button(panel.SPECIES, Vector2(0, panel.ROW))
	button(panel.GROUP)
	check(dev.count >= 3 and dev.count <= 5 and world.wildlife.guests[-1].young, "Chimpanzee family")
	for guest in world.wildlife.guests:
		check(guest.party and guest.group.size() == dev.count, "One shared party")
	button(panel.CLEAR)
	button(panel.PLACES)
	check(panel.places and panel.destinations.size() == 17, "Sixteen landmarks plus landing")
	button(panel.SPAWN)
	await physics_frame
	check(dev.flying and world.player.position.x < -2050., "Flight to Crown Rock")
	button(panel.FLIGHT)
	button(panel.PAGE, Vector2(54, 0))
	button(panel.SPECIES, Vector2(0, panel.ROW))
	button(panel.SPAWN)
	for i in 5:
		await physics_frame
	check(not dev.flying and world.player.position.x > 1500., "On-foot travel to Mbau Cathedral")
	button(panel.PAGE, Vector2(54, 0))
	button(panel.SPECIES)
	button(panel.SPAWN)
	await physics_frame
	check(world.player.position.distance_to(Vector3(-33, 1.18, 355)) < 1., "First river overlook")
	button(panel.GROUP)
	await physics_frame
	check(world.player.position.distance_to(world.player.START) < 1., "Return to landing")
	button(panel.FLIGHT)
	button(panel.PLACES)
	check(panel.kind == 38, "Travelling lost wildlife selection")
	button(panel.AUTO)
	button(panel.CLOCK)
	check(dev.cycling and dev.automatic_temp, "Restore clock and automatic temperature")
	var before: float = dev.hour
	# The calendar advances on process ticks. Several physics ticks can
	# precede a single rendered frame.
	await process_frame
	await process_frame
	check(dev.hour > before, "Clock runs in panel")
	button(panel.BACK)
	check(dev.enabled and menu.visible and not panel.shown, "Back to inventory keeps mode")
	tap(KEY_F2)
	tap(KEY_F)
	check(panel.shown and not dev.flying, "Keyboard toggles")
	tap(KEY_TAB)
	tap(KEY_ENTER)
	check(dev.flying, "Keyboard focus activates flight")
	button(panel.PLAY)
	check(not menu.visible and dev.enabled and dev.flying, "Resume with flight active")
	tap(KEY_I)
	check(menu.visible and panel.shown, "Reopens last panel")
	button(panel.SPAWN)
	button(panel.DISABLE)
	check(not panel.shown and not dev.enabled and not dev.flying and dev.count == 0, "Disable cleans up")
	tap(KEY_ESCAPE)
	check(not menu.visible and world.player.is_processing_input(), "Back to ordinary play")
	if failures == 0:
		print("PASS developer controls, sliders, 123 species, keyboard focus, flight and cleanup")
	quit(0 if failures == 0 else 1)

extends SceneTree
## godot --headless --path game --fixed-fps 30 --script ../tests/test_inventory.gd
## Use a rendering display and append -- --capture to save the actual viewport.
var failures := 0
var menu


class MapReceiver:
	var ledger := preload("res://trade.gd").new()
	var opened := 0

	func show_map() -> void:
		opened += 1


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


# Feed the viewport so ordering and input blocking are exercised too.
func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event, true)


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func click(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = menu._origin + at * menu._zoom
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	root.push_input(e, true)


func drag(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = menu._origin + at * menu._zoom
	e.screen_relative = Vector2(90, 24)
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)


func slot(i: int) -> Vector2:
	return menu._slot(i).get_center()


func run() -> void:
	var forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	menu = forest.inventory
	if not is_instance_valid(menu) or not menu.is_inside_tree():
		push_error("Inventory failed to initialize")
		quit(1)
		return
	var player = forest.player
	for i in 3:
		await physics_frame
	check(not menu.visible and forest.minimap.visible, "Menu closed at arrival")
	key(KEY_W, true)
	check(player.keys.has(KEY_W), "Walking input reaches player")
	tap(KEY_I)
	check(menu.visible and menu.slots.size() == 12, "Opened 12-slot inventory")
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Visible inventory cursor")
	check(player.keys.is_empty() and not player.pending_jump, "Opening clears movement")
	check(menu.slots.count(menu.MAP) == 1 and menu.slots.count(&"") == 11, "Only one trail map")
	if "--capture" in OS.get_cmdline_user_args():
		if DisplayServer.get_name() == "headless":
			check(false, "Capture needs a rendering display")
		else:
			for i in 2:
				await RenderingServer.frame_post_draw
			var out := ProjectSettings.globalize_path("res://../build/shots/")
			DirAccess.make_dir_recursive_absolute(out)
			check(
				root.get_texture().get_image().save_png(out + "inventory.png") == OK,
				"Saved inventory"
			)
	var initial: Vector3 = player.position
	var yaw: float = player.rotation.y
	var high: bool = forest.palette.high
	var clock_running: bool = forest.clock.cycling
	key(KEY_W, false)
	key(KEY_D, true)
	tap(KEY_Q)
	tap(KEY_T)
	tap(KEY_SPACE)
	await physics_frame
	await physics_frame
	check(player.keys.is_empty() and not player.pending_jump, "No keys leak through menu")
	check(
		(
			Vector2(initial.x, initial.z).distance_to(Vector2(player.position.x, player.position.z))
			< 0.001
		),
		"No walking"
	)
	check(
		forest.palette.high == high and forest.clock.cycling == clock_running,
		"World shortcuts blocked"
	)
	key(KEY_D, false)
	tap(KEY_ENTER)
	tap(KEY_RIGHT)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(menu.slots[5] == menu.MAP and menu.held == -1, "Move by keyboard")
	click(slot(5), true)
	drag(slot(9))
	click(slot(9), false)
	check(menu.slots[9] == menu.MAP, "Drag map to empty slot")
	click(slot(9), true)
	click(slot(9), false)
	click(slot(11), true)
	click(slot(11), false)
	check(menu.slots[11] == menu.MAP, "Click to pick up and place")
	click(slot(11), true)
	drag(Vector2(-20, -20))
	click(Vector2(-20, -20), false)
	check(menu.slots[11] == menu.MAP and menu.held == -1, "Outside drop keeps the item")
	check(
		Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and is_equal_approx(player.rotation.y, yaw),
		"Mouse look blocked"
	)
	click(menu.ACTION.get_center(), true)
	click(menu.ACTION.get_center(), false)
	check(not forest.minimap.visible, "Hide minimap through inventory")
	tap(KEY_N)
	check(forest.minimap.visible, "Restore minimap through N")
	tap(KEY_ENTER)
	tap(KEY_LEFT)
	tap(KEY_ESCAPE)
	check(
		not menu.visible and menu.held == -1 and menu.slots[11] == menu.MAP, "Escape cancels move"
	)
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Escape leaves pointer free")
	var display := DisplayServer.get_name() != "headless"
	if display:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	tap(KEY_I)
	check(
		menu.visible and menu.selected == 11 and menu.slots.count(menu.MAP) == 1,
		"Reopen retains map"
	)
	tap(KEY_I)
	check(not menu.visible and player.is_processing_input(), "I resumes player input")
	if display:
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Restore captured pointer on I")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tap(KEY_I)
	click(menu.CLOSE.get_center(), true)
	click(menu.CLOSE.get_center(), false)
	check(not menu.visible, "Close button")
	key(KEY_W, true)
	check(player.keys.has(KEY_W), "Movement restored")
	key(KEY_W, false)
	var receiver := MapReceiver.new()
	menu.expedition = receiver
	tap(KEY_I)
	tap(KEY_ENTER)
	tap(KEY_M)
	check(receiver.opened == 1 and menu.held == -1 and menu.slots[11] == menu.MAP, "Open map without moving held items")
	for area in [menu.OPEN_MAP, menu.PREVIEW]:
		click(area.get_center(), true)
		click(area.get_center(), false)
	check(receiver.opened == 3 and forest.minimap.visible, "Full map button and preview do not toggle minimap")
	menu.slots[0] = receiver.ledger.ITEMS[receiver.ledger.KIT[0]]
	menu.held = 0
	click(menu.PREVIEW.get_center(), true)
	click(menu.PREVIEW.get_center(), false)
	check(receiver.opened == 3, "No map button behind another item's preview")
	tap(KEY_K)
	tap(KEY_M)
	check(receiver.opened == 4 and menu.kit_open, "Map shortcut keeps the active pack tab")
	tap(KEY_I)
	if failures == 0:
		print("PASS inventory, key isolation, drag, keyboard, cancellation, full map and minimap")
	quit(0 if failures == 0 else 1)

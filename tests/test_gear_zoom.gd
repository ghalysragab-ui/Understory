extends "test_hauling.gd"
## Verify the projected size through the game camera, using scenery only.
const SETS := {
	3: [2, 4], 4: [1, 2], 11: [4, 8],
	21: [2, 4], 23: [1, 2], 24: [4, 8], 26: [1, 2, 8, 16],
	27: [1, 2], 29: [1, 2, 8, 16], 30: [2, 4]
}


func wheel(button: MouseButton, down := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	root.push_input(event, true)


func _projected(camera: Camera3D) -> float:
	var center := camera.to_global(Vector3(0., 0., -12.))
	var right := camera.to_global(Vector3(.25, 0., -12.))
	return camera.unproject_position(center).distance_to(camera.unproject_position(right))


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	await physics_frame
	var book: Trade = session.ledger
	var e = session.encounter
	var lens: Camera3D = world.player.camera
	var natural := lens.fov
	var unit := _projected(lens)
	session.set_process(false)
	book.credits = 50000
	book.xp = Trade._threshold(64)
	check(Trade.ZOOM_OPTIONS == SETS, "All four menus across ten designs")
	var before := book.snapshot(book.slots)
	before.erase("zoom_by_item")
	check(book.valid(before), "No zoom field needed in an earlier save")
	var copy := Trade.new()
	copy.restore(before, [])
	check(copy.zoom_by_item.is_empty(), "Default settings")
	for id in Trade.GEAR:
		if not book.owns(id):
			check(book.buy(id), "Purchase %d" % id)
		session.equip(id)
		var stats := book.stats(id)
		var options := Trade.zoom_options(id)
		tap(KEY_UP)
		check(not book.zoom_by_item.has(id), "No change outside focus")
		tap(KEY_E)
		e.update_focus(.21, false)
		if options.is_empty():
			var bow := lens.fov
			tap(KEY_UP)
			wheel(MOUSE_BUTTON_WHEEL_UP)
			e.update_focus(.22, false)
			check(not book.zoom_by_item.has(id) and lens.fov == bow, "Preserve bow %d" % id)
			continue
		for i in options.size():
			if i:
				var initial := lens.fov
				tap(KEY_UP)
				e.update_focus(.065, true)
				var middle := lens.fov
				e.update_focus(.1, false)
				check(initial > middle and middle > lens.fov, "Smooth step %d" % id)
			check(e.zoom_power() == options[i], "Displayed option %d" % id)
			check(absf(_projected(lens) / unit - options[i]) < .002, "Projected size %d at %d" % [id, options[i]])
		wheel(MOUSE_BUTTON_WHEEL_UP)
		check(e.zoom_power() == options[-1], "No wrap at top")
		wheel(MOUSE_BUTTON_WHEEL_DOWN, false)
		check(e.zoom_power() == options[-1], "Ignore release")
		for i in options.size():
			wheel(MOUSE_BUTTON_WHEEL_DOWN)
		check(e.zoom_power() == options[0], "Lower bound")
		wheel(MOUSE_BUTTON_WHEEL_UP)
		e.update_focus(.2, false)
		check(e.zoom_power() == options[1] and absf(_projected(lens) / unit - options[1]) < .002, "Wheel in")
		check(book.stats(id) == stats, "Unchanged game points")
		tap(KEY_E)
		e.update_focus(.25, false)
		check(lens.fov == natural, "Back to normal view")
	session.equip(26)
	tap(KEY_E)
	tap(KEY_UP)
	tap(KEY_UP)
	e.update_focus(.3, false)
	check(e.zoom_power() == 16 and book.zoom_by_item[29] == 2, "Independent choices")
	tap(KEY_ENTER)
	wheel(MOUSE_BUTTON_WHEEL_UP)
	check(session.camera.raised and session.camera._lens == 1 and e.zoom_power() == 16, "Camera owns wheel")
	tap(KEY_ENTER)
	tap(KEY_E)
	e.update_focus(.25, false)
	tap(KEY_I)
	check(world.inventory.visible and not e.aiming and lens.fov == natural, "Pack restores view")
	tap(KEY_I)
	var saved := book.snapshot(book.slots)
	for bad in [3, {26: 4}, {26: 16.}, {1: 2}, {-1: 4}, {"26": 2}]:
		saved.zoom_by_item = bad
		check(not book.valid(saved), "Reject invalid zoom settings")
	var expected := book.zoom_by_item.duplicate()
	check(await resume_walk(), "Continue")
	check(session.ledger.zoom_by_item == expected and session.encounter.zoom_power() == 16, "Preserved per-item choices")
	check(not session.encounter.aiming and world.player.camera.fov == natural, "Continue at normal scale")
	if not failures:
		print("PASS ten zoom menus, 24 magnifications, wheel, arrows, bow, camera, pack and Continue")
	quit(int(failures > 0))

extends "test_expedition.gd"
## The Longview purchase includes a second illustration. The shared pack
## slot, credits and progression should only change on an actual purchase.


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var book: Trade = session.ledger
	var id := Trade.LONGVIEW
	var art = session.encounter.art
	check(not book.customise(id, "shortwing") and not book.customise(1, "shortwing"),
		"No cosmetic without the correct item")
	var edited := book.snapshot(book.slots)
	edited.shortwing = true
	check(not book.valid(edited), "Saved cosmetic requires ownership")
	book.credits = Trade.COST[id]
	tap(KEY_F)
	await shot("shelf", "shortwing")
	await select_button("buy", id)
	check(book.owns(id) and not book.shortwing and book.equipped == id, "Original issued by default")
	var original: Mesh = art._piece.mesh
	var old := book.snapshot(book.slots)
	old.erase("shortwing")
	check(book.valid(old), "Old saves are still valid")
	await shot("choice", "shortwing")
	await select_button("shortwing", id)
	var variant: Mesh = art._piece.mesh
	check(book.shortwing and book.item_name(id) == "Shortwing" and not art.cradle_pose() and variant != original,
		"Second illustration and upright hand")
	var saved := book.snapshot(book.slots)
	saved.erase("shortwing")
	check(old == saved, "Change only the art")
	var copy := Trade.new()
	copy.restore(book.snapshot(book.slots), [])
	copy.restore(old, [])
	check(not copy.shortwing, "Loading an old save resets the style")
	saved.shortwing = 1
	check(not book.valid(saved), "Only accept a boolean style flag")
	await shot("style", "shortwing")
	await select_button("detail", id)
	await select_button("apply_finish", 1)
	check(book.finishes[id] == 1 and art._piece.mesh != variant, "Workshop changes the finish")
	tap(KEY_F)
	art._process(.5)
	await shot("hand", "shortwing")
	tap(KEY_I)
	# Wait for the platform to restore the cursor before selecting a tile.
	await process_frame
	var bag = world.inventory
	bag.selected = book.slots.find(Trade.ITEMS[id])
	check(bag._gear_name(id) == "Shortwing", "Appearance name in the pack")
	tap(KEY_X)
	check(not book.equipped and not art.visible, "Stow")
	tap(KEY_X)
	check(book.equipped == id and art._shortwing and not art.cradle_pose(), "Re-equip the selected style")
	await shot("pack", "shortwing")
	tap(KEY_I)
	tap(KEY_P)
	await load_game()
	tap(KEY_ENTER)
	book = session.ledger
	art = session.encounter.art
	check(session.active and book.shortwing and book.equipped == id and art._shortwing
		and book.finishes[id] == 1, "Continue keeps style and finish")
	var pigments := {}
	for finish in Trade.FINISH.size():
		art.show_gear(id, finish, true)
		var mesh: ArrayMesh = art._piece.mesh
		var bounds := mesh.get_aabb()
		check(mesh.get_surface_count() == 1 and bounds.position.x > 80 and bounds.end.z < 70.,
			"Single painted surface clear of centre")
		pigments[hash(mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR])] = true
	check(pigments.size() == Trade.FINISH.size(), "Every palette is distinct")
	session.encounter.refresh()
	tap(KEY_F)
	await select_button("shortwing", id)
	check(not book.shortwing and not art._shortwing and art.cradle_pose() and book.finishes[id] == 1,
		"Return to the original with selected finish")
	if not failures:
		print("PASS Shortwing and Longview share the pack slot and retain cosmetics across Continue")
	quit(int(failures > 0))

extends "test_expedition.gd"
## Live inventory shortcuts, display state, duplicate swaps, full pack and Continue.


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	await process_frame
	var book: Trade = session.ledger
	var bar = session.hotbar
	check(book.hotbar == [1, 0, 0, 0, 0, 0] and bar.visible, "Starter and free slots")
	var clock: bool = world.clock.cycling
	var auto: bool = world.weather.automatic
	tap(KEY_6)
	check(book.equipped == 0, "Empty key frees hands")
	tap(KEY_1)
	check(book.equipped == 1, "Select first slot")
	tap(KEY_1)
	check(book.equipped == 0 and world.clock.cycling == clock and world.weather.automatic == auto,
		"Repeat stows without touching time or weather")
	tap(KEY_1)
	await shot("starter", "hotbar")
	tap(KEY_F)
	book.credits = 50000
	for id in [2, 3, 4, 5, 10, 11]:
		check(session.purchase(id), "Purchase %d" % id)
	check(session.customise(3, "shortwing"), "Style on shared slot")
	check(book.hotbar == [1, 2, 3, 4, 10, 11], "First six pieces use free slots")
	tap(KEY_2)
	check(book.equipped == 11, "Shop ignores shortcuts")
	tap(KEY_F)
	for i in 6:
		tap(KEY_1 + i)
		check(book.equipped == book.hotbar[i], "Select slot %d" % i)
	tap(KEY_3)
	check(session.encounter.art._shortwing, "Style follows selected slot")
	session.encounter.art._process(.5)
	await shot("full", "hotbar")
	tap(KEY_I)
	var bag = world.inventory
	await process_frame
	check(not bar.visible, "Hide when inventory is open")
	var original: Array = book.slots.duplicate()
	bag.selected = book.slots.find(Trade.ITEMS[3])
	tap(KEY_5)
	check(book.hotbar == [1, 2, 10, 4, 3, 11] and book.equipped == 3 and original == book.slots,
		"Swap assignments, preserve held piece and pack order")
	await shot("bindings", "hotbar")
	tap(KEY_5)
	check(book.hotbar[4] == 0 and book.equipped == 3, "Repeat clears assignment only")
	click(bag._origin + bag._bar_box(4).get_center() * bag._zoom)
	check(book.hotbar[4] == 3, "Pointer assignment")
	bag.selected = book.slots.find(Trade.ITEMS[5])
	tap(KEY_5)
	check(book.hotbar[4] == 3, "Non-equippable items do not overwrite assignments")
	bag.selected = book.slots.find(Trade.ITEMS[1])
	tap(KEY_1)
	tap(KEY_I)
	var expected: Array = book.hotbar.duplicate()
	tap(KEY_M)
	tap(KEY_2)
	check(book.equipped == 3 and book.hotbar == expected, "Map shortcut stays local")
	tap(KEY_M)
	tap(KEY_P)
	await load_game()
	tap(KEY_ENTER)
	book = session.ledger
	check(session.active and book.hotbar == expected and book.hotbar[0] == 0 and book.equipped == 3,
		"Continue keeps gaps, remaps and equipment")
	key(KEY_SHIFT, true)
	tap(KEY_1)
	tap(KEY_6)
	key(KEY_SHIFT, false)
	check(not world.clock.cycling and not world.weather.automatic and book.equipped == 3,
		"Shift retains lighting and weather presets without changing the held item")
	var legacy := book.snapshot(book.slots)
	legacy.erase("hotbar")
	var copy := Trade.new()
	check(copy.valid(legacy), "Accept previous walks")
	copy.restore(legacy, [])
	check(copy.hotbar == [1, 2, 3, 4, 10, 11], "Older pack defaults follow inventory order")
	for broken in [[1, 2], [1, 1, 0, 0, 0, 0], [5, 0, 0, 0, 0, 0], [20, 0, 0, 0, 0, 0]]:
		legacy.hotbar = broken
		check(not copy.valid(legacy), "Reject invalid shortcut list")
	copy.lose_carried_goods()
	var missing := copy.snapshot(copy.slots)
	check(copy.valid(missing) and copy.hotbar.count(0) == 6, "Loss clears every equipment link")
	copy.restore(missing, [])
	check(copy.hotbar.count(0) == 6 and copy.buy(1) and copy.hotbar[0] == 1,
		"The replacement gets a fresh shortcut once claimed")
	if not failures:
		print("PASS six hotbar selections, keyboard and mouse bindings, stow, overlays, saves and migration")
	quit(int(failures > 0))

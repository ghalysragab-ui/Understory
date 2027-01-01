extends "test_expedition.gd"
## Level locks, later shelves, two-page pack swaps and Continue.
## Use a display and -- --capture to click the live shop and save each view.


func wheel(button: MouseButton, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.position = at
	e.pressed = true
	root.push_input(e, true)


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var book: Trade = session.ledger
	var ui = session.atlas_book
	var pack = world.inventory
	var last: int = Trade.GEAR.back()
	tap(KEY_F1)
	tap(KEY_TAB)
	await shot("levels", "gear")
	tap(KEY_LEFT)
	check(ui.spread == ui.CHAPTERS - 1, "Final level range wraps")
	for i in ui.CHAPTERS:
		click(ui._origin + ui._chapter(i).get_center() * ui._zoom)
		check(ui.spread == i, "Accessible chapter %d" % i)
	tap(KEY_ESCAPE)
	tap(KEY_F)
	await shot("starter", "gear")
	tap(KEY_PAGEDOWN)
	wheel(MOUSE_BUTTON_WHEEL_DOWN, panel._origin)
	check(panel.page == 2 and panel.tab == panel.WEAPONS, "Keyboard and wheel page navigation")
	await shot("locked", "gear")
	var funds := book.credits
	await select_button("buy", Trade.FIRST_UNLOCK)
	check(not book.owns(Trade.FIRST_UNLOCK) and book.credits == funds and "150 XP" in panel._note,
		"Locked item gives the XP requirement without charging")
	book.credits = 40000
	book.xp = Trade._threshold(2)
	panel.progress(book.xp, true)
	check(Trade.NAMES[Trade.FIRST_UNLOCK] in panel._gain, "Level jump includes gear unlock")
	book.xp = Trade._threshold(1)
	panel.queue_redraw()
	await select_button("buy", Trade.FIRST_UNLOCK)
	check(book.equipped == Trade.FIRST_UNLOCK, "First unlock at level two")
	await shot("unlocked", "gear")
	book.xp = Trade._threshold(Trade.MAX_LEVEL - 1)
	for id in Trade.GEAR + [5, 6, 7, 8, 9]:
		if not book.owns(id) and id != last:
			check(book.buy(id), "Stock %d" % id)
	await select_button("page", 5)
	await shot("shelf", "gear")
	await select_button("buy", last)
	check(book.equipped == last and not book.slots.has(&""), "All equipment fits")
	await select_button("detail", last)
	check(panel._finish_name(0) == "Signature", "Named default finish")
	await select_button("upgrade", last)
	check(book.ranks[last] == 1, "Last gear workshop")
	await shot("workshop", "gear")
	tap(KEY_ESCAPE)
	check(panel.detail == -1 and panel.page == 5, "Return to shelf")
	tap(KEY_F)
	tap(KEY_I)
	await shot("pack_first", "gear")
	pack.selected = 0
	tap(KEY_ENTER)
	tap(KEY_TAB)
	check(pack.selected == 12 and pack.held == 0, "Keep first item across pages")
	tap(KEY_ENTER)
	check(pack.slots[12] == pack.MAP and pack.slots[0] != pack.MAP, "Move map between pages")
	click(pack._origin + pack._page_tab(0).get_center() * pack._zoom)
	check(pack.selected == 0, "Pack tab")
	click(pack._origin + pack._slot(0).get_center() * pack._zoom)
	wheel(MOUSE_BUTTON_WHEEL_DOWN, pack._origin)
	click(pack._origin + pack._slot(12).get_center() * pack._zoom)
	check(pack.slots[0] == pack.MAP and pack.held == -1, "Pointer swap to restore map")
	click(pack._origin + pack._slot(23).get_center() * pack._zoom)
	check(pack.selected == 23 and pack.held == 23, "Second page has separate input indices")
	click(pack._origin + pack.ACTION.get_center() * pack._zoom)
	check(book.equipped == 0, "Stow from last slot")
	pack.selected = 23
	tap(KEY_X)
	check(book.equipped == last, "Equip from last slot")
	await shot("pack", "gear")
	tap(KEY_A)
	tap(KEY_TAB)
	check(ui.spread == ui.CHAPTERS - 1, "Atlas opens on current level range")
	await shot("legend", "gear")
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)
	tap(KEY_P)
	var slots: Array = pack.slots.duplicate()
	await load_game()
	tap(KEY_ENTER)
	check(session.active and session.ledger.equipped == last and session.ledger.ranks[last] == 1
		and world.inventory.slots == slots and session.ledger.atlas.claimed == Trade.MAX_LEVEL,
		"Final gear, pack placement and level credits survive Continue")
	if not failures:
		print("PASS shop pages, locks, workshop, two-page pack and level 65 Continue")
	quit(1 if failures else 0)

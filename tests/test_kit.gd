extends "test_expedition.gd"
## Multi-walk storage, new shop departments and overlays in the real scene.


func run() -> void:
	await load_game()
	check(menu.slot_buttons.size() == 3 and not menu.resume.visible, "Three new files")
	await shot("fresh", "kit")
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var book: Trade = session.ledger
	var store = session.saves
	check(store.selected == 0 and store.revision == 1 and book.limit() == 70000., "First file")
	# Simulate a pre-kit save using exactly the earlier field lengths.
	var old := book.snapshot(book.slots)
	old.version = 4
	old.slots.resize(12)
	for field in ["kit", "flag", "vision", "instruments"]:
		old.erase(field)
	for field in ["ranks", "modes", "finishes", "ammo"]:
		old[field].resize(5)
	check(book.valid(old), "Original save still loads")
	var copy := Trade.new()
	copy.restore(old, [])
	check(copy.kit.is_empty() and copy.ranks.size() == Trade.ITEMS.size() and copy.valid(copy.snapshot(copy.slots)), "Earlier gear migrates")
	book.credits = 12000
	tap(KEY_F)
	await select_button("tab", panel.KIT)
	await shot("shop", "kit")
	for id in Trade.KIT:
		if id == Trade.FLAG:
			await select_button("page", 1)
			await shot("extras", "kit")
		var balance := book.credits
		await select_button("buy", id)
		check(book.owns(id) and book.credits == balance - Trade.COST[id], "Kit purchase %s" % Trade.NAMES[id])
		check(not session.purchase(id), "No duplicate charge")
	await select_button("tab", panel.WEAPONS)
	await select_button("page", 1)
	await shot("models", "kit")
	for id in [10, 11]:
		await select_button("buy", id)
		check(book.equipped == id and session.encounter.art.visible, "New model equipped")
		await select_button("detail", id)
		await select_button("finish")
		await select_button("detail")
	check(book.finishes[10] == 1 and book.finishes[11] == 1, "Independent finishes")
	for id in range(2, 10):
		check(session.purchase(id), "Remaining gear fits")
	check(book.capacity == 32 and book.slots.count(&"") == 12, "Full roll and first inventory page")
	tap(KEY_F)
	tap(KEY_I)
	tap(KEY_K)
	check(world.inventory.kit_open, "Inventory kit")
	await shot("kit", "kit")
	tap(KEY_K)
	await shot("full", "kit")
	tap(KEY_I)
	tap(KEY_COMMA)
	check(book.flag != null and world.minimap._places(true).any(func(pin): return pin.kind == world.minimap.FLAG), "Flag in local view")
	tap(KEY_PERIOD)
	check(not book.instruments, "Hide optional meters")
	tap(KEY_PERIOD)
	for id in [3, 4, 10, 11]:
		session.equip(id)
		session.encounter.art._process(.5)
		panel._duration = 0.
		# Each capture is one frame apart, faster than the normal HUD refresh.
		panel.queue_redraw()
		await shot("model-%d" % id, "kit")
	tap(KEY_K)
	check(book.vision == 1 and session.instruments._lens.visible, "Night mode")
	tap(KEY_K)
	check(book.vision == 2 and session.instruments._mode == 2, "Thermal mode")
	tap(KEY_I)
	session.instruments.refresh()
	check(not session.instruments._lens.visible, "Goggles clear in menus")
	tap(KEY_I)
	tap(KEY_P)
	var balance := book.credits
	var slot1: Array = [memory[0], memory[1]]
	await load_game()
	click(menu.slot_buttons[1].get_global_rect().get_center())
	check(session.previous.is_empty() and session.saves.selected == 1 and menu.new_game.has_focus(), "New independent slot")
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(session.active and session.ledger.credits == 100 and session.ledger.kit.is_empty(), "Second expedition begins fresh")
	check(world.inventory.walk_number == 2, "Walk label")
	session.ledger.credits = 371
	tap(KEY_P)
	tap(KEY_P)
	check(memory[0] == slot1[0] and memory[1] == slot1[1], "First backup pair intact")
	var broken: int = 2 + session.saves.revision % 2
	memory[broken] = "damaged"
	await load_game()
	check(session.saves.selected == 1 and session.saves.damaged and session.previous.trade.credits == 371, "Latest backup in second slot")
	click(menu.slot_buttons[0].get_global_rect().get_center())
	await shot("slots", "kit")
	check(not session.saves.damaged and session.previous.trade.credits == balance, "First unaffected")
	tap(KEY_ENTER)
	book = session.ledger
	check(session.active and book.equipped == 11 and book.vision == 2 and book.kit == Trade.KIT, "Continue restores roll and optics")
	check(book.flag != null and book.owns(10) and book.finishes[10] == 1, "Flag and finish intact")
	tap(KEY_COMMA)
	tap(KEY_K)
	check(book.flag == null and not book.vision, "Remove nearby flag and put goggles away")
	for invalid in [{"kit": [12,12]}, {"kit": [5]}, {"vision": 4}, {"flag": Vector3.INF}]:
		var data := book.snapshot(book.slots)
		data.merge(invalid, true)
		check(not book.valid(data), "Reject corrupt kit state")
	if not failures:
		print("PASS save slots, backups, kit purchases, carry upgrades, goggles, map marker and restored gear")
	quit(1 if failures else 0)

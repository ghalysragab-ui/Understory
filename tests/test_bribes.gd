extends "test_starter_barrow.gd"
## Use isolated saves. The optional browser fixture contains only this walk.
const SPOT := Vector3(-13., 0., 9.)


func catch_up(group: int) -> void:
	var player = world.player
	var spot: Vector3 = world.surface_point(SPOT)
	player.position = spot
	player.health.restore(10)
	var towards := Vector3(-8., 0., -2.).normalized()
	session.park.patrols.arrange(spot - towards*4., towards, group)
	session.park._pursue(group, spot)
	session.park_contact(session.park.POINTS)


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 4:
		await physics_frame
	session.set_physics_process(false)
	world.player.set_physics_process(false)
	session.equip(0)
	var book: Trade = session.ledger
	var old: Dictionary = session.saves.latest(world, book)
	old.trade.erase("bribes_paid")
	old.park.erase("awaiting_bribe")
	for team in old.park.units.groups:
		team.erase("departing")
	check(session.saves._valid(old, world, book), "Pre-bribe saves remain valid")
	var migrated := Trade.new()
	migrated.restore(old.trade, [])
	check(migrated.bribes_paid == 0 and Trade.bribe_price(0) == 5000, "Initial cost")
	for bad in [null, -1, 0.5, "one", false, 9223372036854775807]:
		old.trade.bribes_paid = bad
		check(not session.saves._valid(old, world, book), "Reject malformed count")
	book.credits = 4999
	catch_up(0)
	check(world.player.health.rescued and world.player.position == world.player.START, "Underfunded")
	check(book.bribes_paid == 0 and book.credits == 0 and not session.bribe_panel.visible, "No bribe on defeat")
	check(not book.owns(1) and book.buy(1) and not book.buy(1), "Free replacement, no duplicates")
	session.equip(0)
	world.player.position = world.surface_point(SPOT)
	book.credits = 12000
	var cargo := place(H.CHIMP, 38000., Vector3.ZERO)
	cargo.loaded = true
	book.pushing = true
	book.cart_at = world.player.position + Vector3.FORWARD*1.3
	session.haul.refresh()
	catch_up(0)
	check(session.park.awaiting_bribe and session.bribe_panel.visible and session._modal == session.bribe_panel, "Prompt")
	check(book.credits == 12000 and book.bribes_paid == 0, "No payment on offer")
	check(world.player.health.points == 10 and not world.player.is_processing_input(), "Pause before final hit")
	tap(KEY_R)
	tap(KEY_I)
	check(session.bribe_panel.visible and not world.inventory.visible and world.player.position.distance_to(SPOT) < 3., "Modal input")
	var pending: Dictionary = session.saves.latest(world, book)
	check(pending.get("park", {}).get("awaiting_bribe", false), "Pending offer saved")
	if not session.bribe_panel.visible or not pending.get("park", {}).get("awaiting_bribe", false):
		quit(1)
		return
	if "--browser-fixture" in OS.get_cmdline_user_args():
		var path := ProjectSettings.globalize_path("res://../build/bribe/pending.json")
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify([memory.get(0,""), memory.get(1,"")]))
		file.close()
	await shot("first", "bribes")
	await load_game()
	tap(KEY_ENTER)
	book = session.ledger
	check(session.active and session.bribe_panel.visible and book.credits == 12000, "Continue reopens offer")
	if not session.bribe_panel.visible:
		quit(1)
		return
	session.set_physics_process(false)
	world.player.set_physics_process(false)
	var pos: Vector3 = world.player.position
	tap(KEY_RIGHT)
	await shot("pay", "bribes")
	tap(KEY_ENTER)
	check(book.credits == 7000 and book.bribes_paid == 1, "One debit")
	session._settle_bribe(true)
	check(book.credits == 7000 and book.bribes_paid == 1, "Duplicate input")
	check(not session.park.awaiting_bribe and session.park.patrols.dismissed(0), "Patrol leaves")
	check(world.player.position == pos and world.player.health.points == 10 and book.pushing and book.cart_count() == 1, "Retain place, HP and cart")
	check(world.player.is_processing_input() and world.can_process(), "Restore player input")
	session.park._observe(pos)
	session.encounter.recorded.emit(cargo.item, pos)
	check(session.park.patrols.pursuing == -1, "Same group cannot immediately reopen offer")
	var saved: Dictionary = session.saves.latest(world, book)
	check(saved.trade.bribes_paid == 1 and saved.trade.credits == 7000 and not saved.park.awaiting_bribe, "Payment saved together")
	await shot("paid", "bribes")
	await load_game()
	tap(KEY_ENTER)
	session.set_physics_process(false)
	world.player.set_physics_process(false)
	book = session.ledger
	check(book.bribes_paid == 1 and book.credits == 7000 and session.park.patrols.dismissed(0), "Paid save restored")
	catch_up(1)
	var ui = session.bribe_panel
	check(ui.visible and ui._cost == 7000 and ui._next == 9000, "Second price with exact funds")
	await shot("second", "bribes")
	click(ui._origin + ui._button(1).get_center()*ui._zoom)
	check(book.bribes_paid == 2 and book.credits == 0 and session.park.patrols.dismissed(1), "Pointer and exact funds")
	book.credits = 8999
	catch_up(2)
	check(world.player.health.rescued and not ui.visible and book.credits == 0 and book.bribes_paid == 2, "Rising price enforced")
	check(not book.pushing and book.cart_count() == 0, "Cart parked and emptied on defeat")
	book.credits = 10000
	catch_up(3)
	check(ui.visible and ui._cost == 9000 and ui._next == 11000, "Third price")
	tap(KEY_ESCAPE)
	check(not ui.visible and world.player.health.rescued and book.credits == 0 and book.bribes_paid == 2, "Decline forfeits credits and preserves price")
	check(session.saves.latest(world, book).position == world.player.START, "Return saved")
	var fresh := Trade.new()
	check(fresh.bribes_paid == 0, "Different walk starts at base price")
	if not failures:
		print("PASS bribe offers, loaded cart, decline, short funds, exact payment, input, departure, scaling and Continue")
	quit(int(failures > 0))

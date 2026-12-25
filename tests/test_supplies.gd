extends "test_health.gd"
## Exercise the real desk, pack, player and per-walk saves. Captures stage
## the damage signals and credits while the current layout handles all input.
const S := Trade.Supplies


func finish_pose() -> void:
	session.supply_art._process(3.)
	session._physics_process(.01)
	check(not session._using_supply and not session.ledger.supplies.guarding, "Action ends")
	check(session.encounter.art.visible == (session.ledger.equipped != 0), "Hands return to previous state")


func at_peak(label: String) -> void:
	session.supply_art._process(.43)
	panel._process(.12)
	await shot(label, "survival")


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var ledger: Trade = session.ledger
	var belt: S = ledger.supplies
	var hp = world.player.health
	var pack = world.inventory
	var before := ledger.slots.duplicate()
	var legacy := ledger.snapshot(before)
	legacy.erase("supplies")
	check(ledger.valid(legacy), "Accept older walk")
	var old := Trade.new()
	old.restore(legacy, [])
	check(old.supplies.count == [0, 0, 0, 0, 0], "No invented items")
	check(not session.buy_supply(S.VEST), "Purchases require desk")
	tap(KEY_TAB)
	check(not session._using_supply and not belt.guarding, "Unowned guard")
	tap(KEY_F)
	await select_button("tab", panel.SURVIVAL)
	await shot("desk", "survival")
	for id in [S.BANDAGE, S.BRACERS, S.BRIAR]:
		await select_button("supply", id)
	check(ledger.credits == 0 and belt.protection() == 15 and belt.count[S.BRIAR] == 1, "Starting budget")
	check(not session.buy_supply(S.AID), "Cannot overspend")
	ledger.credits = 500
	await select_button("supply", S.VEST)
	await select_button("supply", S.AID)
	check(belt.protection() == 40 and ledger.credits == 391, "Both wearables reduce damage")
	var balance := ledger.credits
	check(not session.buy_supply(S.BRIAR) and ledger.credits == balance, "No duplicate charges")
	check(ledger.slots == before, "No pack slots used")
	for i in 5:
		check(session.buy_supply(S.BANDAGE), "Stock bandages")
	check(not session.buy_supply(S.BANDAGE) and ledger.credits == balance - 50, "Stack full")
	panel._duration = 0.
	panel.queue_redraw()
	await shot("purchased", "survival")
	tap(KEY_F)
	tap(KEY_I)
	tap(KEY_V)
	check(pack.supplies_open and not pack.kit_open and not pack.bag.shown, "Supplies page")
	tap(KEY_ENTER)
	check(pack.visible and belt.count[S.BANDAGE] == 6, "Full health keeps bandage")
	tap(KEY_DOWN)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(belt.protection() == 25, "Remove bracers by keyboard")
	var row := Vector2(642, 149 + 58 * S.BRACERS)
	click(pack._origin + row * pack._zoom)
	check(belt.protection() == 40, "Wear bracers by mouse")
	tap(KEY_V)
	click(pack._origin + pack.SUPPLIES.get_center() * pack._zoom)
	check(pack.supplies_open, "Open supplies by pointer")
	await shot("pack", "survival")
	tap(KEY_I)
	session.equip(0)
	world.player.camera.rotation.x = -1.48
	panel._duration = 0.
	panel._process(.1)
	await shot("worn", "survival")
	world.player.camera.rotation.x = -.14
	session.equip(1)
	world.player.set_physics_process(false)
	world.wildlife.set_physics_process(false)
	session.set_physics_process(false)
	world.player.position = world.floor_point(-30.8, .47)
	world.player.rotation.y = PI * .5
	world.stream_ground(world.player.position)
	world.minimap._process(.24)
	session._physics_process(.1)
	# Replay the same gorilla rush as the unprotected health test.
	await encounter(true)
	check(hp.points == 100 and not belt.guarding, "First contact blocked")
	world.wildlife.contact.emit(H.GORILLA, 42)
	check(hp.points == 75 and hp.last_hit == 25, "Second contact applies worn protection")
	finish_pose()
	tap(KEY_TAB)
	check(not belt.guarding and not session._using_supply, "Guard has a cooldown")
	session._physics_process(3.)
	tap(KEY_BRACKETLEFT)
	check(hp.points == 100 and belt.count[S.BANDAGE] == 5, "Quick healing")
	await at_peak("medicine")
	finish_pose()
	hp.restore(61)
	tap(KEY_I)
	tap(KEY_V)
	click(pack._origin + Vector2(645, 149 + S.AID * 58) * pack._zoom)
	check(not pack.visible and hp.points == 100 and belt.count[S.AID] == 0, "Pouch heal caps at 100")
	finish_pose()
	tap(KEY_BRACKETRIGHT)
	check(not session._using_supply, "Out of medicine")
	session._physics_process(8.)
	tap(KEY_TAB)
	session._physics_process(.5)
	check(belt.guarding, "Cooldown ends")
	tap(KEY_I)
	session._physics_process(.05)
	check(not belt.guarding and not session._using_supply, "Opening pack cancels guard")
	tap(KEY_I)
	var saved: Dictionary = session.saves.latest(world, ledger)
	check(saved.trade.supplies.count == [5, 0, 1, 1, 1] and saved.trade.supplies.cooldown > 0., "Action and cooldown saved")
	var copy := Trade.new()
	copy.restore(saved.trade, [])
	check(copy.supplies.protection() == 40 and not copy.supplies.guarding, "Worn state persists, no free block")
	for bad in [null, {}, {"count": [1]}, {"count": [7, 0, 0, 0, 0]}]:
		var invalid := ledger.snapshot(ledger.slots)
		invalid.supplies = bad
		check(not ledger.valid(invalid), "Reject malformed supplies")
	var mismatch := ledger.snapshot(ledger.slots)
	mismatch.supplies.count[S.VEST] = 0
	check(not ledger.valid(mismatch), "Reject unowned vest")
	if failures == 0:
		print("PASS shop, stacks, supplies UI, legacy saves, wearables, healing, guard, cooldown and restoration")
	quit(1 if failures else 0)

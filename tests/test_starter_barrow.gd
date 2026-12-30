extends "test_hauling.gd"
## A free barrow must be usable on a fresh walk, including across Continue.
## godot --headless --path game --fixed-fps 30 --script ../tests/test_starter_barrow.gd


func place(kind: int, grams: float, offset: Vector3) -> Dictionary:
	var trail := {
		"at": world.player.position + offset, "item": specimen(kind, grams),
		"ready": true, "points": PackedVector3Array(), "progress": 1., "wear": 0., "left": 0.
	}
	session.ledger.tracks.append(trail)
	session.haul.refresh()
	return trail


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 4:
		await physics_frame
	var book: Trade = session.ledger
	var haul = session.haul
	check(haul.barrow.visible and not haul.barrow._reinforced, "Starter at camp")
	check("150 kg" in haul.hint(true, false), "Starter weight visible at camp")
	await shot("free", "barrow")
	tap(KEY_Z)
	check(book.pushing and not book.equipped and book.credits == 100, "Take the free starter")
	check(book.cart_at.z < world.player.START.z and is_zero_approx(book.cart_yaw), "Point out along the clear pier")
	tap(KEY_Z)
	check(not book.pushing and not haul.busy(), "Park starter")

	# Place the barrow on the trail, just short of the landing.
	var field := Vector3(0., .55, 25.7)
	world.player.position = field
	book.cart_at = field + Vector3.BACK * 1.38
	haul.refresh()
	tap(KEY_Z)
	check(book.pushing, "Attach to starter in field")
	var first := place(H.HOG, 78000., Vector3(.95, 0., 1.12))
	tap(KEY_F)
	check(first.get("loaded", false) and book.cart_mass() == 78000., "First load")
	var second := place(H.SITATUNGA, 72000., Vector3(-.84, 0., .82))
	tap(KEY_F)
	check(second.get("loaded", false) and book.cart_mass() == 150000., "Exactly 150 kg aboard")
	for i in 4:
		await physics_frame
	var saved_at := book.cart_at
	var xp := book.xp
	check("150 / 150 kg" in haul.hint(false, false), "Visible load and limit")
	await shot("full", "barrow")
	if not await resume_walk():
		quit(1)
		return
	book = session.ledger
	haul = session.haul
	check(book.pushing and book.cart_at.distance_to(saved_at) < .05, "Continue at saved location")
	check(book.cart_mass() == 150000. and book.cart_count() == 2 and book.xp == xp, "Continue preserves starter load")
	var small := place(H.RAT, 950., Vector3(.54, 0., 1.02))
	check("unload" in haul.hint(false, false), "Explain how to free space")
	tap(KEY_F)
	check(not small.get("loaded", false) and book.cart_count() == 2 and book.xp == xp, "Reject excess without XP")
	tap(KEY_Z)
	tap(KEY_Z)
	check(book.dragging == small.item.id, "Dragging beside a parked barrow")
	tap(KEY_F)
	check(book.dragging == small.item.id and book.cart_count() == 2, "Overweight transfer leaves the load attached")
	tap(KEY_Z)
	tap(KEY_U)
	check(book.cart_count() == 1 and book.cart_mass() == 78000., "Unload frees capacity")
	tap(KEY_F)
	check(book.cart_count() == 2 and book.cart_mass() <= Trade.STARTER_GRAMS, "Load again after freeing weight")
	# A neighbouring body above the limit must not prevent delivery or
	# access to the desk for the upgrade. Stage it on the boards.
	book.tracks = book.tracks.filter(func(t): return t.get("loaded", false))
	world.player.position = world.player.START
	book.cart_at = Trade.CART_HOME
	haul.refresh()
	var giant := place(H.BONGO, 202000., Vector3(-.68, 0., .7))
	check("Deliver" in haul.hint(true, false), "Delivery available beside oversized body")
	tap(KEY_F)
	check(not book.pushing and book.cart_count() == 0 and book.records.size() == 2, "Deliver starter to camp")
	check("Upgrade" in haul.hint(true, false), "Suggest reinforcement for a heavier individual")
	book.credits = Trade.COST[Trade.REINFORCEMENT]
	tap(KEY_F)
	check(panel.trading, "Desk accessible beside oversized body")
	panel._select(panel.TOOLS)
	await shot("upgrade", "barrow")
	await select_button("buy", Trade.REINFORCEMENT)
	tap(KEY_F)
	check(book.credits == 0 and haul.barrow._reinforced and book.cart_at == Trade.CART_HOME, "Upgrade in place")
	tap(KEY_F)
	check(giant.get("loaded", false) and book.cart_mass() == 202000., "Reinforced barrow accepts larger load")
	if failures == 0:
		print("PASS free barrow, exact weight, overage, unloading, Continue, delivery and reinforcement")
	quit(0 if failures == 0 else 1)

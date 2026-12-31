extends "test_market.gd"
## godot --headless --path game --fixed-fps 30 --script ../tests/test_decay.gd
## Append -- --capture on a display for market, parts and bag screenshots.
const Decay := Trade.Decay


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	test_age()
	test_spoilage()
	test_preservation()
	await test_views()
	if not errors:
		print("PASS elapsed days, transfers, save migration, depreciation, expiry, preservation and open panels")
	quit(1 if errors else 0)


func trail(item: Dictionary, ready := true, loaded := false) -> Dictionary:
	return {"at": Vector3.ZERO, "item": item, "ready": ready, "loaded": loaded,
		"points": PackedVector3Array(), "left": 2., "wear": 0., "progress": 0.}


func test_age() -> void:
	var book := ledger()
	var game := row(H.HOG)
	var quote := Trade.price(game, 30)
	var part := Trade.price(game, 30, Loot.MEAT)
	var records := [game, row(H.LEOPARD)]
	for item in records:
		Decay.stamp(item, 2.75)
		book.records.append(item)
	book.age_bodies(3.75)
	check(Trade.price(game, 30) == quote and Decay.remaining(game) == "4d", "One full day of grace")
	var prior := quote
	for i in range(1, 8):
		book.age_bodies(3.75 + .5 * i)
		var price := Trade.price(game, 30)
		check(price < prior and price > 0, "Progressive markdown at constant demand")
		prior = price
	check(Trade.price(game, 30, Loot.MEAT) < part, "Parts lose value too")
	var credits := book.credits
	var amount := Trade.price(game, 30, Loot.MEAT)
	check(book.exchange(0, 30, false, Loot.MEAT, false) and book.credits == credits + amount, "Displayed part payout")
	credits = book.credits
	amount = Trade.price(records[1], 30)
	check(book.exchange(1, 30, true, -1, false) and book.credits == credits + amount, "Restricted payout")
	check(book.age_bodies(7.75) == 1 and book.records.is_empty(), "Partially sold remainder expires")


func test_spoilage() -> void:
	var book := ledger()
	book.credits += Trade.COST[Trade.REINFORCEMENT]
	check(book.buy(Trade.REINFORCEMENT), "Room for a bongo")
	book.tracks = [trail(row(H.RAT)), trail(row(H.DUIKER)), trail(row(H.BONGO), true, true), trail(row(H.IBIS), false)]
	book.pack = [row(H.MOUSE)]
	book.records = [row(H.BUFFALO)]
	book.dragging = book.tracks[1].item.id
	var old := book.snapshot(book.slots)
	check(book.valid(old), "Pre-decomposition save")
	var restored := Trade.new()
	restored.restore(old, pack())
	check(restored.age_bodies(120.) == 0 and restored.pack[0].age_days == 0., "Old stock restored fresh")
	check(not restored.tracks.back().item.has("fresh_at"), "Pending tracks stay alive")
	var moving: Dictionary = restored.tracks.pop_front().item
	restored.pack.append(moving)
	restored.age_bodies(121.)
	restored.tracks.append(trail(restored.pack.pop_back(), true, true))
	restored.age_bodies(122.)
	restored.deposit(restored.tracks.pop_back().item)
	Decay.stamp(moving, 123.)
	restored.age_bodies(123.)
	check(Decay.progress(moving) == .5, "Ground, pack, cart and counter share one timestamp")
	var data: Dictionary = bytes_to_var(var_to_bytes(restored.snapshot(restored.slots)))
	check(restored.valid(data), "Aged data is serializable")
	for bad in [{"fresh_at": NAN}, {"age_days": -1.}, {"age_days": 5.}, {"fresh_at": "today"}]:
		var broken := data.duplicate(true)
		broken.records[0].merge(bad, true)
		check(not restored.valid(broken), "Invalid age data")
	book.restore(data, pack())
	check(book.age_bodies(124.999) == 0 and Decay.remaining(book.records[0]) == "<1h", "Last hour")
	check(book.age_bodies(125.) == 5 and book.age_bodies(125.) == 0, "Exactly once at five days")
	check(book.dragging.is_empty() and book.cargo().is_empty() and book.pack.is_empty(), "No dangling loads")
	check(book.tracks.size() == 1 and not book.tracks[0].ready and book.records.is_empty(), "Pending track retained")
	check(book.valid(book.snapshot(book.slots)), "Clean save after expiry")


func test_preservation() -> void:
	var book := ledger()
	book.records = [row(H.DUIKER), row(H.HORNBILL)]
	book.age_bodies(0.)
	book.age_bodies(4.)
	check(book.exchange(0, 4, false, -1, true), "Preserve whole")
	check(book.exchange(0, 4, false, Loot.FEATHER, true), "Preserve one part")
	check(book.mount(0, 0) and book.mount(1, 1), "Display both")
	check(book.age_bodies(500.) == 1 and book.trophies.size() == 2, "Only unpreserved parts expire")
	for item in book.trophies:
		check(not item.has("fresh_at") and not item.has("age_days"), "Permanent trophy")
	check(book.valid(book.snapshot(book.slots)), "Mounted trophies persist")


func shot(label: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		return
	for i in 2:
		await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../build/fall/")
	DirAccess.make_dir_recursive_absolute(path)
	check(root.get_texture().get_image().save_png(path + label + ".png") == OK, label)


func specimen(kind: int, tier: int, age: float) -> Dictionary:
	var id := 1000 + kind
	while Trade.Value.Appearance.morph(id) != tier:
		id += 1
	var item := row(kind, id)
	Decay.stamp(item, 12. - age)
	return item


func test_views() -> void:
	var scene = load("res://start.tscn").instantiate()
	var session = scene.get_node("Expedition")
	session.saves.memory_only = true
	root.add_child(scene)
	await process_frame
	scene.get_node("Menu")._enter_forest(false)
	var book: Trade = session.ledger
	var clock = session.world.clock
	var panel = session.panel
	clock.cycling = false
	clock.elapsed_days = 12.
	book.records = [specimen(H.HOG, 0, 4.99), specimen(H.DUIKER, 1, .25),
		specimen(H.EPAULETTE, 2, 2.625), specimen(H.PORCUPINE, 3, 4.91), specimen(H.LEOPARD, 1, 1.8)]
	book.age_bodies(clock.elapsed_days)
	panel.open()
	check(panel.trading and panel.tab == panel.MARKET, "Opened public offers")
	await shot("decay-market")
	panel._activate("detail", 3)
	await shot("decay-parts")
	clock.elapsed_days = 12.02
	book.age_bodies(clock.elapsed_days)
	check(panel.detail == 2 and book.records[panel.detail].kind == H.PORCUPINE, "Same detail after reindex")
	clock.elapsed_days = 12.1
	book.age_bodies(clock.elapsed_days)
	check(panel.detail == -1 and panel._buttons.is_empty(), "Stale part actions cleared")
	panel._activate("part_sell", Loot.MEAT)
	check(book.records.size() == 3 and book.records[0].taken.is_empty(), "Stale sale ignored")
	panel._select(panel.PRIVATE)
	book.records.append(specimen(H.ELEPHANT, 3, 0.))
	book.records.append(specimen(H.SOFTSHELL, 0, 4.2))
	book.records.append(specimen(H.GOLDEN_CAT, 2, 3.6))
	book.age_bodies(clock.elapsed_days)
	await shot("decay-private")
	book.records.append(specimen(H.PANGOLIN, 0, 4.875))
	panel._activate("page", 1)
	clock.elapsed_days = 12.125
	book.age_bodies(clock.elapsed_days)
	check(panel.page == 0, "Last market page disappears safely")
	panel.close(false)
	var inventory = session.world.inventory
	book.pack = [specimen(H.RAT, 0, 4.85), specimen(H.HORNBILL, 2, 2.125), specimen(H.TURACO, 3, .125)]
	book.age_bodies(clock.elapsed_days)
	inventory.open()
	inventory.bag.toggle()
	inventory.bag.key(KEY_DOWN)
	await shot("decay-bag")
	clock.elapsed_days = 12.25
	book.age_bodies(clock.elapsed_days)
	check(inventory.bag.selected == 0 and book.pack[0].kind == H.HORNBILL, "Retain selection after pack expiry")
	clock.elapsed_days = 18.
	book.age_bodies(clock.elapsed_days)
	inventory.bag.key(KEY_ENTER)
	check(inventory.bag.selected == 0 and book.pack.is_empty(), "Empty bag stays usable")

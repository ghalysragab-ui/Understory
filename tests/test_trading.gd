extends "test_expedition.gd"
## Two-day requests, individual and part quotes, trophy identity and housing.
const Value := Trade.Value
const H := Value.H
const Loot := Trade.Loot
const Offers := Trade.Collectors


func specimen(k: int, tier := 0, start := 40) -> Dictionary:
	while Value.Appearance.morph(start) != tier:
		start += 1
	var r := Value._record(k, start, 1., Value.MASS_MG[k] * .001)
	r.quality = 2
	r.young = false
	r.taken = []
	return r


func prices():
	var count := 0
	var higher := 0
	for k in Value.IDS.size():
		var base := specimen(k)
		var prior := 0
		var special := Trade.restricted(base)
		count += int(special)
		for tier in 4:
			var r := specimen(k, tier)
			var whole := Trade.price(r, 0)
			check(whole > prior, "Variant premium " + r.name)
			prior = whole
			check((Trade.keep_cost(r) > Trade.PRESERVE) == special, "Preservation fee " + r.name)
			var pieces := 0
			for part in Loot.types(k):
				pieces += Trade.price(r, 0, part)
				check((Trade.keep_cost(r, part) > Trade.KEEP) == special, "Part fee")
			higher += int(pieces > whole)
			if special:
				check(pieces > whole, "Private set premium " + r.name)
			r.part = -1
			var offer := {"kind": k, "part": -1, "percent": 220}
			check(Trade.collector_quote(r, offer) - Trade.keep_cost(r) > pieces, "Collector premium " + r.name)
			if k in Offers.HEADLINERS and tier in [0, 3]:
				print(r.name, " ", r.rarity, " whole ", whole, " parts ", pieces, " preserved ", Trade.collector_quote(r, offer))
	check(higher >= 500, "Parts usually worth more")
	print(count, " private species, ", higher, "/512 sets worth more than whole")
	var elephant := specimen(H.ELEPHANT)
	check(Trade.price(elephant, 0, Loot.TUSK) > Trade.price(elephant, 0, Loot.SKIN), "Tusk premium")
	var board := Offers.new()
	for i in 100:
		var seen := {}
		var buyers := {}
		for offer in board.offers(i * 2.):
			check(offer.kind not in seen and offer.buyer not in buyers, "Different clients and species")
			seen[offer.kind] = true
			buyers[offer.buyer] = true
		check(seen.size() == 4, "Full board")
	var book := Trade.new()
	book.credits = Trade.HOUSE_COST[0] - 1
	check(not book.expand_house() and book.house == 1 and book.mounts.size() == 6, "No unpaid housing")
	book.records.append(elephant)
	book.credits = Trade.keep_cost(elephant) - 1
	check(not book.exchange(0, 0, true, -1, true) and book.trophies.is_empty(), "Fee enforced")


func run() -> void:
	prices()
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	world.clock.cycling = false
	var book: Trade = session.ledger
	var old := book.snapshot(book.slots)
	old.erase("house")
	old.erase("collectors")
	var fresh := Trade.new()
	check(fresh.valid(old), "Older walk accepted")
	fresh.restore(old, [])
	check(fresh.house == 1 and fresh.mounts.size() == 6 and fresh.collectors.paid == 0, "Older collection intact")
	book.credits = 50000
	for id in [7, 8, 9]:
		book.buy(id)
	book.collectors.key = 30
	var board := book.collectors.offers(0.).duplicate(true)
	check(board.front().kind == H.GORILLA, "Staged bulletin")
	for k in [H.ELEPHANT, H.CHIMP, H.LEOPARD, H.GORILLA]:
		book.records.append(specimen(k, 0 if k == H.ELEPHANT else 2))
	tap(KEY_F)
	check(panel.tab == panel.PRIVATE and not session.upgrade_cabin(), "Desk and cabin are distinct")
	await shot("black-market", "deals")
	await select_button("detail", 0)
	await shot("tusks", "deals")
	await select_button("detail")
	await select_button("detail", 1)
	await shot("teeth", "deals")
	await select_button("detail")
	var cost := Trade.keep_cost(book.records[3])
	await select_button("keep", 3)
	check(book.trophies.size() == 1 and book.credits == 50000 - Trade.COST[7] - Trade.COST[8] - Trade.COST[9] - cost, "Displayed preservation price charged")
	book.records.append(specimen(H.GORILLA, 0, 555))
	check(session.trade(3, -1, true), "Second gorilla preserved")
	check(session.trade(0, Loot.TUSK, true), "Elephant part preserved")
	var piece: Dictionary = board[3]
	book.records.append(specimen(piece.kind, 3, 9000))
	check(session.trade(3, piece.part, true), "Commission piece ready")
	check(not session.sell_trophy(0, 0, 0), "Cannot trade on wrong tab")
	tap(KEY_F)
	world.player.position = Vector3(5.1, .55, 34.5)
	tap(KEY_F)
	check(panel.decorating, "Cabin interior")
	for tier in [1, 2]:
		var before := book.credits
		await select_button("detail", tier)
		await shot("expand-%s" % tier, "deals")
		await select_button("expand", tier)
		check(book.credits == before - Trade.HOUSE_COST[tier - 1], "Upgrade charged once")
		check(book.house == tier + 1 and session.lodge.trophy_slots().size() == (tier + 1) * 6, "Cabin geometry rebuilt")
		await select_button("spot", tier * 6 + 5)
		await select_button("place", 0 if tier == 1 else 2)
	check(not session.upgrade_cabin() and book.mounts[11] == 0 and book.mounts[17] == 2, "Expansion ceiling and saved shelves")
	await shot("shelves", "deals")
	tap(KEY_F)
	tap(KEY_R)
	tap(KEY_F)
	await select_button("tab", panel.TRADING)
	await shot("collectors", "deals")
	check(not session.sell_trophy(0, 2, 0), "Wrong species and part rejected")
	await select_button("request", 0)
	await shot("offer", "deals")
	await select_button("choice", 1)
	check(panel.bulletin._shown == book.trophies[1].id, "Cycle duplicate trophies")
	await select_button("choice", -1)
	var expected := Trade.collector_quote(book.trophies[0], board[0])
	var balance := book.credits
	await select_button("submit", 0)
	check(book.credits == balance + expected and book.trophies.size() == 3, "Only the chosen trophy traded")
	check(book.mounts[11] == -1 and book.mounts[17] == 1 and book.trophies[1].part == Loot.TUSK, "Unrelated displays retained")
	# Shelf displays are retired with queue_free at the frame boundary.
	await process_frame
	check(session.lodge.trophy_slots()[11].get_child_count() == 0 and session.lodge.trophy_slots()[17].get_child_count() == 1, "Mounted trophy removed in world")
	check(not session.sell_trophy(0, 0, 0), "One commission per client")
	await select_button("request", 3)
	await shot("piece", "deals")
	await select_button("submit", 2)
	check(book.trophies.size() == 2 and book.collectors.filled(3, 0.), "Part commission paid")
	var snapshot := book.snapshot(book.slots)
	check(book.valid(snapshot), "Saved stock, board and house")
	check(not book.valid(snapshot.merged({"house":2}, true)), "Mismatched cabinet rejected")
	var bad := snapshot.duplicate(true)
	bad.collectors.paid = 16
	check(not book.valid(bad), "Impossible receipts rejected")
	check(session.saves.latest(world, book).trade == snapshot, "Autosaved")
	await load_game()
	tap(KEY_ENTER)
	book = session.ledger
	check(book.mounts[17] == 1 and session.lodge.trophy_slots()[17].get_child_count() == 1, "Restored 18 shelves and mounted piece")
	check(book.collectors.offers(1.99) == board and book.collectors.filled(0, 1.99), "Continue keeps bulletin and receipts")
	tap(KEY_F)
	await select_button("tab", panel.TRADING)
	await select_button("request", 1)
	world.clock.elapsed_days = 2.
	check(not session.sell_trophy(1, 0, 0), "Stale window rejected")
	panel._process(.1)
	check(panel.detail == -1 and book.collectors.offers(2.) != board and not book.collectors.filled(0, 2.), "Rollover closes quote and rotates requests")
	if not failures:
		print("PASS collector offers, preservation, payouts, receipt locks, cabinet upgrades, mounts, expiry and Continue")
	quit(int(failures > 0))

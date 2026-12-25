extends SceneTree
## godot --headless --path game --script ../tests/test_market.gd
## Exercise the actual ledger and its binary save format without a live walk.
const Trade := preload("res://trade.gd")
const H := Trade.Value.H
const Loot := Trade.Loot
const Animal := preload("res://fauna/animal.gd")
const Life := preload("res://fauna/life.gd")
var errors := 0


func check(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		errors += 1


func _initialize() -> void:
	test_gear()
	test_quotes()
	test_sales()
	test_home()
	test_saves()
	test_legacy()
	if not errors:
		print("PASS %d species, prices, pack, exchanges, trophies, furniture, saves and migration" % H.IDS.size())
	quit(1 if errors else 0)


func pack() -> Array[StringName]:
	var contents: Array[StringName] = []
	contents.resize(12)
	contents[0] = &"trail_map"
	return contents


func ledger() -> Trade:
	var book := Trade.new()
	book.start(pack())
	return book


func row(kind: int, id := 1312) -> Dictionary:
	var animal := Animal.new()
	animal.kind = kind
	animal.life = Life.new(id, 1., 0.)
	var record := Trade.Value.describe(animal)
	animal.free()
	record.young = false
	record.quality = 1
	record.taken = []
	return record


func test_gear() -> void:
	var book := ledger()
	book.start(book.slots)
	check(book.credits == 100 and book.capacity == 12 and book.owns(1), "Initial grant")
	check(book.slots.count(Trade.ITEMS[1]) == 1, "One grant per pack")
	for id in [-1, 0, 1, 2, Trade.ITEMS.size()]:
		check(not book.buy(id) and book.credits == 100, "Invalid, owned or unaffordable product")
	check(not book.customise(2, "finish"), "Cannot customise unowned gear")
	var medium := {"grams": 20000.01}
	var large := {"grams": 95000.01}
	check(book.needs({"grams": 20000.}).is_empty() and not book.needs(medium).is_empty(), "Small limit")
	check(book.buy(5) and book.capacity == 24 and book.credits == 35, "Bag purchase")
	check(book.needs(medium).is_empty() and not book.needs(large).is_empty(), "Bag size limit")
	check(not book.buy(5) and book.credits == 35, "No duplicate charge")
	book.credits = 5000
	check(book.buy(6) and book.capacity == 36 and book.needs(large).is_empty(), "Cart capacity")
	book.records.resize(book.capacity)
	check(not book.needs(medium).is_empty(), "Full pack")
	book.records.clear()
	for id in [2, 3, 4]:
		var before := book.credits
		check(book.buy(id) and book.equipped == id and book.owns(id), "Gear ownership")
		check(book.credits == before - Trade.COST[id] and not book.buy(id), "One-time payment")
		for rank in 3:
			var cost := book.upgrade_cost(id)
			before = book.credits
			check(book.customise(id, "upgrade") and book.ranks[id] == rank + 1, "Upgrade rank")
			check(book.credits == before - cost, "Upgrade quote")
		before = book.credits
		check(not book.customise(id, "upgrade") and book.credits == before, "Upgrade ceiling")
		check(book.customise(id, "finish") and book.finishes[id] == 1, "Individual finish")
	check(book.finishes[1] == 0 and not book.customise(5, "finish"), "Independent ownership")


func test_quotes() -> void:
	var prices := {}
	var sample := row(H.HOG)
	for day in 100:
		prices[Trade.price(sample, day)] = true
	check(prices.size() == Trade.RATES.size(), "Daily offers vary")
	var prior := 0
	for quality in 3:
		sample.quality = quality
		var quote := Trade.price(sample, 5)
		check(quote > prior, "Higher condition improves price")
		prior = quote
	var base := Trade.Value.price(H.HOG, sample.grams, 0)
	check(Trade.Value.price(H.HOG, sample.grams * 1.1, 0) > base, "Weight premium")
	for tier in range(1, 4):
		var quote := Trade.Value.price(H.HOG, sample.grams, tier)
		check(quote > base, "Variant premium")
		base = quote
	check(Trade.weight(.25) == "250 mg" and Trade.weight(5.) == "5.0 g", "Small weights")
	check(Trade.weight(2500.) == "2.50 kg", "Large weights")


func test_sales() -> void:
	var book := ledger()
	book.credits = 500
	var sample := row(H.HOG)
	book.records.append(sample)
	check(not book.exchange(0, 8, false, Loot.SKIN, false), "Tool ownership enforced")
	check(not book.exchange(0, 8, false, Loot.FEATHER, false), "Species-specific part")
	check(not book.exchange(0, 8, true, -1, false) and book.credits == 500, "Wrong buyer rejected")
	var amount := Trade.price(sample, 8)
	check(book.exchange(0, 8, false, -1, false) and book.credits == 500 + amount, "Whole quote paid")
	check(not book.exchange(0, 8, false, -1, false), "Whole sale final")
	for id in [7, 8, 9]:
		check(book.buy(id), "Part permission")
	var private_count := 0
	for kind in H.IDS.size():
		sample = row(kind)
		book.records.assign([sample])
		var restricted := Trade.restricted(sample)
		private_count += int(restricted)
		check(not book.exchange(0, 1, not restricted, -1, false), "Buyer restriction")
		var types := Loot.types(kind)
		check(not types.is_empty(), "Missing parts for " + H.IDS[kind])
		for part in types:
			var before := book.credits
			amount = Trade.price(sample, 1, part)
			check(book.exchange(0, 1, restricted, part, false), "Sell each part once")
			check(not book.exchange(0, 1, restricted, part, false), "No duplicate parts")
			check(not book.exchange(0, 1, restricted, -1, false), "Cannot resell incomplete record")
			check(book.credits == before + amount, "Part quote paid once")
		check(book.records.is_empty(), "Completed record removed")
	check(private_count > 0 and private_count < H.IDS.size(), "Both buyers represented")


func test_home() -> void:
	var book := ledger()
	book.records.assign([row(H.RAT), row(H.HORNBILL)])
	book.credits = Trade.PRESERVE - 1
	check(not book.exchange(0, 2, false, -1, true) and book.records.size() == 2, "Preservation fee")
	book.credits = Trade.PRESERVE + Trade.KEEP
	check(book.exchange(0, 2, false, -1, true), "Preserve whole")
	check(book.exchange(0, 2, false, Loot.FEATHER, true), "Preserve part")
	check(book.credits == 0 and book.trophies.size() == 2, "Both preservation fees debited")
	check(book.trophies[0].part == -1 and book.trophies[1].part == Loot.FEATHER, "Trophy identity")
	check(book.records.size() == 1 and book.records[0].taken == [Loot.FEATHER], "Partial record retained")
	check(book.mount(0, 0) and book.mount(5, 1) and book.mount(4, 0), "Move a trophy")
	check(book.mounts == [-1, -1, -1, -1, 0, 1], "Unique mounts")
	check(book.mount(4, -1) and book.trophies.size() == 2, "Take down without losing")
	check(not book.mount(6, 0) and not book.mount(0, 2), "Reject invalid mount")
	check(not book.furnish(0, 1) and not book.unlocked[1], "No credit for furniture")
	book.credits = Trade.FURNITURE_COST[1]
	check(book.furnish(0, 1) and book.furnish(1, 1) and book.credits == 0, "Pay once per design")
	check(book.furnish(0, 0) and book.unlocked[1] and book.furniture[0] == 0, "Clear without relocking")
	check(not book.furnish(4, 1) and not book.furnish(0, 5), "Reject invalid furniture")


func test_saves() -> void:
	var book := ledger()
	book.credits = 1200
	book.buy(2)
	book.customise(2, "finish")
	book.customise(2, "upgrade")
	book.records.assign([row(H.RAT), row(H.HORNBILL)])
	book.exchange(0, 2, false, -1, true)
	book.exchange(0, 2, false, Loot.FEATHER, true)
	book.mount(4, 0)
	book.furnish(3, 2)
	book.tracks.append({"item": row(H.RAT, 1341), "at": Vector3(5, 0, 8),
		"left": 3., "wear": .4, "progress": .6, "ready": false,
		"points": PackedVector3Array([Vector3(3, 0, 8), Vector3(4, 0, 8)])})
	var saved: Dictionary = bytes_to_var(var_to_bytes(book.snapshot(book.slots)))
	check(book.valid(saved), "Snapshot accepted")
	var copy := Trade.new()
	var restored: Array[StringName] = []
	copy.restore(saved, restored)
	check(copy.snapshot(restored) == saved, "All persistent fields round trip")
	for bad in [{"credits": -1}, {"version": 99}, {"ranks": [0, 0, 4, 0, 0]},
			{"mounts": [0, 0, -1, -1, -1, -1]}, {"mounts": [2, -1, -1, -1, -1, -1]},
			{"furniture": [0, 0, 4, 2]}, {"tracks": [saved.tracks[0], saved.tracks[0]]}]:
		check(not book.valid(saved.merged(bad, true)), "Reject malformed field " + bad.keys()[0])
	var corrupt := saved.duplicate(true)
	corrupt.records[0].taken = [Loot.FEATHER, Loot.FEATHER]
	check(not book.valid(corrupt), "Duplicate part rejected")
	corrupt = saved.duplicate(true)
	corrupt.tracks[0].at.y = NAN
	check(not book.valid(corrupt), "Invalid track rejected")
	corrupt = saved.duplicate(true)
	corrupt.trophies[1].part = Loot.SHELL
	check(not book.valid(corrupt), "Invalid trophy rejected")
	corrupt = saved.duplicate(true)
	corrupt.trophies.append(corrupt.trophies[0])
	check(not book.valid(corrupt), "Duplicate mounted identity")
	saved.records[0].price += 20
	check(not book.valid(saved) and copy.records == book.records, "Tampered offer and independent restore")


func test_legacy() -> void:
	var contents := pack()
	contents[1] = &"echo_bloom"
	contents[2] = &"sunvine"
	contents[3] = &"folio"
	var item := row(H.RAT)
	for key in ["taken", "quality", "young"]:
		item.erase(key)
	var old := {"slots": contents, "equipped": 2, "credits": 19, "records": [item],
		"day": 12, "seen": {item.id: true}}
	var book := Trade.new()
	check(book.valid(old), "Legacy save recognized")
	var restored := pack()
	book.restore(old, restored)
	var payout := maxi(1, roundi(item.price * Trade.rate(item, 12) / 100.))
	check(book.credits == 19 + payout and book.records.is_empty(), "Legacy value credited")
	check(book.owns(1) and book.owns(2) and book.equipped == 2 and book.capacity == 36, "Legacy gear")
	book.restore(old, restored)
	check(book.credits == 19 + payout, "Repeat migration is idempotent")
	var upgraded := book.snapshot(restored)
	check(book.valid(upgraded), "Migrated save valid")
	var reloaded := Trade.new()
	reloaded.restore(upgraded, pack())
	check(reloaded.credits == 19 + payout, "No second credit on continue")

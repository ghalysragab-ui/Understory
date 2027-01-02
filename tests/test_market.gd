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
	test_carry_limits()
	test_cart_limits()
	test_cart_tiers()
	test_previous_carts()
	test_progress()
	test_weight()
	test_quotes()
	test_sales()
	test_home()
	test_saves()
	test_legacy()
	test_version_two()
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
	check(book.buy(5) and book.capacity == 24 and book.credits == 35, "Bag purchase")
	check(not book.buy(5) and book.credits == 35, "No duplicate charge")
	book.credits = 5000
	check(book.buy(6) and book.capacity == 24 and book.cargo().is_empty(), "Cart is separate from bag")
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


func test_carry_limits() -> void:
	var book := ledger()
	for limit in [[1000., 1, 2], [5000., 2, 3], [15000., 3, 5], [30000., 5, 8]]:
		check(Trade.space({"grams": limit[0]}) == limit[1], "Slot boundary included")
		check(Trade.space({"grams": limit[0] + .01}) == limit[2], "Next slot band")
	check(book.limit() == 70000. and book.needs({"grams": 70000.}).is_empty(), "70 kg accepted")
	check(not book.needs({"grams": 70000.01}).is_empty(), "Overweight rejected")
	check(book.can_drag({"grams": 80000.}), "80 kg and an empty bag")
	book.pack.append({"grams": 5000.})
	check(not book.can_drag({"grams": 80000.}), "80 kg plus 5 kg too heavy")
	book.pack[0].grams = 2000.
	check(book.can_drag({"grams": 77000.}), "77 kg plus 2 kg within reach")
	check(book.mass() == 2000. and book.used() == 2, "Independent weight and volume")
	book.pack.clear()
	for n in 12:
		book.pack.append({"grams": 15.})
	check(not book.needs({"grams": 5.}).is_empty(), "Full despite low mass")
	check(book.buy(5) and book.needs({"grams": 5.}).is_empty(), "Field bag increases space")
	check(book.limit() == 70000., "Space upgrade does not raise weight limit")
	book.pack.clear()
	for n in 36:
		book.records.append({"grams": 90000.})
	check(book.mass() == 0. and book.used() == 0, "Camp stock stays at the landing")


func cargo_row(item: Dictionary) -> Dictionary:
	return {"item": item, "at": Trade.CART_HOME, "loaded": true,
		"ready": true, "points": PackedVector3Array(), "progress": 1., "wear": 0., "left": 0.}


func test_cart_limits() -> void:
	var book := ledger()
	var original := book.snapshot(book.slots)
	book.restore(original, book.slots)
	check(book.credits == original.credits and book.slots == original.slots, "Starter without purchase or pack changes")
	check(book.cart_at == Trade.CART_HOME and book.cart_count() == 0, "Existing walk has an empty starter")
	book.pack.append(row(H.RAT))
	var a := row(H.HOG)
	var b := row(H.HOG, 2008)
	for r in [a, b]:
		r.grams = 75000.
		r.price = Trade.Value.price(r.kind, r.grams, Trade.Value.VARIANT.find(r.variant))
	book.tracks.append(cargo_row(a))
	check(not book.cart_needs(b) and book.cart_mass() == 75000., "Exact 150 kg independent of bag")
	check(not book.cart_needs({"grams": 75000.01}).is_empty(), "Reject 10 mg over the weight limit")
	book.tracks.append(cargo_row(b))
	book.cart_at = Vector3(40., 1.35, 12.)
	book.cart_yaw = -.35
	book.pushing = true
	var saved := book.snapshot(book.slots)
	check(book.valid(saved) and book.cart_mass() == Trade.STARTER_GRAMS, "Save the full starter while pushing")
	var copy := ledger()
	copy.restore(saved, copy.slots)
	check(copy.snapshot(copy.slots) == saved, "Restore position, motion and exact loads")
	book.tracks.append(cargo_row(row(H.MOUSE)))
	check(not book.valid(book.snapshot(book.slots)), "Reject overweight starter save")
	book.credits = Trade.COST[Trade.REINFORCEMENT]
	check(book.buy(Trade.REINFORCEMENT) and book.credits == 0, "Reinforce once")
	saved = book.snapshot(book.slots)
	check(book.valid(saved), "Tier two adds room")
	copy.restore(saved, copy.slots)
	check(copy.snapshot(copy.slots) == saved and copy.cart_mass() > Trade.STARTER_GRAMS, "Retain paid cargo on Continue")
	check("5000 kg" in copy.cart_needs(row(H.ELEPHANT)), "Show the required capacity")
	for candidate in [ledger(), copy]:
		candidate.tracks.clear()
		for i in 4:
			candidate.tracks.append(cargo_row(row(H.MOUSE, i + 1)))
		check(candidate.valid(candidate.snapshot(candidate.slots)), "Four small bodies accepted")
		check(not candidate.cart_needs(a).is_empty(), "Place count limits a light load too")
		candidate.tracks.append(cargo_row(a))
		check(not candidate.valid(candidate.snapshot(candidate.slots)), "Reject oversized save")


func test_cart_tiers() -> void:
	var book := ledger()
	# Fill every slot but one. All six upgrades must share this last slot.
	book.xp = Trade._threshold(Trade.MAX_LEVEL - 1)
	for i in range(2, Trade.ITEMS.size()):
		if i != Trade.REINFORCEMENT and i not in Trade.KIT:
			book.slots[book.slots.find(&"")] = Trade.ITEMS[i]
	check(book.slots.count(&"") == 1, "Exactly one free inventory slot")
	var limits := [150, 300, 600, 1200, 2200, 5000, 10000]
	var fees := [210, 370, 620, 950, 9000, 32000]
	for i in limits.size():
		var grams: float = limits[i] * 1000.
		check(book.cart_tier() == i + 1 and book.cart_limit() == grams, "Tier %d" % (i + 1))
		check(book.cart_needs({"grams": grams}).is_empty(), "Exact maximum accepted")
		check(not book.cart_needs({"grams": grams + .01}).is_empty(), "10 mg over rejected")
		var data: Dictionary = bytes_to_var(var_to_bytes(book.snapshot(book.slots)))
		check(book.valid(data), "Valid tier")
		for bad in [0, 8, 3., "1", null, 1 if i else 2]:
			var corrupt := data.duplicate(true)
			corrupt.cart_tier = bad
			check(not book.valid(corrupt), "Invalid tier or ownership")
		data.erase("cart_tier")
		check(not book.valid(data), "A current save requires a tier")
		if i < fees.size():
			var fee: int = fees[i]
			book.credits = fee - 1
			check(book.cart_upgrade_cost() == fee and not book.buy(6), "Reject partial payment")
			check(book.credits == fee - 1 and book.cart_tier() == i + 1, "No charge or tier change")
			book.credits += 1
			check(book.buy(6) and book.credits == 0 and book.slots.count(Trade.ITEMS[6]) == 1, "Upgrade once")
	book.credits = 5000
	check(book.cart_upgrade_cost() == 0 and not book.buy(6) and book.credits == 5000, "Tier ceiling")
	for nominal in Trade.Value.MASS_MG:
		check(book.fits_empty_cart({"grams": nominal * .001 * 1.30}), "Largest valid individual fits")


func earlier_inventory(data: Dictionary, version: int) -> void:
	data.version = version
	for field in ["slots", "ranks", "modes", "finishes", "ammo"]:
		data[field].resize(12)


func test_previous_carts() -> void:
	var book := ledger()
	var old := book.snapshot(book.slots)
	earlier_inventory(old, 3)
	old.erase("cart_tier")
	old.erase("legacy_cart")
	old.cart_at = Vector3(340., 1.7, -50.)
	old.cart_yaw = .7
	old.pushing = true
	check(book.valid(old), "Previous starter recognized")
	book.restore(old, book.slots)
	check(book.cart_tier() == 1 and book.cart_at == old.cart_at, "Old starter remains free")
	old.tracks.append(cargo_row(row(H.ELEPHANT)))
	check(not book.valid(old), "Old free carts still had a limit")
	old.slots[2] = Trade.ITEMS[6]
	for i in 2:
		old.tracks.append(cargo_row(row(H.ELEPHANT, 90 + i)))
	check(book.valid(old), "Previous unlimited load accepted")
	book.restore(old, book.slots)
	check(book.cart_tier() == 6 and book.credits == old.credits and book.pushing, "Grandfather paid carts")
	check(book.cart_mass() > book.cart_limit() and book.cart_count() == 3, "Retain the entire load")
	check(not book.cart_needs(row(H.RAT)).is_empty(), "Prior overload cannot grow")
	var data: Dictionary = bytes_to_var(var_to_bytes(book.snapshot(book.slots)))
	check(data.legacy_cart.size() == 3 and book.valid(data), "Preserve the exact original passengers")
	var tampered := data.duplicate(true)
	tampered.tracks.append(cargo_row(row(H.RAT)))
	check(not book.valid(tampered), "Cannot add a passenger under the exception")
	tampered = data.duplicate(true)
	tampered.legacy_cart[tampered.tracks[0].item.id] += 1.
	check(not book.valid(tampered), "No unused weight allowance")
	tampered = data.duplicate(true)
	tampered.cart_tier = 5
	check(not book.valid(tampered), "No excess for lower tiers")
	book.restore(data, book.slots)
	check(book.snapshot(book.slots) == data, "Reload old cargo without change")
	for i in [2, 1]:
		book.tracks[i].loaded = false
		data = book.snapshot(book.slots)
		check(book.valid(data) and data.legacy_cart.size() == (2 if i == 2 else 0), "Exception shrinks and expires")
		book.restore(data, book.slots)
		check(not book.cart_needs(book.tracks[i].item).is_empty(), "Cannot reload above limit")
	check(book.cart_needs(row(H.RAT)).is_empty(), "Can load again below limit")


func test_progress() -> void:
	for kind in H.IDS.size():
		var grams: float = H.MASS_MG[kind] * .001
		for tier in Trade.Value.VARIANT.size():
			var initial := Trade.discovery_xp(kind, tier, grams)
			var later := Trade.repeat_xp(kind, tier, grams)
			check(initial > later and later > 0, "First hunt premium")
			if tier:
				check(Trade.discovery_xp(kind, tier - 1, grams) < initial, "First hunt rarity")
				check(Trade.repeat_xp(kind, tier - 1, grams) < later, "Repeat rarity")
	var book := ledger()
	var sample := row(H.HOG)
	var first := row(H.HOG, 831)
	var second := row(H.HOG, 312)
	check(book.discover(sample) and not book.discover(sample), "Single entry per species")
	check(book.xp == 0 and book.sightings[H.HOG].count == 0, "Sight alone grants no XP")
	var pending := ledger()
	var snapshot := book.snapshot(book.slots)
	check(pending.valid(snapshot), "Valid Seen save")
	pending.restore(snapshot, pending.slots)
	check(pending.xp == 0 and pending.sightings[H.HOG].count == 0, "Continue before first hunt preserves Seen")
	book = pending
	var earned := Trade.discovery_xp(H.HOG, Trade.Value.VARIANT.find(first.variant), first.grams)
	book.award(first, "encounter")
	book.award(first, "encounter")
	check(book.xp == earned and book.sightings[H.HOG].count == 1, "First bonus paid once")
	check(book.sightings[H.HOG].id == first.id, "Portrait records the first success")
	var repeat := Trade.repeat_xp(H.HOG, Trade.Value.VARIANT.find(second.variant), second.grams)
	book.award(second, "encounter")
	check(repeat < earned and book.xp == earned + repeat, "Smaller repeat bonus")
	check(book.sightings[H.HOG].count == 2 and book.journal.size() == 1, "Count repeated individuals")
	for action in Trade.XP:
		var before := book.xp
		book.award(first, action)
		book.award(first.duplicate(true), action)
		check(book.xp == before + Trade.XP[action], "Single award for " + action)
	var saved := book.snapshot(book.slots)
	var copy := ledger()
	copy.restore(saved, copy.slots)
	check(copy.xp == book.xp and copy.sightings == book.sightings, "Progress survives Continue")
	for level in range(1, Trade.MAX_LEVEL):
		var target := 150 * level + 20 * level * (level - 1)
		book.xp = target - 1
		check(book.level() == level and book.next_xp() == target, "XP below level boundary")
		book.xp = target
		check(book.level() == level + 1, "Exact level boundary")
		check(book.limit() == 70000. + 1000. * (mini(40, level + floori(level / 3.))), "Per-level weight allowance")
	book.xp += 1000000
	check(book.level() == Trade.MAX_LEVEL and book.next_xp() == 0, "Maximum level")
	check(book.limit() == 110000. and book.can_drag({"grams": 120000.}) and not book.can_drag({"grams": 120000.01}), "120 kg ceiling")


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
	check(book.owns(1) and book.owns(2) and book.equipped == 2 and book.owns(6), "Legacy gear")
	book.restore(old, restored)
	check(book.credits == 19 + payout, "Repeat migration is idempotent")
	var upgraded := book.snapshot(restored)
	check(book.valid(upgraded), "Migrated save valid")
	var reloaded := Trade.new()
	reloaded.restore(upgraded, pack())
	check(reloaded.credits == 19 + payout, "No second credit on continue")


func test_version_two() -> void:
	var old := ledger()
	old.records.assign([row(H.RAT), row(H.HORNBILL), row(H.RAT, 8920)])
	old.exchange(0, 1, false, -1, true)
	old.exchange(0, 1, false, Loot.FEATHER, true)
	for k in [H.OKAPI, H.DUIKER]:
		old.tracks.append({
			"item": row(k), "at": Vector3(7., .55, 31.), "left": 5., "wear": .2,
			"progress": .73 if k == H.OKAPI else .25, "ready": k == H.OKAPI,
			"points": PackedVector3Array([Vector3(6., .55, 31.)])
		})
	var v2 := old.snapshot(old.slots)
	earlier_inventory(v2, 2)
	for key in ["pack", "xp", "journal", "sightings", "cart_at", "cart_yaw", "cart_tier", "legacy_cart", "pushing", "dragging"]:
		v2.erase(key)
	var book := ledger()
	check(book.valid(v2), "Historical v2 save accepted")
	book.restore(v2, book.slots)
	check(book.cart_at == Trade.CART_HOME and not book.pushing, "Starter on the landing for pre-transport saves")
	check(book.xp == 0 and book.pack.is_empty(), "Historical finds are not new XP or bag weight")
	check(book.sightings[H.RAT].count == 2, "Two individuals count twice")
	check(book.sightings[H.HORNBILL].count == 1, "Partial and preserved part count only once")
	check(book.sightings.has(H.OKAPI) and book.sightings[H.OKAPI].count == 1, "Ready v2 track is hunted")
	check(book.sightings.has(H.DUIKER) and book.sightings[H.DUIKER].count == 0, "Pending v2 track is seen")
	check(book.valid(book.snapshot(book.slots)), "Upgraded v2 save accepted")


func test_weight() -> void:
	var previous := 0.
	var prior_first := 0
	var prior_repeat := 0
	for weight in [3., 35., 100., 900., 3000., 17000., 65000., 93000., 190000., 300000., 3000000.]:
		var hp := Trade.max_health(weight)
		var initial := Trade.discovery_xp(H.HOG, 0, weight)
		var repeat := Trade.repeat_xp(H.HOG, 0, weight)
		check(hp >= previous and initial >= prior_first and repeat >= prior_repeat, "Nondecreasing size curve")
		if weight > 1000.:
			check(initial > prior_first and repeat > prior_repeat, "Larger encounter bonus")
		previous = hp
		prior_first = initial
		prior_repeat = repeat
	var adult := ledger()
	var young := ledger()
	for i in 2:
		var specimen := row(H.HOG, 1321 + i)
		var same_weight := specimen.duplicate(true)
		same_weight.young = true
		adult.award(specimen, "encounter")
		young.award(same_weight, "encounter")
		check(adult.xp == young.xp, "Same weight and rarity earn identical XP regardless of age")
	check(Trade.max_health(60.) < Trade.max_health(900.), "Mouse and rat have different health")
	check(Trade.max_health(65000.) < Trade.max_health(250000.), "Large residents have larger health pools")
	for k in [H.MOUSE, H.HOG, H.BUFFALO, H.ELEPHANT]:
		var grams: float = H.MASS_MG[k] * .001
		print(H.IDS[k], " nominal HP ", Trade.max_health(grams, k), " XP ", Trade.discovery_xp(k, 0, grams), " / ", Trade.repeat_xp(k, 0, grams))

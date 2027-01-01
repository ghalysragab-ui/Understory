extends SceneTree
## Exercise purchases through both inventory pages and a full pre-expansion save.
const Trade := preload("res://trade.gd")
const ORIGINAL := [1, 2, 3, 4, 10, 11]
const LEVELS := [2, 5, 9, 14, 20, 27, 34, 41, 49, 55, 60, 65]
var errors := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1


func _initialize() -> void:
	var book := Trade.new()
	var slots: Array[StringName] = [&"trail_map"]
	book.start(slots)
	check(slots.size() == 24 and book.owns(1), "New inventory")
	check(Trade.GEAR.size() == 18 and Trade.GEAR.slice(0, 6) == ORIGINAL, "Keep existing gear IDs")
	check(Trade.CYCLE == [0] + Trade.GEAR and Trade.MOTIF.size() == Trade.GEAR.size(), "Gear order")
	var profiles := []
	for id in Trade.GEAR:
		check(Trade.archetype(id) in ORIGINAL and not Trade.DESCRIPTIONS[id].is_empty(), "Model %d" % id)
		check(Trade.ITEMS.count(Trade.ITEMS[id]) == 1 and Trade.NAMES.count(Trade.NAMES[id]) == 1, "Unique ID")
		check(book.stats(id) not in profiles, "Distinct base profile %d" % id)
		profiles.append(book.stats(id))
	# A full legacy pack leaves all new items available on page two.
	book.credits = 100000
	for id in range(2, 20):
		check(book.buy(id), "Previous items remain available from the start")
	check(slots.find(&"") == 12, "Original equipment fills the first page")
	var first := slots.slice(0, 12)
	for i in LEVELS.size():
		var id := 20 + i
		var n: int = LEVELS[i]
		var target := Trade._threshold(n - 1)
		check(Trade.required_level(id) == n and Trade.unlock_at(n) == id, "Atlas entry %d" % id)
		book.xp = target - 1
		var before := book.snapshot(slots)
		check(not book.buy(id) and not book.customise(id, "upgrade"), "Locked %d" % id)
		check(before == book.snapshot(slots), "Locked purchase changes nothing")
		book.xp = target
		var cash := book.credits
		book.credits = Trade.COST[id] - 1
		check(not book.buy(id), "Reject insufficient balance")
		book.credits = cash
		check(book.buy(id) and book.owns(id) and book.equipped == id, "Unlock %d" % id)
		check(not book.buy(id) and book.credits == cash - Trade.COST[id], "Charge exactly once")
		for action in ["upgrade", "mode", "ammo", "finish"]:
			check(book.customise(id, action), "Configure %d" % id)
		check(book.ranks[id] == 1 and book.modes[id] == 1 and book.ammo[id] == 1 and book.finishes[id] == 1,
			"Save independent settings")
		check(book.valid(book.snapshot(slots)), "Save purchase at exact threshold")
	check(slots.slice(0, 12) == first and not slots.has(&""), "Keep the first page intact")
	check(book.capacity == 50 and book.level() == 65, "All game bag upgrades")
	var saved: Dictionary = bytes_to_var(var_to_bytes(book.snapshot(slots)))
	var copy := Trade.new()
	copy.restore(saved, [])
	check(copy.snapshot(copy.slots) == saved, "Restore all gear and the equipped final unlock")
	saved.xp -= 1
	check(not copy.valid(saved), "Reject a saved unlock above the recorded level")
	test_previous()
	if not errors:
		print("PASS 18 gear profiles, 12 unlocks, full 24-slot inventory, v4 to v5 migration")
	quit(int(errors > 0))


func test_previous() -> void:
	var old := Trade.new()
	old.start([&"trail_map"])
	old.xp = Trade._threshold(49)
	old.credits = 5000
	old.claim_levels()
	for id in range(2, 12):
		check(old.buy(id), "Fill old pack")
	old.slots[0] = Trade.ITEMS[11]
	old.slots[11] = &"trail_map"
	old.ranks[11] = 3
	old.finishes[11] = 7
	old.modes[10] = 2
	old.ammo[4] = 1
	var saved := old.snapshot(old.slots)
	saved.version = 4
	for field in ["slots", "ranks", "modes", "ammo", "finishes"]:
		saved[field].resize(12)
	var book := Trade.new()
	check(book.valid(saved), "Accept v4 walk")
	var slots: Array[StringName] = []
	book.restore(saved, slots)
	check(slots.slice(0, 12) == saved.slots and slots.count(&"") == 12 and book.equipped == 11, "Keep map, gear and order")
	check(book.credits == saved.credits and book.claim_levels() == 0 and book.next_xp() > saved.xp, "No duplicate rewards")
	for field in ["ranks", "modes", "ammo", "finishes"]:
		var values: Array = book.get(field)
		check(values.slice(0, 12) == saved[field] and values.slice(12).count(0) == 20, "Preserve " + field)
	check(book.valid(book.snapshot(slots)), "Migrated walk saves correctly")

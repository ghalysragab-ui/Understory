extends SceneTree
## The business rules do not depend on a renderer or an active world.
const Trade := preload("res://trade.gd")
const Animal := preload("res://fauna/animal.gd")
const Life := preload("res://fauna/life.gd")
var errors := 0


func check(ok: bool, msg: String):
	if not ok:
		push_error(msg)
		errors += 1


func _initialize():
	var book := Trade.new()
	var pack: Array[StringName] = []
	pack.resize(12)
	pack[0] = &"trail_map"
	check(not book.buy(0, pack) and not book.buy(4, pack), "Unknown products")
	check(not book.buy(2, pack) and book.credits == 100, "Insufficient credits")
	check(book.buy(1, pack) and book.credits == 60 and book.equipped == 1, "Starter purchase")
	check(not book.buy(1, pack) and book.credits == 60, "No duplicate charge")
	var model := Animal.new()
	model.kind = 9
	var prices := {}
	var row := {}
	for i in 13:
		model.life = Life.new(1312 + i, 1., 0.)
		row = Trade.Value.describe(model)
		check(book.collect(row, 0) == (i < 12), "Initial folio limit")
	model.free()
	for day in 100:
		prices[Trade.price(row, day)] = true
	check(prices.size() == Trade.RATES.size(), "Daily offers vary")
	var first: Dictionary = book.records[0]
	var gain := book.sell(0, 0)
	check(gain == Trade.price(first, 0) and book.credits == 60 + gain, "Correct payout")
	check(book.sell(-1, 0) == 0 and book.sell(11, 0) == 0, "Invalid sale rejected")
	check(not book.collect(first, 0) and book.collect(first, 1), "One imprint per day")
	check(not book.collect(first, 2), "Cannot duplicate an unsold imprint")
	for i in 3:
		book.sell(0, 1)
	check(book.buy(3, pack) and book.capacity == 36, "Folio upgrade")
	check(book.buy(2, pack) and book.equipped == 2, "Sunvine purchase")
	var saved: Dictionary = bytes_to_var(var_to_bytes(book.snapshot(pack)))
	check(book.valid(saved), "Valid upgrades and purchases")
	var copy := Trade.new()
	var restored: Array[StringName] = []
	copy.restore(saved, restored)
	check(copy.capacity == 36 and copy.equipped == 2 and restored == pack, "Gear on reload")
	check(copy.credits == book.credits and copy.records == book.records, "Same balance and list")
	saved.records[0].price += 20
	check(not book.valid(saved), "Altered offers rejected")
	if not errors:
		print("PASS shop ownership, daily market, folio capacity and gear persistence")
	quit(1 if errors else 0)

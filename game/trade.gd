extends RefCounted
## The pack holds purchased gear. A separate folio holds one magical imprint
## per individual per day, including after a sale or a trip back to camp.
const Value := preload("res://fauna/valuation.gd")
const ITEMS := [&"", &"echo_bloom", &"sunvine", &"folio"]
const NAMES := ["Free hands", "Echo Bloom", "Sunvine", "Field folio"]
const COST := [0, 40, 240, 120]
const DESCRIPTIONS := [
	"", "Single imprint   ·   24 m", "Up to 3 imprints   ·   36 m", "Carry 36 imprints instead of 12"
]
const RATES := [90, 100, 110, 125]
var credits := 100
var equipped := 0
var capacity := 12
var records: Array = []
var _seen := {}
var _day := -1


static func weight(grams: float) -> String:
	if grams < 1.:
		return "%d mg" % roundi(grams * 1000.)
	if grams < 1000.:
		return "%.1f g" % grams
	return "%.2f kg" % (grams / 1000.)


static func rate(item: Dictionary, day: int) -> int:
	# A daily quote shared by every imprint of the same species.
	return RATES[posmod(hash(Vector2i(item.kind, day)), RATES.size())]


static func price(item: Dictionary, day: int) -> int:
	return maxi(1, roundi(item.price * rate(item, day) / 100.))


func buy(id: int, slots: Array) -> bool:
	if id <= 0 or id >= ITEMS.size() or credits < COST[id] or ITEMS[id] in slots:
		return false
	var empty := slots.find(&"")
	if empty == -1:
		return false
	slots[empty] = ITEMS[id]
	credits -= COST[id]
	if id == 3:
		capacity = 36
	else:
		equipped = id
	return true


func sell(index: int, day: int) -> int:
	if index < 0 or index >= records.size():
		return 0
	var amount := price(records[index], day)
	records.remove_at(index)
	credits += amount
	return amount


func known(item: Dictionary, day: int) -> bool:
	if _day == day and _seen.has(item.id):
		return true
	for saved in records:
		if saved.id == item.id:
			return true
	return false


func collect(item: Dictionary, day: int) -> bool:
	if records.size() >= capacity or known(item, day):
		return false
	if day != _day:
		_seen.clear()
		_day = day
	_seen[item.id] = true
	records.push_front(item)
	return true


func snapshot(slots: Array) -> Dictionary:
	return {"slots": slots.duplicate(), "equipped": equipped, "credits": credits,
		"records": records.duplicate(), "day": _day, "seen": _seen.duplicate()}


func valid(data: Dictionary) -> bool:
	if not data.get("slots") is Array or data.slots.size() != 12 or data.slots.count(&"trail_map") != 1:
		return false
	for slot in data.slots:
		if slot != &"trail_map" and slot not in ITEMS:
			return false
		if slot != &"" and data.slots.count(slot) != 1:
			return false
	if not data.get("equipped") is int or data.equipped not in [0, 1, 2]:
		return false
	if data.equipped and ITEMS[data.equipped] not in data.slots:
		return false
	if not data.get("credits") is int or data.credits < 0 or not data.get("day") is int:
		return false
	if not data.get("seen") is Dictionary or not data.get("records") is Array:
		return false
	if data.records.size() > (36 if ITEMS[3] in data.slots else 12):
		return false
	var ids := {}
	for row in data.records:
		if not row is Dictionary or not Value.valid(row) or ids.has(row.id):
			return false
		ids[row.id] = true
	return true


func restore(data: Dictionary, slots: Array) -> void:
	slots.assign(data.slots)
	credits = data.credits
	equipped = data.equipped
	records = data.records.duplicate()
	_seen = data.seen.duplicate()
	_day = data.day
	capacity = 36 if ITEMS[3] in slots else 12

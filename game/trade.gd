extends RefCounted
## The expedition ledger is shared by the pack, landing counter and cabin.
const Value := preload("res://fauna/valuation.gd")
const Loot := preload("res://fauna/yields.gd")
const LEGACY := [&"", &"echo_bloom", &"sunvine", &"folio"]
const ITEMS := [&"", &"trail_bow", &"ridge_bow", &"longview", &"stormdrum",
	&"satchel", &"cart", &"field_kit", &"shears", &"pliers"]
const NAMES := ["Free hands", "Trail bow", "Ridge bow", "Longview", "Stormdrum",
	"Field bag", "Wheelbarrow", "Skinning kit", "Shears", "Pliers"]
const COST := [0, 0, 240, 650, 980, 65, 210, 35, 40, 50]
const DESCRIPTIONS := [
	"", "Bow & arrows", "Upgraded bow & arrows", "Long range", "Heavy impact",
	"24 slots  ·  medium game", "36 slots  ·  all sizes", "Unlock field dressing",
	"Unlock clipped trophies", "Unlock hard trophies"
]
const MODE := ["Balanced", "Reach", "Steady"]
const AMMO := ["Standard", "Silk", "Tempest"]
const FINISH := ["Timber", "Jade", "Amber"]
# Game points for range, stability, power, and condition loss.
const BASE := [[], [24, 62, 39, 6], [34, 79, 56, 4], [54, 83, 75, 15], [30, 65, 108, 39]]
const QUALITY := ["Worn", "Fine", "Pristine"]
const FACTOR := [.48, .84, 1.25]
const RATES := [90, 100, 110, 125]
const FURNITURE_COST := [0, 30, 45, 25, 75]
const PRESERVE := 15
const KEEP := 5
var credits := 100
var equipped := 1
var slots: Array = []
var capacity: int:
	get:
		return 36 if owns(6) else (24 if owns(5) else 12)
var records: Array = []
var trophies: Array = []
var tracks: Array = []
var mounts := [-1, -1, -1, -1, -1, -1]
var furniture := [0, 0, 0, 0]
var unlocked := [true, false, false, false, false]
var ranks := [0, 0, 0, 0, 0]
var modes := [0, 0, 0, 0, 0]
var ammo := [0, 0, 0, 0, 0]
var finishes := [0, 0, 0, 0, 0]
var migrated_credit := 0


func start(pack: Array) -> void:
	slots = pack
	if not owns(1):
		slots[slots.find(&"")] = ITEMS[1]


static func weight(grams: float) -> String:
	if grams < 1.:
		return "%d mg" % roundi(grams * 1000.)
	if grams < 1000.:
		return "%.1f g" % grams
	return "%.2f kg" % (grams / 1000.)


# The landing's fictional embargo follows the game's population table.
static func restricted(item: Dictionary) -> bool:
	return Value.H.RATE[item.kind] <= .12


static func rate(item: Dictionary, day: int) -> int:
	return RATES[posmod(hash(Vector2i(item.kind, day)), RATES.size())]


static func price(item: Dictionary, day: int, part := -1) -> int:
	var share: float = 1. if part < 0 else Loot.SHARE[part]
	return maxi(1, roundi(item.price * rate(item, day) / 100. * FACTOR[item.quality] * share))


static func bulk(item: Dictionary) -> int:
	return 2 if item.grams > 95000. else (1 if item.grams > 20000. else 0)


func needs(item: Dictionary) -> String:
	if records.size() >= capacity:
		return "Pack full   ·   R to return to the market"
	if bulk(item) == 2 and not owns(6):
		return "Wheelbarrow required"
	if bulk(item) == 1 and not (owns(5) or owns(6)):
		return "Field bag or wheelbarrow required"
	return ""


func owns(id: int) -> bool:
	return id > 0 and id < ITEMS.size() and ITEMS[id] in slots


func buy(id: int) -> bool:
	if id <= 1 or id >= ITEMS.size() or credits < COST[id] or owns(id):
		return false
	var empty := slots.find(&"")
	if empty == -1:
		return false
	slots[empty] = ITEMS[id]
	credits -= COST[id]
	if id <= 4:
		equipped = id
	return true


func stats(id: int) -> Array:
	var points: Array = BASE[id].duplicate()
	var rank: int = ranks[id]
	points[0] += rank * 3
	points[1] += rank * 4
	points[2] += rank * 6
	if modes[id] == 1:
		points[0] += 12
		points[2] -= 13
	elif modes[id] == 2:
		points[1] += 16
		points[0] -= 6
	if ammo[id] == 1:
		points[1] += 8
		points[2] -= 9
		points[3] -= 14
	elif ammo[id] == 2:
		points[1] -= 13
		points[2] += 18
		points[3] += 19
	points[1] = mini(100, points[1])
	points[3] = maxi(0, points[3])
	return points


func upgrade_cost(id: int) -> int:
	return 60 + 90 * ranks[id] + 25 * (id - 1)


func customise(id: int, action: String) -> bool:
	if not owns(id) or id > 4:
		return false
	match action:
		"upgrade":
			if ranks[id] >= 3 or credits < upgrade_cost(id):
				return false
			credits -= upgrade_cost(id)
			ranks[id] += 1
		"mode":
			modes[id] = (modes[id] + 1) % MODE.size()
		"ammo":
			ammo[id] = (ammo[id] + 1) % AMMO.size()
		"finish":
			finishes[id] = (finishes[id] + 1) % FINISH.size()
		_:
			return false
	return true


static func tool(part: int) -> int:
	return 6 + Loot.TOOLS[part] if Loot.TOOLS[part] else 0


func available(item: Dictionary, part: int) -> bool:
	if part == -1:
		return item.taken.is_empty()
	return part in Loot.types(item.kind) and part not in item.taken and (not tool(part) or owns(tool(part)))


func exchange(index: int, day: int, private_sale: bool, part: int, keep: bool) -> bool:
	if index < 0 or index >= records.size():
		return false
	var item: Dictionary = records[index]
	if restricted(item) != private_sale or not available(item, part):
		return false
	if keep:
		var fee := PRESERVE if part == -1 else KEEP
		if credits < fee:
			return false
		var trophy := item.duplicate()
		trophy.erase("taken")
		trophy.part = part
		trophies.append(trophy)
		credits -= fee
	else:
		credits += price(item, day, part)
	if part >= 0:
		item.taken.append(part)
	if part == -1 or item.taken.size() == Loot.types(item.kind).size():
		records.remove_at(index)
	return true


func mount(spot: int, index: int) -> bool:
	if spot < 0 or spot >= mounts.size() or index < -1 or index >= trophies.size():
		return false
	var old := mounts.find(index)
	if index != -1 and old != -1:
		mounts[old] = -1
	mounts[spot] = index
	return true


func furnish(spot: int, id: int) -> bool:
	if spot < 0 or spot >= furniture.size() or id < 0 or id >= unlocked.size():
		return false
	if not unlocked[id]:
		if credits < FURNITURE_COST[id]:
			return false
		unlocked[id] = true
		credits -= FURNITURE_COST[id]
	furniture[spot] = id
	return true


func snapshot(pack: Array) -> Dictionary:
	return {"version": 2, "slots": pack.duplicate(), "equipped": equipped, "credits": credits,
		"records": records, "tracks": tracks, "trophies": trophies, "mounts": mounts, "furniture": furniture,
		"unlocked": unlocked, "ranks": ranks, "modes": modes, "ammo": ammo, "finishes": finishes}.duplicate(true)


static func _numbers(values, length: int, low: int, high: int) -> bool:
	if not values is Array or values.size() != length:
		return false
	for n in values:
		if not n is int or n < low or n > high:
			return false
	return true


func valid(data: Dictionary) -> bool:
	var legacy := not data.has("version")
	if not legacy and data.version != 2:
		return false
	if not data.get("slots") is Array or data.slots.size() != 12 or data.slots.count(&"trail_map") != 1:
		return false
	var items := LEGACY if legacy else ITEMS
	for slot in data.slots:
		if not slot is StringName or (slot != &"trail_map" and slot not in items):
			return false
		if slot != &"" and data.slots.count(slot) != 1:
			return false
	if not data.get("equipped") is int or data.equipped < 0 or data.equipped > (2 if legacy else 4):
		return false
	if data.equipped and items[data.equipped] not in data.slots:
		return false
	if not data.get("credits") is int or data.credits < 0 or not data.get("records") is Array:
		return false
	var limit := 36 if &"folio" in data.slots or ITEMS[6] in data.slots else (24 if ITEMS[5] in data.slots else 12)
	if data.records.size() > limit:
		return false
	var ids := {}
	for row in data.records:
		if not row is Dictionary or not Value.valid(row) or ids.has(row.id):
			return false
		ids[row.id] = row.get("taken", [])
		if not legacy:
			if not _condition(row) or not row.get("taken") is Array:
				return false
			var types := Loot.types(row.kind)
			if row.taken.size() >= types.size():
				return false
			for part in row.taken:
				if not part is int or part not in types or row.taken.count(part) != 1:
					return false
	if legacy:
		return data.get("day") is int and data.get("seen") is Dictionary
	if ITEMS[1] not in data.slots or not data.get("trophies") is Array:
		return false
	if not data.get("tracks") is Array or data.tracks.size() > 12:
		return false
	for t in data.tracks:
		if not t is Dictionary or not t.get("item") is Dictionary or not Value.valid(t.item) or not _condition(t.item):
			return false
		if t.item.get("taken") != [] or ids.has(t.item.id) or not t.get("ready") is bool:
			return false
		ids[t.item.id] = []
		if not t.get("trace", .5) is float or not is_finite(t.get("trace", .5)):
			return false
		if not t.get("at") is Vector3 or not t.at.is_finite() or not t.get("points") is PackedVector3Array or t.points.size() > 84:
			return false
		for point in t.points:
			if not point.is_finite():
				return false
		for key in ["left", "wear", "progress"]:
			if not t.get(key) is float or not is_finite(t[key]):
				return false
	var kept := {}
	for row in data.trophies:
		if not row is Dictionary or not Value.valid(row) or not _condition(row):
			return false
		if not row.get("part") is int or (row.part != -1 and row.part not in Loot.types(row.kind)):
			return false
		if ids.has(row.id) and row.part not in ids[row.id]:
			return false
		if not kept.has(row.id):
			kept[row.id] = []
		elif row.part == -1 or -1 in kept[row.id] or row.part in kept[row.id]:
			return false
		kept[row.id].append(row.part)
	if not _numbers(data.get("mounts"), 6, -1, data.trophies.size() - 1):
		return false
	for t in data.mounts:
		if t != -1 and data.mounts.count(t) > 1:
			return false
	if not _numbers(data.get("furniture"), 4, 0, 4) or not data.get("unlocked") is Array or data.unlocked.size() != 5:
		return false
	for flag in data.unlocked:
		if not flag is bool:
			return false
	for id in data.furniture:
		if not data.unlocked[id]:
			return false
	for key in ["ranks", "modes", "ammo", "finishes"]:
		if not _numbers(data.get(key), 5, 0, 3 if key == "ranks" else 2):
			return false
	return true


static func _condition(row: Dictionary) -> bool:
	return row.get("quality") is int and row.quality in [0, 1, 2] and row.get("young") is bool


func restore(data: Dictionary, pack: Array) -> void:
	migrated_credit = 0
	pack.assign(data.slots)
	credits = data.credits
	equipped = data.equipped
	if not data.has("version"):
		# Retire the old keepsakes at their full original value. Their living
		# subjects remain in the population. The large folio retains 36 spaces.
		for i in pack.size():
			var id := LEGACY.find(pack[i])
			if id > 0:
				pack[i] = ITEMS[6 if id == 3 else id]
		for item in data.records:
			migrated_credit += maxi(1, roundi(item.price * rate(item, data.day) / 100.))
		credits += migrated_credit
		if not equipped:
			equipped = 1
	else:
		for key in ["records", "tracks", "trophies", "mounts", "unlocked", "furniture", "ranks", "modes", "ammo", "finishes"]:
			set(key, data[key].duplicate(true))
	start(pack)

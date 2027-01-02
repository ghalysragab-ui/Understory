extends RefCounted
## A private bulletin at the landing. Offers are generated from a walk's
## seed and forest time. Only the current round's receipts need saving.
const Loot := preload("res://fauna/yields.gd")
const Value := Loot.Value
const H := Value.H
const DAYS := 2.
const COUNT := 4
const PATRONS := [
	"Lady Maren", "Hugo Voss", "Ana Bell", "Orin Vale",
	"Vera Sable", "Sol Mercer", "Idris Reed", "Nola Wynn"]
const HEADLINERS := [H.GORILLA, H.CHIMP, H.ELEPHANT]
# Fictional collector demand in credits, applied at the counter only.
# Saved animal records retain their original authenticated base prices.
const DEMAND := {
	H.CHIMP: 4.2, H.GORILLA: 4.8, H.ELEPHANT: 2.45, H.LEOPARD: 3.75,
	H.PANGOLIN: 3.25, H.TREE_PANGOLIN: 3.15, H.CROWNED: 2.9,
	H.GOLDEN_CAT: 2.95, H.PYTHON: 2.65, Value.River.BASE + Value.River.NILE: 2.2
}
const COLOUR := [1., 1.08, 1.24, 1.45]

var key := randi()
var paid_round := -1
var paid := 0
var _round := -1
var _offers: Array[Dictionary] = []


static func restricted(kind: int) -> bool:
	return Value.RATE[kind] <= .12


static func premium(row: Dictionary) -> float:
	var k: int = row.kind
	if not restricted(k):
		return 1.
	var factor: float = DEMAND.get(k, 1.65 + (.12 - Value.RATE[k]) * 9.)
	return factor * COLOUR[Value.RARITY.find(row.rarity)]


static func period(days: float) -> int:
	return floori(days / DAYS)


func offers(days: float) -> Array[Dictionary]:
	var period_id := period(days)
	if _round == period_id:
		return _offers
	_round = period_id
	_offers.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([key, _round])
	var buyers := PATRONS.duplicate()
	var rare := []
	var local := []
	for kind in Value.IDS.size():
		if kind in HEADLINERS:
			continue
		if restricted(kind):
			rare.append(kind)
		else:
			local.append(kind)
	# At least one prominent request, a second private client, a local
	# collector and a request for a particular preserved signature piece.
	# Draw without replacement. Rotate the headliner across all three.
	for i in COUNT:
		var pool: Array = local if i == 2 else rare
		var kind: int
		if i == 0:
			kind = HEADLINERS[(key + period_id) % HEADLINERS.size()]
		else:
			kind = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		_offers.append({"kind": kind, "part": Loot.signature(kind) if i == 3 else -1,
				"buyer": buyers.pop_at(rng.randi_range(0, buyers.size() - 1)),
				"percent": rng.randi_range(22, 30) * 10})
	return _offers


func filled(index: int, days: float) -> bool:
	return paid_round == period(days) and (paid & (1 << index)) != 0


func receipt(index: int, days: float) -> void:
	if paid_round != period(days):
		paid = 0
		paid_round = period(days)
	paid |= 1 << index


static func matches(offer: Dictionary, trophy: Dictionary) -> bool:
	return trophy.kind == offer.kind and trophy.part == offer.part


func snapshot() -> Dictionary:
	return {"key": key, "round": paid_round, "paid": paid}


static func valid(data) -> bool:
	if not data is Dictionary or data.size() != 3:
		return false
	if not data.get("key") is int or data.key < 0 or data.key > 0xffffffff:
		return false
	if not data.get("round") is int or data.round < -1 or not data.get("paid") is int:
		return false
	return data.paid >= 0 and data.paid < (1 << COUNT) and ((data.round == -1) == (data.paid == 0))


func restore(data: Dictionary) -> void:
	key = data.key
	paid_round = data.round
	paid = data.paid
	_round = -1

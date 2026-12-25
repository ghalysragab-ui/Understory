extends RefCounted
## The medical pouch and worn items travel with one walk. Keep their IDs
## separate from the twelve inventory slots and the existing field kit.
enum { BANDAGE, AID, BRACERS, VEST, BRIAR }
const ALL := [BANDAGE, AID, BRACERS, VEST, BRIAR]
const NAMES := ["Bandage", "First aid kit", "Hide bracers", "Padded vest", "Briar knife"]
const COST := [10, 24, 35, 85, 55]
const LIMIT := [6, 3, 1, 1, 1]
const HEAL := [25, 60]
const DESCRIPTION := ["Restore 25 HP", "Restore 60 HP", "15% less damage", "25% less damage", "Turn back a charge"]
const COOLDOWN := 7.
var count := [0, 0, 0, 0, 0]
var bracers := false
var vest := false
var cooldown := 0.
var guarding := false


func equipped(id: int) -> bool:
	return (id == BRACERS and bracers) or (id == VEST and vest)


func toggle(id: int) -> bool:
	if id not in [VEST, BRACERS] or not count[id]:
		return false
	if id == VEST:
		vest = not vest
	else:
		bracers = not bracers
	return true


func protection() -> int:
	return (25 if vest else 0) + (15 if bracers else 0)


func reduced(damage: int) -> int:
	return roundi(damage * (100 - protection()) / 100.)


func take(id: int, hp) -> int:
	if id not in [BANDAGE, AID] or not count[id] or hp.points <= 0:
		return 0
	var gain := mini(HEAL[id], hp.MAX_HP - hp.points)
	if gain > 0:
		hp.points += gain
		count[id] -= 1
	return gain


func raise_guard() -> bool:
	if not count[BRIAR] or cooldown > 0. or guarding:
		return false
	cooldown = COOLDOWN
	guarding = true
	return true


func snapshot() -> Dictionary:
	return {"count": count.duplicate(), "vest": vest, "bracers": bracers, "cooldown": cooldown}


static func valid(data) -> bool:
	if not data is Dictionary or not data.get("count") is Array or data.count.size() != ALL.size():
		return false
	for i in ALL:
		if not data.count[i] is int or data.count[i] < 0 or data.count[i] > LIMIT[i]:
			return false
	if not data.get("vest") is bool or not data.get("bracers") is bool:
		return false
	if (data.vest and not data.count[VEST]) or (data.bracers and not data.count[BRACERS]):
		return false
	var left = data.get("cooldown")
	return left is float and is_finite(left) and left >= 0. and left <= COOLDOWN and (left == 0. or data.count[BRIAR] == 1)


func restore(data: Dictionary) -> void:
	count.assign(data.count)
	vest = data.vest
	bracers = data.bracers
	cooldown = data.cooldown
	guarding = false

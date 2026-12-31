extends RefCounted
## The whole bed carries one strapped crate. A job and its rest stop belong
## to this save slot. Empty returns and cancellations earn nothing.
const SITES := [Vector2(-11.4, 7.4), Vector2(-54.4, 13.9), Vector2(21.4, -17.4)]
const TRAIL := [Vector2(-13, 9), Vector2(-55, 16), Vector2(19, -18)]
const NAMES := ["Split root", "Ginger trail", "Storm gap"]
const GOODS := ["Dressings & linen", "Canvas & rope", "Roofing & tools"]
const MASS := [45, 92, 138]
const FEES := [25, 45, 70]
const XP := [45, 70, 110]
const RETURN_GOODS := ["Gauze & soap", "Rope & tarps", "Gutters & tile"]
# Replenishing a post never moves the date of the free bandage.
var last_delivery := [-1, -1, -1]
var returning := false
const DETAILS := ["Pass the lantern and take the left turn.",
	"Follow the western path at Mbau Hall.", "Stay north at the fork, then cross the ford."]
var current := -1
var built := 0
var last_visit := [-1, -1, -1]


func stocked(id: int) -> bool:
	return (built & (1 << id)) != 0


func available(id: int, day: int) -> bool:
	return not stocked(id) or last_delivery[id] < day


func quote(id: int, day: int) -> Vector2i:
	var bonus := stocked(id) and posmod(day, SITES.size()) == id
	return Vector2i(FEES[id] + (25 if bonus else 0), XP[id] + (40 if bonus else 0))


func finish(day: int) -> Vector2i:
	if current < 0 or not available(current, day):
		return Vector2i.ZERO
	var pay := quote(current, day)
	built |= 1 << current
	last_delivery[current] = day
	current = -1
	returning = false
	return pay


func snapshot() -> Dictionary:
	return {"job": current, "built": built, "visits": last_visit.duplicate(),
		"returning": returning, "deliveries": last_delivery.duplicate()}


static func valid(data) -> bool:
	if not data is Dictionary or not data.get("job") is int or data.job < -1 or data.job >= SITES.size():
		return false
	if not data.get("built") is int or data.built < 0 or data.built >= 1 << SITES.size():
		return false
	var repeat = data.get("returning", false)
	if not repeat is bool or repeat != (data.job >= 0 and bool(data.built & (1 << data.job))):
		return false
	var days = data.get("deliveries", [-1,-1,-1])
	if not days is Array or days.size() != SITES.size():
		return false
	for i in SITES.size():
		if not days[i] is int or days[i] < -1 or (days[i] >= 0 and not (data.built & (1 << i))):
			return false
	if repeat and not data.has("deliveries"):
		return false
	if not data.get("visits") is Array or data.visits.size() != SITES.size():
		return false
	for i in SITES.size():
		if not data.visits[i] is int or data.visits[i] < -1:
			return false
		if data.visits[i] >= 0 and not (data.built & (1 << i)):
			return false
	return true


func restore(data: Dictionary) -> void:
	current = data.get("job", -1)
	returning = data.get("returning", false)
	last_delivery = data.get("deliveries", [-1,-1,-1]).duplicate()
	built = data.get("built", 0)
	last_visit = data.get("visits", [-1, -1, -1]).duplicate()


func near(at: Vector3, id: int, radius: float) -> bool:
	return Vector2(at.x, at.z).distance_squared_to(SITES[id]) <= radius * radius and absf(at.y) < 4.


func can_deliver(player: Vector3, cart: Vector3) -> bool:
	return current >= 0 and near(player, current, 5.) and near(cart, current, 3.8) and player.distance_to(cart) <= 2.4


func rest_stop(at: Vector3) -> int:
	for id in SITES.size():
		if stocked(id) and near(at, id, 2.6):
			return id
	return -1


func route(world) -> PackedVector2Array:
	if current < 0:
		return PackedVector2Array()
	var path: PackedVector2Array
	if current == 1:
		path = world.route.slice(0, 7)
		path.append_array(world.extension.slice(0, 5))
		# Round the high, rocky shoulder beside the hollow with a loaded barrow.
		path[8] = Vector2(-29, 17.1)
	else:
		path = world.route.slice(0, 7 if current == 0 else 18)
	# Leave room for the axle to turn past the outside root of the bend.
	path[2] = Vector2(-1.75, 25.)
	return path

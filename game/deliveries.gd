extends RefCounted
## The whole bed carries one strapped crate. A job and its rest stop belong
## to this save slot. Empty returns and cancellations earn nothing.
const SITES := [Vector2(-11.4, 7.4), Vector2(-54.4, 13.9), Vector2(21.4, -17.4)]
const TRAIL := [Vector2(-13, 9), Vector2(-55, 16), Vector2(19, -18)]
const NAMES := ["Split root", "Ginger trail", "Storm gap"]
const GOODS := ["Dressings & linen", "Canvas & rope", "Roofing & tools"]
const MASS := [45, 92, 138]
const FEES := [25, 45, 70]
const DETAILS := ["Pass the lantern and take the left turn.",
	"Follow the western path at Mbau Hall.", "Stay north at the fork, then cross the ford."]
var current := -1
var built := 0
var last_visit := [-1, -1, -1]


func stocked(id: int) -> bool:
	return (built & (1 << id)) != 0


func snapshot() -> Dictionary:
	return {"job": current, "built": built, "visits": last_visit}


static func valid(data) -> bool:
	if not data is Dictionary or not data.get("job") is int or data.job < -1 or data.job >= SITES.size():
		return false
	if not data.get("built") is int or data.built < 0 or data.built >= 1 << SITES.size():
		return false
	if data.job >= 0 and data.built & (1 << data.job):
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

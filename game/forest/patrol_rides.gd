extends RefCounted
## A stolen car keeps its own ID and original crew across shift changes.
const Patrols := preload("res://forest/ranger_patrols.gd")
const REACH := 2.85
var active := -1
var cars := {}
var _haul


func setup(haul) -> void:
	_haul = haul
	haul.patrol_parked.connect(_parked)


func _parked(at: Vector3, yaw: float) -> void:
	if active >= 0:
		cars[active].at = at
		cars[active].yaw = yaw
		active = -1


func _sync() -> void:
	if active >= 0:
		cars[active].at = _haul.patrol_at
		cars[active].yaw = _haul.patrol_yaw


func owner(id: int) -> int:
	return cars[id].get("owner", -1) if cars.has(id) else -1


# Each crew follows one of its own missing cars. Prioritize its moving car.
# Secured cars stay visible until they leave the streamed area.
func searches(player: Vector3, radius: float) -> Dictionary:
	_sync()
	var targets := {}
	for id in cars.keys():
		var car: Dictionary = cars[id]
		if car.get("secured", false):
			if car.at.distance_squared_to(player) > radius * radius:
				cars.erase(id)
			continue
		var group := owner(id)
		if group >= 0 and (not targets.has(group) or active == id):
			targets[group] = id
	return targets


func reclaim(id: int) -> bool:
	if id == active or not cars.has(id) or cars[id].get("secured", false):
		return false
	cars[id].secured = true
	return true


func add_to(fleet: Array, player: Vector3, radius: float) -> void:
	_sync()
	for id in cars:
		var at: Vector3 = cars[id].at
		if at.distance_squared_to(player) <= radius * radius:
			fleet.append({"group": id, "position": at, "forward": Vector3.FORWARD.rotated(Vector3.UP, cars[id].yaw),
				"speed": _haul.patrol_speed if active == id else 0., "driving": active == id,
				"mounted": false, "investigating": false, "pursuing": false,
				"vacant": active != id and not cars[id].get("secured", false)})


func closest(patrols: Patrols) -> Dictionary:
	if _haul.busy() or _haul.player.flying:
		return {}
	var pos: Vector3 = _haul.player.position
	var distance := REACH * REACH
	var best := {}
	var options := patrols.nearby_cars(pos, REACH)
	add_to(options, pos, REACH)
	for car in options:
		var cost := pos.distance_squared_to(car.position)
		if car.vacant and cost < distance and _haul._reachable(car.position, REACH):
			best = car
			distance = cost
	return best


func toggle(patrols: Patrols, fleet) -> bool:
	if active >= 0:
		_haul.park_patrol()
		return true
	var car := closest(patrols)
	if car.is_empty():
		return false
	var id: int = car.group
	var yaw := atan2(-car.forward.x, -car.forward.z)
	if _haul.board_patrol(car.position, yaw):
		if id < Patrols.COUNT:
			patrols.take_car(id)
			var key := Patrols.COUNT
			while cars.has(key):
				key += 1
			cars[key] = {"owner": id}
			fleet.transfer(id, key)
			id = key
		active = id
		_sync()
	return true


func snapshot() -> Dictionary:
	_sync()
	return {"cars": cars.duplicate(true), "active": active}


static func valid(row) -> bool:
	if not row is Dictionary or not row.get("cars") is Dictionary or not row.get("active") is int:
		return false
	for key in row.cars:
		var car = row.cars[key]
		if not key is int or key < Patrols.COUNT or not car is Dictionary:
			return false
		if not Patrols._point(car.get("at")) or not car.get("yaw") is float or not is_finite(car.yaw):
			return false
		if car.has("owner") and (not car.owner is int or car.owner < 0 or car.owner >= Patrols.COUNT):
			return false
		if not car.get("secured", false) is bool or (row.active == key and car.get("secured", false)):
			return false
	return row.active == -1 or row.cars.has(row.active)


func restore(row: Dictionary, groups: Array = []) -> void:
	cars = row.cars.duplicate(true)
	active = -1
	# Older saves did not record ownership. Only migrate an unambiguous theft.
	if cars.size() == 1 and not cars.values()[0].has("owner"):
		var missing := []
		for i in groups.size():
			if groups[i].get("taken", false):
				missing.append(i)
		if missing.size() == 1:
			cars.values()[0].owner = missing[0]
	if row.active != -1 and _haul.board_patrol(cars[row.active].at, cars[row.active].yaw, true):
		active = row.active

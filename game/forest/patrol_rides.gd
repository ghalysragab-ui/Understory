extends RefCounted
## Once taken, a car has its own ID, independent of the crew on tomorrow's shift.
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
		cars[active] = {"at": at, "yaw": yaw}
		active = -1


func _sync() -> void:
	if active >= 0:
		cars[active] = {"at": _haul.patrol_at, "yaw": _haul.patrol_yaw}


func add_to(fleet: Array, player: Vector3, radius: float) -> void:
	_sync()
	for id in cars:
		var at: Vector3 = cars[id].at
		if at.distance_squared_to(player) <= radius * radius:
			fleet.append({"group": id, "position": at, "forward": Vector3.FORWARD.rotated(Vector3.UP, cars[id].yaw),
				"speed": _haul.patrol_speed if active == id else 0., "driving": active == id,
				"mounted": false, "investigating": false, "pursuing": false, "vacant": active != id})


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
	return row.active == -1 or row.cars.has(row.active)


func restore(row: Dictionary) -> void:
	cars = row.cars.duplicate(true)
	if row.active != -1 and _haul.board_patrol(cars[row.active].at, cars[row.active].yaw, true):
		active = row.active

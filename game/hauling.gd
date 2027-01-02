extends Node3D
## The save owns every field record. Only nearby figures need meshes.
## Packed individuals travel with the player. Cart passengers stay with
## the parked barrow, and market stock stays on the landing.
signal feedback(message: String)
signal changed
signal patrol_moved(at: Vector3, frame: Basis)
signal patrol_parked(at: Vector3, yaw: float)
const Trade := preload("res://trade.gd")
const Falling := preload("res://fauna/falling_body.gd")
const FloatingFish := preload("res://fauna/floating_fish.gd")
const Body := preload("res://fauna/resting_body.gd")
const Barrow := preload("res://forest/wheelbarrow.gd")
const Desk := preload("res://forest/trading_desk.gd")
const Cabin := preload("res://forest/lodge.gd")
const PatrolArt := preload("res://forest/patrol_car_art.gd")
const DRIVER_OFFSET := Vector3.LEFT * .32
const SAFARI_SPEED := 10.5
const CART_OFFSET := 1.38
const REACH := 2.15
const SPAWN_DISTANCE := 115.
var book: Trade
var world
var player
var barrow := Barrow.new()
var bodies := {}
var _falls := {}
var _afloat: Dictionary[String, FloatingFish] = {}
var _drag := {}
var _arms
var _poll := 0.
var _distant_drift := 0.
var _last_player := Vector3.ZERO
var _obstacle := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _last_hint := 0.
var _speed := 0.
var _road_speed := 0.
var _steering := 0.
var _rolling := 0.
var _motor_audio: AudioStreamPlayer
# The patrol keeps its own car. Only the driver controls are shared with
# the player's cart, whose location, cargo and upgrades stay in the ledger.
var in_patrol := false
var patrol_at := Vector3.ZERO
var patrol_yaw := 0.
var patrol_speed := 0.
var patrol_basis := Basis.IDENTITY


func setup(forest, ledger: Trade) -> void:
	world = forest
	book = ledger
	player = world.player
	player.porter = self
	add_child(barrow)
	barrow.setup()
	barrow.hide()
	_arms = preload("res://haul_arms.gd").new()
	player.add_child(_arms)
	_arms.setup(player)
	var probe := SphereShape3D.new()
	probe.radius = .36
	_obstacle.shape = probe
	_obstacle.collision_mask = 1
	_ray.collision_mask = 1
	set_physics_process(false)


func start() -> void:
	_last_player = player.position
	for t in book.tracks:
		if t.item.id == book.dragging:
			_drag = t
	if busy() and (player.flying or player.position.distance_to(book.cart_at if book.pushing else _drag.at) > 4.):
		disconnect_load()
	if book.pushing and motorized():
		# Current saves resume in the driver's seat. Very old loaded
		# barrows saved the player behind the handles instead.
		book.cart_at = _ground(player.position)
		book.cart_yaw = player.rotation.y
		_board(true)
	refresh()
	set_physics_process(true)


func busy() -> bool:
	return in_patrol or book.pushing or not _drag.is_empty()


func refresh(drift_seconds := 0) -> void:
	barrow.visible = player.position.distance_squared_to(book.cart_at) < 100. * 100.
	if barrow.visible:
		barrow.set_tier(book.cart_tier())
		barrow.load_records(book.cargo())
		barrow.carry_crate(book.runs.current >= 0)
		if not book.pushing:
			_place_cart()
	var keep := {}
	for trail in book.tracks:
		if not trail.ready or trail.get("loaded", false):
			continue
		var id: String = trail.item.id
		if book.falling.has(id):
			continue
		if trail.at.distance_squared_to(player.position) > SPAWN_DISTANCE * SPAWN_DISTANCE:
			# Distant fish only need their ledger position. Skip the frame
			# that releases the mesh as its motion already advanced.
			if drift_seconds > 0 and id != book.dragging and not _afloat.has(id) and _in_water(trail.item.kind, trail.at):
				for i in drift_seconds:
					trail.at = FloatingFish.downstream(world, trail.at)
			continue
		keep[id] = true
		if not bodies.has(id):
			var body := Body.new()
			body.setup(trail.item)
			add_child(body)
			bodies[id] = body
			_place_body(trail, body)
		bodies[id]._body.material_override.set_shader_parameter("weathering", Trade.Decay.progress(trail.item))
	for id in bodies.keys():
		if not keep.has(id):
			bodies[id].queue_free()
			bodies.erase(id)
			_afloat.erase(id)


func _ground(p: Vector3) -> Vector3:
	if (absf(p.x) < 2.25 and absf(p.z - 31.25) < 3.25) or Cabin.on_boards(Vector3(p.x, .55, p.z)):
		return Vector3(p.x, .55, p.z)
	var ground: Vector3 = world.surface_point(p)
	# Let low roots, rock faces and the landing support the load.
	_ray.from = ground + Vector3.UP * .53
	_ray.to = ground - Vector3.UP * .08
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit and hit.normal.y > .48:
		ground.y = maxf(ground.y, hit.position.y)
	ground.y = maxf(-.04, ground.y)
	return ground


func road_basis(p: Vector3, yaw: float, size: float) -> Basis:
	var axis := Basis(Vector3.UP, yaw)
	var fore := axis.z * size
	var side := axis.x * size * .55
	var grade := _ground(p + fore) - _ground(p - fore)
	var bank := _ground(p + side) - _ground(p - side)
	grade.y = clampf(grade.y, -size, size)
	bank.y = clampf(bank.y, -.39 * size, .39 * size)
	var up := grade.cross(bank).normalized()
	return Basis(up.cross(grade).normalized(), up, grade.normalized())


func _in_water(kind: int, at: Vector3) -> bool:
	return FloatingFish.is_fish(kind) and at.y < .025 and world.surface_at(at) == "water"


func _rest_transform(dimensions: Vector3, t: Dictionary) -> Transform3D:
	if _in_water(t.item.kind, t.at):
		t.at.y = 0.
		var motion := FloatingFish.new(t, dimensions)
		_afloat[t.item.id] = motion
		return motion.advance(0., world)
	_afloat.erase(t.item.id)
	t.at = _ground(t.at)
	var frame := road_basis(t.at, t.get("yaw", 0.), clampf(dimensions.z * .36, .09, .64))
	return Transform3D(frame, t.at + Vector3.UP * .012)


func _place_body(t: Dictionary, body: Body) -> void:
	body.transform = _rest_transform(body.dimensions, t)
	body._shade.visible = not _afloat.has(t.item.id)


func surface_swimmer(id: String, at: Vector3, pitch: float) -> void:
	if not _afloat.has(id):
		return
	var motion := _afloat[id]
	motion.rise_from(at.y, pitch, id.get_slice("/", 1).to_int())
	bodies[id].transform = motion.advance(0., world)


func _float_fish(dt: float) -> void:
	for id in _afloat:
		# Jointed fish complete their existing roll before bobbing.
		if bodies.has(id) and id != book.dragging:
			bodies[id].transform = _afloat[id].advance(dt, world)


# The figure starts at its actual height. Keep some forward motion, then
# limit the slide if a trunk or another solid surface is in the way.
func _landing_point(a) -> Vector3:
	var start: Vector3 = a.position
	var foot := _ground(start)
	var drop := maxf(0., start.y - foot.y)
	var drift := minf(3.5, a.speed * (.07 + .42 * sqrt(2. * drop / 9.81)))
	if drift < .02:
		return foot
	var forward := -Vector3(a.basis.z.x, 0., a.basis.z.z).normalized()
	_ray.from = start + Vector3.UP * .22
	_ray.to = _ray.from + forward * drift
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit:
		drift = maxf(0., _ray.from.distance_to(hit.position) - .22)
	var end := _ground(start + forward * drift)
	if end.y > start.y + .28:
		return foot
	return end


func begin_fall(animal, trail: Dictionary) -> void:
	var floating := _in_water(trail.item.kind, animal.position)
	if floating:
		trail.at = Vector3(animal.position.x, 0., animal.position.z)
	else:
		trail.at = _landing_point(animal)
	# A distant trail still resolves at its endpoint. Only animate inside
	# the camera's far plane. Do not instantiate the whole group again.
	if player.position.distance_to(animal.position) > player.camera.far + 5.:
		return
	var figure := Falling.new()
	add_child(figure)
	var id: String = trail.item.id
	book.falling[id] = true
	_falls[id] = figure
	figure.begin(animal, _rest_transform.bind(trail), trail.item, floating)


func _advance_falls(dt: float) -> void:
	if _falls.is_empty():
		return
	for id in _falls.keys():
		var figure = _falls[id]
		if figure.advance(dt):
			book.falling.erase(id)
			_falls.erase(id)
			bodies[id] = figure


func after_decay() -> void:
	if _drag and not book.dragging:
		disconnect_load()
	for id in _falls.keys():
		if not book.tracks.any(func(t): return t.item.id == id):
			_afloat.erase(id)
			_falls[id].queue_free()
			_falls.erase(id)
			book.falling.erase(id)
	refresh()


func _place_cart() -> void:
	if not in_patrol:
		book.cart_at = _ground(book.cart_at)
	if motorized():
		# Keep the horizon readable over roots. The more widely spaced
		# wheel pairs follow the long slope, independent of camera pitch.
		var frame := road_basis(book.cart_at, book.cart_yaw, 1.02)
		var upright := Basis(Vector3.UP, book.cart_yaw)
		barrow.transform = Transform3D(upright.slerp(frame, .67), book.cart_at)
		return
	var frame := road_basis(book.cart_at, book.cart_yaw, .61)
	var axle := frame * Barrow.AXLE
	var wheel := _ground(book.cart_at + axle)
	var lift := clampf(wheel.y - book.cart_at.y - axle.y + Barrow.RADIUS, -.07, .25)
	barrow.transform = Transform3D(frame, book.cart_at + Vector3.UP * lift)


func _reachable(at: Vector3, reach: float) -> bool:
	var from: Vector3 = player.position
	if from.distance_squared_to(at) > reach * reach:
		return false
	_ray.from = from + Vector3.UP * 1.05
	_ray.to = at + Vector3.UP * .48
	return get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


func nearest() -> Dictionary:
	var best := {}
	var score := INF
	for trail in book.tracks:
		if not trail.ready or trail.get("loaded", false):
			continue
		if book.falling.has(trail.item.id):
			continue
		var at: Vector3 = trail.at
		var body: Body = bodies.get(trail.item.id)
		if body and not _afloat.has(trail.item.id):
			# A drifting fish is collected at its current surface position.
			# Reach the nearest edge of a large resting figure.
			var extent := body.dimensions * Vector3(.36, 0, .41)
			at = body.to_global(body.to_local(player.position).clamp(-extent, extent))
		var d: float = player.position.distance_squared_to(at)
		if d < score and _reachable(at, REACH):
			best = trail
			score = d
	return best


func motorized() -> bool:
	return book.cart_tier() >= Trade.SAFARI


func near_cart() -> bool:
	return not in_patrol and (book.pushing or _reachable(book.cart_at, 2.95 if motorized() else 2.24))


func _landing(at: Vector3) -> bool:
	return absf(at.x) <= 2.65 and at.z > 27.65 and at.z < 34.75 and at.y > -.10 and at.y < 1.65


func _beside_cart(t: Dictionary) -> bool:
	if t.at.distance_to(book.cart_at) > 2.95:
		return false
	_ray.from = book.cart_at + Vector3.UP * .75
	_ray.to = t.at + Vector3.UP * .46
	return get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


func _load_reason(t: Dictionary, cart: bool) -> String:
	# Use the same gate for the field prompt and F. Avoid sending players
	# back for the starter if this individual could never fit inside.
	if not cart:
		return "Bring " + book.cart_name().to_lower() if book.fits_empty_cart(t.item) else book.cart_requirement(t.item)
	if not _beside_cart(t):
		return "Move the " + book.cart_name().to_lower() + " closer"
	return book.cart_needs(t.item)


func _cart_status() -> String:
	if book.runs.current >= 0:
		return "Crate   ·   %d kg" % Trade.Deliveries.MASS[book.runs.current]
	var count := book.cart_count()
	if not count:
		return "%d kg" % Trade.CART_KG[book.cart_tier() - 1]
	return "%d/%d   ·   %s" % [count, Trade.CART_SLOTS, book.cart_load_label()]


func _deliver_first(cart: bool, can_load: bool) -> bool:
	# Always let the player deliver on the landing if a nearby pickup
	# won't fit. It may be blocking the desk that sells the upgrade.
	return cart and not can_load and _landing(book.cart_at) and book.cart_count() > 0


func hint(by_desk: bool, cabin: bool) -> String:
	if in_patrol:
		return "Patrol car   ·   %d km/h     Z   Park" % roundi(absf(patrol_speed) * 3.6)
	var action_word := "Drive" if motorized() else "Push"
	var name_lower := book.cart_name().to_lower()
	if player.flying:
		return ""
	if _drag:
		if _landing(player.position):
			return "F   Deliver to camp     ·     Z   Drop"
		if near_cart() and _beside_cart(_drag):
			if book.cart_needs(_drag.item):
				return "No room in " + name_lower + "   ·   Z   Drop, then U   Unload"
			return "F   Load " + name_lower + "     ·     Z   Drop"
		return "Pulling   ·   %s     ·     Z   Drop" % Trade.weight(_drag.item.grams)
	var t := nearest()
	var cart := near_cart()
	var need := _load_reason(t, cart) if t else ""
	if _deliver_first(cart, t and not need):
		var other := "Drag" if t and book.can_drag(t.item) else action_word
		return "F   Deliver   ·   %s     Z   %s" % [_cart_status(), "Park" if book.pushing else other]
	if t:
		var label := "%s   ·   %s" % [t.item.name, Trade.weight(t.item.grams)]
		if Trade.Decay.progress(t.item) > 0.:
			label += "   ·   " + Trade.Decay.status(t.item)
		if not need:
			var action := "Drag" if book.can_drag(t.item) else action_word
			return label + "     F   Load     Z   " + ("Park" if book.pushing else action)
		if book.pushing:
			return need + "     ·     Z   Park"
		if not book.needs(t.item):
			label += "     F   Pack (%d)" % Trade.space(t.item)
		elif by_desk:
			label += "     F   Desk"
		if book.can_drag(t.item):
			return label + "     Z   Drag"
		if t.item.grams <= book.drag_limit():
			return label + "     ·     I   Lighten bag"
		return label + "     ·     " + need
	if book.pushing:
		var readout := book.cart_name()
		if motorized():
			readout += "   %d km/h" % roundi(absf(_road_speed) * 3.6)
		return readout + "   ·   %s     Z   Park" % _cart_status() + ("     U   Unload one" if book.cart_count() else "")
	if by_desk:
		var label := "F   Trading desk" if book.pack.is_empty() else "F   Deliver bag & trade"
		return label + ("     ·     Z   %s %s   ·   " % [action_word, name_lower] + _cart_status() if cart else "")
	if cabin:
		return "F   Decorate cabin"
	if cart:
		return "Z   %s %s   ·   " % [action_word, name_lower] + _cart_status() + ("     U   Unload one" if book.cart_count() else "")
	return ""


func _done(message: String) -> void:
	refresh()
	feedback.emit(message)
	changed.emit()


# Only an unclaimed body that has finished settling is available to wildlife.
func can_scavenge(t: Dictionary) -> bool:
	var id: String = t.item.id
	return (t.ready and not t.get("loaded", false) and id != book.dragging
		and bodies.has(id) and not book.falling.has(id)
		and not (_afloat.has(id) and _afloat[id].rising())
		and not _landing(t.at) and not Cabin.on_boards(t.at)
		and book.tracks.any(func(row): return is_same(row, t)))


func scavenge(t: Dictionary) -> bool:
	# The player or another scavenger may have got there first. Never
	# consume a replacement record for the same individual after a drop.
	if not can_scavenge(t):
		return false
	_retire(t)
	_done("Nile crocodile ate " + t.item.name)
	return true


func _retire(t: Dictionary) -> void:
	book.tracks.erase(t)
	if t.item.id == book.dragging:
		_drag = {}
		book.dragging = ""


func _load(t: Dictionary) -> void:
	var need := book.cart_needs(t.item)
	if need:
		feedback.emit("No room for cargo   ·   Z to drop first" if _drag else need)
		return
	t.loaded = true
	t.points.clear()
	book.award(t.item, "load")
	_drag = {}
	book.dragging = ""
	_done("Loaded %s   ·   %s" % [t.item.name, _cart_status()])


func _deliver_cart() -> void:
	var number := 0
	for t in book.tracks.duplicate():
		if t.get("loaded", false):
			_retire(t)
			book.deposit(t.item)
			number += 1
	disconnect_load()
	_done("Delivered %d to the trading desk" % number)


func deliver_bag() -> void:
	if book.pack.is_empty():
		return
	for item in book.pack:
		book.deposit(item)
	book.pack.clear()
	_done("Bag delivered to the desk")


# Returns false if the desk, cabin or another local interaction should take F.
func interact(by_desk := false) -> bool:
	if in_patrol:
		feedback.emit("Z   Park the patrol car first")
		return true
	if player.flying:
		return false
	if _drag:
		if _landing(player.position):
			var row: Dictionary = _drag.item
			_retire(_drag)
			book.deposit(row)
			_done("Delivered " + row.name)
		elif near_cart() and _beside_cart(_drag):
			_load(_drag)
		else:
			feedback.emit("Drag to the landing or beside your " + book.cart_name().to_lower())
		return true
	var t := nearest()
	var cart := near_cart()
	var need := _load_reason(t, cart) if t else ""
	if _deliver_first(cart, t and not need):
		_deliver_cart()
		return true
	if t:
		if not need:
			_load(t)
		elif book.pushing:
			feedback.emit(need)
		else:
			var bag_need := book.needs(t.item)
			if bag_need:
				if by_desk:
					# An oversized body beside the desk must never block
					# the purchase of transport or a bag delivery.
					return false
				feedback.emit(bag_need + "   ·   Z to drag" if book.can_drag(t.item) else need)
			else:
				_retire(t)
				book.award(t.item, "pack")
				book.pack.push_front(t.item)
				_done("Packed %s   ·   %s" % [t.item.name, Trade.weight(t.item.grams)])
		return true
	if book.pushing:
		if book.runs.current >= 0:
			feedback.emit("Follow the marked route   ·   F to deliver at " + book.runs.NAMES[book.runs.current])
		else:
			feedback.emit("Z to park   ·   Bring loads onto the landing")
		return true
	return false


func toggle() -> void:
	if in_patrol:
		park_patrol()
		_done("Patrol car parked")
		return
	if player.flying:
		return
	if busy():
		var was_pushing := book.pushing
		disconnect_load()
		_done(book.cart_name() + " parked" if was_pushing else "Released on the ground")
		return
	var t := nearest()
	if t and book.can_drag(t.item):
		book.dragging = t.item.id
		_drag = t
		var toward: Vector3 = t.at - player.position
		if Vector2(toward.x, toward.z).length() > .18:
			player.rotation.y = atan2(-toward.x, -toward.z)
		_start_work()
		_done("Dragging " + t.item.name + "   ·   Back up to pull")
	elif near_cart():
		if motorized():
			_board()
			return
		var approach: Vector3 = book.cart_at - player.position
		approach.y = 0.
		# At the starting mooring, take the handles facing out along the
		# pier. Swinging all the way around would catch the lantern post.
		if book.cart_at == Trade.CART_HOME and player.position.distance_squared_to(player.START) < .16:
			approach = Vector3.FORWARD
		if approach.length_squared() < .21:
			feedback.emit("Step back to reach the handles")
			return
		var yaw := atan2(-approach.x, -approach.z)
		var center: Vector3 = player.position + approach.normalized() * CART_OFFSET
		if not _clear(center, .38):
			feedback.emit("Approach from a clearer side")
			return
		book.pushing = true
		book.cart_yaw = yaw
		player.rotation.y = yaw
		book.cart_at = _ground(center)
		_place_cart()
		_start_work()
		_done("Cart   ·   %s   ·   Shift to sprint   ·   Z to park" % _cart_status())
	elif t:
		var extra: float = book.mass() + t.item.grams - book.drag_limit()
		feedback.emit("Drop %s from the bag first" % Trade.weight(extra) if t.item.grams <= book.drag_limit() else _load_reason(t, false))
	else:
		feedback.emit("Move beside a body or your " + book.cart_name().to_lower())


func _start_work() -> void:
	book.equipped = 0
	player.camera.rotation.x = -.48
	_last_player = player.position
	player.clear_keys()


func disconnect_load() -> void:
	if in_patrol:
		park_patrol()
		return
	if player.driving:
		_park()
	book.dragging = ""
	book.pushing = false
	_drag = {}
	if _arms:
		_arms.pose("", Vector3.ZERO, Vector3.FORWARD, 0., 0.)


func _drop_point() -> Vector3:
	for side in [0., .9, -.9, 1.8, -1.8, PI]:
		var p: Vector3 = player.position - player.basis.z.rotated(Vector3.UP, side) * 1.35
		if p.distance_squared_to(book.cart_at) < 1.25:
			continue
		if _clear(p, .22) and _reachable(_ground(p), REACH):
			return _ground(p)
	return Vector3.INF


func drop_item(index: int) -> bool:
	if player.flying or in_patrol or index < 0 or index >= book.pack.size():
		return false
	var at := _drop_point()
	if not at.is_finite():
		return false
	var row: Dictionary = book.pack.pop_at(index)
	book.tracks.append({"at": at, "item": row, "yaw": player.rotation.y + PI * .5,
		"ready": true, "points": PackedVector3Array(), "progress": 1., "wear": 0., "left": 0.})
	_done(row.name + " dropped")
	return true


func unload() -> void:
	if near_cart() and book.runs.current >= 0:
		feedback.emit("Use F at the post or cancel at the desk")
		return
	if player.flying or not near_cart() or _drag:
		return
	var at := _drop_point()
	if not at.is_finite():
		feedback.emit("Move to an open spot first")
		return
	for i in range(book.tracks.size() - 1, -1, -1):
		var t: Dictionary = book.tracks[i]
		if t.get("loaded", false):
			t.loaded = false
			t.at = at
			t.yaw = player.rotation.y
			_done("Unloaded " + t.item.name)
			return
	feedback.emit(book.cart_name() + " empty")


func can_sprint() -> bool:
	return in_patrol or book.pushing


# The same cargo costs the same effort after a tier upgrade. Even very
# heavy legacy loads approach a usable lower speed without going below it.
func _resistance() -> float:
	var mass := book.cart_mass()
	return mass / (mass + 300000.)


func sprint_seconds() -> float:
	return 12. - 5. * _resistance()


func speed_limit(sprinting := false) -> float:
	if in_patrol:
		return SAFARI_SPEED * (1. if sprinting else .67)
	if book.pushing:
		if motorized():
			var fast := 16.5 if book.cart_tier() == Trade.TRUCK else SAFARI_SPEED
			var load_ratio := clampf(book.cart_mass() / book.cart_limit(), 0., 1.)
			return fast * (1. if sprinting else .67) * (1. - .12 * load_ratio)
		var effort := _resistance()
		return 4.65 - 1.5 * effort if sprinting else 2.8 - .7 * effort
	if _drag:
		return clampf(1.34 - .78 * _drag.item.grams / book.drag_limit(), .53, 1.25)
	return INF


# Large river animals in the channel still need a bank for loading. Search along the
# waterline too, since the nearest dry point can be inside a rock or trunk.
func bank_point(spot: Vector3) -> Vector3:
	var side := 1. if player.position.x >= world.river_x(spot.z) else -1.
	var fallback := Vector3.INF
	for offset in [0., 1., -1., 2., -2., 3., -3.]:
		var z: float = spot.z + offset
		var middle: float = world.river_x(z)
		var width: float = world.half_width(z)
		for i in 28:
			var p := Vector3(middle + side * (width - 1. + .35 * i), 0., z)
			p = world.surface_point(p)
			if p.y < .025:
				continue
			if not fallback.is_finite():
				fallback = p
			if _unobstructed(p, .65):
				return p
	return fallback if fallback.is_finite() else _ground(player.position)


func _clear(p: Vector3, radius: float) -> bool:
	var ground := _ground(p)
	if ground.distance_squared_to(player.position) > 14. or absf(ground.y - player.position.y) > 1.18:
		return false
	return _unobstructed(ground, radius)


func _unobstructed(ground: Vector3, radius: float) -> bool:
	_obstacle.shape.radius = radius
	_obstacle.transform.origin = ground + Vector3.UP * (radius + .32)
	return get_world_3d().direct_space_state.intersect_shape(_obstacle, 1).is_empty()


func can_step(motion: Vector3) -> bool:
	if player.driving:
		var yaw := patrol_yaw if in_patrol else book.cart_yaw
		return _lane_clear(player.position + motion, yaw, -1. if _road_speed >= 0. else 1.)
	if book.pushing:
		var heading := Basis(Vector3.UP, book.cart_yaw)
		return _clear(book.cart_at + motion, .38) and _clear(book.cart_at + motion - heading.z * .53, .25)
	if _drag:
		var rope: Vector3 = player.position + motion - _drag.at
		rope.y = 0.
		if rope.length() > _length():
			return _clear(player.position + motion - rope.normalized() * _length(), .21)
	return true


func _length() -> float:
	var body: Body = bodies.get(book.dragging)
	return 1.05 + minf(.98, body.dimensions.z * .39) if body else 1.3


func _update_drag() -> void:
	var body: Body = bodies.get(book.dragging)
	if not body:
		return
	var offset: Vector3 = _drag.at - player.position
	offset.y = 0.
	var front := offset.normalized()
	if offset.length() < .55:
		front = -player.basis.z
	var p: Vector3 = player.position + front * clampf(offset.length(), .72, _length())
	if _clear(p, .21):
		if offset.length() >= _length() and not _drag.item.has("earned_drag") and _speed > .3:
			book.award(_drag.item, "drag")
		_drag.at = p
		_drag.yaw = atan2(-front.x, -front.z)
		_place_body(_drag, body)
	elif offset.length() > _length() + .15:
		disconnect_load()
		_done("Caught on an obstacle   ·   Move closer to drag again")


func _update_cart(delta: float) -> void:
	var next_yaw: float = rotate_toward(book.cart_yaw, player.rotation.y, 3.3 * delta)
	var forward := -Basis(Vector3.UP, next_yaw).z
	var proposed: Vector3 = player.position + forward * CART_OFFSET
	if not _clear(proposed, .38) or not _clear(proposed + forward * .53, .25):
		player.rotation.y = book.cart_yaw
		if _last_hint <= 0.:
			feedback.emit("Path blocked   ·   Back up or press Z to park")
			_last_hint = 2.5
		return
	var travel := proposed - book.cart_at
	book.cart_at = _ground(proposed)
	book.cart_yaw = next_yaw
	_place_cart()
	barrow.roll(travel.dot(forward), true)


func _physics_process(delta: float) -> void:
	_float_fish(delta)
	_advance_falls(delta)
	var travel: Vector3 = player.position - _last_player
	_last_player = player.position
	_poll -= delta
	_distant_drift += delta
	_last_hint -= delta
	if busy() and (player.flying or travel.length_squared() > 4.):
		disconnect_load()
	if _poll <= 0.:
		_poll = .33
		var seconds := floori(_distant_drift)
		_distant_drift -= seconds
		refresh(seconds)
	if player.driving:
		_drive(travel, delta)
	elif book.pushing:
		_update_cart(delta)
	elif barrow.visible:
		barrow.roll(0., false)
	if _drag:
		_update_drag()
	_speed = move_toward(_speed, clampf(travel.length() / maxf(.001, delta) * .85, 0., 1.), 5. * delta)
	if in_patrol:
		var wheel := patrol_basis * Basis(Vector3.RIGHT, PatrolArt.TILT)
		var grip_at := patrol_at + patrol_basis * (PatrolArt.HELM + DRIVER_OFFSET)
		_arms.pose("drive", grip_at, -wheel.z, _speed, delta, wheel.x)
	elif player.driving:
		_arms.pose("drive", barrow.grip(0.), -barrow._helm.global_basis.z, _speed, delta, barrow._helm.global_basis.x)
	elif book.pushing:
		_arms.pose("push", barrow.grip(0.), -barrow.global_basis.z, _speed, delta, barrow.global_basis.x)
	elif _drag and bodies.has(book.dragging):
		var body: Body = bodies[book.dragging]
		var grip := body.to_global(Vector3(0., body.dimensions.y * .46, body.dimensions.z * .31))
		_arms.pose("drag", grip, -body.basis.z, _speed, delta)
	else:
		_arms.pose("", Vector3.ZERO, -player.basis.z, 0., delta)


# Motor upgrades use the existing cart position, loading rules and saves.
# The player's hull drives the suspension over roots. The wider axle probes
# prevent the truck from entering paths designed for a single walker.
func _board(resume := false) -> void:
	var at := book.cart_at
	if not resume:
		# Pull out of the left-hand berth onto the clear centre of the pier.
		if at.is_equal_approx(Trade.CART_HOME):
			at = Vector3(-.10, .55, 31.72)
			book.cart_yaw = 0.
		elif not _clear(at, player.RADIUS):
			feedback.emit("No room at the driver's seat   ·   Recall the empty cart at camp")
			return
	book.pushing = true
	book.cart_at = at
	_take_seat(at, book.cart_yaw, resume)
	barrow.set_tier(book.cart_tier())
	_place_cart()
	if not resume:
		_done("%s   ·   W / S drive   ·   A / D steer   ·   Shift faster   ·   Z park" % book.cart_name())


func board_patrol(at: Vector3, yaw: float, resume := false) -> bool:
	if busy() or player.flying or not at.is_finite() or not is_finite(yaw):
		return false
	if not resume and not _clear(at, player.RADIUS):
		feedback.emit("No room at the driver's seat")
		return false
	in_patrol = true
	patrol_at = _ground(at)
	patrol_yaw = yaw
	patrol_speed = 0.
	_take_seat(patrol_at, yaw, resume)
	_align_patrol()
	if not resume:
		feedback.emit("Patrol car   ·   W / S drive   ·   A / D steer   ·   Shift faster   ·   Z park")
	return true


func _align_patrol() -> void:
	var slope := road_basis(patrol_at, patrol_yaw, .88)
	patrol_basis = Basis(Vector3.UP, patrol_yaw).slerp(slope, .67)
	# Fleet normally updates before the walker. Keep the wheel and the
	# driver's hands on the same physics frame, including during turns.
	patrol_moved.emit(patrol_at, patrol_basis)


func _take_seat(at: Vector3, yaw: float, resume: bool) -> void:
	if not resume:
		_start_work()
		player.camera.rotation.x = -.174
	else:
		book.equipped = 0
	player.driving = true
	player.rotation.y = yaw
	player.position = at
	player.velocity = Vector3.ZERO
	player.set_height(player.EYE)
	_arms.position = DRIVER_OFFSET if in_patrol else Vector3.ZERO
	player.camera.position.x = _arms.position.x
	player.camera.position.z = 0.
	player.body.hide()
	_last_player = at
	_road_speed = 0.
	_steering = 0.
	_rolling = 0.


func park_patrol() -> void:
	if not in_patrol:
		return
	_park()
	in_patrol = false
	patrol_speed = 0.
	patrol_parked.emit(patrol_at, patrol_yaw)


func _park() -> void:
	var parked := patrol_at if in_patrol else book.cart_at
	player.driving = false
	player.camera.position.x = 0.
	_arms.position = Vector3.ZERO
	_arms.pose("", Vector3.ZERO, Vector3.FORWARD, 0., 0.)
	player.body.show()
	player.clear_keys()
	player.velocity = Vector3.ZERO
	_road_speed = 0.
	if _motor_audio:
		_motor_audio.stop()
	if player.position.distance_squared_to(parked) < .25:
		# Exit beside the seat. Try the opposite door and bonnet if a tree
		# blocks the first side. Preserve the exact vehicle position.
		for angle in [0., PI, .78, PI - .78, PI * .5]:
			var d := 1.42 if _driving_truck() else 1.15
			if angle > 0. and angle < PI:
				d = 2.1
			var at := _ground(parked + player.basis.x.rotated(Vector3.UP, angle) * d)
			if _clear(at, .323) and _reachable(at, 2.54):
				player.position = at + Vector3.UP * .029
				break
	player.body.reset()


func _driving_truck() -> bool:
	return not in_patrol and book.cart_tier() == Trade.TRUCK


func _lane_clear(center: Vector3, yaw: float, end: float) -> bool:
	var truck := _driving_truck()
	var radius := .852 if truck else .606
	var axle := (.78 if truck else .64) if end < 0. else (1.15 if truck else .99)
	var edge := center + Basis(Vector3.UP, yaw).z * (axle * end)
	var here := _ground(center)
	var ahead := _ground(edge)
	if absf(ahead.y - here.y) > .92 or absf(here.y - player.position.y) > 1.05:
		return false
	# Ignore small roots below the axles. Check both the driver's span
	# and the leading axle, so backing away from a blocked nose stays easy.
	return _unobstructed(here + Vector3.UP * .076, radius) and _unobstructed(ahead + Vector3.UP * .076, radius)


func drive_input(dir: Vector3, maximum: float, dt: float) -> Vector3:
	var truck := _driving_truck()
	var reverse := dir.z > 0. or (dir.z == 0. and _road_speed < 0.)
	var target := -dir.z * maximum * (.48 if reverse else 1.)
	var braking := target * _road_speed <= 0. or absf(target) < absf(_road_speed)
	var rate := 29. if braking else (14. if truck else 12.)
	_road_speed = move_toward(_road_speed, target, rate * dt)
	if player.health.stun > 0.:
		_road_speed = clampf(_road_speed, -maximum, maximum)
	if not player.is_processing_input() or world.inventory.visible:
		_road_speed = 0.
		return Vector3.ZERO
	# Keyboard or mouse steering. Limit high-speed turning to keep steering
	# predictable, and allow slow in-place pivots to leave a tight corner.
	var turn := (1.66 if truck else 2.22) / (1. + .047 * absf(_road_speed))
	var heading: float = player.rotation.y + dir.x * (1. if reverse else -1.) * turn * dt
	var current := patrol_yaw if in_patrol else book.cart_yaw
	var yaw := rotate_toward(current, heading, turn * dt)
	var change := angle_difference(current, yaw)
	if not is_zero_approx(change) and _lane_clear(player.position, yaw, -1.) and _lane_clear(player.position, yaw, 1.):
		if in_patrol:
			patrol_yaw = yaw
		else:
			book.cart_yaw = yaw
		_steering = clampf(change / maxf(.001, turn * dt), -1., 1.)
	else:
		_steering = 0.
	player.rotation.y = patrol_yaw if in_patrol else book.cart_yaw
	var motion: Vector3 = -player.basis.z * _road_speed
	if is_zero_approx(_road_speed) or can_step(motion * dt):
		return motion
	# Ease the outside wheel along an oblique obstacle, like the lamp on
	# the landing. Each shorter stride still tests the full axle width.
	for angle in [.28, -.28, .64, -.64, 1.04, -1.04]:
		var slide: Vector3 = motion.rotated(Vector3.UP, angle) * cos(angle)
		if can_step(slide * dt):
			return slide
	_road_speed = 0.
	if _last_hint <= 0.:
		feedback.emit("Path blocked   ·   Reverse or turn, or press Z to park")
		_last_hint = 2.
	return Vector3.ZERO


func _drive(travel: Vector3, dt: float) -> void:
	var at := _ground(player.position)
	var distance := travel.dot(-player.basis.z)
	var signed_speed := distance / maxf(dt, .001)
	var speed := absf(signed_speed)
	var throttle := clampf(speed / speed_limit(true), 0., 1.)
	if in_patrol:
		patrol_at = at
		patrol_speed = signed_speed
		_align_patrol()
	else:
		book.cart_at = at
		_place_cart()
		barrow.steer(_steering, throttle)
		barrow.roll(distance, true)
	_rolling += absf(distance)
	if _rolling > 1.8:
		_rolling -= 1.8
		world.wildlife.footfall(at, world.surface_at(at))
		if at.y < .025:
			world.step_ring(at, player.velocity)
	if speed < .18:
		if _motor_audio:
			_motor_audio.stop()
		return
	if not _motor_audio:
		_motor_audio = AudioStreamPlayer.new()
		add_child(_motor_audio)
		_motor_audio.stream = engine_note()
	_motor_audio.volume_db = -34. + throttle * 7.
	_motor_audio.pitch_scale = (.67 if _driving_truck() else .93) + throttle * .71
	if not _motor_audio.playing:
		_motor_audio.play()


# A quiet, seamless one-second engine loop. It shares the game's mute bus.
func engine_note() -> AudioStreamWAV:
	var audio := AudioStreamWAV.new()
	audio.mix_rate = 11025
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.loop_mode = AudioStreamWAV.LOOP_FORWARD
	audio.loop_end = audio.mix_rate
	var samples := PackedByteArray()
	samples.resize(audio.mix_rate * 2)
	for i in audio.mix_rate:
		var phase := TAU * i / audio.mix_rate
		var hum := 66. * phase + .18 * sin(phase * 11.)
		var note := sin(hum) + .31 * sin(2. * hum) + .085 * sin(5. * hum)
		samples.encode_s16(i * 2, roundi(note * (14900. + 2650. * cos(phase * 22.))))
	audio.data = samples
	return audio

extends Node3D
## Keep the home ranges in world space. Only the residents near the camera
## need meshes or steering. The forest clock and population seed survive Continue.
signal warning(label: String)
signal contact(label: String, damage: int, responder: Node3D)
const H := preload("res://fauna/habitats.gd")
const Family := preload("res://fauna/river_families.gd")
const Art := preload("res://fauna/river_giants.gd")
const Country := preload("res://forest/country.gd")
const SIZES := [12, 15, 11, 14]
const FISHERS := [H.HERON, H.GOLIATH, H.PURPLE, H.SADDLE, H.DARTER, H.WATER_SNAKE,
	H.MONITOR, H.SOFTSHELL, H.MONGOOSE]
const QUARRY := [H.CHEVROTAIN, H.SITATUNGA, H.BLUE_DUIKER, H.HOG, H.BABOON, H.BONGO,
	H.GIANT_HOG, H.BLACK_FRONT, H.DUIKER, H.WATER_RAT, H.GUINEAFOWL, H.CANE_RAT, H.MONGOOSE,
	H.PEAFOWL, H.GOLIATH, H.PURPLE, H.MONITOR, H.WHITE_BELLY, H.YELLOW_BACK, H.BAY]
const REACH := 400.
const GRAB_DAMAGE := 30
const LOAD_RANGE := 118.
const UNLOAD_RANGE := 154.
# The dry burst is quicker than a walk, slower than a sprint.
const BANK_SPEED := 4.35
const BANK_SECONDS := 1.85
const BANK_RANGE := 5.5
const SCAVENGE_RANGE := 16.
const HUNGRY := .55
enum { REST, DISPLAY, CHARGE, RETREAT, FISH, AMBUSH, BRAKE, SCAVENGE }
const DEFENDING := [DISPLAY, CHARGE, BRAKE]
var world
var active: Array[Resident] = []
var pulling: Node3D
var _vacant: Array[Resident] = []
var _taken := {}
var _ranges := {}
var _patrols := {}
var _seed := -1
var _day := -1
var _last := Vector3.INF
var _think := 0.
var _heard_at := Vector3.ZERO
var _loudness := 0.
var _cooldown := 0.
var _step := 0.
var _grown_at := -1.
var _call_delay := 3.
var voices := preload("res://fauna/river_voices.gd").new()
var _rng := RandomNumberGenerator.new()


class Resident extends Node3D:
	var hippo := true
	var young := false
	var rig := Art.new()
	var phase := 0.
	var home := 0.
	var slot := Vector2.ZERO
	var mother: Resident
	var dam: Resident
	var family: Family
	var target := Vector3.ZERO
	var heading := Vector3.ZERO
	# Only the short route from the shallows needs to be retraced.
	var bank_path := PackedVector3Array()
	var bank_left := 0.
	var lock_gap := INF
	var refuge := Vector3.INF
	var food := Vector3.INF
	var carrion := {}
	var bite := 0.
	var speed := 0.
	var state := REST
	var wait := 0.
	var calm := 0.
	var wake := 0.
	var appetite := 0.
	var display := 0.
	var pose_age := 0.
	var side := -1.

	func label() -> String:
		return "Hippopotamus" if hippo else "Nile crocodile"

	func withdraw(time: float):
		state = RETREAT
		carrion = {}
		refuge = Vector3.INF
		wait = time
		calm = time + 1.7
		display = 0.


func setup(forest):
	world = forest
	add_child(voices)
	voices.setup(world)
	_stream(world.player.position)


# Every stretch of the river is eligible, including the channel near camp.
# A fresh distribution each day. Keep an occupied reach alive at midnight.
func crocodiles(seed_id: int, day: int) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = seed_id ^ (day * 49633 + 28033)
	var result := {}
	var count := int(Country.LIMIT / REACH)
	for i in range(-count, count):
		if random.randf() < .39:
			result[i + count] = REACH * (i + random.randf_range(.055, .945))
	return result


func _stream(eye: Vector3):
	_last = eye
	if _seed != world.wildlife.population_seed:
		for a in active + _vacant:
			a.queue_free()
		_vacant.clear()
		active.clear()
		_ranges.clear()
		_seed = world.wildlife.population_seed
		_day = -1
		_rng.seed = _seed ^ 91871
	if _day != world.clock.day:
		_day = world.clock.day
		_patrols = crocodiles(_seed, _day)
	for id in _ranges.keys():
		var home: float = _ranges[id]
		if _distance(eye, home) <= UNLOAD_RANGE:
			continue
		for a in active + _vacant:
			if a.home == home:
				active.erase(a)
				_vacant.erase(a)
				a.queue_free()
		_ranges.erase(id)
	for i in world.BENDS.size():
		var home: float = world.BENDS[i]
		if not _ranges.has(-i-1) and _distance(eye, home) < LOAD_RANGE:
			_ranges[-i-1] = home
			_pod(i, home)
	for id in _patrols:
		var home: float = _patrols[id]
		if not _ranges.has(id) and _distance(eye, home) < LOAD_RANGE:
			_ranges[id] = home
			var brood := Family.nursery(Family.NILE, hash([_seed, id]), 0, Family.Life.now(world)) as Family
			_new(home, brood, Vector2.ZERO)
	_grow(Family.Life.now(world))
	_apply_taken()


func bind_taken(taken: Dictionary) -> void:
	_taken = taken
	_apply_taken()


func _apply_taken() -> void:
	if _taken.is_empty():
		return
	var now := Family.Life.now(world)
	for a in active.duplicate():
		if _taken.get(a.family.key(), 0.) > now:
			_retire(a)


func collect(a: Resident) -> bool:
	if a not in active:
		return false
	_taken[a.family.key()] = a.family.refill_at(Family.Life.now(world))
	_retire(a)
	return true


func _retire(a: Resident) -> void:
	# Keep the slot only until its next cohort or a stream-out. Remove the
	# resident from social, movement, contact and sighting loops immediately.
	active.erase(a)
	_vacant.append(a)
	a.hide()
	for other in active:
		if other.mother == a:
			other.mother = null


func _distance(eye: Vector3, z: float) -> float:
	return Vector2(eye.x - world.river_x(z), eye.z - z).length()


func _pod(index: int, z: float):
	var group_seed := _seed ^ ((index + 1) * 70879)
	# Irregular spiral keeps a loose cluster as it drifts along the bend.
	# Each calf stays with its own adult even during a disturbance.
	var now := Family.Life.now(world)
	var bull: Resident
	var dam: Resident
	for i: int in SIZES[index]:
		var id := group_seed + i * 853
		var slot := Vector2.from_angle(i * 2.4 + index) * sqrt(float(i)) * Vector2(3.2, 4.1)
		if i % 5 == 3:
			# One established bull per pod. The young of different mothers
			# arrive at different times and disperse before their next sibling.
			var age := .3 + 3. * floorf(i / 5.) + (hash(id) & 255) / 127.5
			var offspring := Family.brood(dam.family, bull.family, id, -age, now) as Family
			_new(z, offspring, slot, dam)
		else:
			var adult := _new(z, Family.founder(Family.HIPPO, id, i % 5 != 0), slot)
			if i == 0:
				bull = adult
			if i % 5 == 2:
				dam = adult


func _grow(now: float):
	if now == _grown_at:
		return
	_grown_at = now
	for i in range(_vacant.size() - 1, -1, -1):
		var resident := _vacant[i]
		if _taken.get(resident.family.key(), 0.) <= now:
			_vacant.remove_at(i)
			active.append(resident)
			resident.show()
			_arrive(resident)
	for a in active:
		if not a.young and now < a.family.next_birth:
			continue
		var previous := a.family.individual
		a.family.advance(now)
		var born := previous != a.family.individual
		if born or a.young != (a.family.progress < 1.):
			a.rig.queue_free()
			a.rig = Art.new()
			_rig(a)
		else:
			a.rig.set_growth(a.family.adult_scale * a.family.growth(), a.family.progress)
		if born:
			_arrive(a)
		else:
			_place(a, 0.)


func _rig(a: Resident):
	a.young = a.family.progress < 1.
	a.mother = a.dam if a.young and a.dam and a.dam.visible else null
	a.phase = posmod(a.family.individual, 719) * .036
	a.add_child(a.rig)
	a.rig.setup(a.hippo, a.young, a.family.individual)
	a.rig.set_growth(a.family.adult_scale * a.family.growth(), a.family.progress)


func _new(home: float, family: Family, offset: Vector2, parent: Resident = null) -> Resident:
	var a := Resident.new()
	a.family = family
	a.hippo = family.kind == Family.HIPPO
	a.home = home
	a.dam = parent
	a.slot = offset
	add_child(a)
	_rig(a)
	active.append(a)
	_arrive(a)
	return a


func _arrive(a: Resident):
	# A new resident inherits its parents' build, never its predecessor's
	# appetite, speed, posture or threat state.
	a.state = REST
	a.bank_path.clear()
	a.bank_left = 0.
	a.rig.rotation = Vector3.ZERO
	a.refuge = Vector3.INF
	a.lock_gap = INF
	a.food = Vector3.INF
	a.carrion = {}
	a.display = 0.
	a.calm = 0.
	a.wait = 0.
	a.speed = 0.
	a.pose_age = 0.
	a.side = -1. if a.hippo or a.family.individual % 2 else 1.
	a.appetite = fposmod(a.phase, 1.)
	a.wake = fposmod(a.phase, 2.)
	a.rotation.y = a.phase
	a.position = _routine(a)
	# Keep the initial approach from stacking animals on a narrow bank.
	for other in active:
		if other == a:
			continue
		var diff := (a.position - other.position).slide(Vector3.UP)
		var clearance := 2.17 if a.young or other.young else 3.66
		if diff.length() < clearance:
			a.position += diff.normalized() * (clearance - diff.length())
	_place(a, 0.)


func _routine(a: Resident) -> Vector3:
	var t: float = world.wildlife._seconds
	var night: float = smoothstep(17.1, 19.6, world.clock.hour) * (1. - world.weather.rain * .17)
	night = maxf(night, 1. - smoothstep(4.1, 6.3, world.clock.hour))
	if a.mother:
		var side := Vector3.RIGHT.rotated(Vector3.UP, a.mother.rotation.y)
		return a.mother.position + side * 1.88 + Vector3.BACK.rotated(Vector3.UP, a.mother.rotation.y) * 1.05
	var z: float
	var offset: float
	if a.hippo:
		var flow := t * .021 + a.home * .151
		z = a.home + 16. * sin(flow) + a.slot.y + 1.72 * sin(.19 * t + a.phase)
		var lane: float = -.47 + .19 * cos(flow * 1.6) - night * .39
		offset = world.half_width(z) * lane + a.slot.x + sin(.13 * t + a.phase)
		offset = maxf(offset, -world.half_width(z) - night * 1.5 + .84)
	else:
		z = a.home + 20. * sin(.037 * t + a.phase)
		var bask: float = (1. - night) * (1. - world.weather.rain) * smoothstep(.38, .95, cos(.025 * t + a.phase))
		var lane := .61 + .19 * sin(t * .06 + a.phase)
		offset = a.side * lerpf(world.half_width(z) * lane, world.half_width(z) - .49, bask)
	return Vector3(world.river_x(z) + offset, 0., z)


func _place(a: Resident, dt: float):
	var p := a.position
	var bed: float = world.surface_point(p).y
	var line: float = a.rig.waterline()
	var immersion := clampf(-bed / line, 0., 1.)
	var swell := .025 * sin(a.pose_age * 1.56 + a.phase)
	# Crocodiles settle low, hippos surface in staggered breaths.
	var dive := smoothstep(.31, .94, sin(.59 * a.pose_age + a.phase))
	dive *= (.33 if a.hippo else .072) * (1. - a.display) * a.rig.scale.y
	p.y = maxf(bed, -line + swell - dive)
	a.position = p
	if not a.hippo:
		# Pitch the mesh, not the steering frame. Blend out as the body floats.
		var pitch := 0.
		var roll := 0.
		if immersion < 1.:
			var stride := a.basis.z * .53 * a.rig.scale.y
			var span := a.basis.x * .42 * a.rig.scale.x
			var rise: float = world.surface_point(p - stride).y - world.surface_point(p + stride).y
			var tilt: float = world.surface_point(p + span).y - world.surface_point(p - span).y
			pitch = clampf(atan2(rise, 2. * stride.length()), -.57, .57)
			roll = clampf(atan2(tilt, 2. * span.length()), -.43, .43)
		a.rig.rotation = Vector3(pitch, 0., roll) * (1. - immersion)
	a.pose_age += dt * (.69 + .59 * minf(2.5, a.speed))
	a.rig.pose(a.pose_age, smoothstep(.01, 2.15, a.speed), a.display, immersion)
	a.wake -= dt
	if a.wake <= 0. and bed < -.075 and (a.speed > .23 or a.display > .5) and p.distance_squared_to(world.player.position) < 37. ** 2:
		var motion := -a.basis.z * a.speed
		world.step_ring(p - a.basis.z * .8, motion)
		a.wake = (.32 if a.speed > 3. else 2.75) + fposmod(a.phase, .87)


func risk_at(point: Vector3) -> float:
	var risk := 0.
	for a in active:
		if not a.young:
			risk = maxf(risk, 1. - smoothstep(3., 14. if a.hippo else 8., point.distance_to(a.position)))
	return risk


func _clear(a: Resident, p: Vector3) -> bool:
	var begin := a.position + Vector3.UP * (1.4 if a.hippo else .56)
	var end := p + Vector3.UP * .88
	end.y = maxf(end.y, .12)
	var ray := PhysicsRayQueryParameters3D.create(begin, end, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


# Consume the latest actual step at the next decision. A motionless
# visitor makes no ongoing sound, and plants only screen sight.
func footfall(at: Vector3, volume: float) -> void:
	if not active.is_empty():
		_heard_at = at
		_loudness = volume


func _notices(a: Resident, visitor: Vector3, gap: float, zone: float) -> bool:
	# Entering the water or brushing a resident is dangerous at any stance.
	if visitor.y < .04 or gap < (3.1 if a.hippo else 2.15):
		return true
	if _loudness > 0. and a.position.distance_squared_to(_heard_at) < (.69 * zone) ** 2 * _loudness:
		return true
	var height: float = world.player.camera.position.y
	var standing := smoothstep(world.player.LOW, world.player.EYE, height)
	var reach := zone * lerpf(.54, 1., standing)
	var facing := (-a.basis.z).dot(a.position.direction_to(visitor))
	if facing < -.5:
		reach *= .45
	if gap >= reach:
		return false
	var eye := a.position + Vector3.UP * (1.4 if a.hippo else .56)
	var cover: float = world.flora.concealment(visitor, height, eye)
	return gap < reach * (1. - .9 * cover)


func _territory(visitor: Vector3, enabled: bool):
	if not enabled or _cooldown > 0.:
		return
	var calf := false
	for a in active:
		if a.hippo and a.young and a.position.distance_squared_to(visitor) < 13. ** 2:
			calf = true
	var best := INF
	var guard: Resident
	for a in active:
		if a.young or a.calm > 0. or a.state in DEFENDING or a.state == RETREAT:
			continue
		var gap := a.position.distance_to(visitor)
		var zone := (21. if calf else 15.5) if a.hippo else (8.8 if visitor.y < .04 else 5.6)
		if gap < zone and gap / zone < best and _notices(a, visitor, gap, zone) and _clear(a, visitor):
			guard = a
			best = gap / zone
	if guard:
		_challenge(guard, visitor, false)


func _challenge(guard: Resident, visitor: Vector3, provoked: bool):
	guard.state = DISPLAY
	guard.wait = .84 if guard.hippo else .51
	if provoked:
		guard.wait *= .8
	guard.target = visitor
	guard.food = Vector3.INF
	guard.carrion = {}
	guard.refuge = Vector3.INF
	guard.calm = 0.
	_cooldown = 1.65 if guard.hippo else 4.8
	warning.emit(guard.label())
	voices.call_voice(guard, true)


func _scatter(a: Resident, visitor: Vector3):
	a.withdraw(3.2)
	var away := (a.position - visitor).slide(Vector3.UP).normalized()
	var point := a.position + away * 8.
	var bank: float = world.half_width(point.z) * .76
	var center: float = world.river_x(point.z)
	point.x = clampf(point.x, center - bank, center + bank)
	a.refuge = point


# A real incident takes priority over feeding and ordinary territorial
# cooldowns. A calf never rushes. Nearby witnesses can take over a defence.
func disturbed(a: Resident, fallen: bool, delayed := false) -> void:
	if a not in active or not world.wildlife.defence_enabled or world.player.flying or pulling:
		return
	var visitor: Vector3 = world.player.position
	# A crocodile has to get back to water before another burst.
	if a.state == RETREAT and not a.bank_path.is_empty():
		return
	if not fallen and a.state not in DEFENDING:
		if not a.young and a.position.distance_to(visitor) < (23. if a.hippo else 10.5) and _clear(a, visitor):
			_challenge(a, visitor, true)
		else:
			_scatter(a, visitor)
	if not a.hippo:
		return
	var guard: Resident
	var best := INF
	for other in active:
		if other == a or not other.hippo or other.home != a.home:
			continue
		if other.position.distance_squared_to(a.position) > 16. ** 2:
			continue
		if other.young:
			_scatter(other, a.position if delayed else visitor)
			continue
		if not (a.young or fallen):
			continue
		var gap := other.position.distance_to(visitor)
		if gap > 23. or not _clear(other, a.position) or not _clear(other, visitor):
			continue
		# A later loss is not evidence of a player's present location.
		if delayed and not _notices(other, visitor, gap, 21.):
			continue
		if other == a.mother:
			guard = other
			best = -1.
		elif gap < best:
			best = gap
			guard = other
	# Repeated incidents must not reset an ongoing warning or turn.
	if guard and guard.state not in DEFENDING:
		_challenge(guard, visitor, true)


func _feed(a: Resident):
	if a.young or a.hippo:
		return
	# A crocodile vacates a crowded pool and avoids a defending adult.
	for neighbour in active:
		if neighbour.hippo and not neighbour.young and neighbour.position.distance_squared_to(a.position) < 11. ** 2:
			a.side = signf(a.position.x - neighbour.position.x)
			a.withdraw(4.)
			return
	for large in world.wildlife.active:
		if large.kind == H.ELEPHANT and not large.young and large.position.distance_squared_to(a.position) < 7. ** 2:
			a.side = -1. if a.position.x < large.position.x else 1.
			a.withdraw(4.)
			return
	if a.appetite < HUNGRY or a.calm > 0.:
		return
	if _find_carrion(a):
		return
	var nearest := 8. ** 2
	var food := Vector3.INF
	for prey in world.wildlife.active:
		if prey.dead or prey.tracked or prey.kind not in QUARRY or prey.position.y > .55:
			continue
		var d := a.position.distance_squared_to(prey.position)
		if d < nearest and _clear(a, prey.position):
			nearest = d
			food = prey.position
	if food.is_finite():
		a.state = AMBUSH
		a.food = food
		a.wait = 2.4
		return
	var fish: Vector3 = world.shoals.nearest_fish(a.position, 8.)
	if fish.is_finite():
		a.state = FISH
		a.food = fish
		a.wait = 3.1


# A free meal is less risky than chasing a live animal. Follow the exact
# field record as the current moves it, without reserving the player's catch.
func _find_carrion(a: Resident) -> bool:
	var haul = world.player.porter
	if not haul:
		return false
	var nearest := SCAVENGE_RANGE ** 2
	var meal := {}
	for t in haul.book.tracks:
		var p: Vector3 = t.at
		var d := a.position.distance_squared_to(p)
		if d >= nearest or not haul.can_scavenge(t):
			continue
		if absf(p.x - world.river_x(p.z)) > world.half_width(p.z) + BANK_RANGE:
			continue
		if _clear(a, p):
			nearest = d
			meal = t
	if meal.is_empty():
		return false
	a.carrion = meal
	a.target = meal.at
	a.state = SCAVENGE
	a.wait = 7.
	a.bite = 0.
	return true


func _scavenge(a: Resident, dt: float) -> float:
	var haul = world.player.porter
	# A current moves the meal a few centimetres per tick. A cart unloading
	# the original record elsewhere must release this approach, too.
	if (a.wait <= 0. or a.appetite < HUNGRY or not haul or not haul.can_scavenge(a.carrion)
			or a.target.distance_squared_to(a.carrion.at) > .5 ** 2):
		a.withdraw(1.)
		return 0.
	a.target = a.carrion.at
	var diff := (a.target - a.position).slide(Vector3.UP)
	var jaw := 1.35 * a.rig.scale.z
	var gap := diff.length() - jaw
	# Slow and turn the jaws toward the drifting body before closing them.
	if gap > .36 or -a.basis.z.dot(diff.normalized()) < .94:
		a.bite = 0.
		var pace := BANK_SPEED if not a.bank_path.is_empty() else 3.1
		return clampf(gap * 4., 0., pace)
	a.bite += dt
	if a.bite >= .42:
		var point := a.target
		var fed: bool = _clear(a, point) and haul.scavenge(a.carrion)
		if fed:
			a.appetite = 0.
			if point.y <= .01:
				world.step_ring(point, -a.basis.z * 2.)
		a.withdraw(3. if fed else 1.)
	return 0.


func _snap(a: Resident):
	var nose := a.position - a.basis.z * 1.27
	var fed := false
	if a.state == FISH:
		fed = world.shoals.take_fish(nose, 1.18)
	else:
		for prey in world.wildlife.active:
			if prey.dead or prey.tracked or prey.kind not in QUARRY:
				continue
			if nose.distance_squared_to(prey.position) < 1.14 ** 2 and _clear(a, prey.position):
				fed = world.wildlife.harvest(prey)
				break
	if fed:
		a.appetite = 0.
		if nose.distance_to(world.player.position) < 35.:
			world.step_ring(nose, -a.basis.z * 3.2)
	a.withdraw(3. if fed else 1.3)


func _neighbours():
	# Shorebirds and other fishers can catch a real passing shoal between
	# their ordinary foraging bouts. Never interrupt an escape or live hunt.
	for animal in world.wildlife.active:
		if animal.dead or not animal.visible or animal.position.y > 2.3:
			continue
		for a in active:
			var gap := a.position.distance_squared_to(animal.position)
			if a.young or gap > 100. or animal._memory > 0. or animal.state == animal.FLEE:
				continue
			var zone := 6.8 if a.hippo else (5.4 if a.state == AMBUSH else 3.)
			if animal.swimmer:
				zone = 2.8
			if gap < zone * zone and not animal._occluded(animal._ear(), a.position + Vector3.UP * (.59 if not a.hippo else 1.45)):
				animal.react_to_encounter(a.position, 6., false)
				break
		if animal.kind not in FISHERS or animal.young or animal._hunger < .55:
			continue
		if animal._memory > 0. or animal.state != animal.REST or animal.mind.hunt.seen.is_finite():
			continue
		var point: Vector3 = animal.position - animal.basis.z * animal._reach()
		if world.shoals.take_fish(point, .91):
			animal._hunger = maxf(.0, animal._hunger - .42)
			animal._wait = 2.5
			animal.mind.meal = "fish"
			animal.mind.feeding_time = 2.3
			animal.feeding_started.emit()


# One budget covers the approach, a dodge, braking and any second display.
# Re-entering the shallows mid-charge does not refresh it.
func _bank_run(a: Resident, dt: float) -> void:
	if a.bank_path.is_empty():
		if a.state not in [CHARGE, SCAVENGE] or a.position.y < -.08:
			return
		a.bank_path.append(a.position)
		a.bank_left = BANK_SECONDS
	if a.state == RETREAT:
		if a.position.y < -.1:
			a.bank_path.clear()
		else:
			# Finish the return even if the ordinary cooldown runs out.
			a.wait = maxf(a.wait, .6)
			a.calm = maxf(a.calm, 2.3)
		return
	a.bank_left -= dt
	if a.bank_left <= 0.:
		a.withdraw(3.5)
	elif a.position.distance_squared_to(a.bank_path[-1]) > .73 ** 2:
		a.bank_path.append(a.position)


# The way out is known to be clear even when a root blocks the direct
# line to the channel. Skip points already reached, then slide back in.
func _back_to_water(a: Resident) -> Vector3:
	while a.bank_path.size() > 1 and a.position.distance_squared_to(a.bank_path[-1]) < .42 ** 2:
		a.bank_path.resize(a.bank_path.size() - 1)
	var shore := a.bank_path[-1]
	if a.bank_path.size() == 1 and a.position.distance_squared_to(shore) < .55 ** 2:
		a.bank_path[0] = Vector3(world.river_x(shore.z), 0., shore.z)
	return a.bank_path[-1]


func _blocked(a: Resident, next: Vector3, retracing: bool) -> bool:
	if retracing:
		# The return follows the known clear path; do not check beyond a turn.
		return false
	var bank: float = absf(world.river_x(next.z) - next.x) - world.half_width(next.z)
	var limit := BANK_RANGE if not a.bank_path.is_empty() else (3.2 if a.hippo else 1.45)
	if bank > limit and bank > absf(world.river_x(a.position.z) - a.position.x) - world.half_width(a.position.z):
		return true
	if a.bank_path.is_empty():
		return bank > -.5 and not _clear(a, next - a.basis.z * 1.2)
	if (next - a.bank_path[0]).slide(Vector3.UP).length_squared() > BANK_RANGE ** 2:
		return true
	# Check for a cliff or obstruction just beyond the forefeet.
	var ahead: Vector3 = world.surface_point(next - a.basis.z * .65)
	return absf(ahead.y - a.position.y) > .65 or not _clear(a, ahead)


func _move(a: Resident, dt: float, visitor: Vector3, enabled: bool):
	a.wait -= dt
	a.calm -= dt
	a.appetite = minf(1., a.appetite + dt * .009)
	if a.state in DEFENDING:
		var range_limit := 24. if a.hippo else 11.
		if not enabled or pulling or a.young or a.position.distance_to(visitor) > range_limit:
			a.withdraw(2.5)
		elif not _clear(a, visitor):
			a.withdraw(2.5)
	if not a.hippo:
		_bank_run(a, dt)
	var pace := 1.44 if a.hippo else 1.27
	var threat := 0.
	var reach := 2.46 if a.hippo else 1.93
	match a.state:
		DISPLAY:
			a.target = visitor
			pace = 0.
			threat = 1.
			if a.wait <= 0.:
				var offset := (visitor - a.position).slide(Vector3.UP)
				a.heading = offset.normalized()
				a.lock_gap = lerpf(reach, offset.length(), .60)
				a.state = CHARGE
				a.wait = 2.95 if a.hippo else 1.65
		CHARGE:
			# Water rushes finish on a committed line. On its feet a
			# crocodile can turn after a visitor until the last stride.
			var diff := (visitor - a.position).slide(Vector3.UP)
			var running := not a.bank_path.is_empty()
			var lock := reach * 1.18 if running else a.lock_gap
			if diff.length() <= lock or a.heading.dot(diff.normalized()) < .68:
				a.lock_gap = INF
			else:
				var arc := dt * (2.2 if running else 1.5)
				var turn := a.heading.signed_angle_to(diff.normalized(), Vector3.UP)
				a.heading = a.heading.rotated(Vector3.UP, clampf(turn, -arc, arc))
			a.target = a.position + a.heading * 5.
			pace = BANK_SPEED if running else (10.6 if a.hippo else 8.6)
			threat = 1.
			if diff.length() < reach and diff.dot(a.heading) > -.12:
				a.withdraw(4.3)
				contact.emit(a.label(), 79 if a.hippo else GRAB_DAMAGE, a)
				if a == pulling:
					# The struggle carries the animal back toward the first
					# waypoint. Never detour inland again after an escape.
					if running:
						a.bank_path.resize(1)
					return
			elif a.wait <= 0. or diff.dot(a.heading) < -1.:
				# Brake along the committed line after a miss. Contact and
				# blocked paths go straight to withdrawal and cannot retry.
				a.state = BRAKE
				pace = 0.
				threat = 0.
		BRAKE:
			pace = 0.
			if a.speed <= .001:
				# A fresh full display gives the animal time to turn and
				# the visitor time to leave, even after successive dodges.
				_challenge(a, visitor, false)
				threat = 1.
		SCAVENGE:
			pace = _scavenge(a, dt)
			if a.state == SCAVENGE:
				var open := 1. - smoothstep(1.8, 3., a.position.distance_to(a.target))
				threat = .71 * open * (1. - smoothstep(.13, .42, a.bite))
		FISH, AMBUSH:
			a.target = a.food
			pace = 4.2 if a.state == FISH else 6.3
			threat = .67
			if a.position.distance_to(a.food) < 1.6:
				_snap(a)
			elif a.wait <= 0.:
				a.withdraw(1.)
		_:
			a.target = _routine(a)
			if a.state == RETREAT:
				if not a.bank_path.is_empty():
					a.target = _back_to_water(a)
				pace = 2.55
				if a.refuge.is_finite():
					a.target = a.refuge
					pace = 3.65
				if a.wait <= 0.:
					a.state = REST
					a.refuge = Vector3.INF
			elif a.hippo and not a.young:
				# Several adults move to screen the calves, but only one
				# starts a new rush at a time.
				for other in active:
					if other.home == a.home and other.hippo and other.state in DEFENDING and a.position.distance_to(other.position) < 14.:
						a.target = a.target.lerp(other.target, .33)
						threat = .54
						break
	# A calf moves away from the commotion instead of following its
	# guardian into the charge. It rejoins once the display has ended.
	if a.mother and a.mother.state in DEFENDING and not a.refuge.is_finite():
		a.target = Vector3(world.river_x(a.home), 0., a.home)
		pace = 2.3
	a.display = move_toward(a.display, threat, dt * 3.35)
	var d := (a.target - a.position).slide(Vector3.UP)
	var retracing := a.state == RETREAT and not a.bank_path.is_empty()
	if a.state in [REST, RETREAT] and not retracing:
		for other in active:
			if a == other:
				continue
			var apart := (a.position - other.position).slide(Vector3.UP)
			var safe := 3.34 * minf(a.rig.scale.y, other.rig.scale.y)
			if apart.length_squared() < safe * safe:
				d += apart.normalized() * (safe - apart.length()) * 3.
		pace = minf(pace, d.length() * .79)
	if d.length() > .08:
		var angle := atan2(-d.x, -d.z)
		var turn := 5.8 if a.state in [CHARGE, DISPLAY, AMBUSH, SCAVENGE] else 1.48
		if retracing:
			turn = 4.15
		a.rotation.y = rotate_toward(a.rotation.y, angle, dt * turn)
		pace *= maxf(0., cos(angle - a.rotation.y))
		if retracing and cos(angle - a.rotation.y) < .94:
			pace = 0.
	else:
		pace = 0.
	var rapid := a.state in [CHARGE, BRAKE, SCAVENGE] or retracing
	a.speed = move_toward(a.speed, pace, dt * (20. if rapid else 4.))
	var next := a.position - a.basis.z * dt * a.speed
	if _blocked(a, next, retracing):
		a.speed = 0.
		if a.state in [CHARGE, BRAKE, SCAVENGE]:
			a.withdraw(3.)
	else:
		a.position = next
	_place(a, dt)


func _physics_process(delta: float):
	if not world:
		return
	_step += delta
	if _step < 1. / 30.:
		return
	var dt := minf(_step, .1)
	_step = 0.
	var eye: Vector3 = world.player.position
	if eye.distance_squared_to(_last) > 5. ** 2 or _day != world.clock.day or _seed != world.wildlife.population_seed:
		_stream(eye)
	if active.is_empty() and _vacant.is_empty() and absf(eye.x) > 150.:
		return
	_cooldown -= dt
	_call_delay -= dt
	_think -= dt
	var enabled: bool = world.wildlife.defence_enabled and not world.player.flying
	if _think <= 0.:
		_think = .21
		_grow(Family.Life.now(world))
		_territory(eye, enabled)
		_loudness = 0.
		for a in active:
			if not a.hippo and a.state == REST:
				_feed(a)
		_neighbours()
		if _call_delay <= 0.:
			for a in active:
				if a.hippo and not a.young and a.state == REST and eye.distance_squared_to(a.position) < 22. ** 2:
					voices.call_voice(a, false)
					_call_delay = _rng.randf_range(12., 28.)
					break
	for a in active:
		if a != pulling:
			_move(a, dt, eye, enabled)

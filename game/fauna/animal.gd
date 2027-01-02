extends Node3D
## A disturbance carries a location and a limited memory. Escape planning
## uses only that evidence, the forest geometry and the animal's companions.
signal state_changed(previous: int, current: int)
signal feeding_started
const Appearance := preload("res://fauna/appearance.gd")
const H := preload("res://fauna/habitats.gd")
const Crossing := preload("res://fauna/crossing.gd")
const Branches := preload("res://fauna/branches.gd")
const Mind := preload("res://fauna/mind.gd")
const Party := preload("res://fauna/party.gd")
const Diet := preload("res://fauna/diet.gd")
const Small := preload("res://fauna/small.gd")
const Birds := preload("res://fauna/birds.gd")
const Large := preload("res://fauna/ungulates.gd")
const RiverSmall := preload("res://fauna/river_small.gd")
const Canopy := preload("res://fauna/canopy.gd")
const Herbivores := preload("res://fauna/herbivores.gd")
const Shadow := preload("res://fauna/shadow.gdshader")
enum { REST, FORAGE, WATCH, FLEE, SHELTER, RECHECK, RETURNING }

var forest
var _grid
var kind: int
var staged := false
var mind := Mind.new()
var awareness := preload("res://fauna/awareness.gd").new()
var nav := preload("res://fauna/navigation.gd").new()
var party: Party
var rank_in_party := 0
const Life := preload("res://fauna/life.gd")
var young := false
var female := false
var maturity := 1.
var life: Life
var dead := false
var defence: RefCounted
var stand_after := 0.
# Owned by the active trail. Unlike the brief reaction timer it remains
# set until the simulation has resolved this particular encounter.
var tracked := false
var _adult_size := 1.
var _traits := Vector3.ZERO
var _next_growth := 0.
var _rest_scale := Vector3.ONE
var leader: Node3D
var group := []
var accumulated := 0.0
var asleep_since := -1.
var _last_yaw := INF
var rig: Node3D
var home := Vector3.ZERO
var state := REST:
	set(value):
		if state == value:
			return
		var previous := state
		state = value
		state_changed.emit(previous, value)
var speed := 0.0
# Use the displayed size for space, reach and stride. Age and individual
# build alone determine travel speed, stamina and pitch.
var _presentation := 1.
var size := 1.0
var natural_size: float:
	get:
		return size / _presentation
var temper := 1.0
var alarm := 0.0
var _age := 0.0
var _settling := false
var _phase := 0.0
var _gait := 0.
var _wait := 0.0
var _scan := 0.0
var _target := Vector3.ZERO
var _threat := Vector3.ZERO
var _memory := 0.0
var _warning := Vector3.ZERO
var _warning_in := -1.0
var _shelter_range := 0.0
var _retreat := 0.0
var _budget := 0.0
var _covered := false
var _turn_after := 0.0
var _wayback := PackedVector3Array()
var _pause := 0.0
var _attempts := 0
var _last_warned := -100.0
const Swimming := preload("res://fauna/swimming.gd")
var swimmer: Swimming
var branches: Branches
var _hop: Crossing
var _compression := 0.
var _hunger := 0.5
var _feeding := 0.
var _supply := 0.
var _bites: Array[Vector3] = []
var _hazards: Array[Vector4] = []
var _escalated := -10.
var _departure := Vector3.ZERO
var _arc := 0.0
var _flight := 0.0
var _pressure := 0.
var _last_notice := -100.
# Direct evidence is separate from alarm calls and wind-borne scent.
var _seen_visitor := -100.
var _heard_visitor := -100.
var _crowded_since := -100.
var _last_advance := -100.
var _resume_run := 0.
var _encounter_left := 0.
var _flinch_left := 0.
var _visitor_startle := false
var _limp := 0.
var _last_heading := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _shade: MeshInstance3D


func setup(world, species: int, anchor: Vector3, individual: int, member: int) -> bool:
	forest = world
	if world.has_method("surface_point"):
		_grid = world
	kind = species
	_rng.seed = individual
	_age = _rng.randf_range(0, 29)
	_phase = _rng.randf_range(0, TAU)
	_scan = _rng.randf_range(0.03, 0.14)
	_wait = _rng.randf_range(1.2, 4.3)
	if not life:
		life = Life.new(individual, 0.2 if young else 1., Life.now(world))
	life.advance(kind, Life.now(world))
	_limp = life.limp_at(Life.now(world))
	mind.needs.initialise(self)
	female = life.female
	maturity = life.progress
	young = maturity < 1.
	_presentation = H.presentation_scale(kind)
	var founder := Life.build_scale(_rng.randf())
	if life.frame <= 0.:
		life.frame = founder
	_adult_size = life.frame * _presentation
	size = _adult_size * life.scale_at(kind)
	temper = _rng.randf_range(0.86, 1.16)
	awareness.initialise(self)
	_ray.collision_mask = 1
	_ray.hit_from_inside = true
	if kind in H.AQUATIC:
		swimmer = Swimming.new()
		home = swimmer.place(self, anchor, member)
		if not home.is_finite():
			return false
		rotation.y = _rng.randf_range(-PI, PI)
	elif kind in H.CANOPY or kind in H.CLIMBERS:
		position = anchor
		branches = Branches.new()
		if not branches.choose(self, false):
			return false
		home = _target
		rotation.y = _heading(anchor - home)
	else:
		var spot := Vector3.INF
		if (
			kind in [H.WATER_RAT, H.HERON]
			and (not staged or absf(anchor.x - world.river_x(anchor.z)) < world.half_width(anchor.z) + 2.)
		):
			spot = _waterline(anchor)
		for attempt in 28:
			if spot.is_finite() or (not staged and kind in [H.WATER_RAT, H.HERON]):
				break
			var offset := member * maxf(0.96, H.WIDTH[kind] * 5.)
			if member > 0 and Party.SOCIAL.has(kind):
				offset = Party.SOCIAL[kind].z * (0.76 if young else 1. + 0.18 * (member - 1))
			var length := offset + _rng.randf_range(0.10, 0.54) + 0.15 * attempt
			var radial := Vector2.from_angle(_rng.randf_range(0, TAU)) * length
			var candidate := _floor(anchor + Vector3(radial.x, 0, radial.y))
			if _acceptable(candidate) and not _blocked(candidate):
				spot = candidate
				break
		if not spot.is_finite():
			return false
		home = spot
		rotation.y = _rng.randf_range(-PI, PI)
		_shadow()
	position = home
	if staged:
		_scan = 2.5
	_target = home
	_hunger = _rng.randf_range(0.23, 0.81)
	_supply = _suitability(position, -basis.z)
	_traits = traits_for(individual)
	_rebuild_rig()
	return true


static func traits_for(individual: int) -> Vector3:
	# A separate seed preserves the population, temperament and route draws.
	var appearance := RandomNumberGenerator.new()
	appearance.seed = individual ^ 0x1DA71C
	return Vector3(
		appearance.randf_range(-1, 1), appearance.randf_range(-1, 1), appearance.randf_range(-1, 1)
	)


func _rebuild_rig():
	if rig:
		rig.hide()
		rig.queue_free()
	rig = model(kind, _traits, young)
	if kind == H.GORILLA:
		rig.silverback(not female)
	rig._material.set_shader_parameter("moon_mark", Appearance.moonlight(kind))
	if life:
		var tier := Appearance.morph(life.individual)
		rig._material.set_shader_parameter("morph", Appearance.TINT[tier])
	mind._head_yaw = 0.
	_rest_scale = rig.scale
	mind._head = rig.get_focus()
	rig.appetite = 0.
	rig.scale *= size
	add_child(rig)
	rig.animate(_age, _phase, 0, 0, 0)


func grow(extra := 0.):
	if not young or dead or not life:
		return
	life.advance(kind, Life.now(forest))
	life.progress = minf(1., life.progress + extra)
	var previous := size
	maturity = life.progress
	size = _adult_size * life.scale_at(kind)
	if is_equal_approx(size, previous) and maturity < 1.:
		return
	if _shade:
		_shade.scale *= size / previous
	if maturity >= 1.:
		young = false
		_rebuild_rig()
	else:
		rig.scale = _rest_scale * size
	_supply = _suitability(position, -basis.z)


static func model(species: int, variation := Vector3.ZERO, juvenile := false) -> Node3D:
	var actor
	if species == H.GORILLA:
		actor = preload("res://fauna/gorilla.gd").new()
	elif species >= H.THIGH:
		actor = preload("res://fauna/river_new.gd").create(H.IDS[species])
	elif species >= H.WHITE_BELLY:
		actor = preload("res://fauna/mammals_new.gd").create(H.IDS[species])
	elif species <= H.SQUIRREL:
		actor = Small.new()
	elif species in [H.GUINEAFOWL, H.IBIS, H.HORNBILL]:
		actor = Birds.new()
	elif species in [H.DUIKER, H.HOG, H.PORCUPINE]:
		actor = Large.new()
	elif species in [H.GRASS_MOUSE, H.WATER_RAT]:
		actor = RiverSmall.new()
	elif species in [H.PLUMED, H.OLIVE_IBIS, H.BLACK_CASQUE]:
		actor = preload("res://fauna/crown_birds.gd").new()
	elif species in [H.BLACK_FRONT, H.BAY]:
		actor = preload("res://fauna/russet_duikers.gd").new()
	elif species in [H.CANE_RAT, H.CUSIMANSE]:
		actor = preload("res://fauna/reed_mammals.gd").new()
	elif species in [H.LHOEST, H.CHIMP]:
		actor = preload("res://fauna/primates.gd").new()
	elif species == H.LEOPARD:
		actor = preload("res://fauna/leopard.gd").new()
	elif species in H.BIRDS:
		actor = Canopy.new()
	elif species in [H.BLUE_DUIKER, H.CHEVROTAIN, H.SITATUNGA, H.GIANT_HOG]:
		actor = preload("res://fauna/marsh_mammals.gd").new()
	elif species in [H.CIVET, H.GENET, H.MONGOOSE, H.GOLDEN_CAT]:
		actor = preload("res://fauna/carnivores.gd").new()
	elif species == H.PANGOLIN:
		actor = preload("res://fauna/pangolin.gd").new()
	elif species == H.ELEPHANT:
		actor = preload("res://fauna/elephant.gd").new()
	else:
		actor = Herbivores.new()
	actor.traits = variation
	actor.juvenile = juvenile
	actor.prepare(H.IDS[species])
	return actor


func _shadow():
	_shade = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.1, 5.5) * H.WIDTH[kind] * size
	var ink := ShaderMaterial.new()
	ink.shader = Shadow
	plane.material = ink
	_shade.mesh = plane
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.position.y = 0.009
	add_child(_shade)


# Match the two triangles in each half-metre terrain square, especially for
# animals only a few centimetres high. Never ground a mouse on a canopy.
func _floor(at: Vector3) -> Vector3:
	if _grid:
		return _grid.surface_point(at)
	var cell := (Vector2(at.x, at.z) * 2.0).floor() * 0.5
	var f := (Vector2(at.x, at.z) - cell) * 2.0
	var mid := cell + (Vector2.RIGHT if f.x > f.y else Vector2.DOWN) * 0.5
	at.y = forest.height_at(cell.x, cell.y) * (1 - maxf(f.x, f.y))
	at.y += forest.height_at(mid.x, mid.y) * absf(f.x - f.y)
	at.y += forest.height_at(cell.x + 0.5, cell.y + 0.5) * minf(f.x, f.y)
	return at


# Resolve the actual edge on the triangular collision surface. A water
# rat's forefeet should just dip in. A heron can stand in deeper water.
func _waterline(anchor: Vector3) -> Vector3:
	var side := signf(anchor.x - forest.river_x(anchor.z))
	var start := _rng.randf_range(-0.6, 0.6)
	var level := 0.006 if kind == H.WATER_RAT else -0.032
	for i in 14:
		var z := anchor.z + start + 0.48 * i * (1 if i % 2 else -1)
		var bank: float = forest.river_x(z) + side * forest.half_width(z)
		var low := -0.68
		var high := 0.74
		var point := Vector3.ZERO
		for j in 9:
			var cross := (low + high) * 0.5
			point = _floor(Vector3(bank + side * cross, 0., z))
			if point.y < level:
				low = cross
			else:
				high = cross
		if absf(point.y - level) < 0.012 and _acceptable(point) and not _blocked(point):
			return point
	return Vector3.INF


# Species limits are immutable. A fleeing group can test the same limit
# thousands of times while searching for a route beside the river.
static var _water_limits := _build_water_limits()


static func _build_water_limits() -> PackedFloat64Array:
	var limits := PackedFloat64Array()
	for species in H.IDS.size():
		limits.append(_water_limit(species))
	return limits


static func _water_limit(species: int) -> float:
	if species >= H.WHITE_BELLY and species in H.WADERS:
		return -.28 * H.HEIGHT[species]
	if species in [H.MONITOR, H.WATER_SNAKE, H.PYTHON] or species in H.FROGS:
		return -.73 * H.HEIGHT[species]
	match species:
		H.BLACK_FRONT:
			return -0.085
		H.IBIS, H.OLIVE_IBIS:
			return -0.04
		H.HERON:
			return -0.082
		H.WATER_RAT:
			return -0.009
		H.BUFFALO:
			return -0.16
		H.CHEVROTAIN:
			return -0.095
		H.MONGOOSE:
			return -0.065
		H.SITATUNGA:
			return -0.37
		H.ELEPHANT:
			return -0.45
	return 0.022


func _acceptable(p: Vector3) -> bool:
	if swimmer:
		return swimmer.fits(self, p)
	if maxf(absf(p.x), absf(p.z)) > preload("res://forest/country.gd").LIMIT:
		return false
	if absf(p.x) < 2.42 and absf(p.z - 31.25) < 3.48:
		return false
	return p.y > _water_limits[kind]


func _blocked(p: Vector3, from := Vector3.INF) -> bool:
	if not group.is_empty() and _crowded(p, from):
		return true
	return nav.blocked(self, p, from)


func _crowded(p: Vector3, from: Vector3) -> bool:
	var moving := from.is_finite() and from != p
	var stride2 := from.distance_squared_to(p) if moving else 0.
	var width: float = H.WIDTH[kind] * size
	for other in group:
		if other == self or not is_instance_valid(other):
			continue
		var center: Vector3 = other.position
		var radius: float = 1.375 * (width + H.WIDTH[other.kind] * other.size)
		var radius2 := radius * radius
		var d2 := p.distance_squared_to(center)
		# The whole segment is out of reach if the endpoint is farther
		# than stride length + radius. Use (a+b)^2 <= 2(a^2+b^2).
		if d2 > 2. * (stride2 + radius2) + .000001:
			continue
		var nearest := d2
		if moving:
			nearest = Geometry3D.get_closest_point_to_segment(center, from, p).distance_squared_to(center)
		if nearest < radius2:
			# Give neighbours room, but let two close animals separate.
			var origin := from if from.is_finite() else position
			var initial := origin.distance_squared_to(center)
			if not rig or initial >= radius2 or initial >= d2:
				return true
			if from.is_finite() and nearest + .000001 < initial:
				return true
	return false


func _occluded(start: Vector3, end: Vector3) -> bool:
	_ray.from = start
	_ray.to = end
	return not get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


func _ear() -> Vector3:
	if kind in H.BATS:
		return position + Vector3.UP * H.HEIGHT[kind] * size * lerpf(-.88, .03, _flight)
	if swimmer:
		return position
	return position + Vector3.UP * H.HEIGHT[kind] * size


# Endurance still describes a sprint. The animal can carry on at a
# slower pace as it opens a gap, or sprint again on renewed contact.
func _escape_time() -> float:
	var escape: float = H.ENDURANCE[kind] * temper * (2.08 + 0.48 * H.ESCAPE[kind] + 0.84 * _pressure)
	return maxf(escape, _encounter_left)


func _quiet_time() -> float:
	return maxf(H.RECOVER[kind] * temper * (1.66 + 1.23 * _pressure), _encounter_left)


# A sudden disturbance can startle a sheltered animal or extend an escape
# already in progress. Keep the current route through any jump or flight.
func react_to_encounter(observer: Vector3, duration: float, visitor_startle := true) -> void:
	if dead or not rig or not observer.is_finite() or not is_finite(duration):
		return
	_encounter_left = maxf(_encounter_left, clampf(duration, 0., 60.))
	_flinch_left = .32
	_visitor_startle = visitor_startle
	_feeding = 0.
	_pressure = maxf(_pressure, .82)
	_notice(observer, false, true)
	if state == WATCH:
		_wait = minf(_wait, .14)
	_warn_group()


func end_encounter() -> void:
	if _encounter_left > 0. and rig:
		rig.rotation = Vector3.ZERO
	_encounter_left = 0.
	_flinch_left = 0.
	_visitor_startle = false


func startled_by_visitor() -> bool:
	return _visitor_startle and _flinch_left > 0.


# The same foot favours a shorter step until the calendar interval ends.
# Alternate the side by individual. Swimming, climbing and flight keep
# their own motions and never inherit a walking cycle.
func recover_for(days: float) -> void:
	if dead or not life or days <= 0. or not is_finite(days):
		return
	if branches or swimmer or kind in H.SNAKES or kind in H.FROGS:
		return
	var now := Life.now(forest)
	life.recovery = Vector2(now, maxf(now + days, life.recovery.y))
	_limp = life.limp_at(now)


func _short_step() -> float:
	var side := 1. if life.individual % 2 else -1.
	return _limp * maxf(0., sin(_phase) * side)


# Only the model shifts. Ground contact, flight paths and collision probes
# continue to use the regular species-specific movement.
func _animate_escape(delta: float, motion: float) -> void:
	if delta >= _encounter_left:
		end_encounter()
		return
	_encounter_left -= delta
	_flinch_left = maxf(0., _flinch_left - delta)
	var startle := sin(PI * _flinch_left / .32)
	var sway := motion * smoothstep(0., .7, _encounter_left)
	var roll := .085 * startle + .045 * sway * sin(_phase * .5)
	rig.rotation = Vector3(-.115 * startle, 0., roll)


# Keep observations and relative times only. Paths, support limbs and
# colliders must be checked against the forest currently loaded.
func save_alarm() -> Dictionary:
	if _memory <= 0.:
		return {}
	var remaining := 0.
	if state == WATCH:
		remaining = _resume_run if _resume_run > 0. else _escape_time() + maxf(_wait, 0.)
	elif state == FLEE:
		remaining = maxf(0., _wait)
	return {
		"threat": _threat, "pressure": _pressure, "memory": _memory,
		"since": _age - _last_notice, "run": remaining, "range": _shelter_range,
		"age": _age, "hazards": _hazards.duplicate()
	}


func restore_alarm(data: Dictionary, elapsed := 0.) -> void:
	if data.is_empty() or elapsed >= data.memory:
		return
	mind.cancel()
	_threat = data.threat
	_pressure = data.pressure
	_memory = data.memory - elapsed
	_last_notice = _age - data.since - elapsed
	_escalated = _last_notice
	for point: Vector4 in data.hazards:
		point.w += _age - data.age - elapsed
		_hazards.append(point)
	_shelter_range = data.range if data.run <= 0. else position.distance_to(_threat)
	_target = position
	alarm = 1.
	if data.run - elapsed > 0.12:
		_resume_run = data.run - elapsed
		state = WATCH
		_wait = 0.08
	elif _memory > H.RECHECK[kind] + 1.2:
		state = SHELTER
		_wait = _memory - H.RECHECK[kind] - 1.2
	else:
		state = RECHECK
		_wait = maxf(0.1, _memory - 1.2)


# A sleeping rig has no physics ticks. Discount its alarm by the time
# away, without applying a giant movement step on the first frame back.
func resume_after(seconds: float):
	if seconds <= 0.:
		return
	if _encounter_left > 0.:
		_animate_escape(seconds, 0.)
	accumulated = 0.
	mind.age_patches(self, seconds)
	awareness.clear()
	if young:
		grow()
	if _memory <= 0.:
		return
	if _arc > 0. or (_hop and _hop.phase >= 0.):
		# Finish the checked landing before settling.
		_memory = maxf(0., _memory - seconds)
		_wait = maxf(0., _wait - seconds)
		_last_notice -= seconds
		return
	var previous := save_alarm()
	_hazards.clear()
	_hop = null
	nav.invalidate()
	if seconds < _memory:
		restore_alarm(previous, seconds)
	else:
		_memory = 0.
		_pressure = 0.
		_threat = Vector3.ZERO
		state = REST
		_rest()


func hear(at: Vector3, volume: float):
	var reach: float = volume * H.HEAR[kind] * temper
	var d := position.distance_to(at)
	if d > reach:
		return
	if _occluded(_ear(), at + Vector3.UP * 0.18):
		reach *= 0.41
	if d < reach:
		# A footfall gives a rough direction, not the live position.
		_heard_visitor = _age
		var distance := d / reach
		var scatter := lerpf(.065, .29, distance * distance)
		var error := Vector3(_rng.randf_range(-scatter, scatter), 0, _rng.randf_range(-scatter, scatter)) * d
		# Even a loud sprint near the limit of hearing is only a cue.
		var strong := d < .88 or distance < lerpf(.55, .9, smoothstep(.2, 1.9, volume))
		awareness.cue(self, at + error, awareness.STEP, strong, volume > .38)


func _warn_group():
	if H.WARN_RANGE[kind] <= 0 or _age - _last_warned < 2.5:
		return
	_last_warned = _age
	for other in group:
		if other == self or other.state in [WATCH, FLEE] or other._warning_in >= 0.:
			continue
		var d := position.distance_to(other.position)
		if d > H.WARN_RANGE[kind]:
			continue
		# A companion can infer a sector, not the original source position.
		var away := position.direction_to(_threat).rotated(Vector3.UP, _rng.randf_range(-0.39, 0.39))
		other._warning = position + away * minf(2.1, position.distance_to(_threat))
		other._warning_in = 0.12 + 0.061 * d + _rng.randf_range(0.02, 0.34)


func _notice(where: Vector3, indirect := false, moving := false):
	if indirect and _age - _last_notice < 0.9:
		_warning_in = -1.
		return
	awareness.clear()
	mind.cancel()
	if state != FLEE and nav.pending:
		nav.invalidate()
	if party and party.council:
		party.council.remember(self, where)
	var d := position.distance_to(where)
	var closing := state in [SHELTER, RECHECK, RETURNING] and d < _shelter_range * 0.78
	# A single glance should not turn into repeated pursuit at the sensor
	# sample rate. New contact after a gap or sustained pursuit matters.
	if _memory > 0. and not indirect and (
		_age - _last_notice > 0.95 or closing
		or (moving and state == FLEE and _age - _escalated > 1.2)
	):
		_escalated = _age
		_pressure = minf(1., _pressure + 0.46)
	if _age - _last_notice > 0.95 or _hazards.is_empty() or _age - _hazards[-1].w > 1.5:
		_hazards.append(Vector4(where.x, where.y, where.z, _age))
		if _hazards.size() > 4:
			_hazards.pop_front()
	else:
		# Refresh the most recent area, never query the unseen player.
		_hazards[-1] = Vector4(where.x, where.y, where.z, _hazards[-1].w)
	if state not in [WATCH, FLEE, SHELTER, RECHECK, RETURNING]:
		_escalated = _age
	_last_notice = _age
	_warning_in = -1.
	_memory = _quiet_time() + H.RECHECK[kind] + 1.2
	_threat = where
	if state in [SHELTER, RECHECK]:
		# Watch a distant visitor. An advancing pursuer flushes the
		# animal much earlier than a quiet observer at the same distance.
		var flush: float = H.SIGHT[kind] * (1.32 + 0.42 * _pressure if moving else 0.54)
		if _encounter_left <= 0. and not closing and d > maxf(0.84, flush):
			state = SHELTER
			_wait = _quiet_time()
			return
	_memory += _escape_time()
	if state == WATCH:
		# A fresh cue supersedes an interrupted escape from an older visit.
		_resume_run = 0.
		return
	if (_hop and _hop.phase >= 0.) or _arc > 0.0:
		# Never redirect a committed jump or flight in midair.
		if state != FLEE:
			state = FLEE
			_start_run()
		if _hop:
			_target = _hop.end
	if state == FLEE:
		if moving or d < H.SIGHT[kind] * 0.62:
			var extra := maxf(_encounter_left, _escape_time() * 0.77)
			_wait = maxf(_wait, extra)
			_budget = maxf(_budget, _retreat + H.BURST[kind] * extra * 0.81 * natural_size)
		if _arc > 0. or (_hop and _hop.phase >= 0.):
			return
		# A pursuer closing from another side can change the next leg of
		# the escape, without repeating the initial orienting animation.
		var line := position.direction_to(_target)
		var ahead := line.dot(position.direction_to(where))
		if not branches and ahead > 0.08 and (_turn_after <= 0. or ahead > 0.78):
			_covered = false
			_target = position
			_hop = null
			_turn_after = 0.36
		return
	var surprised := state in [SHELTER, RECHECK, RETURNING]
	_hop = null
	state = WATCH
	_wait = H.DELAY[kind] / temper * (0.44 if surprised else 1.) + _rng.randf_range(0, 0.085)
	speed = 0.0
	if not indirect:
		_warn_group()


func _sense(eye: Vector3, movement: float, light: float, traces: Array[Vector4], feet := Vector3.INF):
	var ear := _ear()
	var d := ear.distance_to(eye)
	var facing := (-basis.z).dot(ear.direction_to(eye))
	if state in [FLEE, SHELTER, RECHECK, RETURNING]:
		facing = maxf(facing, -0.28)
	var sight: float = H.SIGHT[kind] * temper * (0.54 + 0.48 * clampf(light, 0, 1))
	if H.PERIOD[kind] == H.NIGHT:
		sight = H.SIGHT[kind] * temper * (1.0 - 0.16 * light)
	if state == REST and (_age < mind.needs.wary_until or (party and party.lookout(self))):
		sight *= 1.25
		facing = maxf(facing, -0.05)
	# A wary animal picks up a moving pursuer sooner than a relaxed one.
	var motion := smoothstep(0.1, 2.0, movement)
	if _memory > 0.:
		sight *= 1. + motion * (0.83 + 0.63 * _pressure)
	sight *= (0.52 + motion * 0.61) * (0.57 + 0.43 * smoothstep(-0.85, 0.12, facing))
	# Look at body height as well as the head so tiny mammals can see close movement.
	var lower := eye - Vector3.UP * .84
	if feet.is_finite() and d <= sight + 1.:
		var height := maxf(.05, eye.y - feet.y)
		lower = eye - Vector3.UP * height * .51
		var low := 1. - smoothstep(1.12, 1.59, height)
		# A low silhouette is hardest to see from behind. Once alarmed,
		# the animal looks back more often. At arm’s length it still sees.
		sight *= 1. - low * lerpf(.69, .21, smoothstep(-.6, .6, facing))
		if d <= sight + 1. and d > 1.:
			sight *= 1. - forest.flora.concealment(feet, height, ear)
		sight = maxf(sight, 1.08)
	if (
		(ear.distance_to(lower) < maxf(sight, 0.88) or d < sight)
		and (not _occluded(ear, lower) or not _occluded(ear, eye))
	):
		# Movement makes a visitor easier to see, but a faster retreat
		# should not by itself turn a distant sighting into a close one.
		var near := minf(sight * .46, H.SIGHT[kind] * temper * .31)
		var close := minf(d, ear.distance_to(lower)) < maxf(.95, near)
		_seen_visitor = _age
		awareness.cue(self, eye, awareness.SIGHT, close or movement > 3., movement > .65)
		return
	if H.SCENT[kind] <= 0 or (_memory > H.RECOVER[kind] and state in [FLEE, WATCH]):
		return
	for trace in traces:
		var source := Vector3(trace.x, trace.y, trace.z)
		var reach: float = H.SCENT[kind] * trace.w * .42 * temper
		var distance := position.distance_to(source)
		if distance < reach:
			awareness.cue(self, source, awareness.SCENT, distance < reach * .46)
			return


func _heading(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


# Probe the same rooted plants and sizes used by the leaf contact system.
# A low rosette hides a mouse, while a hog needs a much taller screen.
func _cover(p: Vector3) -> float:
	var head: Vector3 = p + Vector3.UP * H.HEIGHT[kind] * size
	if _occluded(head, _threat + Vector3.UP * 0.12):
		return 1.0
	return forest.flora.cover_at(p, head.y)


func _step_clear(at: Vector3, from: Vector3, length: float, probe_toe := false) -> bool:
	if not _acceptable(at) or absf(at.y - from.y) > length * 0.56 + 0.003:
		return false
	# A low narrow root can slip underneath the chest sphere.
	var toe := Vector3.UP * clampf(H.HEIGHT[kind] * size * 0.10, 0.005, 0.042)
	# Path searches often test obstructed edges. On an ordinary stride the
	# body usually clears the route and can reject a companion without a ray.
	if probe_toe:
		return not _occluded(from + toe, at + toe) and not _blocked(at, from)
	return not _blocked(at, from) and not _occluded(from + toe, at + toe)


# Prefer familiar habitat, but the cost is bounded and the refuge can
# shift the foraging range. There is no perimeter around an animal's home.
func _habitat_bias(p: Vector3, radius: float) -> float:
	var bias := -1.4 * smoothstep(radius * 0.35, radius * 2.5, p.distance_to(home))
	var distance := position.distance_to(home)
	# When displaced far away, reward progress towards familiar habitat,
	# without forcing a return through danger or ignoring better food.
	var pull := smoothstep(radius, radius * 2., distance)
	return bias + pull * position.direction_to(p).dot(position.direction_to(home)) * 0.64


func _avoidance(p: Vector3) -> float:
	var risk: float = party.council.risk(self, p) if party and party.council else 0.
	var radius: float = maxf(1.6, H.SIGHT[kind] * 0.92)
	for point in _hazards:
		var age := _age - point.w
		var distance := p.distance_to(Vector3(point.x, point.y, point.z))
		var fade := 1. - smoothstep(0., H.RECOVER[kind] * 4.4 + 7., age)
		risk = maxf(risk, fade * (1. - smoothstep(radius * 0.19, radius, distance)))
	return risk


func _suitability(p: Vector3, direction: Vector3) -> float:
	if swimmer:
		return swimmer.supply(self, p)
	if branches:
		return Diet.canopy_food(forest, kind, p, branches.support.kind)
	return Diet.food_at(forest, kind, _muzzle(p, direction))


func _muzzle(p: Vector3, direction: Vector3) -> Vector3:
	return _floor(p + Vector3(direction.x, 0., direction.z).normalized() * _reach())


func _reach() -> float:
	# Ground animals eat at the end of their muzzle, not under their feet.
	var reach: float = H.WIDTH[kind] * size * 2.1
	match kind:
		H.OKAPI:
			reach = 1.32 * size
		H.BONGO, H.BUFFALO:
			reach = 1.01 * size
		H.ELEPHANT:
			reach = 2.53 * size
		H.SITATUNGA:
			reach = 0.83 * size
		H.YELLOW_BACK, H.DUIKER, H.HOG, H.GIANT_HOG, H.PANGOLIN, H.BLACK_FRONT, H.BAY:
			reach *= 1.26
		H.BLUE_DUIKER, H.CHEVROTAIN, H.CIVET, H.GENET, H.MONGOOSE, H.GOLDEN_CAT, H.LEOPARD, H.CUSIMANSE:
			reach *= 1.52
	if kind in [H.HERON, H.WATER_RAT]:
		reach *= 0.27
	elif kind in H.SNAKES:
		# Curling shortens the straight-line reach of a long body.
		reach = [.39, .3, .24, 1.02, .54, .51][H.SNAKES.find(kind)] * size
	elif kind in [H.GOLIATH, H.PURPLE, H.SADDLE, H.DARTER]:
		reach = H.HEIGHT[kind] * .58 * size
	elif kind == H.MONITOR:
		reach = .46 * size
	return reach


func _food(p: Vector3) -> float:
	var direction := position.direction_to(p)
	var radius: float = 2.6 + H.PACE[kind] * 12.
	var score := _habitat_bias(p, radius) + direction.dot(_last_heading) * 0.25
	score += _suitability(p, direction) * (1.45 + 2.35 * _hunger)
	score -= 4. * _avoidance(p)
	if kind in H.BANK and forest.has_method("river_x") and forest.has_method("half_width"):
		var shore: float = absf(absf(p.x - forest.river_x(p.z)) - forest.half_width(p.z))
		var current: float = absf(
			absf(position.x - forest.river_x(position.z)) - forest.half_width(position.z)
		)
		var pull := 2. if kind in [H.WATER_RAT, H.HERON] else 0.55
		score += clampf((current - shore) * pull, -0.8, 0.8)
	# Avoid searching the same patch just after taking a mouthful.
	for previous in _bites:
		score -= 0.68 * (1. - smoothstep(0., H.PACE[kind] * 2.4, p.distance_to(previous)))
	if (
		kind in H.SMALL
		or kind in [H.OKAPI, H.DUIKER, H.BONGO, H.PEAFOWL, H.BLUE_DUIKER, H.CIVET, H.GENET, H.GOLDEN_CAT]
	):
		score += forest.flora.cover_at(p, p.y + minf(0.94, H.HEIGHT[kind] * size)) * 0.52
	if mind.goal.is_finite():
		var progress := (
			(position.distance_to(mind.goal) - p.distance_to(mind.goal))
			/ maxf(0.14, p.distance_to(position))
		)
		score += progress * (0.76 if mind.purpose == Mind.EXPLORE else 4.7)
	if mind.purpose == Mind.EXPLORE:
		score -= mind.backtrack_cost(self, p)
	if party:
		score += party.fit(self, p)
	elif leader:
		var ideal := _spacing()
		score -= 0.83 * absf(leader.position.distance_to(p) - ideal)
	return score


func _spacing() -> float:
	if party:
		return party.spacing
	match kind:
		H.GUINEAFOWL:
			return 0.88
		H.GIANT_HOG:
			return 2.1
		H.ELEPHANT:
			return 4.3
	return 1.42


# Score a fan of short, physically traversable paths. Favour lateral moves
# around roots over stopping at the first obstacle or charging the threat.
func _choose(flee: bool):
	var destination := home
	if state == RETURNING and not _wayback.is_empty():
		destination = _wayback[-1]
	elif not flee and state == FORAGE:
		mind.plan(self)
		destination = mind.goal
	var dir := position - _threat if flee else destination - position
	dir.y = 0
	var distance: float
	if flee:
		distance = minf(maxf(0.4, _budget - _retreat), 1.1 + 0.68 * H.BURST[kind])
	elif state == RETURNING:
		distance = minf(dir.length(), H.RETURN_PACE[kind] * _rng.randf_range(2.8, 4.6))
	else:
		var scale_pace := mind.pursuit_speed(self) if mind.purpose == Mind.STALK else 1.
		distance = mind.travel(self, H.PACE[kind] * _wait * scale_pace)
		# Waders take shorter feeding steps and follow the shoreline.
		if kind in [H.WATER_RAT, H.HERON] and mind.purpose != Mind.APPROACH:
			distance = minf(0.49, distance)
			var side := signf(position.x - forest.river_x(position.z))
			var z := position.z + distance * (1 if dir.z >= 0. else -1)
			var x: float = forest.river_x(z) + side * forest.half_width(z)
			dir = Vector3(x - position.x, 0., z - position.z)
	if dir.is_zero_approx():
		dir = -basis.z
	var best := -INF
	_target = position
	_hop = null
	_covered = false
	var purposeful := not flee and (state == RETURNING or mind.purpose != Mind.EXPLORE)
	var goal := _threat if flee else destination
	if purposeful or flee:
		var waypoint := nav.follow(self, goal, distance)
		if waypoint.is_finite():
			_target = waypoint
			_last_heading = position.direction_to(_target)
			return
	else:
		nav.invalidate()
	var flip := -1.0 if _rng.randf() < 0.5 else 1.0
	var danger := position.distance_to(_threat)
	var facing := dir.normalized()
	var steps := maxi(1, ceili(distance / clampf(H.WIDTH[kind] * 1.6, 0.12, 0.28)))
	var step := distance / steps
	for turn in [0.0, 0.54, -0.54, 1.08, -1.08, 1.55, -1.55, 1.94, -1.94, PI]:
		if flee and absf(turn) > 1.6 and best > 0.:
			break
		var line := facing.rotated(Vector3.UP, turn * flip)
		var last := position
		var candidate: Crossing
		for i in steps:
			if candidate and (i + 1) * step <= (last - position).dot(line) + 0.002:
				continue
			var ground := _floor(position + line * (i + 1) * step)
			if flee and ground.distance_to(_threat) < danger - minf(0.16, danger * 0.09):
				break
			if not _step_clear(ground, last, step):
				if candidate or not _acceptable(ground):
					break
				candidate = Crossing.find(self, last, line, step)
				if not candidate:
					break
				last = candidate.end
			else:
				last = ground
		var travel := position.distance_to(last)
		if turn == 0. and purposeful and not candidate:
			# Look past the next stopping point so a short feeding step
			# does not lead needlessly into the mouth of a dead end.
			var ahead := minf(dir.length(), distance + clampf(3. * H.WIDTH[kind] * size, 0.9, 1.8))
			if state == FORAGE and mind.purpose == Mind.APPROACH:
				ahead = minf(ahead, dir.length() - _reach())
			var closed := travel < distance * 0.94
			if not closed and ahead > distance + 0.06:
				closed = nav.blocked(self, _floor(position + line * ahead), last)
			if closed:
				var waypoint := nav.bypass(self, destination, distance)
				if waypoint.is_finite():
					_target = waypoint
					_last_heading = position.direction_to(_target)
					return
		if travel < 0.04:
			continue
		var score := travel * (1.0 - absf(turn) * 0.24)
		var cover := 0.
		if flee:
			var gain := last.distance_to(_threat) - danger
			cover = _cover(last)
			score = gain * 0.72 + travel * 0.36 + cover * minf(travel, distance) * 0.91
			# Escape in the direction of momentum when cover is comparable.
			score += travel * 0.18 * cos(turn) * (1. - 0.75 * _pressure)
			# Carry speed across an opening. A lateral break earns its
			# extra turn only when the destination screens the animal.
			if _pressure > 0. and _retreat > H.WIDTH[kind] * 3.:
				var screening := cover * (0.75 + 0.53 * absf(sin(turn)))
				score += _pressure * travel * (0.31 * line.dot(-basis.z) + screening)
			match kind:
				H.PORCUPINE, H.MOUSE, H.BLUE_DUIKER, H.CIVET, H.GENET, H.PANGOLIN:
					score += cover * travel * 0.39
				H.OKAPI, H.BONGO, H.ELEPHANT, H.GIANT_HOG:
					var slope := absf(last.y - position.y) / travel
					score -= smoothstep(0.21, 0.52, slope) * travel * 0.36
				H.CHEVROTAIN, H.SITATUNGA, H.MONGOOSE, H.BLACK_FRONT, H.CANE_RAT:
					# Seek the water's edge without entering swimming depth.
					if forest.has_method("river_x") and forest.has_method("half_width"):
						var bank: float = absf(last.x - forest.river_x(last.z)) - forest.half_width(last.z)
						score += (1. - smoothstep(0.35, 2.6, absf(bank))) * travel * 0.48
				H.GOLDEN_CAT, H.LEOPARD:
					score += (cover + absf(sin(turn)) * _pressure) * travel * 0.26
			if kind in H.FROGS or kind in [H.MONITOR, H.WATER_SNAKE]:
				score += (1. - smoothstep(.04, .6, absf(last.y))) * travel * .68
			elif kind in H.SNAKES:
				score += cover * travel * .55
			if forest.path_distance(last.x, last.z) < 1.36:
				score -= travel * 0.15
			if party:
				score += party.escape_fit(self, last, travel)
			elif leader and leader.state in [FLEE, SHELTER]:
				score -= .63 * absf(last.distance_to(leader._target) - _spacing())
		elif state == RETURNING:
			score = position.distance_to(destination) - last.distance_to(destination)
		else:
			score += distance * (_food(last) + _rng.randf_range(-0.15, 0.15))
		if candidate:
			# Detour when a leap would take most of the animal's reserve.
			var effort: float = candidate.height / (Crossing.RISE[kind] * natural_size)
			score -= effort * travel * (0.19 if flee else 0.43)
		if score > best:
			best = score
			_hop = candidate
			_target = last
			_covered = cover > 0.5
		if (flee and best > distance * 1.67) or (state == RETURNING and best > distance * 0.90):
			break
		if state == FORAGE and absf(turn) >= 1.55 and best > distance * 2.4:
			break
	if flee and not _hop and position.distance_to(_target) < minf(0.84, distance * 0.24):
		# All safe forward headings end almost immediately. A short
		# retreat out of a pocket can open up another escape route.
		var exit_point := nav.bypass(self, position + dir.normalized() * distance, distance, true)
		if exit_point.is_finite():
			_target = exit_point
			_covered = false
	if state == FORAGE:
		_last_heading = position.direction_to(_target)


func _swoop(start: Vector3, end: Vector3, t: float) -> Vector3:
	var at := start.lerp(end, t)
	var arch := 0.18 if kind == H.OWL else (0.24 if kind == H.HERON else 0.33)
	if kind == H.ANOMALURE:
		arch = .06
	elif kind in [H.OWEN, H.POTTO, H.TREE_PANGOLIN]:
		arch = .026
	at.y += sin(PI * t) * minf(2.35, start.distance_to(end) * arch)
	return at


func _clear_flight(end: Vector3) -> bool:
	var start := position
	var n := maxi(4, ceili(position.distance_to(end) / 0.55))
	var clearance: float = H.HEIGHT[kind] * size * 0.56
	var spread := 0.62 if kind == H.OWL else (0.46 if kind in [H.HERON, H.TURACO] else 0.39)
	if kind == H.BLACK_CASQUE:
		spread = 0.68
	var wing := position.direction_to(end).cross(Vector3.UP).normalized() * spread * size
	if kind in [H.CROWNED, H.FISH_EAGLE, H.SADDLE, H.GOLIATH]:
		wing *= 2.1
	elif kind in H.CLIMBERS:
		wing *= clampf(H.WIDTH[kind] * 3., .06, .41)
	var path := PackedVector3Array([position])
	var previous_wing := Vector3.ZERO
	var offset := Vector3.UP * clearance
	for i in n:
		var t := (i + 1.) / n
		var next := _swoop(position, end, t)
		# Fold on landing and open after lifting off, as in the rig.
		var spread_now := wing * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.88, 1.0, t))
		if next.y + 0.04 < forest.height_at(next.x, next.z) or nav.blocked(self, next, start):
			return false
		# Check the chest and both wings against solid trunks and boulders.
		for side in [-1., -0.5, 0.5, 1.]:
			if _occluded(start + offset + previous_wing * side, next + offset + spread_now * side):
				return false
		path.append(next)
		start = next
		previous_wing = spread_now
	return nav.clears_wood(self, path, wing.length())


func _bank_escape() -> bool:
	# Take a rising arc across low vegetation or water. Require a dry or
	# shallow landing and a clear approach through the actual trees.
	var away := position - _threat
	away.y = 0
	if away.is_zero_approx():
		away = -basis.z
	var reach := minf(_budget - _retreat, 34. + 7. * _pressure)
	if kind == H.HERON or (
		kind in [H.SADDLE, H.GOLIATH, H.PURPLE, H.DARTER]
		and absf(position.x - forest.river_x(position.z)) < forest.half_width(position.z) + 6.
	):
		# Try both banks in the escape direction first. A small displacement
		# downstream can clear an overhanging root that blocks a direct arc.
		var side := signf(position.x - forest.river_x(position.z))
		var downstream := 1. if away.z > 0. else -1.
		for offset in [0.82, 0.48, 0., -0.43, -0.78, 0.24, -0.22]:
			var z: float = position.z + offset * reach * downstream
			for sign_x in [side, -side]:
				var edge: float = forest.river_x(z) + forest.half_width(z) * sign_x
				var shore := _waterline(Vector3(edge, 0., z))
				if not shore.is_finite() or shore.distance_to(position) < 2.:
					continue
				if shore.distance_to(position) > reach * 1.15:
					continue
				if shore.distance_to(_threat) < position.distance_to(_threat) + 1.:
					continue
				if position.direction_to(shore).dot(away.normalized()) < -0.32:
					continue
				if _clear_flight(shore):
					_target = shore
					_departure = position
					_arc = 0.001
					return true
		if kind == H.HERON:
			return false
	for angle in [0., 0.55, -0.55, 1.13, -1.13, 1.54, -1.54]:
		var line := away.normalized().rotated(Vector3.UP, angle)
		for fraction in [1., 0.68, 0.43, 0.24]:
			var end := _floor(position + line * reach * fraction)
			if not _acceptable(end) or _blocked(end) or not _clear_flight(end):
				continue
			_target = end
			_departure = position
			_arc = 0.001
			return true
	return false


func _start_run():
	_retreat = 0.
	_attempts = 0
	_wait = _resume_run if _resume_run > 0. else _escape_time()
	_resume_run = 0.
	_budget = H.BURST[kind] * _wait * 0.83 * natural_size
	_memory = _wait + _quiet_time() + H.RECHECK[kind] + 1.2


func _depart(flee: bool):
	state = FLEE if flee else FORAGE
	_pause = 0.
	if flee:
		_start_run()
	else:
		_wait = _rng.randf_range(0.8, 2.7)
	if branches:
		if not branches.choose(self, flee):
			_rest()
		return
	if flee:
		if kind in H.WADERS and _bank_escape():
			_remember_turn()
			return
		_escape_leg()
	else:
		_choose(false)


func _remember_turn():
	if _wayback.is_empty() or _wayback[-1].distance_to(position) > 0.24:
		_wayback.append(position)
		if _wayback.size() > 18:
			_wayback.remove_at(0)


func _escape_leg():
	_remember_turn()
	_choose(true)
	if _target == position and not nav.pending:
		_rest()


func _rest():
	var foraging := state == FORAGE
	_hop = null
	speed = 0.0
	if state == FLEE:
		state = SHELTER
		_wait = _quiet_time()
		_shelter_range = position.distance_to(_threat)
		_memory = _wait + H.RECHECK[kind] + 1.2
	else:
		if state == RETURNING:
			_memory = 0.
			_pressure = 0.
			_threat = Vector3.ZERO
		state = REST
		_supply = _suitability(position, -basis.z)
		_wayback.clear()
		_wait = _rng.randf_range(1.65, 5.6) * (0.69 + 0.84 * _supply)
		if kind in H.CANOPY:
			_wait *= 4.2 if kind == H.OWL else (1.65 if kind == H.TURACO else 2.9)
		elif kind in [H.HERON, H.OKAPI, H.BUFFALO, H.PANGOLIN, H.ELEPHANT]:
			_wait *= 1.5
		elif kind in [H.GOLDEN_CAT, H.GENET, H.LEOPARD]:
			_wait *= 1.9 if _supply > 0.37 else 0.84
		if foraging:
			mind.arrived(self)


func _return_leg():
	if branches or _pressure >= 0.37:
		_rest()
		return
	while not _wayback.is_empty() and _wayback[-1].distance_to(position) < 0.22:
		_wayback.remove_at(_wayback.size() - 1)
	# Resume in safety if backtracking would lead past the disturbance.
	var next := home if _wayback.is_empty() else _wayback[-1]
	if _avoidance(next) > 0.34 or _avoidance(position.lerp(next, 0.5)) > 0.36:
		_rest()
		return
	# Reuse each previously cleared arc when an ibis has crossed open
	# water, even when a second disturbance interrupted its first escape.
	if kind in H.WADERS and not _wayback.is_empty():
		var roost := _wayback[-1]
		if position.distance_to(roost) > 2. and _clear_flight(roost) and not _blocked(roost):
			_target = roost
			_departure = position
			_arc = 0.001
			return
	if _wayback.is_empty() and home.distance_to(position) < 0.62:
		_rest()
		return
	_choose(false)
	if position.distance_to(_target) < 0.05:
		_attempts += 1
		_pause = _rng.randf_range(0.32, 0.66)
	else:
		_attempts = 0
	if _attempts >= 3:
		_rest()


func _arrived():
	if state == FLEE and _wait > 0. and _retreat < _budget - 0.05:
		var trust: float = lerpf(H.ESCAPE[kind], 0.96, _pressure)
		var screened := _covered and _age - _last_notice > 1.15 and _retreat >= trust * _budget
		if branches:
			# Finish each checked landing before committing to another.
			# Squirrels can make several short bounds on a single tree.
			var limit := 3 if kind in H.CLIMBERS else 1
			if _attempts < limit and _retreat < trust * _budget and _wait > 0.45:
				_attempts += 1
				speed = 0.
				if branches.choose(self, true):
					return
		elif not screened:
			# Approach a guide already in cover without running past it.
			if leader and leader.state == SHELTER and _retreat > trust * _budget and _age - _last_notice > 1.15:
				if position.distance_to(leader.position) < _spacing() * 1.7:
					_rest()
					return
			_escape_leg()
			return
	if state == RETURNING and not branches:
		_pause = _rng.randf_range(0.31, 0.85)
		speed = 0.
		_return_leg()
	else:
		_rest()


func _leap(dt: float):
	var last := position
	_hop.phase = clampf(maxf(0., _hop.phase) + dt / _hop.duration, 0., 1.)
	position = _hop.point(_hop.phase)
	speed = _hop.start.distance_to(_hop.end) / _hop.duration
	if state == FLEE:
		_retreat += Vector2(position.x - last.x, position.z - last.z).length()
	if _hop.phase >= 1.:
		_hop = null
		_compression = 1.


func _travel(delta: float):
	# A nearby threat preempts a slow detour immediately. Otherwise
	# wait for the checked route, retaining the ordinary fallback heading.
	if nav.pending:
		speed = 0.
		return
	if _hop and _hop.phase >= 0.:
		_leap(delta)
		return
	var dir := _target - position
	if dir.length() < 0.006 and _arc <= 0.0:
		_arrived()
		return
	var heading := _heading(dir)
	rotation.y = rotate_toward(rotation.y, heading, H.TURN[kind] * delta)
	if absf(angle_difference(rotation.y, heading)) > 0.42:
		speed = 0.0
		return
	var pace: float = H.BURST[kind] if state == FLEE or _arc > 0.0 else H.PACE[kind]
	var acceleration: float = H.ACCEL[kind]
	if state == FLEE and not branches and _arc <= 0.:
		# A threatened group breaks away faster than a startled forager.
		if _encounter_left > 0. or _pressure >= .85:
			pace *= 1.16
			acceleration *= 1.25
		var duration: float = H.ENDURANCE[kind]
		var sprint := minf(_age - _last_notice, _retreat / (pace * natural_size))
		pace *= 1. - 0.23 * smoothstep(duration, 1.55 * duration, sprint)
	elif state == RETURNING and _arc <= 0.:
		pace = H.RETURN_PACE[kind]
	elif state == FORAGE and not branches:
		if mind.purpose == Mind.REJOIN:
			pace *= 1.9
		elif mind.purpose == Mind.STALK:
			pace *= mind.pursuit_speed(self)
	if _limp > 0. and _encounter_left <= 0. and _arc <= 0. and not _hop:
		pace *= 1. - .10 * _limp - .17 * _short_step()
	speed = move_toward(speed, pace * natural_size, delta * acceleration)
	var before := position
	if _arc > 0.0:
		var span := maxf(_departure.distance_to(_target), 0.01)
		# The checked flight is curved. Match distance along that curve
		# to the speed budget, including ascent and the dive to the perch.
		var start := 0. if position == _departure else _arc
		var step := delta * speed
		_arc = minf(1., start + step / span)
		var next := _swoop(_departure, _target, _arc)
		for i in 2:
			var moved := before.distance_to(next)
			if (moved <= step and _arc >= 1.) or absf(moved - step) < 0.00001:
				break
			_arc = minf(1., start + (_arc - start) * step / maxf(0.00001, moved))
			next = _swoop(_departure, _target, _arc)
		position = next
		_flight = smoothstep(0.0, 0.12, _arc) * (1.0 - smoothstep(0.88, 1.0, _arc))
		if state == FLEE:
			_retreat += before.distance_to(position)
		if _arc >= 1.0:
			_arc = 0
			if state == FLEE and branches:
				_arrived()
			elif state == RETURNING:
				_arrived()
			else:
				_rest()
	elif branches:
		var step := position.move_toward(_target, delta * speed)
		if _blocked(step, position):
			_rest()
			return
		position = step
		if state == FLEE:
			_retreat += before.distance_to(position)
	else:
		# Even infrequent distant ticks must not skip a thin root.
		var remaining := delta * speed
		while remaining > 0.0001:
			var step := minf(remaining, 0.10)
			if _hop:
				var until := position.distance_to(_hop.start)
				_compression = 1. - smoothstep(0., maxf(H.WIDTH[kind], speed * 0.12), until)
				if until <= step + 0.002:
					if state == FLEE:
						_retreat += before.distance_to(_hop.start)
					position = _hop.start
					_leap(maxf(0., remaining - until) / maxf(speed, 0.01))
					return
			var next := _floor(position.move_toward(_target, step))
			if not _step_clear(next, position, step):
				# A companion or newly streamed collider has closed the route.
				nav.invalidate()
				_covered = false
				_arrived()
				return
			# Any remaining substeps at the same destination would repeat
			# this exact validated overlap in the same physics frame.
			if next == position and next == _target:
				break
			position = next
			remaining -= step
		if state == FLEE:
			_retreat += position.distance_to(before)
			if _wait <= 0.0 or _retreat >= _budget:
				_rest()
	# Let strides open out with speed. A gallop covers much more ground
	# per cycle than a foraging walk, even at the same animation cadence.
	var stride: float = H.STRIDE[kind] * size
	if speed > H.PACE[kind] * natural_size:
		var running := smoothstep(H.PACE[kind], H.BURST[kind], speed / natural_size)
		stride *= lerpf(1., H.EXTENSION[kind], running)
	_phase += position.distance_to(before) * TAU / stride


func _look_back(delta: float, wide: bool):
	var center := _heading(_threat - position)
	var arc := (0.94 if wide else 0.21) * sin(_age * TAU / H.RECHECK[kind])
	rotation.y = rotate_toward(rotation.y, center + arc, H.TURN[kind] * delta * 0.49)


# Ease out of a stride instead of snapping raised legs to the rest pose.
# Even an animal turning on the spot has to lift and replant its feet.
func _balance(delta: float, turn: float, rise: float) -> float:
	var dt := maxf(.001, delta)
	var effort := clampf(turn / (dt * H.TURN[kind]), -1., 1.)
	rig.steer = lerpf(rig.steer, effort, 1. - exp(-11. * dt))
	rig.climb = clampf(rise / maxf(.001, dt * speed), -1., 1.) if _flight > 0. else 0.
	var target := .72 * clampf(speed / H.BURST[kind], 0., 1.)
	target += .28 * smoothstep(0., .63 * H.PACE[kind] * natural_size, speed)
	if speed == 0. and not branches and not swimmer and not _hop:
		_phase += 2.15 * absf(turn)
		target = .19 * absf(effort)
	_gait = move_toward(_gait, target, dt * (9. if target > _gait else 6.))
	return _gait


func tick(delta: float, eye: Vector3, movement: float, light: float, traces: Array[Vector4], feet := Vector3.INF):
	if dead:
		return
	var entry_yaw := rotation.y
	var entry_height := position.y
	_age += delta
	if _limp > 0.:
		_limp = life.limp_at(Life.now(forest))
		if _limp <= 0.:
			rig.rotation = Vector3.ZERO
	if young and _age >= _next_growth:
		_next_growth = _age + 1.
		grow()
	_compression = maxf(0., _compression - delta / 0.12)
	_wait -= delta
	_scan -= delta
	_turn_after -= delta
	_pause -= delta
	_memory = maxf(0., _memory - delta)
	mind.update(self, delta)
	if _memory <= 0. and state in [REST, FORAGE, RETURNING]:
		_threat = Vector3.ZERO
		_pressure = 0.
	if _warning_in >= 0.:
		_warning_in -= delta
		if _warning_in <= 0.:
			_notice(_warning, true)
	if _scan <= 0.0:
		_scan = 0.125
		_sense(eye, movement, light, traces, feet)
		if state in [REST, FORAGE]:
			mind.observe(self)
		elif awareness.pursuer:
			awareness.check_chase(self)
	var listening := awareness.pausing(self)
	if defence:
		defence.move(self, delta)
	elif listening:
		# Turn toward uncertain evidence without discarding a checked route.
		speed = 0.
		_wait += delta
		rotation.y = rotate_toward(rotation.y, _heading(awareness.point - position), H.TURN[kind] * delta * .54)
	elif swimmer:
		swimmer.advance(self, delta)
	elif state in [FORAGE, FLEE, RETURNING]:
		if state == RETURNING and _settling:
			if _memory > 0.:
				_look_back(delta, false)
			if _wait <= 0:
				_rest()
		elif state == RETURNING and _wait <= 0. and _arc <= 0. and not branches and not _hop:
			_rest()
		elif state == RETURNING and _pause > 0.:
			if _memory > 0.:
				_look_back(delta, false)
		else:
			_travel(delta)
	elif state == WATCH:
		rotation.y = rotate_toward(rotation.y, _heading(_threat - position), H.TURN[kind] * delta)
		if _wait <= 0:
			_depart(true)
	elif state == SHELTER:
		_look_back(delta, false)
		if _wait <= 0.:
			state = RECHECK
			_wait = H.RECHECK[kind]
	elif state == RECHECK:
		_look_back(delta, true)
		if _wait <= 0.:
			state = RETURNING
			_wait = 9. + 2.5 * position.distance_to(home) / H.RETURN_PACE[kind]
			_settling = (
				branches != null
				or (party and party.separated(self))
				or _pressure >= 0.37
				or position.distance_to(home) > maxf(3., H.SIGHT[kind] * 1.8)
				or _avoidance(home) > 0.34
			)
			if _settling:
				_wait = _rng.randf_range(1.1, 2.4)
				_target = position
			else:
				_return_leg()
	elif _wait <= 0.0:
		var activity := H.activity(kind, forest.clock.hour) * (0.72 + _hunger * 0.54)
		if kind in H.FROGS:
			activity *= .7 + 2.3 * forest.weather.rain
		var intent := mind.remaining > 0. and mind.purpose in [Mind.APPROACH, Mind.COVER, Mind.STALK, Mind.DRINK, Mind.BASK]
		if not intent and mind.needs.find_rest(self):
			_depart(false)
		elif mind.waiting_for_party(self):
			pass
		elif (
			intent
			or (party and party.separated(self))
			or _rng.randf() < activity * (1.0 - 0.50 * forest.weather.rain)
		):
			_depart(false)
		else:
			_wait = _rng.randf_range(2.5, 6.5)
	var vigilance := 1.0 if state in [WATCH, FLEE, SHELTER, RECHECK] else 0.0
	if state == RETURNING:
		var fading := clampf(_memory / H.RECHECK[kind], 0., 1.)
		vigilance = (0.73 if _pause > 0.0 else 0.40) + 0.26 * fading
	alarm = move_toward(alarm, .61 if listening else vigilance, delta * 7.)
	if _shade:
		var airborne := _hop != null and _hop.phase >= 0.
		_shade.visible = _arc <= 0 and position.y > 0.0 and not airborne
		if speed > 0.0 or _last_yaw != rotation.y:
			_last_yaw = rotation.y
			var reach: float = H.WIDTH[kind] * size * 1.7
			var front := _floor(position - basis.z * reach)
			var back := _floor(position + basis.z * reach)
			var left := _floor(position - basis.x * reach)
			var right := _floor(position + basis.x * reach)
			rotation.x = atan2(front.y - back.y, reach * 2)
			rotation.z = atan2(right.y - left.y, reach * 2)
	var motion := _balance(delta, angle_difference(entry_yaw, rotation.y), position.y - entry_height)
	# A relaxed animal can inspect a poor site without eating there.
	var eat: bool = not listening and (swimmer.graze(self, delta) if swimmer else mind.eat(self, delta))
	_feeding = move_toward(_feeding, smoothstep(0.19, 0.52, _supply) if eat else 0., delta * 3.)
	mind.hunger_change(self, delta, eat)
	if branches:
		var weight := branches.flex
		if _arc > 0. and _arc < 0.5:
			weight = branches.previous_flex
		rig.follow_branch(position, weight * (1. - _flight))
	rig.jump_phase = _hop.phase if _hop else (_arc if kind in H.CLIMBERS and _arc > 0. else -1.)
	if kind in H.FROGS and not swimmer:
		if not _hop and speed > .01:
			rig.jump_phase = fposmod(_phase / TAU, 1.)
		var height := maxf(0., sin(PI * rig.jump_phase)) if not _hop else 0.
		rig.position.y = height * H.HEIGHT[kind] * size * (1.5 + 2.8 * motion)
	if rig.has_method("swim"):
		rig.swim(maxf(0., -position.y))
	rig.compression = _compression
	if _limp > 0. and _encounter_left <= 0.:
		var dip := _short_step() * motion if not _hop and _arc <= 0. else 0.
		rig.compression = maxf(_compression, dip * .42)
		rig.rotation.z = dip * (.085 if life.individual % 2 else -.085)
	rig.appetite = _feeding
	rig.drinking = mind.needs.dip if state == REST and not listening else 0.
	if kind == H.ELEPHANT:
		rig.drink_lift = mind.needs.lift if state == REST and not listening else 0.
	if mind._head:
		mind._head.rotation.y -= mind._head_yaw
	rig.animate(_age, _phase, motion, alarm, _flight)
	if _encounter_left > 0.:
		_animate_escape(delta, motion)
	if defence:
		defence.pose(self)
	if rig.drinking > 0.:
		mind.needs.Watering.pose(self)
	mind.look(self, delta)

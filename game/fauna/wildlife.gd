extends Node3D
## Home sites stay put for a whole calendar day, including trips away and back.
## Only nearby residents need a rig. Streaming is independent of the sight test.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const STEP_GAIN := {
	"boards": 1.19, "soil": 0.83, "water": 1.18, "sand": 0.64, "litter": 1.14, "wet_litter": 0.79
}
var forest
var voices := preload("res://fauna/voices.gd").new()
# Each new walk has a different population. R and time presets keep it intact.
var population_seed: int = randi()
var sites: Array[Site] = []
var _index := {}
var _explored := {}
# Position records for sleeping herds that crossed into a different cell.
var _wandered := {}
var _awake: Array[Site] = []
const CELL := 100.
const Country := preload("res://forest/country.gd")
var active: Array[Animal] = []
var guests: Array[Animal] = []
var _last_pos := Vector3.INF
var _last_day := -1
var _step := 0.0
var _trail: Array[Vector4] = []
var _scent_time := 0.0


class Site:
	var kind: int
	var index: int
	var anchor: Vector3
	var day := -1
	var residents: Array[Animal] = []
	var remembered := PackedVector3Array()
	var last_seen := -1


func setup(world):
	forest = world
	add_child(voices)
	forest.player.listen.connect(voices.start)
	_layout()


# A fresh set of patches for every walk. Stratify the search so rare species
# still have habitat in each quarter of the basin. Only occupancy is redrawn
# on later days. Walking away and back cannot reroll the nearest animal.
func _layout():
	var random := RandomNumberGenerator.new()
	random.seed = population_seed
	for kind in H.IDS.size():
		var bank := kind in H.BANK
		var count := 9 if bank else 12
		for index in count:
			var site := Site.new()
			site.kind = kind
			site.index = index
			var best := -INF
			for attempt in 6:
				var p := _candidate(random, index, bank, kind)
				if p.distance_squared_to(Vector2(0., 31.)) < 18. * 18.:
					continue
				var at: Vector3 = forest.floor_point(p.x, p.y)
				if at.y < 0.02 and not bank:
					continue
				var cover: float = forest.flora.cover_at(at, at.y + H.HEIGHT[kind] * 0.62)
				var score := random.randf() * 0.82
				if kind in [H.GRASS_MOUSE, H.IBIS, H.BUFFALO, H.GUINEAFOWL]:
					score -= cover
				elif kind in [H.DUIKER, H.OKAPI, H.PORCUPINE, H.MOUSE, H.SHREW, H.PEAFOWL]:
					score += cover
				if kind in [H.HOG, H.BUFFALO, H.IBIS]:
					score -= minf(0.65, absf(at.y - 0.18) * 0.4)
				if kind in H.CANOPY or kind == H.SQUIRREL:
					if forest.boughs.nearby(at, 12.).is_empty():
						continue
				# Trail edges offer both clear ground and dense forage.
				score += 0.31 * (1. - smoothstep(2., 8., forest.path_distance(p.x, p.y)))
				if score > best:
					best = score
					site.anchor = at
			if best > -INF:
				_register(site)


func _register(site: Site):
	sites.append(site)
	var key := Vector2i((Vector2(site.anchor.x, site.anchor.z) / CELL).floor())
	if not _index.has(key):
		_index[key] = []
	_index[key].append(site)


# The far forest uses deterministic cells. Candidates are only coordinates,
# never animals. A cell is first sampled when its neighbourhood is visited.
func _explore(cell: Vector2i):
	if _explored.has(cell):
		return
	_explored[cell] = true
	# Pond and bank candidates can land just across a cell boundary.
	if not _index.has(cell):
		_index[cell] = []
	if cell.x < -10 or cell.x > 9 or cell.y < -10 or cell.y > 9:
		return
	if cell.x in [-2, -1, 0, 1] and cell.y in [-2, -1, 0, 1]:
		return
	var dice := RandomNumberGenerator.new()
	var number := 100 + (cell.x + 10) * 20 + cell.y
	dice.seed = population_seed + number * 87139
	for kind in H.IDS.size():
		var p := Vector2(cell) * CELL + Vector2(dice.randf(), dice.randf()) * CELL
		if kind in H.BANK:
			if cell.x == 0:
				p.x = forest.river_x(p.y) + (1. if dice.randf() < 0.5 else -1.) * forest.half_width(p.y)
			elif kind not in [H.WATER_RAT, H.HERON, H.OWL] and forest.country.pool_radius(p) < 34.:
				var pond: Vector2 = forest.country.pools[forest.country._key(p)]
				p = pond + Vector2.from_angle(dice.randf() * TAU) * Vector2(16., 13.)
			else:
				continue
		else:
			if dice.randf() > 0.74:
				continue
			var zone: int = forest.country.biome(
				p, absf(forest.river_x(p.y) - p.x) - forest.half_width(p.y)
			)
			if zone == Country.GRASS and kind in [H.OKAPI, H.TURACO, H.PORCUPINE] and dice.randf() < 0.8:
				continue
		if maxf(absf(p.x), absf(p.y)) > 993.:
			continue
		var site := Site.new()
		site.kind = kind
		site.index = number
		site.anchor = forest.floor_point(p.x, p.y)
		_register(site)


func _candidate(random: RandomNumberGenerator, index: int, bank: bool, kind: int) -> Vector2:
	if bank:
		# Place river specialists near real banks, never at fixed crossings.
		var z := random.randf_range(-92., 92.) if index < 3 else random.randf_range(-191., 191.)
		var side := -1. if random.randf() < 0.5 else 1.
		var offset := 0. if kind in [H.WATER_RAT, H.HERON] else random.randf_range(0.4, 3.8)
		return Vector2(forest.river_x(z) + side * (forest.half_width(z) + offset), z)
	if index < 3:
		return Vector2.from_angle(random.randf() * TAU) * random.randf_range(31., 138.)
	var p := Vector2(random.randf(), random.randf())
	p = (Vector2((index - 3) % 3, floori((index - 3) / 3.)) + p) / 3.
	return (p - Vector2(0.5, 0.5)) * 384.


func _settle(site: Site, day: int):
	for animal in site.residents:
		active.erase(animal)
		animal.queue_free()
	site.residents.clear()
	site.day = day
	if not H.occupied(site.kind, site.index, day, population_seed):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = population_seed + 72431 + day * 10009 + site.kind * 1607 + site.index * 59
	var flock := 1
	if site.kind in [H.GUINEAFOWL, H.HOG, H.GIANT_HOG, H.ELEPHANT]:
		flock = rng.randi_range(2, 3) if site.kind == H.GUINEAFOWL else 2
	for member in flock:
		var animal := Animal.new()
		add_child(animal)
		animal.group = site.residents
		var destination := site.anchor
		if day == site.last_seen and member < site.remembered.size():
			destination = site.remembered[member]
		if not animal.setup(forest, site.kind, destination, rng.randi(), member):
			animal.queue_free()
			continue
		# Branch searches can reach into the landing even from a distant
		# patch. Keep the initial view clear without fencing off the trail.
		if day == 0 and Vector2(animal.position.x, animal.position.z - 31.).length() < 12.:
			animal.queue_free()
			continue
		# Preserve a ground animal's last position on same-day return.
		# Perchers reconstruct their actual branch from the same seed.
		if day == site.last_seen and member < site.remembered.size() and not animal.branches:
			var rest := site.remembered[member]
			if animal._acceptable(rest) and not animal._blocked(rest):
				animal.position = rest
				animal._target = rest
		voices.track(animal)
		site.residents.append(animal)
		if member > 0 and site.residents.size() > 1:
			animal.leader = site.residents[0]


func _wake_near(candidates: Array, eye: Vector3, day: int):
	for site: Site in candidates:
		if site.day >= 0:
			continue
		var radius := 38. if site.kind in H.SMALL else 62.
		var at := site.anchor
		if day == site.last_seen and not site.remembered.is_empty():
			at = site.remembered[0]
		if eye.distance_squared_to(at) <= radius * radius:
			_awake.append(site)
			_settle(site, day)


func _stream(eye: Vector3, day: int):
	if _last_day != day:
		_wandered.clear()
	_last_pos = eye
	_last_day = day
	active.clear()
	for guest in guests:
		guest.visible = eye.distance_to(guest.position) < 72.
		if guest.visible:
			active.append(guest)
	# Despawn the whole rig, including shadow and audio references, after
	# a buffer past the visible range. Never discard a nearby fleeing animal
	# just because its original patch is behind the player.
	for i in range(_awake.size() - 1, -1, -1):
		var site := _awake[i]
		var distance := eye.distance_to(site.anchor)
		# Retain empty patches near the camera through midnight as well.
		# An animal that ran away must not reappear at its old anchor.
		if not site.residents.is_empty():
			distance = INF
		for animal in site.residents:
			distance = minf(distance, eye.distance_to(animal.position))
		var reach := 33. if site.kind in H.SMALL else 58.
		if distance > reach + 13.:
			site.remembered.clear()
			site.last_seen = site.day
			for animal in site.residents:
				site.remembered.append(animal._floor(animal.position))
				animal.queue_free()
			if day == site.day and not site.remembered.is_empty():
				var saved := site.remembered[0]
				var cell := Vector2i((Vector2(saved.x, saved.z) / CELL).floor())
				if not _wandered.has(cell):
					_wandered[cell] = []
				if not _wandered[cell].has(site):
					_wandered[cell].append(site)
			site.residents.clear()
			site.day = -1
			_awake.remove_at(i)
	var center := Vector2i((Vector2(eye.x, eye.z) / CELL).floor())
	for j in range(-1, 2):
		for i in range(-1, 2):
			var key := center + Vector2i(i, j)
			_explore(key)
			_wake_near(_index[key], eye, day)
			if _wandered.has(key):
				_wake_near(_wandered[key], eye, day)
	for site in _awake:
		var reach := 33. if site.kind in H.SMALL else 58.
		for animal in site.residents:
			animal.visible = eye.distance_to(animal.position) <= reach
			if animal.visible:
				active.append(animal)


func footfall(at: Vector3, surface: String):
	var volume: float = STEP_GAIN.get(surface, 1.0)
	volume *= forest.player.noise_gain()
	var mask: float = 1.0 + forest.weather.rain * 0.78 + forest.weather.breeze.strength * 0.12
	for animal in active:
		animal.hear(at, volume / mask)


func _physics_process(delta: float):
	if not forest:
		return
	_step += delta
	if _step < 1.0 / 30.0:
		return
	var dt := _step
	_step = 0.0
	var player = forest.player
	var pos: Vector3 = player.position
	var day: int = forest.clock.day
	if _last_day != day or pos.distance_squared_to(_last_pos) > 4.0:
		_stream(pos, day)
	_scent_time -= dt
	if player.flying:
		_trail.clear()
	elif _scent_time <= 0:
		_scent_time = 0.44
		_trail.push_front(Vector4(pos.x, pos.y, pos.z, 1.0))
		if _trail.size() > 10:
			_trail.pop_back()
	var wind = forest.weather.breeze
	for i in _trail.size():
		var gust: Vector2 = wind.strength * wind.direction * dt
		_trail[i] += Vector4(gust.x, 0, gust.y, -dt * 0.216)
	# Slow, low movement presents a smaller visual target. Footfalls
	# still travel independently through the hearing channel above.
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	if player.camera.position.y < 1.24:
		speed *= 0.32
	var light: float = forest.sun_level
	var eye: Vector3 = player.camera.global_position
	for animal in active:
		if animal.staged and forest.inventory.visible:
			continue
		# Distant residents still move, but need fewer animation updates.
		animal.accumulated += dt
		var far := animal.position.distance_squared_to(eye) > 19.0 * 19.0
		if not far or animal.accumulated >= 0.10:
			animal.tick(
				animal.accumulated,
				Vector3(1000, 1000, 1000) if player.flying else eye,
				speed,
				light,
				_trail
			)
			animal.accumulated = 0.0
	voices.mix(eye, dt)

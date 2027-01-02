extends Node3D
## Home sites stay put for a whole calendar day, including trips away and back.
## Only nearby residents need a rig. Streaming is independent of the sight test.
const H := preload("res://fauna/habitats.gd")
const Life := preload("res://fauna/life.gd")
const Animal := preload("res://fauna/animal.gd")
const Cycle := preload("res://fauna/family_cycle.gd")
const Party := preload("res://fauna/party.gd")
const Falling := preload("res://fauna/falling_body.gd")
const Value := preload("res://fauna/valuation.gd")
const Forage := preload("res://fauna/forage.gd")
var foraging: Forage
var _companions: Array[Animal] = []
const STEP_GAIN := {
	"boards": 1.19, "soil": 0.83, "water": 1.18, "sand": 0.64, "litter": 1.14, "wet_litter": 0.79
}
signal warning(kind: int)
signal contact(kind: int, damage: int)
var defence := preload("res://fauna/defence.gd").new()
var defence_enabled := false:
	set(value):
		defence_enabled = value
		if not value:
			defence.cancel()
var forest
var voices := preload("res://fauna/voices.gd").new()
# Each new walk has a different population. R and time presets keep it intact.
var population_seed: int = randi()
var sites: Array[Site] = []
var _index := {}
# Let a few metres of travel absorb the cost of opening a new pack of
# joint meshes. Only use a tick with under 3 ms of wildlife work so far.
const Figure := preload("res://fauna/figure.gd")
const ARRIVAL_BAND := 5.
const QUIET_TICK_US := 3000
const MENU_BUDGET_US := 2000
var _packed_rigs := false
var _ahead := Vector3.INF
var _approaching: Dictionary[String, float] = {}
var _prepared: Dictionary[String, Resource] = {}
# A short walk can reuse the same ordered subset of each cell. Only the
# candidate list is cached, never the result of a visibility or wake check.
const WALK_BUFFER := 16.
const WAKE_MARGIN := 4.
var _nearby: Dictionary[Vector2i, Array] = {}
var _scan_origin := Vector3.INF
var _ranges := PackedFloat64Array()
var _known: Dictionary[Vector2i, Site] = {}
var _resuming := {}
var _pending_trails := {}
var _unplaced := {}
var _explored := {}
# Position records for sleeping herds that crossed into a different cell.
var _wandered := {}
var _awake: Array[Site] = []
const CELL := 100.
# Starting new sites and losing existing residents are separate decisions.
# A close encounter stays live across a clearing, with a dormant buffer
# beyond. Do not populate a 120 m disc just to retain a single fleeing herd.
const KEEP := 120.
const ENCOUNTER := 84.
var _seconds := 0.
const Country := preload("res://forest/country.gd")
const EDGE_START := Country.LIMIT - 65.
var active: Array[Animal] = []
var guests: Array[Animal] = []
var guest_families: Array[Site] = []
var _preview_days := 0.
var _family_tick := -1
var remains: Dictionary[Animal,float] = {}
var meals: Dictionary[Animal,Falling] = {}
var _homes: Dictionary[Animal,Site] = {}
var _last_pos := Vector3.INF
var _last_day := -1
var _step := 0.0
var _trail: Array[Vector4] = []
var _scent_time := 0.0
var _resident_check := 0.


class Site:
	var kind: int
	var index: int
	var anchor: Vector3
	var day := -1
	var residents: Array[Animal] = []
	var remembered := PackedVector3Array()
	var last_seen := -1
	var family: Array[Life] = []
	var nest: Cycle
	var snapshots := {}
	var knowledge: Party.Council
	var encountered := false
	var asleep := -1.


func _init():
	# Interior distances are fixed per species. Keep the original precision.
	for kind in H.IDS.size():
		_ranges.append(_range(kind, Vector3.ZERO))


func setup(world):
	forest = world
	_packed_rigs = ResourceLoader.exists(Figure.baked_path(H.IDS[0]))
	foraging = Forage.new()
	add_child(foraging)
	foraging.setup(world)
	add_child(voices)
	forest.player.listen.connect(voices.start)
	_layout()


# A fresh set of patches for every walk. Stratify the search so rare species
# still have habitat in each quarter of the basin. Only occupancy is redrawn
# on later days. Walking away and back cannot reroll the nearest animal.
func _layout(first_kind := 0):
	var random := RandomNumberGenerator.new()
	random.seed = population_seed
	for kind in range(first_kind, H.IDS.size()):
		# Seed post-catalogue additions separately. Continuing an older walk
		# can fill these sites without advancing the original layout stream.
		if kind >= H.GORILLA:
			random.seed = population_seed + kind * 1607
		var bank := kind in H.BANK
		var count := 9 if bank else 12
		if kind >= H.WHITE_BELLY:
			count = 3 if kind in H.AQUATIC else 4
		for index in count:
			var site := Site.new()
			site.kind = kind
			site.index = index
			var best := -INF
			for attempt in 3 if kind >= H.WHITE_BELLY else 6:
				var p := _candidate(random, index, bank, kind)
				if p.distance_squared_to(Vector2(0., 31.)) < 18. * 18.:
					continue
				var at: Vector3 = forest.floor_point(p.x, p.y)
				if at.y < 0.02 and not bank:
					continue
				var score := random.randf() * 0.82
				if (
					kind in H.EDGE
					or kind in [H.GRASS_MOUSE, H.IBIS, H.BUFFALO, H.GUINEAFOWL, H.PLUMED]
				):
					score -= forest.flora.cover_at(at, at.y + H.HEIGHT[kind] * 0.62)
				elif (
					kind
					in [
						H.DUIKER,
						H.OKAPI,
						H.PORCUPINE,
						H.MOUSE,
						H.SHREW,
						H.PEAFOWL,
						H.BAY,
						H.LEOPARD,
						H.CUSIMANSE
					]
				):
					score += forest.flora.cover_at(at, at.y + H.HEIGHT[kind] * 0.62)
				if kind in [H.HOG, H.BUFFALO, H.IBIS, H.OLIVE_IBIS, H.CANE_RAT, H.BLACK_FRONT]:
					score -= minf(0.65, absf(at.y - 0.18) * 0.4)
				if kind in H.CANOPY or kind in H.CLIMBERS:
					if forest.boughs.nearby(at, 12.).is_empty():
						continue
				# Trail edges offer both clear ground and dense forage.
				score += 0.31 * (1. - smoothstep(2., 8., forest.path_distance(p.x, p.y)))
				if score > best:
					best = score
					site.anchor = at
			if best > -INF:
				_register(site)


# Widening a bend can submerge an older home. Keep its family and
# identity, relocating only footprints that are no longer suitable.
func _shore_home(site: Site):
	var point := site.anchor
	if absf(point.z) <= 192. or absf(point.x) > 125.:
		return
	var axis: float = forest.river_x(point.z)
	var width: float = forest.half_width(point.z)
	var shore := absf(point.x - axis) - width
	var side := 1. if point.x >= axis else -1.
	if site.kind in H.AQUATIC:
		if shore <= -.8 and forest.height_at(point.x, point.z) < -.29:
			return
		point.x = axis + side * width * .28
	elif site.kind in H.BANK:
		if shore >= -.2 and shore <= 5.:
			return
		point.x = axis + side * (width + .55)
	else:
		if shore >= .05:
			return
		# Scatter across the floodplain, avoiding a line of animals
		# standing exactly on the shore when the patch first appears.
		var spread := fposmod(site.kind * .618 + site.index * .73, 1.)
		point.x = axis + side * (width + 3. + 21. * spread)
	site.anchor = forest.floor_point(point.x, point.z)


func _register(site: Site):
	var key_id := Vector2i(site.kind, site.index)
	# When an outer cell is explored again after Continue, reuse any
	# families restored ahead of it instead of duplicating those sites.
	if _known.has(key_id):
		return
	_shore_home(site)
	if site.index < 12 or not site.family.is_empty():
		_known[key_id] = site
	sites.append(site)
	var key := Vector2i((Vector2(site.anchor.x, site.anchor.z) / CELL).floor())
	if not _index.has(key):
		_index[key] = []
	_index[key].append(site)
	# Exploring a neighbouring pond can append to an already scanned cell.
	_nearby.erase(key)


# The far forest uses deterministic cells. Candidates are only coordinates,
# never animals. A cell is first sampled when its neighbourhood is visited.
func _explore(cell: Vector2i):
	if _explored.has(cell):
		return
	_explored[cell] = true
	# Pond and bank candidates can land just across a cell boundary.
	if not _index.has(cell):
		_index[cell] = []
	var edge := int(Country.LIMIT / CELL)
	if cell.x < -edge or cell.x >= edge or cell.y < -edge or cell.y >= edge:
		return
	if cell.x in [-2, -1, 0, 1] and cell.y in [-2, -1, 0, 1]:
		return
	var dice := RandomNumberGenerator.new()
	var number := 100 + (cell.x + 10) * 20 + cell.y
	if cell.x < -10 or cell.x >= 10 or cell.y < -10 or cell.y >= 10:
		# Existing saved families use the old 60-by-60 grid. Allocate
		# the new ring above it, leaving those identities and seeds intact.
		number = 1000 + (cell.x + 30) * 60 + cell.y + 30
		if cell.x < -30 or cell.x >= 30 or cell.y < -30 or cell.y >= 30:
			number = 4600 + (cell.x + edge) * edge * 2 + cell.y + edge
	dice.seed = population_seed + number * 87139
	for kind in H.IDS.size():
		var p := Vector2(cell) * CELL + Vector2(dice.randf(), dice.randf()) * CELL
		if kind in H.BANK:
			if kind >= H.WHITE_BELLY and dice.randf() > (.74 if kind in H.AQUATIC else .42):
				continue
			if cell.x == 0:
				p.x = (
					forest.river_x(p.y)
					+ (1. if dice.randf() < 0.5 else -1.) * forest.half_width(p.y)
				)
				if kind in H.AQUATIC:
					p.x = lerpf(p.x, forest.river_x(p.y), dice.randf_range(.28, .81))
			elif kind not in [H.WATER_RAT, H.HERON, H.OWL] and forest.country.pool_radius(p) < 34.:
				var pond: Vector2 = forest.country.pools[forest.country._key(p)]
				if kind in H.FISH:
					continue
				var along := Vector2.from_angle(dice.randf() * TAU)
				p = pond + along * (Vector2(8., 7.) if kind in H.AQUATIC else Vector2(16., 13.))
			else:
				continue
		else:
			if dice.randf() > (.74 if kind < H.WHITE_BELLY else .32):
				continue
			var zone: int = forest.country.biome(
				p, absf(forest.river_x(p.y) - p.x) - forest.half_width(p.y)
			)
			if (
				zone == Country.GRASS
				and kind in [H.OKAPI, H.TURACO, H.PORCUPINE]
				and dice.randf() < 0.8
			):
				continue
			if kind >= H.WHITE_BELLY:
				var fit := true
				if kind in H.EDGE:
					fit = zone in [Country.GRASS, Country.COPPER, Country.RIDGE]
				elif kind in H.CLIMBERS or kind in H.CANOPY:
					fit = zone in [Country.MBAU, Country.FIG, Country.GALLERY, Country.PALM]
				elif kind in H.SMALL:
					fit = zone not in [Country.GRASS, Country.RIDGE]
				if not fit and dice.randf() > .18:
					continue
		if maxf(absf(p.x), absf(p.y)) > Country.LIMIT - 7.:
			continue
		var site := Site.new()
		site.kind = kind
		site.index = number
		site.anchor = forest.floor_point(p.x, p.y)
		_register(site)


func _candidate(random: RandomNumberGenerator, index: int, bank: bool, kind: int) -> Vector2:
	# Keep the landing neighbourhood sparse. The additional species draw
	# most sites from the full district, including its quieter outer corners.
	if kind >= H.WHITE_BELLY and index > 0:
		if bank:
			index += 3
		else:
			return Vector2(random.randf_range(-190., 190.), random.randf_range(-190., 190.))
	if bank:
		# Place river specialists near real banks, never at fixed crossings.
		var z := random.randf_range(-92., 92.) if index < 3 else random.randf_range(-191., 191.)
		var side := -1. if random.randf() < 0.5 else 1.
		var offset := 0. if kind in [H.WATER_RAT, H.HERON] else random.randf_range(0.4, 3.8)
		if kind in H.AQUATIC:
			offset = -forest.half_width(z) * random.randf_range(.26, .79)
		return Vector2(forest.river_x(z) + side * (forest.half_width(z) + offset), z)
	if index < 3:
		return Vector2.from_angle(random.randf() * TAU) * random.randf_range(31., 138.)
	var p := Vector2(random.randf(), random.randf())
	p = (Vector2((index - 3) % 3, floori((index - 3) / 3.)) + p) / 3.
	return (p - Vector2(0.5, 0.5)) * 384.


func _founder_age(kind: int, member: int, flock: int, id: int) -> float:
	if member == flock - 1 and flock >= 3 and kind in Party.FAMILY:
		return 0.08 + 0.42 * float(id % 101) / 100.
	if flock == 1 and id % 6 == 0:
		# Independently travelling subadults, never unattended newborns.
		return 0.6 + 0.29 * float(id % 83) / 82.
	if member == flock - 1 and flock >= 2 and (kind in H.BIRDS or kind == H.BLUE_DUIKER) and id % 4 == 1:
		return .36
	return 1.


func _family_rng(site: Site, day: int, origin_seed := population_seed) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = origin_seed + 72431 + day * 10009 + site.kind * 1607 + site.index * 59
	return rng


# Draw a site's identities just once per walk. Later dates can affect
# occupancy, but cannot change sex, reverse growth or revive eaten animals.
func _family(site: Site, rng: RandomNumberGenerator):
	_known[Vector2i(site.kind, site.index)] = site
	var flock := Party.count(site.kind, rng)
	for member in flock:
		var id := rng.randi()
		var age := _founder_age(site.kind, member, flock, id)
		site.family.append(Life.new(id, age, Life.now(forest)))
	site.nest = Cycle.new()
	site.nest.tick = floori(Life.now(forest) * Cycle.STEPS)


# Only warm the compressed joint resources for nearby occupied sites. A
# private RNG predicts the age keys without creating actors or families.
func _expect_family(site: Site, day: int, gap: float, origin_seed := population_seed) -> void:
	if not site.family.is_empty() or not H.occupied(site.kind, site.index, day, origin_seed):
		return
	var rng := _family_rng(site, day, origin_seed)
	var flock := Party.count(site.kind, rng)
	for member in flock:
		var age := _founder_age(site.kind, member, flock, rng.randi())
		_expect_rig(site.kind, age < 1., gap)


func _expect_rig(kind: int, young: bool, gap: float) -> void:
	var key: String = H.IDS[kind] + ("/young" if young else "")
	if not Figure._library.has(key):
		_approaching[key] = minf(gap, _approaching.get(key, INF))


func _release_unused() -> void:
	for key in _prepared.keys():
		if not _approaching.has(key):
			_prepared.erase(key)


# Continue may use a different population and day. Read only the validated
# snapshots, leaving the landing and its fresh population intact until entry.
func _expect_saved(saved: Dictionary) -> void:
	var state: Dictionary = saved.wildlife
	var eye: Vector3 = saved.position
	var nearby: Dictionary = state.nearby
	for key: Vector2i in nearby:
		var row: PackedFloat64Array = state.families[key]
		var members: Dictionary = nearby[key].members
		for i in range(3, row.size(), 4):
			var id := int(row[i])
			if not members.has(id) or (int(row[i + 3]) & 4) != 0:
				continue
			var elapsed := maxf(0., saved.clock.elapsed_days - row[i + 2])
			var young: bool = row[i + 1] + elapsed / Life.DAYS[key.x] < 1.
			_expect_rig(key.x, young, eye.distance_to(members[id].location))
	# The automatic save on New Game precedes the first stream.
	if nearby.is_empty() and state.seconds == 0.:
		for key: Vector2i in state.families:
			var row: PackedFloat64Array = state.families[key]
			var distance := eye.distance_to(Vector3(row[0], row[1], row[2]))
			if row.size() == 3 and distance <= _range(key.x, eye) + WAKE_MARGIN:
				var site := Site.new()
				site.kind = key.x
				site.index = key.y
				_expect_family(site, saved.clock.day, distance, state.seed)


# Only the menu drives this method, with simulation and sound still held.
# Do at most two reads per frame, checking elapsed time between them.
func prepare_title(saved: Dictionary, refresh: bool) -> bool:
	if not _packed_rigs:
		return false
	var start := Time.get_ticks_usec()
	if refresh:
		_approaching.clear()
		if saved.is_empty():
			var eye: Vector3 = forest.player.START
			for site in sites:
				var distance := eye.distance_to(site.anchor)
				if distance <= _ranges[site.kind] + WAKE_MARGIN:
					_expect_family(site, forest.clock.day, distance)
		else:
			_expect_saved(saved)
		_release_unused()
	for i in 2:
		if _prepared.size() >= _approaching.size() or Time.get_ticks_usec() - start >= MENU_BUDGET_US:
			break
		_prepare_arrival()
	return _prepared.size() < _approaching.size()


# Keep a short-lived reference so Figure can reuse ResourceLoader's cache.
# Once out of range, a missed encounter holds no meshes in memory.
func _prepare_arrival() -> void:
	var nearest := ""
	var gap := INF
	for key in _approaching:
		if _approaching[key] < gap and not _prepared.has(key):
			gap = _approaching[key]
			nearest = key
	if nearest:
		var path := Figure.baked_path(nearest)
		if ResourceLoader.exists(path):
			_prepared[nearest] = load(path)
		else:
			_approaching.erase(nearest)


func _settle(site: Site, day: int):
	for animal in site.residents:
		active.erase(animal)
		_homes.erase(animal)
		animal.queue_free()
	site.residents.clear()
	site.day = day
	site.asleep = -1.
	site.encountered = site.last_seen == day and site.encountered
	if site.kind in H.BROAD_WATER:
		var q := Vector2(site.anchor.x, site.anchor.z)
		if forest.half_width(q.y) < 5.55 and forest.country.pool_radius(q) > 24.:
			return
	if not H.occupied(site.kind, site.index, day, population_seed):
		return
	if site.family.is_empty():
		_family(site, _family_rng(site, day))
	var born := _advance_nest(site, Life.now(forest))
	var remembered := site.last_seen == day and not site.snapshots.is_empty()
	var survivors := 0
	for member in site.family:
		if member.lost:
			continue
		var returning := remembered and site.snapshots.has(member)
		if remembered and not returning and member not in born and member.mother < 0:
			continue
		survivors += 1
		var animal := Animal.new()
		add_child(animal)
		animal.group = site.residents
		animal.life = member
		var destination: Vector3 = (
			site.anchor if site.residents.is_empty() else site.residents[0].position
		)
		var saved: Dictionary = site.snapshots.get(member, {})
		if returning:
			destination = saved.location
		if not animal.setup(
			forest, site.kind, destination, member.individual, site.residents.size()
		):
			if returning and _pending_trails.get(member.individual, -1) == site.kind:
				_unplaced[H.IDS[site.kind] + "/" + str(member.individual)] = member
			animal.queue_free()
			continue
		if (
			returning
			and not animal.branches
			and (
				animal.swimmer.fits(animal, destination)
				if animal.swimmer
				else animal._acceptable(destination)
			)
			and not animal._blocked(destination)
		):
			animal.position = destination
			animal.home = saved.home
			animal.rotation.y = saved.yaw
			animal._target = destination
		if not returning and day == 0 and Vector2(animal.position.x, animal.position.z - 31.).length() < 12.:
			animal.queue_free()
			continue
		if returning:
			if _pending_trails.has(member.individual) and site.kind == _pending_trails[member.individual]:
				animal.tracked = true
			animal.mind.restore(saved, animal, _seconds - saved.departed)
			if saved.has("alarm"):
				animal.restore_alarm(saved.alarm, _seconds - saved.departed)
		site.residents.append(animal)
	# Avoid a lone placement from a failed group spawn. The last living
	# member of a real family still belongs here, including after Continue.
	if survivors > 1 and Party.SOCIAL.has(site.kind) and site.residents.size() == 1 and not site.residents[0].tracked:
		for lone in site.residents:
			lone.queue_free()
		site.residents.clear()
	if site.residents.size() > 1 and Party.SOCIAL.has(site.kind):
		var party := Party.new()
		party.start(site.residents, site.knowledge)
		site.knowledge = party.council
	_dependents(site)
	for animal in site.residents:
		_homes[animal] = site
		voices.track(animal)


# Solitary mammals travel with dependent young only. Joining must not
# change the underlying site membership when the young leave the mother.
func _dependents(site: Site) -> void:
	if Party.SOCIAL.has(site.kind) or site.kind in H.FROGS or site.kind in H.REPTILES or site.kind in H.FISH:
		return
	for a in site.residents:
		a.party = null
		a.leader = null
		a.group = []
		a.rank_in_party = 0
	for dam in site.residents:
		if dam.young or not dam.female:
			continue
		var members := [dam]
		for a in site.residents:
			if a.young and a.life.mother == dam.life.individual:
				members.append(a)
		if members.size() > 1:
			Party.new().start(members)


func _advance_nest(site: Site, days: float, room := Cycle.LIMIT) -> Array[Life]:
	if not site.nest:
		site.nest = Cycle.new()
	var month: int = forest.clock.month if "month" in forest.clock else 1
	return site.nest.advance(site, days, month, population_seed, room)


func _update_family(site: Site, days: float, staged := false, room := Cycle.LIMIT) -> int:
	var children := _advance_nest(site, days, room)
	var arrived := 0
	for a in site.residents:
		if a.young:
			a.grow()
	for baby in children:
		var dam := site.residents[0]
		for a in site.residents:
			if a.life.individual == baby.mother:
				dam = a
				break
		var child := Animal.new()
		child.staged = staged
		child.life = baby
		child.group = site.residents
		add_child(child)
		if not child.setup(forest, site.kind, dam.position, baby.individual, site.residents.size()):
			child.queue_free()
			continue
		site.residents.append(child)
		if Party.SOCIAL.has(site.kind):
			if dam.party:
				dam.party.join_child(child)
			else:
				Party.new().start(site.residents, site.knowledge)
		voices.track(child)
		if staged:
			guests.append(child)
			active.append(child)
		else:
			_homes[child] = site
		arrived += 1
	_dependents(site)
	return arrived


# Developer placements run the same lifecycle in a temporary population.
func register_guests(members: Array) -> void:
	var site := Site.new()
	site.kind = members[0].kind
	site.index = members[0].life.individual
	site.anchor = members[0].position
	site.nest = Cycle.new()
	site.nest.tick = floori((Life.now(forest) + _preview_days) * Cycle.STEPS)
	# The party, voice controller and site must all see the same membership.
	if members[0].party:
		members[0].party.members = site.residents
	for a in members:
		site.family.append(a.life)
		site.residents.append(a)
		a.group = site.residents
		a.life.stamp = Life.now(forest) + _preview_days
	guest_families.append(site)


func clear_guest_families() -> void:
	guest_families.clear()
	_preview_days = 0.


func advance_guests(now: float, max_guests: int) -> int:
	var arrived := 0
	for i in range(guest_families.size() - 1, -1, -1):
		var site := guest_families[i]
		for j in range(site.residents.size() - 1, -1, -1):
			var a := site.residents[j]
			if not is_instance_valid(a) or a.dead or a not in guests:
				site.residents.remove_at(j)
		if site.residents.is_empty():
			guest_families.remove_at(i)
			continue
		arrived += _update_family(site, now, true, maxi(0, max_guests - guests.size()))
	return arrived


func preview_guest_day() -> String:
	if guest_families.is_empty():
		return "Place a family first"
	_preview_days += 1.
	var count := advance_guests(Life.now(forest) + _preview_days, 24)
	var expecting := 0
	for site in guest_families:
		if site.nest.due >= 0.:
			expecting += 1
	return "Day %d   ·   %d new young   ·   %d expecting" % [int(_preview_days), count, expecting]


# The same identity and party transition applies to every permanent loss.
# Keep its Life entry in the site so streaming and Continue cannot re-roll it.
func _retire(animal: Animal) -> bool:
	if not is_instance_valid(animal) or animal.dead or animal.is_queued_for_deletion():
		return false
	if animal not in active or (animal.life and animal.life.lost):
		return false
	if animal.staged and not animal.tracked and "inventory" in forest and forest.inventory.visible:
		return false
	animal.dead = true
	if animal.life:
		animal.life.lost = true
	active.erase(animal)
	_companions.erase(animal)
	guests.erase(animal)
	if animal.party:
		animal.party.lose(animal)
	if _homes.has(animal):
		var site := _homes[animal]
		site.residents.erase(animal)
		site.snapshots.erase(animal.life)
		_homes.erase(animal)
	return true


func harvest(animal: Animal, on_fall := Callable()) -> bool:
	if not _retire(animal):
		return false
	if on_fall.is_valid():
		on_fall.call()
	animal.hide()
	animal.queue_free()
	# Existing pursuers enter their ordinary lost-contact response.
	for other in active + _companions:
		if other.mind.hunt.quarry == animal:
			other.mind.hunt.advance(other)
	return true


# Only natural predation keeps the model for the brief feeding pose.
func capture(predator: Animal, prey: Animal) -> bool:
	if not is_instance_valid(predator) or predator.dead or predator == prey:
		return false
	if predator not in active or not _retire(prey):
		return false
	remains[prey] = 0.
	var item := Value.describe(prey)
	item.young = prey.young
	var pose := Falling.new()
	add_child(pose)
	meals[prey] = pose
	var ground := prey._floor(prey.position)
	ground.y = maxf(-.04, ground.y) + .012
	# Keep the prey node as the predator's feeding reference. Only the
	# display rig changes, so another predator cannot take it a second time.
	var frame := Transform3D(Basis(Vector3.UP, prey.rotation.y), ground)
	pose.begin(prey, frame, item)
	prey.rig.hide()
	if prey._shade:
		prey._shade.hide()
	prey.speed = 0.
	return true


func _consume(body: Animal) -> void:
	remains.erase(body)
	meals[body].queue_free()
	meals.erase(body)
	body.queue_free()


func clear_remains(staged_only := true):
	for body in remains.keys():
		if not staged_only or body.staged:
			_consume(body)


func _feeding_sites(dt: float):
	for body: Animal in remains.keys():
		var age := remains[body] + dt
		if age >= 10.7:
			_consume(body)
			continue
		remains[body] = age
		var pose := meals[body]
		if pose.elapsed < pose.duration:
			if pose.advance(dt):
				body.position = pose.position
		if age > 10.:
			pose.scale = Vector3.ONE * maxf(.001, 1. - smoothstep(10., 10.7, age))


# Only a large animal remains readable through many metres of undergrowth.
# Smaller group members use their species' adult radius to avoid losing calves.
func _range(kind: int, eye: Vector3) -> float:
	if kind >= H.WHITE_BELLY:
		if kind in H.FROGS or kind in H.SMALL:
			return 18.
		if kind in H.AQUATIC:
			return 21.
		if kind in H.CLIMBERS or kind in H.BATS:
			return 24. if H.HEIGHT[kind] < .24 else 31.
		return clampf(23. + 19. * H.HEIGHT[kind], 24., 42.)
	if kind in H.SMALL:
		return 29.
	var radius := 47. if kind in H.CANOPY else clampf(27. + 22. * H.HEIGHT[kind], 33., 58.)
	# At the outer boundary only a fraction of the circle contains forest.
	return lerpf(
		radius,
		58.,
		smoothstep(EDGE_START, Country.LIMIT - 10., maxf(absf(eye.x), absf(eye.z)))
	)


func _near_sites(key: Vector2i, eye: Vector3) -> Array:
	if maxf(absf(eye.x), absf(eye.z)) > EDGE_START:
		return _index[key] # Radii expand near the edge of the forest.
	if eye.distance_squared_to(_scan_origin) > WALK_BUFFER * WALK_BUFFER:
		_nearby.clear()
		_scan_origin = eye
	if _nearby.has(key):
		return _nearby[key]
	var nearby: Array[Site] = []
	for site: Site in _index[key]:
		# A returning herd can be far from its anchor. Preserve its place
		# in the list even if another cell also remembers its members.
		# Pad the broad check by a centimetre for Vector3 rounding.
		var radius := _ranges[site.kind] + WAKE_MARGIN + WALK_BUFFER + .01
		if not site.remembered.is_empty() or _scan_origin.distance_to(site.anchor) <= radius:
			nearby.append(site)
	_nearby[key] = nearby
	return nearby


func _wake_near(candidates: Array, eye: Vector3, day: int):
	var edge := maxf(absf(eye.x), absf(eye.z)) > EDGE_START
	for site: Site in candidates:
		if site.day >= 0:
			continue
		var radius := (_range(site.kind, eye) if edge else _ranges[site.kind]) + WAKE_MARGIN
		var distance := eye.distance_to(site.anchor)
		if day == site.last_seen and not site.remembered.is_empty():
			var from_anchor := distance
			distance = INF
			for point in site.remembered:
				distance = minf(distance, eye.distance_to(point))
			if from_anchor <= radius and distance < radius + 9.:
				distance = from_anchor
		if distance <= radius:
			_awake.append(site)
			_settle(site, day)
		elif (
			_packed_rigs
			and distance <= radius + ARRIVAL_BAND
			and _ahead.distance_to(site.anchor) <= radius
		):
			_expect_family(site, day, distance - radius)


# The central layout depends on terrain and canopy queries. Save those exact
# anchors, plus only the sites in outlying cells that ever rolled a family.
# A row holds its anchor followed by (id, maturity, age stamp, flags) per
# member. Doubles preserve both unsigned 32-bit identities and clock values.
func save_state() -> Dictionary:
	var families := {}
	# Preserve the original four-value member rows. Only residents still
	# recovering need an additional entry, indexed by site and family slot.
	var recoveries := {}
	var nests := {}
	var now := Life.now(forest)
	for key in _known:
		var site := _known[key]
		var row := PackedFloat64Array([site.anchor.x, site.anchor.y, site.anchor.z])
		for i in site.family.size():
			var member := site.family[i]
			if not member.lost and member.recovery.y > now:
				recoveries[Vector3i(key.x, key.y, i)] = member.recovery
			row.append(member.individual)
			row.append(member.progress)
			row.append(member.stamp)
			row.append(int(member.female) | (int(member.assigned) << 1) | (int(member.lost) << 2))
		families[key] = row
		if site.nest and not site.family.is_empty():
			nests[key] = site.nest.snapshot(site.family)
	var nearby := _resuming.duplicate()
	for site in _awake:
		if site.residents.is_empty():
			continue
		var members := {}
		for animal in site.residents:
			members[animal.life.individual] = _snapshot(animal, site)
		nearby[Vector2i(site.kind, site.index)] = {
			"day": site.day, "encountered": site.encountered, "members": members
		}
	return {
		"seed": population_seed, "seconds": _seconds, "families": families,
		"nearby": nearby, "recoveries": recoveries, "nests": nests
	}


func _snapshot(animal: Animal, site: Site) -> Dictionary:
	var snapshot := animal.mind.save(animal)
	snapshot.location = animal._floor(animal.position)
	snapshot.alarm = animal.save_alarm()
	snapshot.departed = site.asleep if site.asleep >= 0. else _seconds
	return snapshot


static func _valid_snapshot(saved: Dictionary) -> bool:
	for key in ["location", "home", "needs", "heading"]:
		if not saved.get(key) is Vector3 or not saved[key].is_finite():
			return false
	if not saved.get("memory") is Vector3:
		return false
	if not saved.memory.is_finite() and saved.memory != Vector3.INF:
		return false
	for key in ["departed", "yaw", "hunger", "recovery", "when", "delay", "age"]:
		if not saved.get(key) is float or not is_finite(saved[key]):
			return false
	if not saved.get("bites") is Array[Vector3] or not saved.get("regrowth") is PackedFloat64Array:
		return false
	if saved.bites.size() > 4 or saved.bites.size() != saved.regrowth.size():
		return false
	for i in saved.bites.size():
		if not saved.bites[i].is_finite() or not is_finite(saved.regrowth[i]):
			return false
	if not saved.get("alarm") is Dictionary:
		return false
	var alarm: Dictionary = saved.alarm
	if alarm.is_empty():
		return true
	if not alarm.get("threat") is Vector3 or not alarm.threat.is_finite():
		return false
	for key in ["memory", "pressure", "since", "run", "age", "range"]:
		if not alarm.get(key) is float or not is_finite(alarm[key]):
			return false
	if not alarm.get("hazards") is Array[Vector4] or alarm.hazards.size() > 4:
		return false
	for point in alarm.hazards:
		if not point.is_finite():
			return false
	return true


static func valid_state(data: Dictionary) -> bool:
	if not data.get("seed") is int or not data.get("seconds") is float:
		return false
	if not is_finite(data.seconds) or data.seconds < 0.:
		return false
	if not data.get("families") is Dictionary or not data.get("nearby") is Dictionary:
		return false
	var families: Dictionary = data.families
	if families.is_empty() or data.nearby.size() > 1024:
		return false
	for key in families:
		if not key is Vector2i or key.x < 0 or key.x >= H.IDS.size() or key.y < 0 or key.y >= 19000:
			return false
		if not families[key] is PackedFloat64Array:
			return false
		var row: PackedFloat64Array = families[key]
		if row.size() % 4 != 3 or row.size() > 31:
			return false
		for value in row:
			if not is_finite(value):
				return false
		if maxf(absf(row[0]), absf(row[2])) > Country.LIMIT or absf(row[1]) > 200.:
			return false
		for i in range(3, row.size(), 4):
			if row[i] < 0. or row[i] > 0xffffffff or floor(row[i]) != row[i]:
				return false
			if row[i + 1] < 0. or row[i + 1] > 1. or row[i + 2] < 0.:
				return false
			if row[i + 3] < 0. or row[i + 3] > 7. or floor(row[i + 3]) != row[i + 3]:
				return false
	var nests = data.get("nests", {})
	if not nests is Dictionary:
		return false
	for key in nests:
		if not families.has(key) or not Cycle.valid(nests[key], int((families[key].size() - 3) / 4.)):
			return false
	var recoveries = data.get("recoveries", {})
	if not recoveries is Dictionary:
		return false
	for key in recoveries:
		if not key is Vector3i or key.z < 0:
			return false
		var site := Vector2i(key.x, key.y)
		if not families.has(site) or 3 + 4 * key.z >= families[site].size():
			return false
		var span = recoveries[key]
		if not span is Vector2 or not span.is_finite() or span.x < 0. or span.y <= span.x:
			return false
	for key in data.nearby:
		if not families.has(key) or not data.nearby[key] is Dictionary:
			return false
		var group: Dictionary = data.nearby[key]
		if not group.get("day") is int or group.day < 0 or not group.get("encountered") is bool:
			return false
		if not group.get("members") is Dictionary or group.members.size() > 7:
			return false
		for member in group.members:
			var saved = group.members[member]
			if not member is int or not saved is Dictionary or not _valid_snapshot(saved):
				return false
	return true


# Called only on the fresh landing. Defer physical placement to the first
# streaming pass, which has the saved player's actual ground and branches.
func restore_state(data: Dictionary) -> void:
	if not _awake.is_empty() or not valid_state(data):
		return
	var had_layout := not sites.is_empty()
	sites.clear()
	_index.clear()
	_nearby.clear()
	_scan_origin = Vector3.INF
	_known.clear()
	_explored.clear()
	_approaching.clear()
	# Keep already opened packs through Continue until the first stream.
	population_seed = data.seed
	_seconds = data.seconds
	var recoveries: Dictionary = data.get("recoveries", {})
	for key in data.families:
		var row: PackedFloat64Array = data.families[key]
		var site := Site.new()
		site.kind = key.x
		site.index = key.y
		site.anchor = Vector3(row[0], row[1], row[2])
		for i in range(3, row.size(), 4):
			var member := Life.new(int(row[i]), row[i + 1], row[i + 2])
			var flags := int(row[i + 3])
			member.female = bool(flags & 1)
			member.assigned = bool(flags & 2)
			member.lost = bool(flags & 4)
			var slot := Vector3i(key.x, key.y, site.family.size())
			member.recovery = recoveries.get(slot, Vector2.ZERO)
			site.family.append(member)
		if data.get("nests", {}).has(key):
			site.nest = Cycle.new()
			site.nest.restore(data.nests[key], site.family)
		_register(site)
	# Pre-gorilla saves only contain the original 122 species. Keep every
	# saved anchor and every individual, including the ones already lost.
	if had_layout and not data.families.keys().any(func(key): return key.x == H.GORILLA and key.y < 12):
		_layout(H.GORILLA)
	_resuming = data.nearby.duplicate()


# Protect trails before the first visibility/distance pass on Continue.
# Ordinary developer placements are temporary. A placed animal with an
# open trail has a saved individual identity until that trail ends.
func resume_trails(tracks: Array) -> void:
	_pending_trails.clear()
	_unplaced.clear()
	for t in tracks:
		if t.ready:
			continue
		var id := String(t.item.id).get_slice("/", 1).to_int()
		if not t.get("guest", false):
			_pending_trails[id] = t.item.kind
			continue
		var a := Animal.new()
		a.staged = true
		a.tracked = true
		a.young = t.item.young
		add_child(a)
		if not a.setup(forest, t.item.kind, t.at, id, 0):
			_unplaced[t.item.id] = a.life
			a.queue_free()
			continue
		if not a.branches and not a.swimmer:
			a.position = a._floor(t.at)
			a._target = a.position
		a.rotation.y = t.get("yaw", 0.)
		guests.append(a)
		voices.track(a)


# Only a confirmed saved individual that failed physical placement can use
# this fallback. Missing, eaten and already retired animals cannot pay twice.
func resolve_unplaced(id: String, collapsed: bool) -> bool:
	var member: Life = _unplaced.get(id)
	_unplaced.erase(id)
	if not member or member.lost or not collapsed:
		return false
	member.lost = true
	return true


func _resume_nearby() -> void:
	for key in _resuming:
		var site := _known[key]
		var group: Dictionary = _resuming[key]
		site.last_seen = group.day
		site.encountered = group.encountered
		for life in site.family:
			if group.members.has(life.individual):
				site.snapshots[life] = group.members[life.individual]
		_awake.append(site)
		_settle(site, group.day)
	_resuming.clear()
	_pending_trails.clear()


func _stream(eye: Vector3, day: int):
	if not _resuming.is_empty():
		_resume_nearby()
	if _last_day != day:
		_wandered.clear()
	_approaching.clear()
	_ahead = eye + _last_pos.direction_to(eye) * ARRIVAL_BAND if _last_pos.is_finite() else eye
	_last_pos = eye
	_last_day = day
	var days := Life.now(forest)
	var tick := floori(days * Cycle.STEPS)
	if tick != _family_tick:
		_family_tick = tick
		for site in _awake:
			if not site.residents.is_empty():
				_update_family(site, days)
		advance_guests(days + _preview_days, 24)
	active.clear()
	_companions.clear()
	for guest in guests:
		guest.visible = guest.tracked or eye.distance_squared_to(guest.position) <= ENCOUNTER * ENCOUNTER
		if guest.visible:
			if guest.asleep_since >= 0.:
				guest.resume_after(_seconds - guest.asleep_since)
				guest.asleep_since = -1.
			active.append(guest)
		elif guest.asleep_since < 0.:
			guest.asleep_since = _seconds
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
			if animal.tracked:
				distance = 0.
				break
			distance = minf(distance, eye.distance_to(animal.position))
		if distance > KEEP:
			site.remembered.clear()
			site.snapshots.clear()
			site.last_seen = site.day
			for animal in site.residents:
				var snapshot := _snapshot(animal, site)
				site.remembered.append(snapshot.location)
				site.snapshots[animal.life] = snapshot
				_homes.erase(animal)
				animal.queue_free()
			if not site.remembered.is_empty():
				_nearby.erase(Vector2i((Vector2(site.anchor.x, site.anchor.z) / CELL).floor()))
			if day == site.day and not site.remembered.is_empty():
				# A scattered herd can span a cell boundary. Any returning
				# member can lead the player back to the same group.
				for saved in site.remembered:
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
			_wake_near(_near_sites(key, eye), eye, day)
			if _wandered.has(key):
				_wake_near(_wandered[key], eye, day)
	_release_unused()
	var edge := maxf(absf(eye.x), absf(eye.z)) > EDGE_START
	for site in _awake:
		if site.residents.is_empty():
			continue
		# A guide must keep moving even when one companion has just
		# crossed the fog line. Use live positions, never the home site.
		if not site.encountered:
			for animal in site.residents:
				if (
					animal.position.distance_squared_to(eye) <= 20. * 20.
					or animal._memory > 0.
					or animal.mind.hunt.seen.is_finite()
				):
					site.encountered = true
					break
		var reach := ENCOUNTER
		if not site.encountered:
			reach = _range(site.kind, eye) if edge else _ranges[site.kind]
		var awake := false
		for animal in site.residents:
			var d2 := eye.distance_squared_to(animal.position)
			# The outer edge of the streamed ground isn't circular. Freeze
			# beyond the last loaded stand to avoid running through its trees.
			animal.visible = animal.tracked or (d2 <= reach * reach and (d2 < 64. * 64. or _loaded(animal)))
			if animal.visible:
				active.append(animal)
				awake = true
		if not awake:
			if site.asleep < 0.:
				site.asleep = _seconds
			continue
		for animal in site.residents:
			if site.asleep >= 0.:
				animal.resume_after(_seconds - site.asleep)
			if not animal.visible:
				_companions.append(animal)
		site.asleep = -1.


func _loaded(animal: Animal) -> bool:
	if not "ground" in forest:
		return true
	var cell := Vector2i(
		floori(animal.position.x / forest.TILE), floori(animal.position.z / forest.TILE)
	)
	return forest.ground.has(cell)


func footfall(at: Vector3, surface: String):
	var volume: float = STEP_GAIN.get(surface, 1.0)
	volume *= forest.player.noise_gain()
	var mask: float = 1.0 + forest.weather.rain * 0.78 + forest.weather.breeze.strength * 0.12
	for animal in active:
		animal.hear(at, volume / mask)
	forest.river_life.footfall(at, volume / mask)
	forest.shoals.footfall(at, volume / mask)


func _physics_process(delta: float):
	if not forest:
		return
	_step += delta
	if _step < 1.0 / 30.0:
		return
	var dt := _step
	_step = 0.0
	var tick_start := Time.get_ticks_usec() if _prepared.size() < _approaching.size() else -1
	_seconds += dt
	_feeding_sites(dt)
	var player = forest.player
	var pos: Vector3 = player.position
	var day: int = forest.clock.day
	# A pursuit can leave the active area even if the observer stands still.
	_resident_check -= dt
	if _resident_check <= 0. or _last_day != day or pos.distance_squared_to(_last_pos) > 4.0:
		tick_start = -1
		_stream(pos, day)
		_resident_check = 1.
	_scent_time -= dt
	if player.flying:
		_trail.clear()
	elif _scent_time <= 0:
		_scent_time = 0.44
		_trail.push_front(Vector4(pos.x, pos.y, pos.z, 1.0))
		if _trail.size() > 10:
			_trail.pop_back()
	var wind = forest.weather.breeze
	var gust: Vector2 = wind.strength * wind.direction * dt
	for i in _trail.size():
		_trail[i] += Vector4(gust.x, 0, gust.y, -dt * 0.216)
	# Slow, low movement presents a smaller visual target. Footfalls
	# still travel independently through the hearing channel above.
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	if player.camera.position.y < 1.24:
		speed *= 0.32
	var light: float = forest.sun_level
	var eye: Vector3 = player.camera.global_position
	defence.update(self, dt)
	for animal in _companions:
		animal.nav.advance(animal)
		animal.accumulated += dt
		if animal.accumulated >= 0.24:
			animal.tick(animal.accumulated, Vector3(1000, 1000, 1000), 0., light, _trail)
			animal.accumulated = 0.
	# Captures can remove a neighbour during tick. Do not skip its successor.
	for animal: Animal in active.duplicate():
		if animal.dead:
			continue
		if animal.staged and not animal.tracked and forest.inventory.visible:
			continue
		animal.nav.incremental = true
		animal.nav.advance(animal)
		# Distant residents still move, but need fewer animation updates.
		animal.accumulated += dt
		var d2 := animal.position.distance_squared_to(eye)
		var urgent := animal.state in [Animal.FLEE, Animal.WATCH] or animal.mind.hunt.rushing
		var interval := 0. if animal.defence or d2 < 19. * 19. else (0.10 if urgent or d2 < 36. * 36. else 0.18)
		if animal.accumulated >= interval:
			animal.tick(
				animal.accumulated,
				Vector3(1000, 1000, 1000) if player.flying else eye,
				speed,
				light,
				_trail,
				pos
			)
			animal.accumulated = 0.0
	voices.mix(eye, dt)
	if tick_start >= 0 and Time.get_ticks_usec() - tick_start < QUIET_TICK_US:
		_prepare_arrival()

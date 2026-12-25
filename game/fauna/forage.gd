extends Node3D
## Food is attached to the same plants and trees used for cover and perching.
## Only the nearby 12 m squares visited by a query or a view need an index.
const Timber := preload("res://forest/trees.gd")
const Canopy := preload("res://forest/river_trees.gd")
const Flora := preload("res://forest/flora.gd")
const Art := preload("res://fauna/forage_art.gd")
const CELL := 12.
const DRAW := 21.
enum {
	FIG,
	PALM,
	MUSANGA,
	POD,
	TERMITE,
	FUNGI,
	ANTS,
	TRACK,
	HOOF,
	CACHE,
	GRASS,
	SHOOT,
	BROWSE,
	ROOT,
	BERRY,
	FISH,
	AQUATIC
}
const NAMES := [
	"fallen fig",
	"oil palm fruit",
	"Musanga fruit",
	"split seed pod",
	"termites",
	"forest mushrooms",
	"ants in deadwood",
	"small mammal tracks",
	"hoofprints",
	"cached rodent",
	"grass and sedges",
	"tender shoots",
	"broadleaf browse",
	"rhizomes",
	"forest berries",
	"fish",
	"aquatic invertebrates"
]
const COOLDOWN := [104., 115., 91., 130., 48., 125., 43., 0., 0., 130., 42., 53., 68., 108., 88., 25., 22.]


class Patch:
	var at: Vector3
	var food: int
	var reach2: float
	var yaw: float
	var basis := Basis.IDENTITY
	var aligned := false

	func _init(p: Vector3, item: int, spread: float, angle := 0.):
		at = p
		food = item
		reach2 = spread * spread
		yaw = angle


var _world
var _cells := {}
var _spent := {}
var _owners := {}
var _close := {}
var _check := PhysicsShapeQueryParameters3D.new()
var _headroom := PhysicsRayQueryParameters3D.new()
var _elapsed := 0.
var _prune := 0.
var _last_eye := Vector3.INF
var _batches: Array[MultiMesh] = []


func setup(world) -> void:
	_world = world
	_headroom.collision_mask = 1
	_headroom.hit_from_inside = true
	_check.collision_mask = 1
	_check.shape = SphereShape3D.new()
	_check.shape.radius = 0.20
	for item in GRASS:
		var a := Art.new(217 + item * 31)
		match item:
			FIG:
				a.fruit(["ca3851", "ec7354", "8ca134", "9b3057"], 4, Vector3(.049, .044, .045))
			PALM:
				a.fruit(["cd3026", "e75117", "a62e36", "efa428"], 7, Vector3(.028, .036, .022))
			MUSANGA:
				a.fruit(["bd9b3e", "e89d2b", "9baa31"], 3, Vector3(.046, .034, .067))
			POD:
				a.seeds()
			TERMITE:
				a.nest()
			FUNGI:
				a.fungus()
			ANTS:
				a.gallery()
			CACHE:
				a.cache_meal()
			TRACK, HOOF:
				a.spoor(item == HOOF)
		a.coarse.clear()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = a.mesh()
		_batches.append(batch)
		var stand := MultiMeshInstance3D.new()
		stand.multimesh = batch
		if "wood" in world:
			stand.material_override = world.wood
		stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stand)
	_process(0.)


static func key(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func _process(delta: float) -> void:
	if not _world:
		return
	_elapsed += delta
	_prune -= delta
	if _prune <= 0.:
		_prune = 2.
		for point in _spent.keys():
			if _spent[point] <= _elapsed:
				_spent.erase(point)
				_last_eye = Vector3.INF
	if "player" not in _world or not _world.player:
		return
	var eye: Vector3 = _world.player.position
	if _last_eye.distance_squared_to(eye) < 9.:
		return
	_last_eye = eye
	var cell := key(eye)
	if _close.size() > 512:
		_close.clear()
	for k: Vector2i in _cells.keys():
		if k.distance_squared_to(cell) > 64 or _owners[k] != _stand(k):
			_close.clear()
			_cells.erase(k)
			_owners.erase(k)
	_draw_near(eye)


func _draw_near(eye: Vector3) -> void:
	var shown: Array[Array] = []
	for item in _batches.size():
		shown.append([])
	for patch in nearby(eye, DRAW):
		if (
			patch.food >= GRASS
			or (patch.food in [FIG, PALM, MUSANGA, POD, FUNGI, CACHE] and not available(patch.at))
		):
			continue
		var p := patch.at
		# A mushroom's surface normal stays fixed for the life of its patch.
		if not patch.aligned:
			var normal := Vector3.UP
			if _world.has_method("height_at"):
				normal.x = (_world.height_at(p.x - .14, p.z) - _world.height_at(p.x + .14, p.z)) / .28
				normal.z = (_world.height_at(p.x, p.z - .14) - _world.height_at(p.x, p.z + .14)) / .28
			patch.basis = Basis(Quaternion(Vector3.UP, normal.normalized())) * Basis(Vector3.UP, patch.yaw)
			patch.aligned = true
		shown[patch.food].append(Transform3D(patch.basis, p))
	for item in shown.size():
		var batch := _batches[item]
		var count := shown[item].size()
		if batch.instance_count < count:
			batch.instance_count = nearest_po2(count)
		for i in count:
			batch.set_instance_transform(i, shown[item][i])
		batch.visible_instance_count = count


# Resolve the triangular terrain used by the collision mesh. Small seeds
# need more accurate placement than the continuous relief function.
static func ground(world, p: Vector3) -> Vector3:
	if world.has_method("surface_point"):
		return world.surface_point(p)
	if not world.has_method("height_at"):
		return p
	var base := (Vector2(p.x, p.z) * 2.).floor() * .5
	var t := (Vector2(p.x, p.z) - base) * 2.
	var mid := base + (Vector2.RIGHT if t.x > t.y else Vector2.DOWN) * .5
	p.y = world.height_at(base.x, base.y) * (1. - maxf(t.x, t.y))
	p.y += world.height_at(mid.x, mid.y) * absf(t.x - t.y)
	p.y += world.height_at(base.x + .5, base.y + .5) * minf(t.x, t.y)
	return p


func _place(items: Array[Patch], cell: Vector2i, point: Vector3, food: int, yaw: float) -> void:
	if key(point) != cell:
		return
	# Check a short spiral under the crown, preferring visible ground
	# between buttresses, never on top of an obstacle or the landing.
	var best := INF
	var chosen := Vector3.INF
	for i in 6:
		var q := point + Vector3.FORWARD.rotated(Vector3.UP, yaw + 2.4 * i) * (.22 * i)
		if key(q) != cell or (absf(q.x) < 2.4 and absf(q.z - 31.25) < 3.5):
			continue
		if maxf(absf(q.x), absf(q.z)) > preload("res://forest/country.gd").LIMIT:
			continue
		var p := ground(_world, q)
		if p.y < .025:
			continue
		var density := 0.
		if _world.has_method("height_at") and is_inside_tree():
			_check.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * .27)
			if not get_world_3d().direct_space_state.intersect_shape(_check, 1).is_empty():
				continue
			_headroom.from = p + Vector3.UP * .71
			_headroom.to = p + Vector3.UP * .02
			if not get_world_3d().direct_space_state.intersect_ray(_headroom).is_empty():
				continue
			if (
				food == TERMITE
				and _world.has_method("path_distance")
				and _world.path_distance(p.x, p.z) < .87
			):
				continue
			if "flora" in _world and _world.flora:
				density = _world.flora.cover_at(p, p.y + .08)
		if density < best:
			best = density
			chosen = p
		if best < .25:
			break
	if chosen.is_finite():
		var reach := .36 if food in [PALM, MUSANGA, FIG, POD] else .48
		items.append(Patch.new(chosen, food, reach, yaw))


func _trees(items: Array[Patch], cell: Vector2i, center: Vector3):
	if "boughs" not in _world or not _world.boughs:
		return
	# Include trunks across a cell edge. Only the square containing the
	# fruit owns it. The hash never consumes placement or movement RNG.
	for tree in _world.boughs.nearby(center, 12.):
		var base: Vector3 = tree.pose.origin
		var code := absi(hash(base))
		var angle := float(code % 6283) * .001
		var radius := minf(3.3, tree.width + 1.2 + float(code % 14) * .092)
		var fruit := -1
		match tree.kind:
			Canopy.FIG:
				fruit = FIG
			Canopy.OIL:
				fruit = PALM
			Timber.MUSANGA:
				fruit = MUSANGA
			Timber.MBAU, Timber.JULBERNARDIA, Timber.CYNOMETRA:
				if code % 3 == 0:
					fruit = POD
		if fruit >= 0:
			var start := Vector3.FORWARD.rotated(Vector3.UP, angle)
			_place(items, cell, base + start * radius, fruit, angle)
			if fruit != POD:
				_place(items, cell, base - start * radius * .82, fruit, angle + 1.3)
		var roll := code % 100
		if roll in [53, 54, 55]:
			var direction := Vector3.RIGHT.rotated(Vector3.UP, angle)
			_place(items, cell, base + direction * radius, CACHE, angle)
		elif roll < 53:
			var kind := (
				TERMITE
				if roll < 9
				else (ANTS if roll < 28 else (FUNGI if roll < 43 else (TRACK if roll < 48 else HOOF)))
			)
			var d := Vector3.RIGHT.rotated(Vector3.UP, angle)
			_place(items, cell, base + d * radius * .9, kind, angle * .58)


func _plants(items: Array[Patch], cell: Vector2i, field: Flora, center: Vector3):
	var a := field._bin(center - Vector3(6., 0., 6.))
	var b := field._bin(center + Vector3(6., 0., 6.))
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			for i in field._bins.get(Vector2i(x, y), []):
				var pose := field._poses[i]
				var p := pose.origin
				if key(p) != cell:
					continue
				var form := field._instances[i].z
				var reach := clampf(Flora.WIDTH[form] * pose.basis.x.length() * .78 + .17, .32, 1.42)
				match form:
					Flora.PLUME, Flora.SEDGE, Flora.TUSSOCK:
						items.append(Patch.new(p, GRASS, reach))
					Flora.SEEDLING, Flora.ROSETTE, Flora.FERN, Flora.ASPLENIUM, Flora.LILY:
						items.append(Patch.new(p, SHOOT, reach))
					Flora.COFFEE, Flora.POLLIA:
						items.append(Patch.new(p, BERRY, minf(reach, .71)))
					_:
						var form_height: float = Flora.HEIGHT[form] * pose.basis.y.length()
						items.append(Patch.new(p, BROWSE if form_height > .89 else SHOOT, reach))
						if form in [Flora.PADDLE, Flora.PURPLE, Flora.GINGER]:
							items.append(Patch.new(p, ROOT, .37))


# A distant animal can search the next square before its plants stream
# in. Invalidate cached positions when the owning stand is replaced.
func _stand(k: Vector2i) -> int:
	if "outlying" in _world:
		var stand = _world.outlying.get(Vector2i((Vector2(k) * .5).floor()))
		if is_instance_valid(stand):
			return stand.get_instance_id()
	return 0


func cell_items(k: Vector2i) -> Array[Patch]:
	if _cells.has(k):
		return _cells[k]
	var items: Array[Patch] = []
	var c := (Vector2(k) + Vector2.ONE * .5) * CELL
	var center := Vector3(c.x, 0., c.y)
	_trees(items, k, center)
	if "flora" in _world and _world.flora is Flora:
		var plants: Flora = _world.flora
		_plants(items, k, plants, center)
		var patch := Vector2i((c / 24.).floor())
		if plants.patches.has(patch):
			_plants(items, k, plants.patches[patch], center)
	_owners[k] = _stand(k)
	_cells[k] = items
	return items


# Path prediction makes many successive muzzle queries in the same
# few metres. Cache an expanded neighbourhood, then apply exact distances
# to its candidates. Consumption is checked separately at every bite.
func nearby(p: Vector3, radius: float) -> Array[Patch]:
	if radius > 1.5:
		return _region(p, radius)
	var bucket := Vector3i((p / 3.).floor())
	if not _close.has(bucket):
		var center := (Vector3(bucket) + Vector3.ONE * .5) * 3.
		_close[bucket] = _region(center, 4.11)
	var found: Array[Patch] = []
	for item: Patch in _close[bucket]:
		if p.distance_squared_to(item.at) <= radius * radius:
			found.append(item)
	return found


func _region(p: Vector3, radius: float) -> Array[Patch]:
	var hits: Array[Patch] = []
	var extent := Vector3(radius, 0., radius)
	var lo := key(p - extent)
	var hi := key(p + extent)
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			for item in cell_items(Vector2i(x, z)):
				if p.distance_squared_to(item.at) <= radius * radius:
					hits.append(item)
	return hits


func available(pos: Vector3) -> bool:
	return not _spent.has(pos) or _spent[pos] <= _elapsed


# An animal can be slightly off centre when its muzzle meets the food.
# Use the position of the actual resource as a shared, reload-stable key.
func spend(pos: Vector3, food: String) -> Vector3:
	var item := NAMES.find(food)
	if item < 0 or COOLDOWN[item] <= 0.:
		return Vector3.INF
	var until: float = _elapsed + COOLDOWN[item]
	if item in [FISH, AQUATIC]:
		if not available(water_key(pos)):
			return Vector3.INF
		_spent[water_key(pos)] = until
		return pos
	var best := INF
	var point := Vector3.INF
	for patch in nearby(pos, 1.5):
		if patch.food != item or not available(patch.at):
			continue
		var d := pos.distance_squared_to(patch.at) / patch.reach2
		if d < best and d < 1.:
			point = patch.at
			best = d
	if point.is_finite():
		_spent[point] = until
		if item < GRASS and pos.distance_squared_to(_last_eye) < DRAW * DRAW:
			_last_eye = Vector3.INF
	return point


static func water_key(p: Vector3) -> Vector3:
	return Vector3(floorf(p.x), -20., floorf(p.z))

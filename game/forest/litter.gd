extends Node3D
## Evergreen litter falls in drifts under the mbau. At the edge of the river,
## twigs and leaves are caught in a thin strand along the high-water mark.
const Brush := preload("res://forest/brush.gd")
const Walker := preload("res://walker.gd")
const COPPER := ["7d4642", "71393b", "985041", "ab5636", "663542", "4e3443", "dd7833"]
const HUMUS := ["593342", "4f3553", "66383c", "452c3e", "794141", "794023", "34283c"]
const CELL := 10
const LEAVES := "res://forest/landing_leaves.res"
var _tiles := {}
var _grid := {}
var _rng := RandomNumberGenerator.new()
var patches := {}
var _world
var mat: ShaderMaterial

# Keep one packed list of loose blade positions and a spatial index of
# leaf IDs. No per-leaf objects except for the few currently in flight.
const BLADE_VERTICES := 12
const DECK := Rect2(-2.25, 28.0, 4.5, 6.5)
var _deck_start := 0
var _centers := PackedVector2Array()
var _offsets := PackedInt32Array()
var _owners: Array[ArrayMesh] = []
var _points := PackedVector3Array()


class Flight:
	var id: int
	var origin: Vector2
	var takeoff: PackedVector3Array
	var target: Vector2
	var landing := PackedVector3Array()
	var axis: Vector3
	var duration: float
	var rise: float
	var yaw: float
	var age := 0.0

	func pose() -> PackedVector3Array:
		var t := minf(1.0, age / duration)
		var across := 1.0 - pow(1.0 - t, 3.0)
		var arc := 4.0 * t * (1.0 - t)
		var center := origin.lerp(target, across)
		# A clipped edge twists in the slipstream, with less free motion
		# for a heavy wet leaf. Both excursions vanish at touchdown.
		var flutter := sin(t * TAU) * arc * yaw
		center += Vector2(axis.z, -axis.x) * (flutter * rise * .58)
		# Rotate the same blade around its centre. Only the final height
		# of each vertex adapts to the new patch of ground.
		var roll := Basis(axis, .64 * flutter)
		var pivot := lerpf(takeoff[4].y, landing[4].y, across)
		var result := PackedVector3Array()
		for i in takeoff.size():
			var v := Vector2(takeoff[i].x, takeoff[i].z) - origin
			v = v.rotated(yaw * across)
			var h := lerpf(takeoff[i].y, landing[i].y, across)
			var offset := roll * Vector3(v.x, h - pivot, v.y)
			result.append(Vector3(center.x, pivot + rise * arc, center.y) + offset)
		return result


var _meshes := {}
var _loose := {}
var _airborne: Array[Flight] = []


func _rest(id: int) -> void:
	var cell := Vector2i(_centers[id].floor())
	if not _loose.has(cell):
		_loose[cell] = []
	_loose[cell].append(id)


# Only count settled blades. A scuffed leaf contributes at its new location
# after it lands. Five nearby blades are enough to indicate a thick drift.
func density_at(p: Vector2) -> float:
	var density := 0.
	for part in _neighbours(p):
		density += part.density_at(p)
		if density >= 1.:
			return 1.
	for z in range(floori(p.y - 0.8), floori(p.y + 0.8) + 1):
		for x in range(floori(p.x - 0.8), floori(p.x + 0.8) + 1):
			var cell := Vector2i(x, z)
			if not _loose.has(cell):
				continue
			for id in _loose[cell]:
				var d2 := p.distance_squared_to(_centers[id])
				density += 0.2 * (1. - smoothstep(0.09, 0.64, d2))
				if density >= 1.:
					return 1.
	return density


# Outline of the loose leaf in the packed 4 x 3 blade mesh.
const EDGE := [0, 3, 6, 9, 11, 8, 5, 2]
const REACH := 0.46


func _under_sole(id: int, at: Vector3, facing: Vector2) -> bool:
	# Project the blade into the shoe's local unit ellipse. This also
	# catches a clipped tip when the centre of the leaf is outside the sole.
	var outline := PackedVector2Array()
	var side := facing.orthogonal()
	for k in EDGE:
		var p := _points[id * BLADE_VERTICES + k] - at
		var v := Vector2(p.x, p.z)
		outline.append(Vector2(v.dot(side) / 0.066, v.dot(facing) / 0.142))
	for k in outline.size():
		var nearest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, outline[k - 1], outline[k])
		if nearest.length_squared() <= 1.0:
			return true
	return Geometry2D.is_point_in_polygon(Vector2.ZERO, outline)


func footfall(at: Vector3, direction: Vector3, facing := Vector3.ZERO, wetness := 0.0) -> bool:
	var step := Vector2(direction.x, direction.z)
	var speed := step.length()
	if speed < 0.05:
		return false
	var forward := step / speed
	var shoe := forward if facing.is_zero_approx() else Vector2(facing.x, facing.z).normalized()
	var center := Vector2(at.x, at.z)
	for part in _neighbours(center):
		if part.footfall(at, direction, facing, wetness):
			return true
	var count := 0
	var touched := false
	for z in range(floori(center.y - REACH), floori(center.y + REACH) + 1):
		for x in range(floori(center.x - REACH), floori(center.x + REACH) + 1):
			var cell := Vector2i(x, z)
			if not _loose.has(cell):
				continue
			var pile: Array = _loose[cell]
			for i in range(pile.size() - 1, -1, -1):
				var id: int = pile[i]
				var offset := _centers[id] - center
				if (
					offset.length_squared() > REACH * REACH
					or absf(_points[id * BLADE_VERTICES + 4].y - at.y) > .09
					or not _under_sole(id, at, shoe)
				):
					continue
				touched = true
				if _scuff(id, forward, offset, speed, wetness):
					pile.remove_at(i)
					count += 1
					if count == 4:
						_grid.clear()
						return true
	_grid.clear()
	return touched


func _scuff(id: int, forward: Vector2, offset: Vector2, speed: float, wetness: float) -> bool:
	var side := forward.orthogonal()
	var impulse := clampf(speed / Walker.WALK, 0.56, 1.25) * (1.0 - 0.58 * wetness)
	var flank := side.dot(offset)
	var clip := smoothstep(.01, .16, absf(flank))
	var lateral := signf(flank) * lerpf(.035, .113, clip) * impulse
	var reach := _rand(0.076, 0.215) * impulse
	var target := _centers[id] + side * lateral + forward * reach
	if id >= _deck_start:
		if not DECK.grow(-0.13).has_point(target):
			return false
	elif not _land(target):
		return false
	var flight := Flight.new()
	flight.id = id
	flight.origin = _centers[id]
	flight.takeoff = _points.slice(id * BLADE_VERTICES, (id + 1) * BLADE_VERTICES)
	flight.target = target
	flight.axis = Vector3(forward.x, 0, forward.y)
	flight.duration = _rand(0.29, 0.39) * (1. - .35 * wetness)
	flight.rise = _rand(0.048, 0.067) * impulse
	flight.yaw = signf(flank) * (.16 + .46 * clip) * impulse
	for point in flight.takeoff:
		var from := Vector2(point.x, point.z)
		# Fit the new resting pose to the actual terrain triangles while
		# retaining the curl of the tip and the original raised margins.
		var lift := point.y - _on_ground(from, 0).y
		var to := target + (from - flight.origin).rotated(flight.yaw)
		flight.landing.append(_on_ground(to, lift))
	# A blade caught on a steep lip stays where it is if the new surface
	# would stretch or flatten its midrib.
	var length := flight.takeoff[1].distance_to(flight.takeoff[10])
	var end_length := flight.landing[1].distance_to(flight.landing[10])
	if absf(end_length - length) > 0.05 * length:
		return false
	_airborne.append(flight)
	return true


func advance(delta: float) -> void:
	for key in patches:
		if not patches[key]._airborne.is_empty():
			patches[key].advance(delta)
	for i in range(_airborne.size() - 1, -1, -1):
		var flight := _airborne[i]
		var id := flight.id
		flight.age += delta
		var points: PackedVector3Array
		if flight.age >= flight.duration:
			_centers[id] = flight.target
			points = flight.landing
			for j in BLADE_VERTICES:
				_points[id * BLADE_VERTICES + j] = points[j]
			_airborne.remove_at(i)
			_rest(id)
		else:
			points = flight.pose()
		# One 144-byte position update per flying blade, no tile rebuild.
		_owners[id].surface_update_vertex_region(0, _offsets[id], points.to_byte_array())


func _trail_litter(course: PackedVector2Array, outer: bool) -> void:
	for i in range(1, course.size()):
		var start := course[i - 1]
		var ahead := start.direction_to(course[i])
		var length := start.distance_to(course[i])
		var d := _rand(0.2, 1.4)
		while d < length:
			var p := start + ahead * d
			var side := ahead.orthogonal()
			var mbau: bool = _world.grove(p.x, p.y)
			var patch := p + side * _rand(-0.36, 0.36)
			if _land(patch):
				_drift(patch, mbau, _rng.randi_range(6, 11) if mbau else _rng.randi_range(3, 6))
			if outer:
				var shoulder := p + side * _pick(-1.0, 1.0) * _rand(0.95, 2.4)
				if _land(shoulder):
					_drift(shoulder, mbau, _rng.randi_range(3, 7))
			d += _rand(0.4, 1.3) if mbau else _rand(0.65, 2.1)


func setup(world) -> void:
	_world = world
	mat = world.material(preload("res://forest/litter.gdshader"))
	if ResourceLoader.exists(LEAVES):
		_restore(load(LEAVES))
		return
	_rng.seed = 34226713
	# Follow both shoulders, with broken patches crossing the actual trail.
	var course: PackedVector2Array = world.route
	for i in range(1, course.size()):
		var a := course[i - 1]
		var b := course[i]
		var side := a.direction_to(b).orthogonal()
		for j in ceili(a.distance_to(b) * 2.4):
			var p := a.lerp(b, _rng.randf()) + side * _pick(-1.0, 1.0) * _rand(0.7, 2.9)
			if not _land(p):
				continue
			var mbau: bool = world.grove(p.x, p.y)
			_drift(p, mbau, _rng.randi_range(5, 12) if mbau else _rng.randi_range(2, 6))
			if _rng.randf() < 0.19:
				_root(p, side.rotated(_rand(-0.9, 0.9)), false)

	for i in 355:
		var p := Vector2(_rand(-39.0, -12.0), _rand(-6.0, 17.0))
		if world.grove(p.x, p.y) and _land(p):
			_drift(p, true, _rng.randi_range(6, 13))
			if i % 11 == 0:
				_root(p, Vector2.from_angle(_rand(0, TAU)), false)

	for i in 175:
		var z := _rand(-46, 46)
		var x: float = world.river_x(z) + _pick(-1.0, 1.0) * (world.half_width(z) + _rand(0.04, 0.62))
		var p := Vector2(x, z)
		if _land(p):
			_drift(p, false, 3)
			if i % 3 == 0:
				_root(p, Vector2(world.river_x(z + 0.5) - world.river_x(z), 0.5).normalized(), true)

	# Curled, sunstruck edges on the approach. Leave the middle lane open.
	for p in [Vector2(-2.82, 24.6), Vector2(-1.78, 25.3), Vector2(-0.75, 27.6)]:
		_drift(p, true, 10)
	_trail_litter(course, false)
	_trail_litter(world.extension, true)
	_trail_litter(world.frontier, true)
	_trail_litter(world.expeditions[0], true)
	# The deck leaves use the same sole contact as the trail leaves.
	_deck_start = _centers.size()
	for i in 46:
		var p := Vector2(_rand(-2.06, 2.06), _rand(28.2, 34.3))
		if _rng.randf() < 0.7:
			p.x = _rand(1.42, 2.08) * signf(p.x)
		var tint := Color("78323f").lerp(Color("c47126"), _rng.randf())
		_husk(_tile(p), p, Vector2.from_angle(_rand(0, TAU)), tint, false, false)
	_finish()


func _neighbours(p: Vector2) -> Array:
	var result := []
	if patches.is_empty():
		return result
	var start := Vector2i(((p - Vector2.ONE * 2.) / _world.TILE).floor())
	var end := Vector2i(((p + Vector2.ONE * 2.) / _world.TILE).floor())
	for j in range(start.y, end.y + 1):
		for i in range(start.x, end.x + 1):
			var key := Vector2i(i, j)
			if patches.has(key):
				result.append(patches[key])
	return result


# Distant trails get their own loose leaves when their terrain loads.
# A blade remains owned by its original tile while it tumbles across a seam.
func scatter(world, key: Vector2i, shared: ShaderMaterial):
	_world = world
	mat = shared
	_rng.seed = 75577 + key.x * 31513 + key.y * 61363
	var origin: Vector2 = Vector2(key) * world.TILE
	for i in 105:
		var p: Vector2 = origin + Vector2(_rng.randf(), _rng.randf()) * world.TILE
		if maxf(absf(p.x), absf(p.y)) < 198.:
			continue
		var d: float = world.path_distance(p.x, p.y)
		if d > 2.12 and i > 6:
			continue
		if not _land(p) or world.country.clearing(p) < 14.:
			continue
		_drift(p, i % 4 == 0, _rng.randi_range(3, 7))
	_deck_start = _centers.size()
	_finish()


# The export stores the original vertices once per tile. Rebuild private,
# writable surfaces and the loose leaf lookup for each new walk so a footstep
# never writes to a shared resource. Remote tiles still use scatter().
func _restore(data: Resource) -> void:
	# A footfall draws its lift, travel and duration from the same sequence
	# as generation. Resume at the first draw after the last deck leaf.
	_rng.state = data.get_meta("motion_state")
	var tiles: Array = data.get_meta("tiles")
	var meshes: Array[ArrayMesh] = []
	for arrays in tiles:
		var mesh := ArrayMesh.new()
		_make_tile(mesh, arrays)
		meshes.append(mesh)
	_centers = data.get_meta("centers")
	_offsets = data.get_meta("offsets")
	_deck_start = data.get_meta("deck")
	var owners: PackedInt32Array = data.get_meta("owners")
	for i in owners.size():
		var tile := owners[i]
		var first := _offsets[i] / 12
		var points: PackedVector3Array = tiles[tile][Mesh.ARRAY_VERTEX]
		_points.append_array(points.slice(first, first + BLADE_VERTICES))
		_owners.append(meshes[tile])
		_rest(i)


func _arrays(brush: Brush) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = brush.v
	arrays[Mesh.ARRAY_NORMAL] = brush.n
	arrays[Mesh.ARRAY_TEX_UV] = brush.uv
	arrays[Mesh.ARRAY_COLOR] = brush.color
	arrays[Mesh.ARRAY_INDEX] = brush.idx
	return arrays


func _make_tile(mesh: ArrayMesh, arrays: Array) -> void:
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE
	)
	var batch := MeshInstance3D.new()
	batch.mesh = mesh
	batch.extra_cull_margin = 1.9
	batch.material_override = mat
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.visibility_range_end = 23.0
	add_child(batch)


func _finish():
	for brush in _tiles.values():
		_make_tile(_meshes[brush], _arrays(brush))
	_tiles.clear()
	_meshes.clear()
	_grid.clear()


func _rand(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func _pick(a: float, b: float) -> float:
	return a if _rng.randi() % 2 == 0 else b


func _land(p: Vector2) -> bool:
	if p.distance_squared_to(_world.DOME) < 625.0 or p.distance_squared_to(_world.BAI) < 324.0:
		return false
	return not (absf(p.x) < 2.6 and absf(p.y - 31.25) < 3.7) and _world.height_at(p.x, p.y) > 0.005


func _tile(p: Vector2) -> Brush:
	var key := Vector2i((p / CELL).floor())
	if not _tiles.has(key):
		_tiles[key] = Brush.new(_rng.randi())
		_meshes[_tiles[key]] = ArrayMesh.new()
	return _tiles[key]


func _height(q: Vector2) -> float:
	if not _grid.has(q):
		_grid[q] = _world.height_at(q.x * 0.5, q.y * 0.5)
	return _grid[q]


func _on_ground(p: Vector2, lift: float) -> Vector3:
	if DECK.has_point(p):
		return Vector3(p.x, 0.55 + lift, p.y)
	# Match the two triangles in basin.grid exactly, even on steep banks.
	var q := (p * 2.0).floor()
	var f := p * 2.0 - q
	var middle := q + (Vector2.RIGHT if f.x > f.y else Vector2.DOWN)
	var y := _height(q) * (1.0 - maxf(f.x, f.y)) + _height(middle) * absf(f.x - f.y)
	y += _height(q + Vector2.ONE) * minf(f.x, f.y)
	return Vector3(p.x, y + lift, p.y)


func _drift(p: Vector2, mbau: bool, count: int) -> void:
	var brush := _tile(p)
	var palette := COPPER if mbau else HUMUS
	for i in count:
		var q := p + Vector2.from_angle(_rand(0, TAU)) * _rand(0, 0.44)
		var tone := Color(palette[_rng.randi() % palette.size()])
		_husk(brush, q, Vector2.from_angle(_rand(0, TAU)), tone, false, mbau)
	if mbau and _rng.randf() < 0.17:
		_husk(brush, p, Vector2.from_angle(_rand(0, TAU)), Color("985338"), true, true)


func _husk(brush: Brush, p: Vector2, d: Vector2, tone: Color, pod: bool, mbau: bool) -> void:
	var first := brush.v.size()
	var steps := 7 if pod else 3
	var length := _rand(0.44, 0.64) if pod else _rand(0.18, 0.4)
	if DECK.has_point(p):
		length *= 0.59
	elif mbau and not pod:
		length *= 1.38
	var width := length * (_rand(0.12, 0.17) if pod else _rand(0.19, 0.33))
	var bend := _rand(-0.21, 0.21)
	var curl := _rand(0.005, 0.046)
	var y := _rand(0.031, 0.039) if pod else _rand(0.003, 0.014)
	tone.a = 0.55 if pod else 0.0
	var across := 5 if pod else 3
	for j in steps + 1:
		var t := float(j) / steps
		var w := pow(maxf(0.0, sin(t * PI)), 0.56) if pod else (1.0 if j == 1 else 0.79)
		if j == 0 or j == steps:
			w = 0.02
		var mid := p + d * (t - 0.5) * length + d.orthogonal() * w * bend * width
		var lift := y + curl * t * t * t
		for k in across:
			var u := k - (2.0 if pod else 1.0)
			if absf(u) > 1.0:
				u *= 0.47
			var edge := (0.047 if pod else 0.02 + u * bend * 0.10) * absf(u) * w
			var drop := pod and (k == 0 or k == across - 1)
			var pos := _on_ground(mid + d.orthogonal() * w * u * width, -0.012 if drop else lift + edge)
			brush.add(pos, Vector3.UP, u, t, tone)
			if k and j:
				brush.bridge(brush.v.size() - 1, across)
	if not pod:
		_centers.append(p)
		_points.append_array(brush.v.slice(first))
		_offsets.append(first * 12)  # Uncompressed three-float position stream.
		_owners.append(_meshes[brush])
		_rest(_centers.size() - 1)


func _root(p: Vector2, d: Vector2, dry: bool) -> void:
	var brush := _tile(p)
	var radius := _rand(0.016, 0.044) if dry else _rand(0.04, 0.079)
	var length := _rand(0.4, 1.05) if dry else _rand(0.88, 2.2)
	var points := []
	var widths := []
	var tone := Color("926450") if dry else Color("483045")
	for j in 7:
		var t := j / 6.0
		d = d.rotated(_rand(-0.4, 0.4))
		p += d * length / 6.0
		var lift := radius * (0.45 if dry else 0.7 * sin(PI * t) - 0.52)
		points.append(_on_ground(p, lift))
		widths.append(radius * (1.0 - t * 0.77))
		if j == 2:
			var branch := d.rotated(_pick(-0.74, 0.74)) * length * 0.18
			brush.limb(
				[points[j], _on_ground(p + branch, 0.035), _on_ground(p + branch * 1.8, 0.0)],
				[radius * 0.56, radius * 0.42, 0.008],
				tone,
				4
			)
	brush.limb(points, widths, tone, 5)

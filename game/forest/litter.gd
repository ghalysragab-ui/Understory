extends Node3D
## Evergreen litter falls in drifts under the mbau. At the edge of the river,
## twigs and leaves are caught in a thin strand along the high-water mark.
const Brush := preload("res://forest/brush.gd")
const COPPER := ["7d4642", "71393b", "985041", "ab5636", "663542", "4e3443", "dd7833"]
const HUMUS := ["593342", "4f3553", "66383c", "452c3e", "794141", "794023", "34283c"]
const CELL := 10
var _tiles := {}
var _grid := {}
var _rng := RandomNumberGenerator.new()
var _world


func setup(world) -> void:
	_world = world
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
	var mat: ShaderMaterial = world.material(preload("res://forest/litter.gdshader"))
	for brush in _tiles.values():
		var batch := MeshInstance3D.new()
		batch.mesh = brush.mesh()
		batch.material_override = mat
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.visibility_range_end = 23.0
		add_child(batch)
	_tiles.clear()
	_grid.clear()


func _rand(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func _pick(a: float, b: float) -> float:
	return a if _rng.randi() % 2 == 0 else b


func _land(p: Vector2) -> bool:
	return not (absf(p.x) < 2.6 and absf(p.y - 31.25) < 3.7) and _world.height_at(p.x, p.y) > 0.005


func _tile(p: Vector2) -> Brush:
	var key := Vector2i((p / CELL).floor())
	if not _tiles.has(key):
		_tiles[key] = Brush.new(_rng.randi())
	return _tiles[key]


func _height(q: Vector2) -> float:
	if not _grid.has(q):
		_grid[q] = _world.height_at(q.x * 0.5, q.y * 0.5)
	return _grid[q]


func _on_ground(p: Vector2, lift: float) -> Vector3:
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
	var steps := 7 if pod else 3
	var length := _rand(0.44, 0.64) if pod else _rand(0.18, 0.4)
	if mbau and not pod:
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

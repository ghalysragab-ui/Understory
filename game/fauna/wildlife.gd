extends Node3D
## Home sites stay put for a whole calendar day, including trips away and back.
## Only nearby residents need a rig. Streaming is independent of the sight test.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Timber := preload("res://forest/trees.gd")
const STEP_GAIN := {
	"boards": 1.19, "soil": 0.83, "water": 1.18, "sand": 0.64, "litter": 1.14, "wet_litter": 0.79
}
var forest
var voices := preload("res://fauna/voices.gd").new()
# Each new walk has a different population. R and time presets keep it intact.
var population_seed: int = randi()
var sites: Array[Site] = []
var active: Array[Animal] = []
var _last_pos := Vector3.INF
var _last_day := -1
var _step := 0.0
var _trail: Array[Vector4] = []
var _scent_time := 0.0


class Site:
	var kind: int
	var index: int
	var anchor: Vector3
	var perches := PackedVector3Array()
	var day := -1
	var residents: Array[Animal] = []


func setup(world):
	forest = world
	add_child(voices)
	forest.player.listen.connect(voices.start)
	for kind in H.IDS.size():
		for index in H.HOMES[kind].size():
			var xy: Array = H.HOMES[kind][index]
			var site := Site.new()
			site.kind = kind
			site.index = index
			site.anchor = forest.floor_point(xy[0], xy[1])
			if kind == H.SQUIRREL or kind == H.HORNBILL:
				site.perches = _branches(site.anchor, kind == H.HORNBILL, index)
			sites.append(site)


# Pick trunks on the edges of a crossing. The new limbs are ordinary bark
# geometry attached to those trunks, and remain in the world on empty days.
func _branches(at: Vector3, high: bool, seed_offset: int) -> PackedVector3Array:
	var result := PackedVector3Array()
	var cell := Vector2i(floori(at.x / 24), floori(at.z / 24))
	var starts: Array[Vector3] = []
	for branch in 2 if high else 1:
		var best := INF
		var point := Vector3.ZERO
		var radius := 0.0
		for j in range(-1, 2):
			for i in range(-1, 2):
				var block = forest.solids.get(cell + Vector2i(i, j))
				if not block:
					continue
				for collider in block.get_children():
					var cylinder = collider.shape
					if not cylinder is CylinderShape3D or cylinder.radius < 0.23 or cylinder.height < 5.5:
						continue
					var foot: Vector3 = collider.position - Vector3.UP * (cylinder.height * 0.5 - 0.5)
					var d := at.distance_to(foot)
					if d < 2.25 or d > 20.0:
						continue
					if branch and (foot - at).normalized().dot((starts[0] - at).normalized()) > -0.35:
						continue
					if d < best:
						best = d
						point = foot
						radius = cylinder.radius
		if best == INF:
			break
		starts.append(point)
		var dir := Vector3(at.x - point.x, 0, at.z - point.z).normalized()
		var side := dir.cross(Vector3.UP)
		var height := (3.42 + branch * 0.65 if high else 1.96) + sin(seed_offset * 3.3) * 0.26
		var base := point + Vector3.UP * height
		var elbow := dir * (radius + 0.35)
		var end := dir * (radius + 1.45)
		var wood := Timber.new(9000 + seed_offset * 3 + branch)
		wood.limb(
			[
				-Vector3.UP * 0.54,
				elbow,
				end - dir * 0.21,
				end + dir * 0.14,
				end + dir * 0.50 + side * 0.21 + Vector3.UP * 0.23
			],
			[0.15, 0.092, 0.084, 0.074, 0.008],
			Timber.ROOT,
			8
		)
		wood.limb(
			[
				elbow,
				elbow + side * 0.57 + Vector3.UP * 0.25,
				elbow + side * 0.99 + dir * 0.27 + Vector3.UP * 0.38
			],
			[0.065, 0.038, 0.006],
			Timber.BARK
		)
		for k in 4:
			wood.leaf(
				elbow + side * 0.92 + dir * 0.23 + Vector3.UP * 0.36,
				k * 1.56,
				0.32,
				0.079,
				0.1,
				Color(0.12, 0.34, 0.19, 0.2)
			)
		var perch = forest.fixed(wood, base)
		perch.visibility_range_end = 60.0
		if not high:
			result.append(base + elbow + Vector3.UP * 0.088)
		result.append(base + end + Vector3.UP * 0.066)
	return result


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
	if site.kind == H.GUINEAFOWL or site.kind == H.HOG:
		flock = rng.randi_range(2, 3) if site.kind == H.GUINEAFOWL else 2
	for member in flock:
		var animal := Animal.new()
		add_child(animal)
		animal.group = site.residents
		if not animal.setup(forest, site.kind, site.anchor, site.perches, rng.randi(), member):
			animal.queue_free()
			continue
		voices.track(animal)
		site.residents.append(animal)
		if member > 0 and site.residents.size() > 1:
			animal.leader = site.residents[0]


func _stream(eye: Vector3, day: int):
	_last_pos = eye
	_last_day = day
	active.clear()
	for site in sites:
		var distance := eye.distance_to(site.anchor)
		var reach := 28.0 if site.kind in [H.MOUSE, H.SHREW, H.SQUIRREL] else 54.0
		# Never reroll a visible group when the clock crosses midnight.
		if site.day != day and (site.day < 0 or distance > reach + 8):
			if distance > reach + 8:
				for animal in site.residents:
					animal.queue_free()
				site.residents.clear()
				site.day = -1
				continue
			_settle(site, day)
		for animal in site.residents:
			animal.visible = distance <= reach
			if animal.visible:
				active.append(animal)


func footfall(at: Vector3, surface: String):
	var volume: float = STEP_GAIN.get(surface, 1.0)
	volume *= clampf(forest.player.velocity.length() / 1.65, 0.40, 1.32)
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
	if _scent_time <= 0:
		_scent_time = 0.44
		_trail.push_front(Vector4(pos.x, pos.y, pos.z, 1.0))
		if _trail.size() > 10:
			_trail.pop_back()
	var wind = forest.weather.breeze
	for i in _trail.size():
		var gust: Vector2 = wind.strength * wind.direction * dt
		_trail[i] += Vector4(gust.x, 0, gust.y, -dt * 0.216)
	var speed: float = player.get_real_velocity().length()
	var light: float = forest.sun_level
	var eye: Vector3 = player.camera.global_position
	for animal in active:
		# Distant residents still move, but need fewer animation updates.
		animal.accumulated += dt
		var far := animal.position.distance_squared_to(eye) > 19.0 * 19.0
		if not far or animal.accumulated >= 0.10:
			animal.tick(animal.accumulated, eye, speed, light, _trail)
			animal.accumulated = 0.0
	voices.mix(eye, dt)

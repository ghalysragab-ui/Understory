extends Node3D
## River visitors. A short section of river is active around the walker.
## No physics bodies or scene nodes per swimmer. One draw per species.

const NAMES := ["Congo tetra", "African tigerfish", "Peters’ elephantnose"]
const IDS := ["phenacogrammus_interruptus", "hydrocynus_vittatus", "gnathonemus_petersii"]
const NOTES := [
	"A copper streak flashes through blue scales as the shoal turns in the shallows.",
	"Dark lines run along silver flanks. Look for a red forked tail in the current.",
	"A long chin probes the bed. Weak electric pulses help this fish find food in murky water."
]
enum { TETRA, TIGER, ELEPHANTNOSE }
const Lodge := preload("res://forest/lodge.gd")
const Life := preload("res://fauna/life.gd")
const Family := preload("res://fauna/river_families.gd")
const LENGTH := [.153, .65, .292]
const CRUISE := [.32, .72, .22]
const DEPTH := [.14, .37, .62]
const SCALES := preload("res://fauna/river_scales.gd")
const Zones := preload("res://fauna/inner_zones.gd")
const INTERVAL := 14.
const RANGE := 19.
const THINK := .14


class Fish:
	var kind: int
	var family: Family
	var nursery: Vector3
	var position: Vector3
	var size: float
	var phase: float
	var beat: float
	var yaw: float
	var velocity: Vector3
	var offset: Vector3
	var target: Vector3
	var flight := 0.
	var fed := 0.
	var key: Vector2i

	func pose() -> Transform3D:
		var pitch := clampf(velocity.y * .52, -.26, .26)
		var shape := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
		return Transform3D(shape.scaled(Vector3.ONE * size), position)


class School:
	var members: Array[Fish]
	var vacant: Array[Fish]
	var anchor: Vector3
	var course: float
	var direction: float


var fish: Array[Fish]
var observed_young := false
var observed_fish: Fish
var framing := 0.
var _taken := {}
var _schools: Dictionary[Vector2i, School]
var _batches: Array[MultiMesh]
var _surfaces: Array[SCALES.Surface] = []
var _world
var _think := 0.
var _ripple_at := Vector3.ZERO
var _ripple_sq := 0.
var _last_stream := Vector3.INF
var _seed := -1
var _grown_at := -1.


func setup(world):
	_world = world
	for kind in NAMES.size():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.use_colors = true
		batch.mesh = SCALES.new().build(kind)
		_surfaces.append(SCALES.Surface.new(batch.mesh))
		batch.instance_count = 96
		for i in batch.instance_count:
			batch.set_instance_color(i, Color.WHITE)
		batch.visible_instance_count = 0
		var layer := MultiMeshInstance3D.new()
		layer.multimesh = batch
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.extra_cull_margin = .5
		add_child(layer)
		_batches.append(batch)
	_process(0.)


# Keep the shoal simulation at its ordinary size while the view changes.
func magnify(extra: float) -> void:
	for batch in _batches:
		batch.mesh.surface_get_material(0).set_shader_parameter("mirage", extra)


func _process(delta: float):
	# The title scene exists before Continue restores the selected walk.
	if _seed != _world.wildlife.population_seed:
		_seed = _world.wildlife.population_seed
		_schools.clear()
		fish.clear()
		_last_stream = Vector3.INF
	var player_at: Vector3 = _world.player.position
	if player_at.distance_squared_to(_last_stream) >= 4.:
		_stream(player_at)
		_last_stream = player_at
	var now := Life.now(_world)
	if now != _grown_at:
		for school: School in _schools.values():
			_grow(school, now)
		_grown_at = now
	if fish.is_empty():
		_ripple_sq = 0.
		return
	_think -= delta
	if _think <= 0.:
		_think = THINK
		for school: School in _schools.values():
			_steer(school, player_at)
		_ripple_sq = 0.
	var dt := minf(delta, .1)
	var counts := [0, 0, 0]
	for f in fish:
		_swim(f, dt)
		var batch := _batches[f.kind]
		var i: int = counts[f.kind]
		batch.set_instance_transform(i, f.pose())
		batch.set_instance_custom_data(i, Color(f.beat, f.phase, 0., 1.))
		counts[f.kind] += 1
	for k in NAMES.size():
		_batches[k].visible_instance_count = counts[k]


static func body_frame(kind: int) -> Transform3D:
	var radii := Vector3(SCALES.WIDTH[kind] * .83, SCALES.HEIGHT[kind] * .83, .283)
	return Transform3D(Basis.IDENTITY.scaled(radii * Zones.ORB_SCALE), Vector3(0., .009, -.157))


# The head ring bends with the same wave as the rendered fish. Its orb
# already overlaps the body orb, so there is no gap to bridge with pearls.
static func yellow_frame(kind: int, beat: float) -> Transform3D:
	var ring := SCALES.HEAD_RING
	var center := SCALES.bend(Vector3(0., ring.y, ring.x), beat)
	var radius: float = 2. * SCALES.WIDTH[kind] * ring.z * .22 * Zones.ORB_SCALE * Zones.YELLOW_SCALE
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * radius), center)


func zone_color(f: Fish, camera: Camera3D) -> int:
	if not f or f not in fish or not f.family:
		return -1
	var view := (global_transform * f.pose()).affine_inverse() * camera.get_camera_transform()
	var head := yellow_frame(f.kind, f.beat)
	var origin := view.origin - view.basis.z * camera.near
	if Zones.project(origin, -view.basis.z, head.origin, head.basis.get_scale()).length_squared() <= 1.:
		return Zones.YELLOW
	var coord := _surfaces[f.kind].inside(view, camera.near, f.beat)
	# The rest-space hull uses a unit length and species-specific aspect.
	var body := body_frame(f.kind)
	return Zones.at((coord - body.origin) / body.basis.get_scale())


func _stream(at: Vector3):
	for key: Vector2i in _schools.keys():
		if at.distance_squared_to(_schools[key].anchor) > (RANGE + 5.) ** 2:
			for f in _schools[key].members:
				fish.erase(f)
			_schools.erase(key)
	if fish.is_empty():
		for batch in _batches:
			batch.visible_instance_count = 0
	if absf(at.x - _world.river_x(at.z)) > _world.half_width(at.z) + 50.:
		return
	var row := floori(at.z / INTERVAL)
	for i in range(row - 2, row + 3):
		for lane: int in [-1, 0, 1]:
			var key := Vector2i(lane, i)
			if _schools.has(key):
				continue
			# Stagger bank shoals and channel patrols along each bend.
			var z := (i + .56 + lane * .18) * INTERVAL
			var width: float = _world.half_width(z)
			var x: float = _world.river_x(z) + lane * maxf(width - 2.3, width * .47)
			var anchor := Vector3(x, 0, z)
			if at.distance_squared_to(anchor) > RANGE * RANGE:
				continue
			var kind := TIGER if lane == 0 else TETRA
			if lane != 0 and posmod(i + lane, 3) == 1:
				kind = ELEPHANTNOSE
			var depth: float = -_world.surface_point(anchor).y
			if depth < (.48 if kind == TIGER else .27):
				continue
			_add_school(key, kind, anchor, depth)


func _add_school(key: Vector2i, kind: int, at: Vector3, depth: float):
	var rng := RandomNumberGenerator.new()
	var reach: int = hash(key) ^ _world.wildlife.population_seed
	rng.seed = reach
	var group := School.new()
	group.anchor = at
	group.direction = 1. if rng.randf() > .5 else -1.
	group.course = rng.randf_range(0., TAU)
	var n := rng.randi_range(8, 13) if kind == TETRA else (2 if kind == TIGER else 1)
	var spread := .93 if kind == TIGER else .47
	var now := Life.now(_world)
	for j in n:
		var f := Fish.new()
		f.kind = kind
		f.key = key
		f.phase = rng.randf()
		f.beat = rng.randf()
		f.family = Family.nursery(kind, reach, j, now)
		f.size = LENGTH[kind] * f.family.adult_scale * f.family.growth()
		f.yaw = group.course + rng.randf_range(-.29, .29)
		f.velocity = Vector3.FORWARD.rotated(Vector3.UP, f.yaw) * float(CRUISE[kind])
		var offset := Vector3(
			rng.randf_range(-1., 1.), rng.randf_range(-.06, .06), rng.randf_range(-1., 1.)
		)
		f.offset = offset * Vector3(spread, 1., spread * 1.65)
		f.position = at + f.offset
		f.position.y -= minf(DEPTH[kind], depth * .55)
		# Reserve enough depth for siblings of any adult build.
		if not _clear(f.position, LENGTH[kind] * 1.04):
			continue
		f.nursery = f.position
		if _taken.get(f.family.key(), 0.) > now:
			group.vacant.append(f)
		else:
			group.members.append(f)
			fish.append(f)
	_schools[key] = group
	_think = 0.


func _grow(group: School, now: float):
	# A captured fish leaves an open place until the next brood. Retaining
	# its schedule keeps an empty school from remaining empty forever.
	for i in range(group.vacant.size() - 1, -1, -1):
		var f := group.vacant[i]
		if now >= f.family.next_birth:
			group.vacant.remove_at(i)
			group.members.append(f)
			fish.append(f)
	for f in group.members:
		if f.family.progress == 1. and now < f.family.next_birth:
			continue
		var previous := f.family.individual
		f.family.advance(now)
		if previous != f.family.individual:
			f.position = f.nursery
			f.velocity = Vector3.ZERO
			f.flight = 0.
			f.fed = 0.
			_think = 0.
		f.size = LENGTH[f.kind] * f.family.adult_scale * f.family.growth()


func _clear(at: Vector3, size: float) -> bool:
	if _world.surface_point(at).y > minf(at.y - .26 * size, -.41 * size - .095):
		return false
	# The lodge and jetty have solid skirts extending below the surface.
	# A school cannot swim there or leave a pickup inside the foundation.
	if absf(at.z - Lodge.CENTRE.z) < 3.5 and Lodge.on_boards(Vector3(at.x, Lodge.CENTRE.y, at.z)):
		return false
	# Stones use the same footprint that diverts the current.
	if absf(at.z - 24.) < 42.:
		for stone: Vector3 in _world.stones:
			if (
				stone.z > 0
				and (
					Vector2(stone.x - at.x, stone.y - at.z).length_squared()
					< (stone.z + .36 * size) ** 2
				)
			):
				return false
	return true


func footfall(at: Vector3, volume: float) -> void:
	if not fish.is_empty():
		_ripple_at = at
		_ripple_sq = (4.6 if at.y < .04 else 3.) ** 2 * volume


func _disturbance(at: Vector3, visitor: Vector3) -> Vector3:
	if _world.player.flying:
		return Vector3.ZERO
	# A splash can travel farther than the silhouette above the bank.
	if _ripple_sq > 0. and at.distance_squared_to(_ripple_at) < _ripple_sq:
		return at - _ripple_at
	var gap_sq := at.distance_squared_to(visitor)
	if gap_sq > 2.1 ** 2:
		return Vector3.ZERO
	if visitor.y < .04 or gap_sq < 1. ** 2:
		return at - visitor
	var height: float = _world.player.camera.position.y
	var standing := smoothstep(_world.player.LOW, _world.player.EYE, height)
	var reach := lerpf(1.2, 2.1, standing)
	if gap_sq >= reach * reach:
		return Vector3.ZERO
	var cover: float = _world.flora.concealment(visitor, height, at)
	return at - visitor if gap_sq < (reach * (1. - .9 * cover)) ** 2 else Vector3.ZERO


func _steer(group: School, player: Vector3):
	if group.members.is_empty():
		return
	var kind := group.members[0].kind
	var reach := 3.6 if kind == TIGER else 1.64
	group.course += group.direction * THINK * float(CRUISE[kind]) / reach
	var bend := Vector3(sin(group.course) * .64, 0, cos(group.course))
	var waypoint := group.anchor + bend * reach
	var middle := Vector3.ZERO
	var heading := Vector3.ZERO
	for f in group.members:
		middle += f.position
		heading += f.velocity
	middle /= group.members.size()
	heading = heading.normalized()
	var giants = _world.get("river_life")
	var meal: Fish
	var hunter: Fish
	for f in group.members:
		var away := _disturbance(f.position, player)
		if giants:
			for giant in giants.active:
				if (
					giant.position.distance_squared_to(f.position)
					< (4. if giant.hippo else 2.6) ** 2
				):
					away += f.position - giant.position
		var chase := Vector3.ZERO
		if f.kind == TIGER and f.family.progress == 1. and f.fed <= 0. and f.position.distance_squared_to(group.anchor) < 36.:
			var prey := _nearest(f.position, 3.8, TETRA)
			if prey:
				chase = prey.position - f.position
				if chase.length_squared() < (.47 * f.size) ** 2 and not meal:
					meal = prey
					hunter = f
		elif f.kind == TETRA:
			var danger := _nearest(f.position, 1.6, TIGER)
			if danger:
				away += f.position - danger.position
		var spacing := Vector3.ZERO
		for neighbour in group.members:
			if neighbour == f:
				continue
			var diff := f.position - neighbour.position
			var d := diff.length()
			if d < 1.55 * f.size:
				spacing += diff.normalized() * (1.55 - d / f.size)
		var desired := waypoint + f.offset - f.position
		desired = desired.normalized() + .4 * heading + (middle - f.position).limit_length(.6)
		var speed: float = CRUISE[kind] * (.85 + .24 * f.phase)
		var depth: float = DEPTH[kind] - f.offset.y + .04 * sin(group.course * 3. + f.phase)
		if kind == ELEPHANTNOSE:
			depth = minf(1.1, -_world.surface_point(f.position).y - .13)
		if away.length_squared() > .001:
			f.flight = .82
			desired = away.normalized() * 3. + f.velocity.normalized()
		elif f.flight > 0.:
			desired = f.velocity.normalized()
		elif not chase.is_zero_approx():
			desired = chase
			depth = -f.position.y - chase.y
			speed *= 2.45
		if f.flight > 0.:
			speed *= 3.7
			depth += .17
		desired += spacing * 1.9
		desired.y = 0.
		desired = desired.normalized()
		if not _clear(f.position + desired * (.2 + .5 * f.size + .42 * speed), f.size):
			desired = (group.anchor - f.position).normalized()
			desired.y = 0.
		f.target = desired * speed
		f.target.y = clampf((-depth - f.position.y) * 2., -.38, .38)
	if meal:
		hunter.fed = 46.
		_remove(meal)


func _swim(f: Fish, dt: float):
	f.flight = maxf(0., f.flight - dt)
	f.fed = maxf(0., f.fed - dt)
	var yaw := atan2(-f.target.x, -f.target.z)
	f.yaw = rotate_toward(f.yaw, yaw, dt * (9. if f.flight > 0. else 4.))
	var speed := Vector2(f.target.x, f.target.z).length()
	var desired := Vector3(-sin(f.yaw) * speed, f.target.y, -cos(f.yaw) * speed)
	f.velocity = f.velocity.lerp(desired, 1. - exp(-dt * 8.))
	f.beat = fposmod(f.beat + dt * (.84 + minf(5., f.velocity.length() / f.size)), 1.)
	var next := f.position + dt * f.velocity
	next.y = minf(-.04 - f.size * .235, next.y)
	if _clear(next, f.size):
		f.position = next
	else:
		f.target = (f.position - _schools[f.key].anchor).normalized() * -.45
		f.target.y = .23
		f.velocity *= .65
		f.position.y = minf(-.04 - f.size * .235, f.position.y + .17 * dt)


func _nearest(at: Vector3, radius: float, kind := -1) -> Fish:
	var best: Fish
	var limit := radius * radius
	for f in fish:
		if kind != -1 and f.kind != kind:
			continue
		var d := f.position.distance_squared_to(at)
		if d < limit:
			limit = d
			best = f
	return best


func nearest_fish(point: Vector3, radius: float) -> Vector3:
	var found := _nearest(point, radius)
	return found.position if found else Vector3.INF


func bind_taken(taken: Dictionary) -> void:
	_taken = taken
	var now := Life.now(_world)
	for f in fish.duplicate():
		if _taken.get(f.family.key(), 0.) > now:
			_remove(f)


func collect(f: Fish) -> bool:
	if f not in fish or not f.family or not _schools.has(f.key):
		return false
	_taken[f.family.key()] = f.family.refill_at(Life.now(_world))
	_remove(f)
	return true


func _remove(f: Fish):
	fish.erase(f)
	_schools[f.key].members.erase(f)
	_schools[f.key].vacant.append(f)
	if fish.is_empty():
		for batch in _batches:
			batch.visible_instance_count = 0


func take_fish(point: Vector3, radius: float) -> bool:
	var found := _nearest(point, radius)
	if not found:
		return false
	_remove(found)
	return true


func observe(camera: Camera3D) -> int:
	observed_young = false
	observed_fish = null
	framing = 0.
	var eye := camera.global_position
	var front := -camera.global_basis.z
	var best := -1
	var nearest := 10.
	for f in fish:
		var ray := f.position - eye
		var along := ray.dot(front)
		if along <= 0. or along >= nearest or along > 5. + f.size * 7.:
			continue
		var offset := (ray - front * along).length()
		var radius := .29 * f.size + .045 * along
		if offset > radius:
			# At close range the front of a side-on fish can extend past
			# the usual framing circle. Include the animated head there.
			if offset > .5 * f.size:
				continue
			var ring := SCALES.HEAD_RING
			var head := f.pose() * SCALES.bend(Vector3(0., ring.y, ring.x), f.beat) - eye
			var head_radius: float = SCALES.WIDTH[f.kind] * ring.z * f.size
			if head.dot(front) <= 0. or head.cross(front).length_squared() > head_radius * head_radius:
				continue
		var query := PhysicsRayQueryParameters3D.create(eye, f.position, 1)
		if camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			best = f.kind
			observed_fish = f
			framing = maxf(0., 1. - offset / radius)
			observed_young = f.family != null and f.family.progress < 1.
			nearest = along
	return best

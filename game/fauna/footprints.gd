extends MultiMeshInstance3D
## One batch for recent contact marks. Sample actual stride phase, independent
## of the cause of a retreat, so a stationary animal never paints a trail.
const Animal := preload("res://fauna/animal.gd")
const H := Animal.H
const Country := preload("res://forest/country.gd")
const CAPACITY := 3072
const BACKTRACK_RANGE := 320.
const FADE_START := .60
const WEATHER_LANES := 16
const MAX_CONTACTS := 16
const CLOVEN := [
	H.DUIKER, H.HOG, H.YELLOW_BACK, H.BUFFALO, H.BONGO, H.OKAPI, H.BLUE_DUIKER, H.CHEVROTAIN,
	H.SITATUNGA, H.GIANT_HOG, H.BLACK_FRONT, H.BAY, H.WHITE_BELLY
]
enum { HOOF, PAW, ROUND, TOES, HAND, SMALL }
const SPREAD := [
	Vector2(.49, .65), Vector2(.68, .72), Vector2(.71, .78),
	Vector2(.85, 1.17), Vector2(.61, .83), Vector2(.75, 1.06)
]
var _world
var _running: Dictionary[int, Vector4] = {}
var _prints: Array[Print] = []
var _cursor := 0
var _budget := 0
var _elapsed := 0.
var _weather_time := 0.
var _lane := 0


class Print:
	var frame: Transform3D
	var color: Color
	var age := 0.
	var lifetime := 0.
	var checked_at := 0.

	func pigment() -> Color:
		var data := color
		data.a *= 1. - smoothstep(FADE_START, 1., age / lifetime)
		return data


func setup(world) -> void:
	_world = world
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = plane
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	material_override = ShaderMaterial.new()
	material_override.shader = preload("res://fauna/footprints.gdshader")
	material_override.set_shader_parameter("ink", preload("res://forest/ink.png"))


# Unit PlaneMesh. -Z is forward. Sample the actual terrain triangles on both
# axes to fit the local incline, even where the print spans a cell boundary.
static func ground_frame(world, at: Vector3, forward: Vector3, size: Vector2) -> Transform3D:
	var along := Vector3(forward.x, 0., forward.z).normalized()
	if along == Vector3.ZERO:
		along = Vector3.FORWARD
	var x := along.cross(Vector3.UP) * size.x * .5
	var z := -along * size.y * .5
	var side: Vector3 = world.surface_point(at + x) - world.surface_point(at - x)
	var back: Vector3 = world.surface_point(at + z) - world.surface_point(at - z)
	var normal := back.cross(side).normalized()
	var floor_at: Vector3 = world.surface_point(at)
	return Transform3D(Basis(side, normal, back), floor_at + Vector3.UP * .003)


static func soft_ground(world, point: Vector3) -> bool:
	if point.y <= .012 or world.surface_at(point) not in ["soil", "sand"]:
		return false
	# These two granite domes are part of the terrain itself. Individual
	# stones and raised roots cover marks naturally through depth testing.
	var p := Vector2(point.x, point.z)
	return (
		p.distance_squared_to(preload("res://forest/basin.gd").DOME) > 22. * 22.
		and p.distance_squared_to(Country.LANDMARKS["Crown Rock"]) > 29. * 29.
		and p.distance_squared_to(Country.LANDMARKS["Granite Steps"]) > 29. * 29.
	)


static func shape_for(kind: int) -> int:
	if kind in CLOVEN:
		return HOOF
	if kind == H.ELEPHANT:
		return ROUND
	if kind in H.BIRDS or kind in H.REPTILES or kind in H.FROGS:
		return TOES
	if kind in H.PRIMATES or kind in [H.CHIMP, H.LHOEST, H.GORILLA]:
		return HAND
	return SMALL if kind in H.SMALL or kind in [H.RAT, H.CANE_RAT] else PAW


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < 1. / 30.:
		return
	var eye: Vector3 = _world.player.position
	# Spread the full batch across about half a second of physics updates.
	# Each mark accounts for the exact elapsed time since its own touchdown.
	_fade(eye, _elapsed, _lane, WEATHER_LANES)
	_lane = (_lane + 1) % WEATHER_LANES
	_elapsed = 0.
	_budget = MAX_CONTACTS
	var running: Dictionary[int, Vector4] = {}
	for a: Animal in _world.wildlife.active:
		if (
			a.state != Animal.FLEE or not a.visible or a.dead
			or a.speed < .90 * H.BURST[a.kind] * a.natural_size
			or a.branches or a.swimmer or a.kind in H.SNAKES or a._arc > 0. or a._flight > 0.
			or (a._hop and a._hop.phase >= 0.)
		):
			continue
		var radius := minf(64., 24. + H.WIDTH[a.kind] * a.size * 190.)
		if a.position.distance_squared_to(eye) > radius * radius:
			continue
		var id := a.get_instance_id()
		if _running.has(id) and _budget:
			_contacts(a, _running[id])
		running[id] = Vector4(a.position.x, a.position.y, a.position.z, a._phase)
	_running = running


func _contacts(a: Animal, previous: Vector4):
	var start := Vector3(previous.x, previous.y, previous.z)
	var advance := a._phase - previous.w
	if advance <= 0. or advance > TAU * 3.:
		return
	var stride: float = H.STRIDE[a.kind] * a.size * H.EXTENSION[a.kind]
	var travel := a.position - start
	# Reject relocations and interrupted legs. Ground travel and the pose
	# phase must agree before interpolating any missed contacts.
	var meters := stride * advance / TAU
	if absf(travel.length() - meters) > .18 * meters + .004:
		return
	var forward := Vector3(travel.x, 0., travel.z).normalized()
	if forward == Vector3.ZERO:
		return
	var shape := shape_for(a.kind)
	var width: float = H.WIDTH[a.kind] * a.size
	var frog := a.kind in H.FROGS
	var spacing := TAU if frog else PI
	for step in range(floori(previous.w / spacing) + 1, floori(a._phase / spacing) + 1):
		var t := (step * spacing - previous.w) / advance
		var center := start.lerp(a.position, t)
		var side := 1. if step % 2 else -1.
		# At a bound the two feet in each pair land close together, with
		# one leading slightly. A bird or a walking-foot gait alternates.
		if shape in [HOOF, PAW] or frog:
			_press(center, forward, width, shape, side)
			var lead := .012 if frog else .068
			_press(center - forward * stride * lead, forward, width, shape, -side)
		else:
			_press(center, forward, width, shape, side)


func _press(at: Vector3, forward: Vector3, width: float, shape: int, side: float):
	if _budget <= 0:
		return
	_budget -= 1
	var offset := forward.cross(Vector3.UP) * width * .48 * side
	var center: Vector3 = _world.surface_point(at + offset)
	if not soft_ground(_world, center):
		return
	var point := Vector2(center.x, center.z)
	var damp: float = _world.weather.wetness_at(point)
	var spread: Vector2 = SPREAD[shape] * width
	var twist := side * (.064 + .086 * sin(point.dot(Vector2(19., -33.))))
	var frame := ground_frame(_world, center, forward.rotated(Vector3.UP, twist), spread)
	if frame.basis.y.y < .77:
		return
	# Large impressions can straddle a shallow ridge. Check the perimeter
	# before seating the rim, and never carry a print across the waterline.
	if spread.y > .25:
		var lift := 0.
		for i in 8:
			var edge := Vector2.from_angle(TAU * i / 8.) * .4
			var p := frame * Vector3(edge.x, 0., edge.y)
			var ground: Vector3 = _world.surface_point(p)
			if ground.y < .012:
				return
			lift = maxf(lift, ground.y - p.y)
		frame.origin.y += minf(lift, .011)
	# Slightly deeper in moist earth. Tiny paws leave much lighter marks.
	var size := smoothstep(.012, .21, width)
	var pressure := (.28 + .16 * size + .13 * damp) * (1. + .094 * cos(41. * point.y))
	var mark := Print.new()
	mark.frame = frame
	mark.checked_at = _weather_time
	mark.color = Color(shape * .1, .5 + .5 * side, damp, pressure)
	# Seconds of play. Deep impressions in moist soil hold their shape longer.
	mark.lifetime = 240. + 75. * size + 45. * damp
	if _prints.size() < CAPACITY:
		_cursor = _prints.size()
		_prints.append(mark)
		multimesh.visible_instance_count = _prints.size()
	else:
		# Thin the stored paths evenly under herd traffic instead of erasing
		# their beginnings. A stride coprime to CAPACITY visits every slot.
		_cursor = (_cursor + 97) % CAPACITY
		_prints[_cursor] = mark
	multimesh.set_instance_transform(_cursor, frame)
	multimesh.set_instance_custom_data(_cursor, mark.color)


func _fade(eye: Vector3, dt: float, start := 0, stride := 1):
	_weather_time += dt
	var i := start
	while i < _prints.size():
		var mark := _prints[i]
		var p := mark.frame.origin
		var elapsed := _weather_time - mark.checked_at
		mark.checked_at = _weather_time
		mark.age += elapsed * (1. + _world.weather.rain_at(Vector2(p.x, p.z)))
		if mark.age >= mark.lifetime or p.distance_squared_to(eye) > BACKTRACK_RANGE * BACKTRACK_RANGE:
			var last: Print = _prints.pop_back()
			if i >= _prints.size():
				break
			_prints[i] = last
			multimesh.set_instance_transform(i, last.frame)
			multimesh.set_instance_custom_data(i, last.pigment())
			# Process the swapped-in print before advancing to the next slot.
			continue
		if mark.age > FADE_START * mark.lifetime:
			multimesh.set_instance_custom_data(i, mark.pigment())
		i += stride
	if multimesh.visible_instance_count != _prints.size():
		multimesh.visible_instance_count = _prints.size()

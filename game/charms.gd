extends Node3D
## Echo Bloom records one animal. Sunvine also flowers around two nearby
## neighbours. Only the imprint travels home. The resident remains in the wild.
signal captured(animal)
signal feedback(message: String)

const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Art := preload("res://charm_art.gd")
const REACH := [0., 24., 36.]
const DELAY := [0., .8, 1.6]
const LIFETIME := .56
const LIGHT := [Color.WHITE, Color("5ffff3"), Color("ffd34a")]

var index := 0
var cooldown := 0.
var charge: float:
	get:
		return 1. - cooldown / _delay
var _delay := 1.
var _camera: Camera3D
var _wildlife
var _case := MeshInstance3D.new()
var _gem := MeshInstance3D.new()
var _trail := MeshInstance3D.new()
var _ribbon := ImmediateMesh.new()
var _chime := AudioStreamPlayer.new()
var _resources := {}
var _time := 0.
var _age := LIFETIME
var _points := PackedVector3Array()
var _flash := Color.WHITE
var _ray := PhysicsRayQueryParameters3D.new()


func setup(world) -> void:
	_camera = world.player.camera
	_wildlife = world.wildlife
	_ray.collision_mask = 1
	_ray.hit_from_inside = true
	for node: MeshInstance3D in [_case, _gem, _trail]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if node == _trail:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		node.material_override = mat
		node.hide()
		add_child(node)
	_trail.mesh = _ribbon
	_chime.volume_db = -17.
	add_child(_chime)
	set_process(false)


func equip(item: int) -> void:
	if item == index or item < 0 or item >= REACH.size():
		return
	index = item
	_case.visible = index > 0
	_gem.visible = index > 0
	if index:
		if not _resources.has(index):
			_resources[index] = [
				Art.new().build(index == 2, false),
				Art.new().build(index == 2, true),
				_tone(index == 2)
			]
		_case.mesh = _resources[index][0]
		_gem.mesh = _resources[index][1]
		_pose()
	# Changing charms must never reset a recharge or duplicate a cast.
	set_process(index > 0 or cooldown > 0.)


func _centre(a: Animal) -> Vector3:
	return a.to_global(Vector3.UP * (a._ear().y - a.position.y) * .69)


func _clear(from: Vector3, to: Vector3) -> bool:
	_ray.from = from
	_ray.to = to
	return get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


func _eligible(a: Animal) -> bool:
	return (
		is_instance_valid(a) and not a.dead and not a.is_queued_for_deletion()
		and a.is_visible_in_tree()
	)


func target() -> Animal:
	if not index:
		return null
	var best: Animal
	var score := INF
	var eye := _camera.global_position
	var direction := -_camera.global_basis.z
	for a: Animal in _wildlife.active:
		if not _eligible(a):
			continue
		var at := _centre(a)
		var delta := at - eye
		var depth := delta.dot(direction)
		if depth <= _camera.near or delta.length_squared() > REACH[index] * REACH[index]:
			continue
		# Keep even the smallest residents selectable. For larger figures
		# include their body width and the different heights of a resting pose.
		var radius := maxf(H.WIDTH[a.kind], H.HEIGHT[a.kind] * .38) * a.size
		var tolerance := radius + depth * .026
		var miss := (delta - direction * depth).length()
		if miss > tolerance:
			continue
		var cost := maxf(0., miss - radius) / depth + depth * .00012
		if cost < score and _clear(eye, at):
			best = a
			score = cost
	return best


func _spread(first: Animal) -> Array[Animal]:
	var found: Array[Animal] = []
	var at := _centre(first)
	var eye := _camera.global_position
	for a: Animal in _wildlife.active:
		if a == first or not _eligible(a):
			continue
		var p := _centre(a)
		if at.distance_squared_to(p) > 25. or eye.distance_to(p) > REACH[index]:
			continue
		if _camera.is_position_in_frustum(p) and _clear(at, p) and _clear(eye, p):
			found.append(a)
	found.sort_custom(func(a, b):
		return at.distance_squared_to(_centre(a)) < at.distance_squared_to(_centre(b))
	)
	return found.slice(0, 2)


func cast() -> bool:
	if not index:
		feedback.emit("Equip a charm at the trading desk")
		return false
	if cooldown > 0.:
		feedback.emit("Recharging")
		return false
	var first := target()
	if not first:
		feedback.emit("Centre a nearby animal in view")
		return false
	var recipients: Array[Animal] = [first]
	if index == 2:
		recipients.append_array(_spread(first))
	_delay = DELAY[index]
	cooldown = _delay
	_age = 0.
	_flash = LIGHT[index]
	_chime.stream = _resources[index][2]
	_chime.play()
	_points.clear()
	for a in recipients:
		# Bring the bloom to the near side of the figure so its own coat
		# cannot hide the petals. Keep the effect on the same sight line.
		var at := _centre(a)
		var radius := maxf(H.HEIGHT[a.kind], H.WIDTH[a.kind] * 2.) * a.size
		var eye := _camera.global_position
		_points.append(at.move_toward(eye, minf(radius, eye.distance_to(at) * .36)))
		# Reuse the same alarm, party response and return-to-cover behaviour
		# as any other close encounter. No damage or removal.
		a._notice(_camera.global_position, false, true)
		captured.emit(a)
	return true


func _process(delta: float) -> void:
	_time += delta
	cooldown = maxf(0., cooldown - delta)
	_age = minf(LIFETIME, _age + delta)
	if index:
		_pose()
	elif cooldown <= 0.:
		set_process(false)
	if _trail.visible or _age < LIFETIME:
		_ribbon.clear_surfaces()
		_trail.visible = _age < LIFETIME
		if _trail.visible:
			_draw_spell(_age / LIFETIME)


func _pose() -> void:
	var size := _camera.get_viewport().get_visible_rect().size
	var aspect := minf(1.9, size.x / size.y)
	var h := tan(deg_to_rad(_camera.fov * .5)) * .21
	var pulse := sin(PI * clampf(_age / .38, 0., 1.))
	var p := Vector3(h * (.56 * aspect - .14 * pulse), h * (-.58 + .095 * pulse), -.21)
	p.y += .0021 * sin(2.17 * _time)
	var gem := Basis(Vector3.UP, .17 * sin(_time * 1.7))
	var frame := Basis(Vector3.FORWARD, .12 * sin(_time) + .51 * pulse)
	var scale_factor := h * .151 * (1. + pulse * .2)
	var anchor := _camera.get_camera_transform().translated_local(p)
	_case.global_transform = anchor * Transform3D(frame.scaled(Vector3.ONE * scale_factor), Vector3.ZERO)
	var size_change := (.65 + .35 * charge) * (1. + .07 * sin(_time * 2.7))
	_gem.global_transform = anchor * Transform3D(
		gem.scaled(Vector3.ONE * scale_factor * size_change), -p * .03
	)


# Short ribbons and pollen are built only during a spell. They share one
# translucent surface and fade in world space, even after the animal moves.
func _draw_spell(t: float) -> void:
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var eye := _camera.global_position
	var right := _camera.global_basis.x
	var up := _camera.global_basis.y
	var light := Color(_flash, 1. - t * t)
	for i in _points.size():
		var from := _points[0] if i else _gem.global_position
		var to := _points[i]
		var radius := minf(1.25, eye.distance_to(to) * .068)
		var previous := from
		for j in range(1, 19):
			var u := float(j) / 18.
			var p := from.lerp(to, u)
			p += (up * .31 + right * .19 * sin(7. * u + t * 4.)) * radius * sin(PI * u)
			var across := (p - previous).cross(eye - p).normalized()
			var wide := minf(.04, eye.distance_to(p) * .0028) * (1. - t)
			_strip(previous, p, across * wide, light)
			_strip(previous, p, across * wide * 3., Color(_flash, light.a * .18))
			previous = p
		for j in 12:
			var a := TAU * j / 12. + t
			var axis := right * cos(a) + up * sin(a)
			var side := right * sin(a) - up * cos(a)
			var start := to + axis * radius * t
			var length := radius * (.42 if j % 2 else .68) * (1. - t)
			var mid := start + axis * length * .44
			_ribbon.surface_set_color(light)
			for signum: int in [-1, 1]:
				_ribbon.surface_add_vertex(start)
				_ribbon.surface_add_vertex(mid + side * length * .12 * signum)
				_ribbon.surface_add_vertex(start + axis * length)
	_ribbon.surface_end()


func _strip(a: Vector3, b: Vector3, side: Vector3, colour: Color) -> void:
	_ribbon.surface_set_color(colour)
	_ribbon.surface_add_vertex(a - side)
	_ribbon.surface_add_vertex(a + side)
	_ribbon.surface_add_vertex(b + side)
	_ribbon.surface_add_vertex(b + side)
	_ribbon.surface_add_vertex(b - side)
	_ribbon.surface_add_vertex(a - side)


# A short original pair of glass tones. No sample loop, no idle audio.
func _tone(sun: bool) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var frames := roundi(.52 * wave.mix_rate)
	data.resize(frames * 2)
	var hz := 523.25 if sun else 659.25
	for i in frames:
		var t := float(i) / wave.mix_rate
		var phase := TAU * hz * t
		var gain := smoothstep(0., .016, t) * exp(-8. * t) * (1. - smoothstep(.42, .52, t))
		var note := sin(phase) + .45 * sin(1.5 * phase) + .18 * sin(3.007 * phase)
		data.encode_s16(i * 2, roundi(note * gain * 12400.))
	wave.data = data
	return wave

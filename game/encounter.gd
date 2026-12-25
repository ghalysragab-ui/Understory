extends Node3D
## A ring-based arcade challenge. Selection and condition use the same
## screen-space marker for every pose. No anatomical regions or ballistics.
signal feedback(message: String)
signal changed
signal falling(animal, trail: Dictionary)
const Trade := preload("res://trade.gd")
const Animal := preload("res://fauna/animal.gd")
const H := Animal.H
const Prints := preload("res://fauna/footprints.gd")
const DELAY := .82
const MAX_TRAILS := 12
var book: Trade
var world
var art := preload("res://gear_art.gd").new()
var cooldown := 0.
var focus := 0.
var aiming := false
var zoom := 0.
var charge := -1.
var breath := 3.
var steady := false
var _exhausted := false
var _rest := 0.
var _natural_fov := 67.
var _observing := ""
var _observed := 0.
const ZOOM_FOV := [67., 53., 47., 32., 50., 0., 0., 0., 0., 0., 43., 41.]
const CHARGE_TIME := 1.1
var _camera: Camera3D
var _ray := PhysicsRayQueryParameters3D.new()
var _drops := preload("res://fauna/trail_drops.gd").new()
var _lines := MeshInstance3D.new()
var _mesh := ImmediateMesh.new()
var _update := 0.
var _age := 0.
var _players := {}
var _sounds := {}
var _sound := AudioStreamPlayer.new()


func setup(forest, ledger: Trade) -> void:
	world = forest
	book = ledger
	_camera = world.player.camera
	_natural_fov = _camera.fov
	_ray.collision_mask = 1
	_ray.hit_from_inside = true
	add_child(art)
	art.setup(world)
	_lines.mesh = _mesh
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lines.material_override = mat
	add_child(_lines)
	add_child(_drops)
	add_child(_sound)
	_sound.volume_db = -16.
	set_process(false)


func refresh() -> void:
	cancel_input()
	art.show_gear(book.equipped, book.finishes[book.equipped])
	set_process(true)


func _exit_tree() -> void:
	_slow(false)


func _slow(on: bool) -> void:
	if steady != on:
		steady = on
		Engine.time_scale = .4 if on else 1.


func cancel_input() -> void:
	_slow(false)
	aiming = false
	zoom = 0.
	charge = -1.
	_observing = ""
	_observed = 0.
	_camera.fov = _natural_fov
	art.set_focus(0., -1.)


func toggle_aim() -> void:
	aiming = book.equipped != 0 and not aiming
	if not aiming:
		_slow(false)


func primary(pressed: bool) -> void:
	if not book.equipped or cooldown > 0.:
		return
	if book.equipped in [1, 2, 10]:
		if pressed:
			charge = 0.
		elif charge >= 0.:
			var energy := charge
			charge = -1.
			attempt(energy)
	elif pressed:
		attempt()


func update_focus(seconds: float, held: bool) -> void:
	# This clock is real input time, independent of the environmental calendar.
	zoom = move_toward(zoom, 1. if aiming else 0., seconds * 5.5)
	if charge >= 0.:
		charge = minf(1., charge + seconds / CHARGE_TIME)
	if aiming and held and not _exhausted and breath > 0.:
		breath = maxf(0., breath - seconds)
		_rest = 1.1
		_exhausted = breath <= .0001
		_slow(not _exhausted)
	else:
		_slow(false)
		_rest = maxf(0., _rest - seconds)
		if not held:
			_exhausted = false
		if _rest <= 0.:
			breath = minf(book.breath_max(), breath + seconds * .67)
	var blend := smoothstep(0., 1., zoom)
	_camera.fov = lerpf(_natural_fov, ZOOM_FOV[book.equipped], blend)
	art.set_focus(zoom, charge)


func observe(animal: Animal, dt: float) -> void:
	if not animal or animal.kind in book.sightings:
		_observing = ""
		_observed = 0.
		return
	var item := Trade.Value.describe(animal)
	if _observing != item.id:
		_observing = item.id
		_observed = 0.
	_observed += dt
	if _observed >= (.325 if book.owns(Trade.LOUPE) else .65):
		item.young = animal.young
		if book.discover(item):
			changed.emit()


func _centre(a: Animal) -> Vector3:
	return a.to_global(Vector3.UP * (a._ear().y - a.position.y) * .69)


func target(energy := 1., sighting := false) -> Animal:
	focus = 0.
	if not book.equipped and not sighting:
		return null
	var stats := book.stats(book.equipped) if book.equipped else [24, 62, 0, 0]
	# Looking at a subject has the same reach with or without gear.
	var reach := 55. if sighting else float(stats[0]) * lerpf(.33, 1., energy)
	var best: Animal
	var score := INF
	var eye := _camera.global_position
	var direction := -_camera.global_basis.z
	for a: Animal in world.wildlife.active:
		if a.dead or not a.life or not a.is_visible_in_tree() or a.is_queued_for_deletion():
			continue
		var at := _centre(a)
		var offset := at - eye
		var depth := offset.dot(direction)
		if depth <= _camera.near or offset.length_squared() > reach * reach:
			continue
		var radius := maxf(H.WIDTH[a.kind], H.HEIGHT[a.kind] * .38) * a.size
		# Stability widens the forgiveness ring for tiny and moving figures.
		var tolerance: float = radius + depth * (.010 + .00029 * stats[1])
		var miss := (offset - direction * depth).length() / tolerance
		if steady:
			miss *= .79
		var cost := miss + depth * .0008
		if miss > 1. or cost >= score:
			continue
		_ray.from = eye
		_ray.to = at
		if get_world_3d().direct_space_state.intersect_ray(_ray).is_empty():
			best = a
			score = cost
			focus = 1. - miss
	return best


static func difficulty(item: Dictionary) -> float:
	return 31. + 33. * Trade.bulk(item) + float(item.kind % 5) * 3.


static func quality(wear: float) -> int:
	return 2 if wear < 23. else (1 if wear < 56. else 0)


func track_for(id: String) -> Dictionary:
	for trail in book.tracks:
		if trail.item.id == id:
			return trail
	return {}


func attempt(energy := 1.) -> void:
	if not book.equipped or cooldown > 0.:
		return
	var a := target(energy)
	if not a:
		feedback.emit("No wildlife in the ring")
		return
	var item := Trade.Value.describe(a)
	var trail := track_for(item.id)
	if trail.is_empty():
		for entry in book.pack + book.records + book.trophies:
			if entry.id == item.id:
				feedback.emit("Already collected")
				return
		if book.tracks.filter(func(t): return not t.ready).size() >= MAX_TRAILS:
			feedback.emit("Wait for an active trail to resolve")
			return
		item.young = a.young
		item.quality = 2
		item.taken = []
		trail = {"item": item, "wear": 0., "progress": 0., "left": 0., "points": PackedVector3Array(),
			"at": _surface(a.position), "ready": false}
		book.tracks.append(trail)
	if trail.ready:
		return
	item.young = a.young
	book.discover(item)
	cooldown = DELAY
	art.pulse()
	_cue()
	var stats := book.stats(book.equipped)
	trail.progress += lerpf(.30, 1., energy) * stats[2] * (.60 + .50 * focus) / difficulty(item)
	trail.wear += stats[3] + (1. - focus) * 43. + (9. if trail.left > 0. else 0.)
	trail.item.quality = quality(trail.wear)
	# Scale only the artwork by screen distance and individual size.
	var far := clampf(a.position.distance_to(_camera.global_position) / float(stats[0]), 0., 1.)
	var scale_hint: float = .83 + .085 * Trade.bulk(item) + .035 * (item.kind % 3)
	trail.trace = clampf(trail.progress * (1. - .26 * far) * scale_hint, .12, 1.)
	if trail.progress < .57:
		a.recover_for(clampf(trail.progress * 23. + item.kind % 3, 1., 14.))
	trail.left = clampf(14. - 8. * trail.progress + item.kind % 3, 5., 16.)
	_players[item.id] = a
	a.tracked = true
	trail.guest = a.staged
	trail.yaw = a.rotation.y
	a.react_to_encounter(_camera.global_position, trail.left)
	_mark(trail, a.position)
	if trail.progress >= 1.:
		_finish(trail, a)
	else:
		feedback.emit(item.name + " fled   ·   Follow the red trail")
		changed.emit()


func _surface(p: Vector3) -> Vector3:
	var at: Vector3 = world.surface_point(p)
	at.y = maxf(.01, at.y) + .006
	return at


func _mark(trail: Dictionary, p: Vector3) -> void:
	var at := _surface(p)
	trail.at = at
	var spacing := 1.4 if trail.progress < .57 else .68
	if trail.points.is_empty() or trail.points[-1].distance_squared_to(at) >= spacing * spacing:
		# Thin older contacts first. The start of a long run should still
		# be there when the player reaches it.
		if trail.points.size() >= 84:
			for i in range(55, 0, -2):
				trail.points.remove_at(i)
		trail.points.append(at)


func _finish(trail: Dictionary, a: Animal) -> void:
	if not world.wildlife.harvest(a, _begin_fall.bind(a, trail)):
		return
	_players.erase(trail.item.id)
	trail.ready = true
	trail.left = 58.
	Trade.Decay.stamp(trail.item, Animal.Life.now(world))
	book.award(trail.item, "encounter")
	feedback.emit("Hunted   ·   " + trail.item.name + "   ·   Walk up to collect")
	changed.emit()


func _begin_fall(a: Animal, trail: Dictionary) -> void:
	a.tracked = false
	trail.yaw = a.rotation.y
	falling.emit(a, trail)


func _advance(trail: Dictionary, dt: float) -> void:
	if trail.ready:
		if not trail.points.is_empty():
			var point := Vector2(trail.at.x, trail.at.z)
			var water: float = world.weather.rain_at(point) if world.weather is Node else world.weather.rain
			trail.left -= dt * (1. + water)
			if trail.left <= 0.:
				trail.points.clear()
		return
	var a = _players.get(trail.item.id)
	if not is_instance_valid(a):
		# Reconnect by saved identity after Continue. A streamed-out animal
		# cannot be converted into an extra trophy while it lives off screen.
		for candidate in world.wildlife.active:
			if candidate.kind == trail.item.kind and candidate.life and Trade.Value.describe(candidate).id == trail.item.id:
				a = candidate
				_players[trail.item.id] = a
				a.tracked = true
				a.react_to_encounter(_camera.global_position, trail.left)
				break
	trail.left -= dt
	if not is_instance_valid(a) or a.dead or a.is_queued_for_deletion():
		if trail.left <= 0. or (is_instance_valid(a) and a.dead):
			if is_instance_valid(a) and not a.dead:
				a.end_encounter()
			_release(trail)
		return
	trail.yaw = a.rotation.y
	_mark(trail, a.position)
	if trail.left > 0. and a.position.distance_squared_to(world.player.position) < 36. * 36.:
		var interval := .48 if trail.progress < .57 else .18
		if fmod(_age, interval) < dt:
			var height: float = H.HEIGHT[a.kind] * a.size
			var side: float = .42 * H.WIDTH[a.kind] * a.size
			var from: Vector3 = a.position + Vector3.UP * height * .48
			from += a.basis.x * (side if sin(29. * _age) > 0. else -side)
			_drops.shed(from, trail.at.y, trail.get("trace", .5))
	if trail.left > 0.:
		return
	# A partial score can resolve after a chase. Light contact fades away.
	if trail.progress >= .57 and a in world.wildlife.active:
		_finish(trail, a)
	else:
		a.end_encounter()
		_release(trail)


func _release(trail: Dictionary) -> void:
	var a = _players.get(trail.item.id)
	if is_instance_valid(a):
		a.tracked = false
	_players.erase(trail.item.id)
	book.tracks.erase(trail)
	feedback.emit(trail.item.name + "   ·   Trail lost")
	changed.emit()


func _process(dt: float) -> void:
	cooldown = maxf(0., cooldown - dt)
	_age += dt
	_update += dt
	if _update < .10:
		return
	var elapsed := _update
	_update = 0.
	for trail in book.tracks.duplicate():
		_advance(trail, elapsed)
	if _mesh.get_surface_count():
		_mesh.clear_surfaces()
	if book.tracks.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for trail in book.tracks:
		if trail.get("loaded", false) or trail.item.id == book.dragging:
			continue
		var points: PackedVector3Array = trail.points
		var fade := clampf(trail.left / 16., .04, 1.) if trail.ready else 1.
		var intensity: float = trail.get("trace", .5)
		var minor: bool = trail.progress < .57
		for i in points.size():
			var p := points[i]
			if p.distance_squared_to(world.player.position) > 62. * 62.:
				continue
			var on_deck := absf(p.x) < 2.25 and absf(p.z - 31.25) < 3.25
			if not on_deck and p.y <= .017:
				continue
			var direction := p - points[i - 1] if i else Vector3.FORWARD
			var variation := .82 + .24 * sin(37. * i + trail.item.kind)
			var radius := (.034 if minor else .071) * variation * (.74 + intensity)
			var frame := Prints.ground_frame(world, p, direction, Vector2.ONE * radius * 2.)
			# At the landing the visible surface is timber above the terrain.
			if on_deck:
				frame.origin.y = .56
				frame.basis = Basis(Vector3.UP, atan2(-direction.x, -direction.z))
				frame.basis = frame.basis.scaled(Vector3(radius * 2., 1., radius * 2.))
			var alpha := fade * lerpf(.81, 1., float(i + 1) / points.size())
			var tint := Color("c62a33" if minor else "ef3438", alpha)
			_stain(frame, tint, i)
			count += 1
		if trail.ready and not book.falling.has(trail.item.id) and trail.at.distance_squared_to(world.player.position) < 32. * 32.:
			var c: Vector3 = trail.at + Vector3.UP * (.74 + .045 * sin(3. * _age))
			var right := _camera.global_basis.x
			_diamond(c, right * .066, Vector3.UP * .102, Color("ffce68"))
			_diamond(c + _camera.global_basis.z * .01, right * .038, Vector3.UP * .061, Color("603326"))
			count += 1
	# An ImmediateMesh must have vertices to close the surface.
	if not count:
		_diamond(Vector3.DOWN * 100., Vector3.ZERO, Vector3.ZERO, Color.TRANSPARENT)
	_mesh.surface_end()


# Scalloped edges break up the silhouette. Use the slope of the ground
# under the mark, keeping each spot pinned to the same patch of terrain.
func _stain(frame: Transform3D, tint: Color, index: int) -> void:
	var x := frame.basis.x * .85
	var y := frame.basis.z
	var at := frame.origin + Vector3.UP * .009
	var rim := Color("651128", tint.a * .84)
	var a := at + x
	for i in range(1, 14):
		var phase := TAU * i / 13.
		var k := 1. if i == 13 else 1. + .29 * sin(i * 4. + index)
		var b := at + (x * cos(phase) + y * sin(phase)) * k
		_mesh.surface_set_color(tint)
		_mesh.surface_add_vertex(at)
		_mesh.surface_set_color(rim)
		_mesh.surface_add_vertex(a)
		_mesh.surface_add_vertex(b)
		a = b
	for shift in [Vector2(-.74, .46), Vector2(.93, .16), Vector2(.52, -1.22)]:
		var offset: Vector2 = shift.rotated(index * 1.7)
		var dist := at + x * offset.x + y * offset.y
		_diamond(dist, x * .17, y * .21, Color(tint, tint.a * .84))


func _diamond(p: Vector3, x: Vector3, y: Vector3, tint: Color) -> void:
	_mesh.surface_set_color(tint)
	for v in [p + y, p - x, p + x, p - y, p - x, p + x]:
		_mesh.surface_add_vertex(v)


# A brief original percussion cue, mixed below the forest ambience.
func _cue() -> void:
	if _sounds.has(book.equipped):
		_sound.stream = _sounds[book.equipped]
		_sound.play()
		return
	var wave := AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	data.resize(9702)
	var rng := RandomNumberGenerator.new()
	rng.seed = book.equipped
	for i in 4851:
		var t := float(i) / wave.mix_rate
		var note := sin(TAU * (270. - 40. * Trade.CYCLE.find(book.equipped)) * t * (1. - t))
		var gain := smoothstep(0., .002, t) * exp(-24. * t) * (1. - smoothstep(.18, .22, t))
		data.encode_s16(i * 2, roundi((note + rng.randf_range(-.47, .47)) * gain * 16300.))
	wave.data = data
	_sounds[book.equipped] = wave
	_sound.stream = wave
	_sound.play()

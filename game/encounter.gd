extends Node3D
## A ring-based arcade challenge. Selection and condition use the same
## screen-space marker for every pose. No anatomical regions or ballistics.
signal feedback(message: String)
signal changed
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
var _camera: Camera3D
var _ray := PhysicsRayQueryParameters3D.new()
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
	add_child(_sound)
	_sound.volume_db = -16.
	set_process(false)


func refresh() -> void:
	art.show_gear(book.equipped, book.finishes[book.equipped])
	set_process(true)


func _centre(a: Animal) -> Vector3:
	return a.to_global(Vector3.UP * (a._ear().y - a.position.y) * .69)


func target() -> Animal:
	focus = 0.
	if not book.equipped:
		return null
	var stats := book.stats(book.equipped)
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
		if depth <= _camera.near or offset.length_squared() > stats[0] * stats[0]:
			continue
		var radius := maxf(H.WIDTH[a.kind], H.HEIGHT[a.kind] * .38) * a.size
		# Stability widens the forgiveness ring for tiny and moving figures.
		var tolerance: float = radius + depth * (.010 + .00029 * stats[1])
		var miss := (offset - direction * depth).length() / tolerance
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


func attempt() -> void:
	if not book.equipped or cooldown > 0.:
		return
	var a := target()
	if not a:
		feedback.emit("No wildlife in the ring")
		return
	var item := Trade.Value.describe(a)
	var required := book.needs(item)
	if required:
		feedback.emit(required + "   ·   R for the desk")
		return
	var trail := track_for(item.id)
	if trail.is_empty():
		for entry in book.records + book.trophies:
			if entry.id == item.id:
				feedback.emit("Already collected")
				return
		if book.tracks.size() >= MAX_TRAILS:
			feedback.emit("Collect your outstanding trophies first")
			return
		item.young = a.young
		item.quality = 2
		item.taken = []
		trail = {"item": item, "wear": 0., "progress": 0., "left": 0., "points": PackedVector3Array(),
			"at": _surface(a.position), "ready": false}
		book.tracks.append(trail)
	if trail.ready:
		return
	cooldown = DELAY
	art.pulse()
	_cue()
	var stats := book.stats(book.equipped)
	trail.progress += stats[2] * (.60 + .50 * focus) / difficulty(item)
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
	a.react_to_encounter(_camera.global_position, trail.left)
	_mark(trail, a.position)
	if trail.progress >= 1.:
		_finish(trail, a, true)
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
	var spacing := 1.7 if trail.progress < .57 else .92
	if trail.points.is_empty() or trail.points[-1].distance_squared_to(at) >= spacing * spacing:
		if trail.points.size() >= 84:
			trail.points.remove_at(0)
		trail.points.append(at)


func _finish(trail: Dictionary, a: Animal, immediate: bool) -> void:
	if not world.wildlife.harvest(a):
		return
	_settle_figure(a)
	_players.erase(trail.item.id)
	trail.ready = true
	trail.left = 48.
	if immediate and book.needs(trail.item).is_empty():
		_collect(trail)
	else:
		feedback.emit(trail.item.name + "   ·   Follow the trail to the gold marker")
		changed.emit()


# The resident is already retired. Keep just the posed artwork through a
# small bow and taper, without dropping a perch or swimmer onto the ground.
func _settle_figure(a: Animal) -> void:
	var figure := a.rig
	if not is_instance_valid(figure) or not figure.is_inside_tree():
		return
	var grounded := not a.branches and not a.swimmer and a._arc <= 0. and not a._hop
	figure.reparent(self, true)
	var size := figure.scale
	var settle := Vector3(1., .79, 1.) if grounded else Vector3.ONE * .95
	var motion := figure.create_tween().set_trans(Tween.TRANS_SINE)
	motion.tween_property(figure, "rotation:z", .19 if grounded else .05, .32).as_relative()
	motion.parallel().tween_property(figure, "scale", size * settle, .32)
	motion.tween_property(figure, "scale", size * .015, .31).set_ease(Tween.EASE_IN)
	motion.tween_callback(figure.queue_free)


func _collect(trail: Dictionary) -> void:
	var item: Dictionary = trail.item
	book.records.push_front(item)
	book.tracks.erase(trail)
	feedback.emit("%s   ·   %s %s   ·   %s   ·   %s" % [
		item.name, item.rarity, item.variant, Trade.weight(item.grams), Trade.QUALITY[item.quality]])
	changed.emit()


func nearest() -> Dictionary:
	var best := {}
	var distance := 12.25
	for trail in book.tracks:
		if not trail.ready:
			continue
		var d: float = world.player.position.distance_squared_to(trail.at)
		if d < distance:
			best = trail
			distance = d
	return best


func collect_nearby() -> bool:
	var trail := nearest()
	if trail.is_empty():
		return false
	var need := book.needs(trail.item)
	if need:
		feedback.emit(need)
		return false
	_collect(trail)
	return true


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
				a.react_to_encounter(_camera.global_position, trail.left)
				break
	trail.left -= dt
	if not is_instance_valid(a) or a.dead or not a.is_visible_in_tree():
		if trail.left <= 0. or (is_instance_valid(a) and a.dead):
			if is_instance_valid(a) and not a.dead:
				a.end_encounter()
			_release(trail)
		return
	_mark(trail, a.position)
	if trail.left > 0.:
		return
	# A partial score can resolve after a chase. Light contact fades away.
	if trail.progress >= .57 and a in world.wildlife.active:
		_finish(trail, a, false)
	else:
		a.end_encounter()
		_release(trail)


func _release(trail: Dictionary) -> void:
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
		var points: PackedVector3Array = trail.points
		var fade := clampf(trail.left / (16. if trail.ready else 5.), .04, 1.)
		var intensity: float = trail.get("trace", .5)
		var minor: bool = trail.progress < .57
		for i in points.size():
			var p := points[i]
			if p.distance_squared_to(world.player.position) > 62. * 62.:
				continue
			if p.y <= .017:
				continue
			var direction := p - points[i - 1] if i else Vector3.FORWARD
			var variation := .82 + .24 * sin(37. * i + trail.item.kind)
			var radius := (.026 if minor else .058) * variation * (.64 + intensity)
			var frame := Prints.ground_frame(world, p, direction, Vector2.ONE * radius * 2.)
			var alpha := fade * lerpf(.53, .95, float(i + 1) / points.size())
			var tint := Color("ad252a" if minor else "d52e30", alpha)
			_stain(frame, tint, i)
			count += 1
		if trail.ready:
			var c: Vector3 = trail.at + Vector3.UP * (.82 + .08 * sin(3. * _age))
			var right := _camera.global_basis.x
			_diamond(c, right * .17, Vector3.UP * .27, Color("ffce68"))
			_diamond(c + _camera.global_basis.z * .01, right * .10, Vector3.UP * .17, Color("603326"))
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
	var at := frame.origin + Vector3.UP * .003
	var rim := Color(tint.darkened(.23), tint.a * .16)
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
		_diamond(dist, x * .13, y * .16, Color(tint, tint.a * .61))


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
		var note := sin(TAU * (270. - 40. * book.equipped) * t * (1. - t))
		var gain := smoothstep(0., .002, t) * exp(-24. * t) * (1. - smoothstep(.18, .22, t))
		data.encode_s16(i * 2, roundi((note + rng.randf_range(-.47, .47)) * gain * 16300.))
	wave.data = data
	_sounds[book.equipped] = wave
	_sound.stream = wave
	_sound.play()

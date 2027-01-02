extends Node3D
## A ring-based arcade challenge. Selection and condition use the same
## screen-space marker for every pose. No anatomical regions or ballistics.
signal feedback(message: String)
signal changed
signal recorded(item: Dictionary, at: Vector3)
signal loud_event(at: Vector3)
signal falling(animal, trail: Dictionary)
const Trade := preload("res://trade.gd")
const Animal := preload("res://fauna/animal.gd")
const H := Animal.H
const Paint := preload("res://fauna/coat_mark.gd")
const Bleeding := Trade.Bleeding
const Zones := preload("res://fauna/inner_zones.gd")
var last_zone := -1
var zone_title := ""
var zone_time := 0.
const DELAY := .82
const MAX_TRAILS := 12
var book: Trade
var world
var art := preload("res://gear_art.gd").new()
# The river population uses lightweight individuals outside wildlife.active.
# Give its adapter a discrete encounter event only when no forest actor owns it.
var river_event := Callable()
var ranger_event := Callable()
var cooldown := 0.
var focus := 0.
var aiming := false
var zoom := 0.
var charge := -1.
var breath := 3.
var deep_focus := false
var steady := false
var _exhausted := false
var _rest := 0.
var _natural_fov := 67.
var _observing := ""
var _observed := 0.
const BOW_FOV := {1: 53., 2: 47., 10: 43.}
const ZOOM_SECONDS := .14
var _from_fov := 0.
var _zoom_elapsed := ZOOM_SECONDS
const CHARGE_TIME := 1.1
var _camera: Camera3D
var _ray := PhysicsRayQueryParameters3D.new()
var _stains := preload("res://fauna/stains.gd").new()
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
	add_child(_stains)
	_stains.setup(world)
	add_child(_drops)
	add_child(_sound)
	_sound.volume_db = -16.
	set_process(false)


func refresh() -> void:
	cancel_input()
	art.show_gear(book.equipped, book.finishes[book.equipped], book.is_shortwing(book.equipped))
	set_process(true)


func _exit_tree() -> void:
	_slow(false)


func breath_limit() -> float:
	return book.breath_max() * (2. if deep_focus else 1.)


func set_deep_focus(on: bool) -> void:
	if on == deep_focus:
		return
	# Retain the fraction available, even if a cap expires mid-breath.
	deep_focus = on
	breath = minf(breath_limit(), breath * (2. if on else .5))
	if steady:
		Engine.time_scale = _focus_scale()


func _focus_scale() -> float:
	return preload("res://forest/caps.gd").FOCUS_SCALE if deep_focus else .4


func _slow(on: bool) -> void:
	if steady != on:
		steady = on
		Engine.time_scale = _focus_scale() if on else 1.


func cancel_input() -> void:
	_slow(false)
	aiming = false
	zoom = 0.
	charge = -1.
	_observing = ""
	_observed = 0.
	_camera.fov = _natural_fov
	_zoom_elapsed = ZOOM_SECONDS
	art.set_focus(0., -1.)


func toggle_aim() -> void:
	aiming = book.equipped != 0 and not aiming
	if not aiming:
		_slow(false)


func primary(pressed: bool) -> void:
	if not book.equipped or cooldown > 0.:
		return
	if Trade.is_bow(book.equipped):
		if pressed:
			charge = 0.
		elif charge >= 0.:
			var energy := charge
			charge = -1.
			attempt(energy)
	elif pressed:
		attempt()


func zoom_power() -> int:
	var options := Trade.zoom_options(book.equipped)
	return book.zoom_by_item.get(book.equipped, options[0]) if not options.is_empty() else 1


func _lens_fov() -> float:
	var style := Trade.archetype(book.equipped)
	if style in BOW_FOV:
		return BOW_FOV[style]
	# As in the field camera, 1× is the walker's unmodified perspective.
	return rad_to_deg(2. * atan(tan(deg_to_rad(_natural_fov * .5)) / zoom_power()))


func _zoom_fov() -> float:
	if _zoom_elapsed >= ZOOM_SECONDS:
		return _lens_fov()
	return lerpf(_from_fov, _lens_fov(), smoothstep(0., ZOOM_SECONDS, _zoom_elapsed))


func change_zoom(direction: int) -> bool:
	var options := Trade.zoom_options(book.equipped)
	if not aiming or options.is_empty() or not direction:
		return false
	var at := options.find(zoom_power()) + signi(direction)
	if at < 0 or at >= options.size():
		return false
	# Begin at the current blend even if another scroll event arrived
	# before the previous transition settled.
	_from_fov = _zoom_fov()
	_zoom_elapsed = 0.
	book.zoom_by_item[book.equipped] = options[at]
	return true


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
			breath = minf(breath_limit(), breath + seconds * (1.34 if deep_focus else .67))
	var blend := smoothstep(0., 1., zoom)
	_zoom_elapsed = minf(ZOOM_SECONDS, _zoom_elapsed + seconds)
	_camera.fov = lerpf(_natural_fov, _zoom_fov(), blend) if zoom > 0. else _natural_fov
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


static func quality(wear: float) -> int:
	return 2 if wear < 23. else (1 if wear < 56. else 0)


func track_for(id: String) -> Dictionary:
	for trail in book.tracks:
		if trail.item.id == id:
			return trail
	return {}


# Both populations use the same abstract arcade score. The observation
# systems supply a unitless framing score for the visible individual.
static func event_points(energy: float, value: float, framing: float) -> float:
	return lerpf(.30, 1., energy) * value * (.60 + .50 * framing)


func attempt(energy := 1.) -> void:
	if not book.equipped or cooldown > 0.:
		return
	last_zone = -1
	zone_title = ""
	zone_time = 0.
	var a := target(energy)
	if ranger_event.is_valid() and ranger_event.call(energy, a):
		cooldown = DELAY
		art.pulse()
		_cue()
		changed.emit()
		return
	if not a:
		if river_event.is_valid() and river_event.call(energy):
			cooldown = DELAY
			art.pulse()
			_cue()
			return
		feedback.emit("Nothing in the ring")
		return
	var item := Trade.Value.describe(a)
	var trail := _open_trail(a, item)
	if trail.is_empty():
		return
	cooldown = DELAY
	art.pulse()
	_cue()
	var stats := book.stats(book.equipped)
	var previous_score: float = trail.progress
	var sample := Paint.sample(a.rig, _camera, _sway(a))
	var points := zone_score(event_points(energy, stats[2], focus), sample.color)
	trail.progress += points / Trade.max_health(item.grams, item.kind)
	trail.wear += stats[3] + (1. - focus) * 43. + (9. if trail.left > 0. else 0.)
	trail.item.quality = quality(trail.wear)
	# Scale only the artwork by screen distance and individual size.
	var far := clampf(a.position.distance_to(_camera.global_position) / float(stats[0]), 0., 1.)
	var scale_hint: float = .83 + .085 * Trade.bulk(item) + .035 * (item.kind % 3)
	trail.trace = clampf(trail.progress * (1. - .26 * far) * scale_hint, .12, 1.)
	# Save just the cosmetic decal. The color result is transient.
	var paint: Dictionary = sample.stamp
	if not paint.is_empty():
		trail.item.coat_mark = paint
		Paint.apply(a.rig, paint)
		trail.drip = 0.
	_resolve(a, trail, previous_score, sample.color)


# One percentage adjustment to the existing arcade result. Every
# population uses the same factors. Keep the notification out of saves.
func zone_score(base: float, color: int, ranger := false) -> float:
	last_zone = color if color >= 0 and color < Zones.FACTORS.size() else -1
	zone_title = Zones.popup_name(last_zone, ranger)
	zone_time = 1.7 if last_zone >= 0 else 0.
	return base * Zones.FACTORS[last_zone] if last_zone >= 0 else base


func _open_trail(a: Animal, item: Dictionary) -> Dictionary:
	var trail := track_for(item.id)
	if trail.is_empty():
		for entry in book.pack + book.records + book.trophies:
			if entry.id == item.id:
				feedback.emit("Already collected")
				return {}
		if book.tracks.filter(func(t): return not t.ready).size() >= MAX_TRAILS:
			feedback.emit("Wait for an active trail to resolve")
			return {}
		item.young = a.young
		item.quality = 2
		item.taken = []
		trail = {"item": item, "wear": 0., "progress": 0., "left": 0., "points": PackedVector3Array(),
			"at": _surface(a.position), "ready": false}
		book.tracks.append(trail)
	if trail.ready:
		return {}
	item.young = a.young
	book.discover(item)
	return trail


func _resolve(a: Animal, trail: Dictionary, previous_score: float, color: int) -> void:
	var item: Dictionary = trail.item
	Bleeding.begin(trail, previous_score, a._limp, Zones.rate_factor(color))
	if trail.progress < .57:
		a.recover_for(clampf(trail.progress * 23. + item.kind % 3, 1., 14.))
	_players[item.id] = a
	a.tracked = true
	trail.guest = a.staged
	trail.yaw = a.rotation.y
	a.react_to_encounter(_camera.global_position, trail.left)
	_mark(trail, a, 0.)
	if trail.health <= 0.:
		_finish(trail, a, true)
	else:
		world.wildlife.defence.provoke(world.wildlife, a, false)
		feedback.emit(item.name + (" is defending itself" if a.defence else " fled   ·   Follow the red trail"))
		changed.emit()


func _surface(p: Vector3) -> Vector3:
	var at: Vector3 = world.surface_point(p)
	at.y = maxf(.01, at.y) + .006
	return at


func _sway(a: Animal) -> Vector3:
	if a.rig._contact.w > 0. and "palette" in world:
		return world.palette.branch_sway(a.rig._contact)
	return Vector3.ZERO


func _mark(trail: Dictionary, a: Animal, elapsed: float) -> void:
	# Rebind after Continue or a rig rebuild at maturity.
	if not a.rig.coat_mark and trail.item.has("coat_mark"):
		Paint.apply(a.rig, trail.item.coat_mark)
	var origin := Paint.origin(a.rig) + _sway(a)
	var at := _surface(a.position)
	trail.at = at
	var minor: bool = trail.progress < .57
	var spacing := 1.4 if minor else .68
	var previous: Vector3 = at if trail.points.is_empty() else trail.points[-1]
	var step := at - previous
	trail.drip = trail.get("drip", 0.) - elapsed
	if trail.drip > 0. and step.length_squared() < spacing * spacing:
		return
	# Even when the animal pauses, fresh drops still fall. Retain just the
	# last contact for spacing. The ledger owns each impression separately.
	trail.points = PackedVector3Array([at])
	trail.drip = 2.4 if minor else 1.2
	var seed_id: int = trail.get("serial", trail.item.kind)
	trail.serial = (seed_id + 1) % 65536
	var trace: float = trail.get("trace", .5)
	if not origin.is_finite():
		# Legacy saves have no recorded surface point.
		origin = a.position + Vector3.UP * (.48 * H.HEIGHT[a.kind] * a.size)
	var contact := _surface(origin)
	var impression := book.blood.deposit(contact, step, minor, trace, seed_id)
	if origin.distance_squared_to(world.player.position) < 36. * 36.:
		var floor_y: float = contact.y if impression.is_empty() else impression.at.y
		var radius: float = trail.item.get("coat_mark", {}).get("radius", .074)
		_drops.shed(origin, floor_y, trace, impression, radius)


func _finish(trail: Dictionary, a: Animal, direct := false) -> void:
	# Retirement removes this member from its family.
	world.wildlife.defence.provoke(world.wildlife, a, true, direct)
	if not world.wildlife.harvest(a, _begin_fall.bind(a, trail)):
		return
	_record_body(trail)


func _record_body(trail: Dictionary) -> void:
	_players.erase(trail.item.id)
	trail.ready = true
	trail.erase("orb_active")
	trail.left = 0.
	trail.points.clear()
	Trade.Decay.stamp(trail.item, Animal.Life.now(world))
	book.award(trail.item, "encounter")
	feedback.emit("Hunted   ·   " + trail.item.name + "   ·   Walk up to collect")
	recorded.emit(trail.item, trail.at)
	changed.emit()


func _begin_fall(a: Animal, trail: Dictionary) -> void:
	# The clock can advance a juvenile during an open encounter. Lock in
	# the final measured size while preserving condition and markings.
	if trail.item.young:
		trail.item.merge(Trade.Value.describe(a), true)
		trail.item.young = a.young
	a.tracked = false
	trail.yaw = a.rotation.y
	falling.emit(a, trail)


func _advance(trail: Dictionary, dt: float) -> void:
	if trail.ready:
		return
	var a = _players.get(trail.item.id)
	if not is_instance_valid(a):
		# Reconnect by saved identity after Continue. A streamed-out animal
		# cannot be converted into an extra trophy while it lives off screen.
		for candidate in world.wildlife.active:
			if candidate.kind == trail.item.kind and candidate.life and Trade.Value.describe(candidate).id == trail.item.id:
				a = candidate
				_players[trail.item.id] = a
				world.wildlife.resolve_unplaced(trail.item.id, false)
				a.tracked = true
				a.react_to_encounter(_camera.global_position, trail.left, false)
				break
	Bleeding.advance(trail, dt)
	if not is_instance_valid(a) or a.dead or a.is_queued_for_deletion():
		if trail.left <= 0. or (is_instance_valid(a) and a.dead):
			if is_instance_valid(a) and not a.dead:
				a.end_encounter()
			if world.wildlife.resolve_unplaced(trail.item.id, trail.health <= 0.):
				_record_body(trail)
			else:
				_release(trail)
		return
	trail.yaw = a.rotation.y
	_mark(trail, a, dt)
	if trail.left > 0.:
		return
	if trail.health <= 0. and a in world.wildlife.active:
		_finish(trail, a)
	else:
		a.end_encounter()
		_release(trail)


func _release(trail: Dictionary) -> void:
	var a = _players.get(trail.item.id)
	if is_instance_valid(a):
		a.tracked = false
		Paint.clear(a.rig)
	_players.erase(trail.item.id)
	book.tracks.erase(trail)
	var status := "Recovered" if trail.get("health", 0.) > 0. else "No fresh drops"
	feedback.emit(trail.item.name + "   ·   " + status)
	changed.emit()


func _process(dt: float) -> void:
	zone_time = maxf(0., zone_time - dt / Engine.time_scale)
	cooldown = maxf(0., cooldown - dt)
	_age += dt
	_update += dt
	if _update < .10:
		return
	var elapsed := _update
	_update = 0.
	book.blood.age(world.weather, elapsed)
	for trail in book.tracks.duplicate():
		_advance(trail, elapsed)
	_stains.sync(book.blood.marks, world.player.position)
	if _mesh.get_surface_count():
		_mesh.clear_surfaces()
	# Only the floating field markers animate. Stains share one instanced draw.
	var drawing := false
	for trail in book.tracks:
		if not trail.ready or trail.get("loaded", false) or trail.item.id == book.dragging:
			continue
		if book.falling.has(trail.item.id) or trail.at.distance_squared_to(world.player.position) >= 32. * 32.:
			continue
		var c: Vector3 = trail.at + Vector3.UP * (.74 + .045 * sin(3. * _age))
		var right := _camera.global_basis.x
		if not drawing:
			_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			drawing = true
		_diamond(c, right * .066, Vector3.UP * .102, Color("ffce68"))
		_diamond(c + _camera.global_basis.z * .01, right * .038, Vector3.UP * .061, Color("603326"))
	if drawing:
		_mesh.surface_end()


func _diamond(p: Vector3, x: Vector3, y: Vector3, tint: Color) -> void:
	_mesh.surface_set_color(tint)
	for v in [p + y, p - x, p + x, p - y, p - x, p + x]:
		_mesh.surface_add_vertex(v)


# A brief original percussion cue, mixed below the forest ambience.
func _cue() -> void:
	# The local audio cue is separate from the patrol event. Use the same
	# classification as primary input, including all unlockable designs.
	if book.equipped in Trade.GEAR and not Trade.is_bow(book.equipped):
		loud_event.emit(world.player.position)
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
	var pitch := 270. - 40. * Trade.CYCLE.find(Trade.archetype(book.equipped))
	if book.equipped >= Trade.FIRST_UNLOCK:
		pitch *= 1.1 + (book.equipped - Trade.FIRST_UNLOCK) * .025
	for i in 4851:
		var t := float(i) / wave.mix_rate
		var note := sin(TAU * pitch * t * (1. - t))
		var gain := smoothstep(0., .002, t) * exp(-24. * t) * (1. - smoothstep(.18, .22, t))
		data.encode_s16(i * 2, roundi((note + rng.randf_range(-.47, .47)) * gain * 16300.))
	wave.data = data
	_sounds[book.equipped] = wave
	_sound.stream = wave
	_sound.play()

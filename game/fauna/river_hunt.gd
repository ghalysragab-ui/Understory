extends RefCounted
## A discrete arcade event belongs to the swimmer visible on that frame.
## Elapsed viewing time is used only by the field journal.
const Trade := preload("res://trade.gd")
const River := Trade.River
const Zones := preload("res://fauna/inner_zones.gd")
const Paint := preload("res://fauna/coat_mark.gd")
var _elapsed := 0.
var notes := River.new()
var _kind := -1
var _key := -1
var _growth := -1.
var _grams := 0.
var _max_hp := 0.
var _hp := 0.


func reset() -> void:
	notes.reset()
	_kind = -1
	_key = -1
	_grams = 0.
	_max_hp = 0.
	_hp = 0.


func _available(session) -> bool:
	var hp = session.world.player.health
	return (session._on_foot() and not session.camera.raised and not session.haul.busy()
		and not session._using_supply and not (hp.rescued and hp.remaining > 0.))


func fraction() -> float:
	return clampf(_hp / _max_hp, 0., 1.) if _max_hp > 0. else 0.


func prompt(session) -> String:
	if _kind < 0 or not _available(session):
		return ""
	var page: Dictionary = session.ledger.river_seen.get(River.IDS[_kind], {})
	var state := "Recording…" if page.is_empty() else "Seen"
	if page.get("count", 0):
		state = "Hunted × %d" % page.count
	return "%s   ·   %s   ·   %s   ·   %s" % [River.NAMES[_kind], Trade.weight(_grams), state, Trade.health_label(_hp, _max_hp)]


func scan(session, dt: float, clear_view: bool) -> void:
	if not clear_view:
		reset()
		return
	var world = session.world
	var book: Trade = session.ledger
	var seen := notes.watch(world.player.camera, world.shoals, world.river_life.active,
		book.river_seen, world.clock.day, dt)
	if seen >= 0:
		book.last_kind = River.BASE + seen
		session.panel.notice("Seen   ·   %s   ·   O to open journal" % River.NAMES[seen])
		session.save()
	var current = notes.subject
	if not is_instance_valid(current) or not current.family:
		_kind = -1
		_key = -1
		return
	var family = current.family
	if family.key() != _key or family.progress != _growth:
		_growth = family.progress
		_key = family.key()
		_kind = family.kind
		var item := Trade.Value.river_record(family)
		_grams = item.grams
		_max_hp = Trade.max_health(_grams, item.kind)
	_hp = maxf(0., _max_hp - book.river_loss(_key, world.clock.elapsed_days, _max_hp))


func resolve(energy: float, session) -> bool:
	if not _available(session):
		return false
	# Never spend the old HUD sample. Swimmers can cross one another,
	# swim behind a bank or leave the streamed region between refreshes.
	if session.encounter.target(1., true):
		return false
	scan(session, 0., true)
	if _kind < 0:
		return false
	var book: Trade = session.ledger
	var score: float = session.encounter.event_points(energy, book.stats(book.equipped)[2], notes.framing)
	var camera: Camera3D = session.world.player.camera
	var color: int
	if _kind < River.HIPPO:
		color = session.world.shoals.zone_color(notes.subject, camera)
	else:
		color = Paint.sample(notes.subject.rig, camera, Vector3.ZERO, false).color
	_apply_score(session, session.encounter.zone_score(score, color), color)
	return true


func _apply_score(session, score: float, color: int) -> void:
	var world = session.world
	var resident = notes.subject
	var book: Trade = session.ledger
	var id: String = River.IDS[_kind]
	var now: float = world.clock.elapsed_days
	if not book.river_seen.has(id):
		book.river_seen[id] = {"day": world.clock.day + 1, "young": resident.family.progress < 1.,
			"z": clampf(world.player.camera.global_position.z, -River.LIMIT, River.LIMIT)}
	book.last_kind = River.BASE + _kind
	var loss := book.river_loss(_key, now, _max_hp)
	var old = book.river_hp.get(_key)
	# A second event adds to the direct score. Health can already be
	# lower because of elapsed time, just as with a forest trail.
	var previous := loss / _max_hp
	var state := {"item": {"kind": River.BASE + _kind}, "health": 1. - loss / _max_hp,
		"maximum": _max_hp, "day": now}
	if old is Dictionary and loss > 0.:
		var previous_ratio := minf(1., old.maximum / _max_hp)
		previous = old.progress * previous_ratio
		if old.get("orb_active", false):
			state.orb_active = true
			state.left = old.left
			state.loss_rate = old.loss_rate * previous_ratio
	state.progress = previous + score / _max_hp
	Trade.Bleeding.begin(state, previous, 0., Zones.rate_factor(color))
	state.erase("item")
	world.step_ring(resident.position, Vector3(1.6,0.,-1.1))
	if _kind < River.HIPPO:
		# A splash scatters the nearby school even if the fish is removed.
		world.shoals.footfall(resident.position, 1.)
	if state.health > .000001:
		_hp = state.health * _max_hp
		book.river_hp[_key] = state
		if _kind < River.HIPPO:
			resident.flight = maxf(resident.flight, .82)
		else:
			world.river_life.disturbed(resident, false)
		session.panel.notice("%s   ·   %s" % [River.NAMES[_kind], Trade.health_label(_hp, _max_hp)])
		session.save()
	else:
		_complete(session, resident)
	session.panel._refresh = 0.
	session.panel.queue_redraw()


# The lightweight river roster streams independently of forest actors.
# Only a live resident can become a collectible. No camera or menu lookup
# can award an absent individual, or move its status onto a neighbour.
func advance(session, dt: float) -> void:
	var book: Trade = session.ledger
	if book.river_hp.is_empty():
		_elapsed = 0.
		return
	_elapsed += dt
	if _elapsed < .1:
		return
	var elapsed := _elapsed
	_elapsed = 0.
	var world = session.world
	var pulling = world.river_life.pulling
	var protected_key: int = pulling.family.key() if is_instance_valid(pulling) and pulling.family else -1
	# Work scales with open encounters. Look up the full resident only
	# when its timer expires, without allocating a copy of every shoal.
	for key in book.river_hp.keys():
		var state = book.river_hp[key]
		if not state is Dictionary or key == protected_key:
			continue
		Trade.Bleeding.advance(state, elapsed)
		if state.left > 0.:
			continue
		book.river_hp.erase(key)
		if state.health <= 0.:
			var resident = _resident(world, key)
			if resident:
				_complete(session, resident, true)
				continue
		elif key == _key:
			_hp = _max_hp
			session.panel.notice("%s   ·   Recovered" % River.NAMES[_kind])
		session.save()


func _resident(world, key: int):
	var group = world.river_life.active if (key >> 32) >= River.HIPPO else world.shoals.fish
	for resident in group:
		if resident.family and resident.family.key() == key:
			return resident
	return null


func _complete(session, resident, delayed := false) -> void:
	var world = session.world
	var book: Trade = session.ledger
	var row := book.river_item(resident.family)
	var spot: Vector3 = resident.position
	var key: int = resident.family.key()
	var fish: bool = resident.family.kind < River.HIPPO
	var yaw: float = resident.yaw if fish else resident.rotation.y
	var pitch: float = resident.pose().basis.orthonormalized().get_euler().x if fish else 0.
	if fish:
		if not world.shoals.collect(resident):
			return
	else:
		world.river_life.disturbed(resident, true, delayed)
		if not world.river_life.collect(resident):
			return
	book.river_hp.erase(key)
	if key == _key:
		reset()
	Trade.Decay.stamp(row, world.clock.elapsed_days)
	var at := Vector3(spot.x, 0., spot.z)
	var prompt := "Collect on the water"
	if not fish:
		# A crocodile ashore is already accessible where it stopped.
		at = world.surface_point(spot)
		if at.y < .025:
			at = session.haul.bank_point(spot)
		prompt = "Walk up to collect"
	book.tracks.append({"item": row, "ready": true, "at": at,
		"yaw": yaw, "wear": 0., "progress": 1., "left": 0., "points": PackedVector3Array()})
	book.award(row, "encounter")
	session.panel.notice("Hunted   ·   %s   ·   %s" % [row.name, prompt])
	session.encounter.recorded.emit(row, spot)
	session._encounter_changed()
	if fish:
		session.haul.surface_swimmer(row.id, spot, pitch)

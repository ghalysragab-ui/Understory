extends RefCounted
## A discrete arcade event belongs to the swimmer visible on that frame.
## Elapsed viewing time is used only by the field journal.
const Trade := preload("res://trade.gd")
const River := Trade.River
const POINTS := 36.
var notes := River.new()
var _kind := -1
var _key := -1
var _growth := -1.
var _max_hp := 0.
var _hp := 0.


func reset() -> void:
	notes.reset()
	_kind = -1
	_key = -1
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
	return "%s   ·   %s   ·   %d / %d HP" % [River.NAMES[_kind], state, ceili(_hp), ceili(_max_hp)]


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
		_max_hp = Trade.max_health(Trade.Value.river_record(family).grams)
	_hp = _max_hp - book.river_loss(_key, world.clock.elapsed_days)


func resolve(session) -> bool:
	if not _available(session):
		return false
	# Never spend the old HUD sample. Swimmers can cross one another,
	# swim behind a bank or leave the streamed region between refreshes.
	var world = session.world
	if session.encounter.target(1., true):
		return false
	scan(session, 0., true)
	if _kind < 0:
		return false
	var resident = notes.subject
	var book: Trade = session.ledger
	var id: String = River.IDS[_kind]
	var now: float = world.clock.elapsed_days
	if not book.river_seen.has(id):
		book.river_seen[id] = {"day": world.clock.day + 1, "young": resident.family.progress < 1.,
			"z": clampf(world.player.camera.global_position.z, -River.LIMIT, River.LIMIT)}
	book.last_kind = River.BASE + _kind
	var lost := book.river_loss(_key, now) + POINTS
	world.step_ring(resident.position, Vector3(1.6,0.,-1.1))
	if lost < _max_hp:
		book.river_hp[_key] = [lost, now]
		_hp = _max_hp - lost
		if _kind >= River.HIPPO and resident.state == world.river_life.REST:
			resident.withdraw(2.4)
		session.panel.notice("%s   ·   %d HP left" % [River.NAMES[_kind], ceili(_hp)])
		session.save()
	else:
		_complete(session, resident)
		reset()
	session.panel._refresh = 0.
	session.panel.queue_redraw()
	return true


func _complete(session, resident) -> void:
	var world = session.world
	var book: Trade = session.ledger
	var row := book.river_item(resident.family)
	var spot: Vector3 = resident.position
	var fish := _kind < River.HIPPO
	var yaw: float = resident.yaw if fish else resident.rotation.y
	if fish:
		if not world.shoals.collect(resident):
			return
	elif not world.river_life.collect(resident):
		return
	book.river_hp.erase(_key)
	Trade.Decay.stamp(row, world.clock.elapsed_days)
	book.tracks.append({"item": row, "ready": true, "at": session.haul.bank_point(spot),
		"yaw": yaw, "wear": 0., "progress": 1., "left": 0., "points": PackedVector3Array()})
	book.award(row, "encounter")
	session.panel.notice("Hunted   ·   %s   ·   Collect at the water’s edge" % row.name)
	session._encounter_changed()

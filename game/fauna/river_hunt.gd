extends RefCounted
## A river pursuit uses the existing sighting, including its occlusion and
## identity. Observation by itself never removes a resident or awards XP.
const Trade := preload("res://trade.gd")
const River := Trade.River
const HOLD := [.75, 1.05, .85, 2.6, 2.1]
const GRACE := .32

var notes := River.new()
var progress := 0.
var _pressed := false
var _key := -1
var _gap := 0.
var _kind := -1


func reset() -> void:
	notes.reset()
	progress = 0.
	_gap = 0.
	_kind = -1
	_key = -1
	_pressed = false


func _available(session) -> bool:
	var hp = session.world.player.health
	return (session._on_foot() and not session.camera.raised and not session.haul.busy()
		and not session._using_supply and not (hp.rescued and hp.remaining > 0.))


func input(session, down: bool) -> bool:
	if not down:
		if not _pressed:
			return false
		reset()
		return true
	if _pressed:
		return true
	if _kind < 0 or not _available(session) or not is_instance_valid(notes.subject):
		return false
	_pressed = true
	_key = notes.subject.family.key()
	return true


func prompt(session) -> String:
	if _kind < 0 or not _available(session):
		return ""
	var label: String = River.NAMES[_kind]
	if _key >= 0:
		return label + ("   ·   Keep in view" if _gap > 0. else "   ·   River hunt")
	var page: Dictionary = session.ledger.river_seen.get(River.IDS[_kind], {})
	var state := "Recording…" if page.is_empty() else "Seen"
	if page.get("count", 0):
		state = "Hunted × %d" % page.count
	return "%s   ·   %s   ·   Hold left click to hunt" % [label, state]


func scan(session, dt: float, clear_view: bool) -> void:
	var world = session.world
	var book: Trade = session.ledger
	if clear_view:
		var seen := notes.watch(world.player.camera, world.shoals, world.river_life.active,
			book.river_seen, world.clock.day, dt)
		if seen >= 0:
			book.last_kind = River.BASE + seen
			session.panel.notice("Seen   ·   %s   ·   O to open journal" % River.NAMES[seen])
			session.save()
	else:
		notes.reset()
	var current = notes.subject
	var valid := is_instance_valid(current) and current.family != null
	if _key < 0:
		_kind = current.family.kind if valid and not _pressed else -1
		return
	if not _available(session):
		reset()
		return
	if not valid or current.family.key() != _key:
		_gap += dt
		if _gap > GRACE:
			# Reacquiring a different animal requires a fresh press.
			_key = -1
			_kind = -1
			progress = 0.
		return
	_gap = 0.
	progress = minf(1., progress + dt / HOLD[_kind])
	if progress < 1. or not book.river_seen.has(River.IDS[_kind]):
		return
	_complete(session, current)
	reset()
	_pressed = true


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
	Trade.Decay.stamp(row, world.clock.elapsed_days)
	book.tracks.append({"item": row, "ready": true, "at": session.haul.bank_point(spot),
		"yaw": yaw, "wear": 0., "progress": 1., "left": 0., "points": PackedVector3Array()})
	book.award(row, "encounter")
	session.panel.notice("Hunted   ·   %s   ·   Collect at the water’s edge" % row.name)
	session._encounter_changed()

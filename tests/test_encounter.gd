extends SceneTree
## Deterministic arcade encounters. No user save files are touched.
const Encounter := preload("res://encounter.gd")
const Animal := Encounter.Animal
const Trade := Encounter.Trade
const H := Animal.H
const Shore := preload("test_decisions.gd").Shore
var failures := 0
var feedback := PackedStringArray()
var serial := 3810


class Clearing:
	extends Shore
	var player := {"camera": Camera3D.new(), "position": Vector3(24., .4, 0.)}

	func _ready() -> void:
		super._ready()
		add_child(player.camera)
		player.camera.fov = 67.

	func surface_point(p: Vector3) -> Vector3:
		return Vector3(p.x, height_at(p.x, p.z), p.z)


var field := Clearing.new()
var book := Trade.new()
var game := Encounter.new()


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		if failures < 10:
			push_error(message)


func run() -> void:
	root.add_child(field)
	var slots := []
	slots.resize(12)
	slots.fill(&"")
	slots[0] = &"trail_map"
	book.start(slots)
	book.credits = 2000
	field.add_child(game)
	game.setup(field, book)
	game.feedback.connect(func(s): feedback.append(s))
	await physics_frame
	await selection()
	recovery()
	continuation()
	instant()
	offscreen()
	field.queue_free()
	# Let queued audio mix before closing a fixed-FPS session.
	for i in 12:
		await process_frame
		OS.delay_msec(20)
	if not failures:
		print("PASS Ring, obstruction, pack limits, quality, cooldown, recovery, Continue and trails")
	quit(1 if failures else 0)


func resident(kind: int) -> Animal:
	serial += 1
	var a := Animal.new()
	var here := Vector3(24., .4, -14.)
	field.add_child(a)
	check(a.setup(field, kind, here, serial, 0), "Placement " + H.IDS[kind])
	a.position = here
	field.wildlife.active.append(a)
	field.player.camera.position = game._centre(a) + Vector3.BACK * 14.
	return a


func clear(a: Animal) -> void:
	field.wildlife.active.erase(a)
	a.free()


func equip(id: int) -> void:
	if id > 0 and not book.owns(id):
		check(book.buy(id), "Purchase available")
	book.equipped = id
	game.refresh()
	game.set_process(false)


func selection() -> void:
	var a := resident(H.RAT)
	equip(0)
	check(game.target() == null, "Empty hands")
	equip(1)
	var b := resident(H.RAT)
	b.position.x += .22
	field.player.camera.position = game._centre(a) + Vector3.BACK * 14.
	check(game.target() == a and game.focus > .99, "Best ring match")
	a.hide()
	check(game.target() == b, "Skip hidden residents")
	b.position.z = 3.
	check(game.target() == null, "Exclude figures behind the view")
	b.position.z = -80.
	check(game.target() == null, "Exclude distant figures")
	a.show()
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(3., 4., .5)
	wall.add_child(shape)
	field.add_child(wall)
	wall.position = Vector3(24., .4, -6.)
	await physics_frame
	game.attempt()
	check(game.target() == null and game.cooldown == 0., "Trunk blocks the ring")
	check(book.tracks.is_empty() and book.records.is_empty(), "No reward through trunk")
	wall.free()
	clear(a)
	clear(b)
	await physics_frame


func recovery() -> void:
	var a := resident(H.YELLOW_BACK)
	game.attempt()
	check(book.tracks.is_empty() and game.cooldown == 0., "Missing field bag")
	check(feedback[-1].contains("bag"), "Missing bag feedback")
	check(book.buy(5), "Buy a bag")
	book.records.resize(book.capacity)
	game.attempt()
	check(book.tracks.is_empty() and game.cooldown == 0., "Full bag")
	book.records.clear()
	var radius := maxf(H.WIDTH[a.kind], H.HEIGHT[a.kind] * .38) * a.size
	field.player.camera.position.x += .8 * (radius + 14. * (.010 + .00029 * book.stats(1)[1]))
	game.attempt()
	check(book.tracks.size() == 1, "A partial score starts a trail")
	if not book.tracks:
		return
	var trail: Dictionary = book.tracks[0]
	check(trail.item.quality == 1 and trail.progress < .57, "Outer ring condition")
	var progress: float = trail.progress
	equip(2)
	equip(1)
	game.attempt()
	check(trail.progress == progress and book.tracks.size() == 1, "Switch preserves cooldown")
	game._process(trail.left + .2)
	check(book.records.is_empty() and book.tracks.is_empty(), "Unfinished trail resolves")
	check(not a.dead and a._limp > 0., "Recovery on a light encounter")
	clear(a)


func continuation() -> void:
	var a := resident(H.YELLOW_BACK)
	game.attempt()
	check(book.tracks.size() == 1, "Delayed collection")
	if not book.tracks:
		return
	var t: Dictionary = book.tracks[0]
	check(t.item.quality == 2 and t.progress >= .57, "Centre condition and progress")
	a.position.z -= 2.
	game._process(.15)
	check(t.points.size() == 2 and game._mesh.get_surface_count() == 1, "Trail follows motion")
	var snapshot: Dictionary = bytes_to_var(var_to_bytes(book.snapshot(book.slots)))
	check(book.valid(snapshot), "Trail snapshot")
	var restored := Trade.new()
	restored.restore(snapshot, [])
	book = restored
	game.book = book
	game._players.clear()
	t = book.tracks[0]
	game._process(.2)
	check(game._players.get(t.item.id) == a, "Restore by resident identity")
	game._process(t.left + .2)
	check(t.ready and a.dead and book.records.is_empty(), "Gold marker awaits pickup")
	check(not game.collect_nearby(), "Distant pickup rejected")
	field.player.position = t.at
	book.records.resize(book.capacity)
	game.collect_nearby()
	check(book.tracks.size() == 1, "Full bag retains marker")
	book.records.clear()
	check(game.collect_nearby() and not game.collect_nearby(), "Collect exactly once")
	check(book.records.size() == 1 and book.records[0].id == t.item.id, "Original identity")
	check(book.valid(book.snapshot(book.slots)), "Record valid after pickup")


func instant() -> void:
	var a := resident(H.MOUSE)
	game.attempt()
	check(a.dead and book.records.size() == 2 and book.tracks.is_empty(), "Immediate collection")
	check(Encounter.quality(22.) == 2 and Encounter.quality(56.) == 0, "Wear tiers")
	game._process(1.)
	var b := resident(H.YELLOW_BACK)
	game.attempt()
	game._process(1.)
	game.attempt()
	check(b.dead and book.records.size() == 3, "Quick continuation resolves once")
	check(book.tracks.is_empty() and book.valid(book.snapshot(book.slots)), "No duplicate IDs")


func offscreen() -> void:
	game._process(1.)
	var a := resident(H.YELLOW_BACK)
	game.attempt()
	check(book.tracks.size() == 1, "Open trail before streaming")
	clear(a)
	game._process(20.)
	check(book.tracks.is_empty() and book.records.size() == 3, "No extra record after streaming")

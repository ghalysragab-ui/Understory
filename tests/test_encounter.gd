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
	timing()
	recovery()
	continuation()
	journal()
	offscreen()
	mice()
	growing_record()
	field.queue_free()
	# Let queued audio mix before closing a fixed-FPS session.
	for i in 12:
		await process_frame
		OS.delay_msec(20)
	if not failures:
		print("PASS Ring, focus, charge, gear controls, journal XP, condition, recovery, Continue and field records")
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
	var seen := game.target(1., true)
	check(seen == a, "Observation with free hands")
	game.observe(seen, .41)
	game.observe(null, .63)
	game.observe(seen, .41)
	check(book.journal.is_empty(), "Observation needs continuous contact")
	game.observe(seen, .31)
	game.observe(seen, .8)
	check(book.journal == [H.RAT] and book.sightings[H.RAT].count == 0, "First sight")
	check(book.xp == 0, "Observation alone awards no XP")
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


func timing() -> void:
	var lens: Camera3D = field.player.camera
	var natural := lens.fov
	check(book.breath_max() == 3. and game.breath == 3., "Three-second initial reserve")
	equip(0)
	game.toggle_aim()
	game.primary(true)
	check(not game.aiming and game.charge < 0., "No gear input with free hands")
	for index in [1, 2, 3, 4]:
		equip(index)
		game.toggle_aim()
		game.update_focus(.08, true)
		check(game.steady and is_equal_approx(Engine.time_scale, .4), "Steady effect")
		var expected: float = {1: 53., 2: 47., 3: rad_to_deg(2. * atan(tan(deg_to_rad(natural * .5)) / 2.)), 4: natural}[index]
		check(lens.fov <= natural and (is_equal_approx(natural, expected) or lens.fov > expected), "Smooth transition")
		game.update_focus(.15, true)
		check(is_equal_approx(lens.fov, expected), "Individual focus view")
		game.primary(true)
		game.update_focus(Encounter.CHARGE_TIME * .5, true)
		if index <= 2:
			check(is_equal_approx(game.charge, .5), "Charge uses input seconds")
		else:
			check(game.charge < 0., "Instant items skip charge")
		game.update_focus(.02, false)
		check(not game.steady and Engine.time_scale == 1., "Immediate release")
		game.toggle_aim()
		game.update_focus(.21, false)
		check(is_equal_approx(lens.fov, natural), "Normal view restored")
		game.cancel_input()
		check(game.charge < 0. and game.zoom == 0., "Cancellation discards charge")
		game.update_focus(6., false)
	equip(1)
	game.toggle_aim()
	game.update_focus(2.99, true)
	check(game.steady and is_equal_approx(game.breath, .01), "Full three real seconds of focus")
	game.update_focus(.01, true)
	check(game.breath == 0. and not game.steady and Engine.time_scale == 1., "Exhaustion")
	game.update_focus(7., false)
	check(is_equal_approx(game.breath, book.breath_max()), "Recovery after release")
	game.primary(true)
	game.update_focus(.3, true)
	equip(2)
	check(Engine.time_scale == 1. and game.charge < 0. and lens.fov == natural, "Swap cancels focus")
	equip(1)


func recovery() -> void:
	var a := resident(H.YELLOW_BACK)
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
	var escaped_mark: Dictionary = book.blood.marks.back()
	var remaining: float = trail.left
	check(game.last_zone == -1 and remaining == 12., "Normal event starts a short recovery window")
	game._process(remaining - .2)
	check(a.tracked and trail.health > 0. and trail in book.tracks, "Still tracked just before recovery")
	game._process(.4)
	check("Recovered" in feedback[-1], "Survival is visible in the field")
	check(escaped_mark in book.blood.marks and escaped_mark.left > 300., "Escape preserves earlier marks")
	check(game._stains.multimesh.visible_instance_count > 0, "Unowned stains still render")
	check(book.records.is_empty() and book.tracks.is_empty(), "Unfinished trail resolves")
	check(not a.dead and not a.tracked and a._limp > 0., "Recovery on a light encounter")
	check(book.xp == 0 and book.sightings[H.YELLOW_BACK].count == 0, "No XP for an escape")
	clear(a)


func continuation() -> void:
	var before := book.blood.marks.size()
	var a := resident(H.YELLOW_BACK)
	game.attempt()
	check(book.tracks.size() == 1, "Delayed collection")
	if not book.tracks:
		return
	var t: Dictionary = book.tracks[0]
	var expected := Encounter.event_points(1., book.stats(1)[2], game.focus) * 1.25 / Trade.max_health(t.item.grams, t.item.kind)
	check(t.item.quality == 2 and game.last_zone == 0 and is_equal_approx(t.progress, expected) and a.tracked,
		"Centre condition and progress")
	check(t.get("orb_active", false) and is_equal_approx(t.health, t.left * t.loss_rate), "Orb timer can reach zero HP")
	var initial: float = t.health
	a.position.z -= 2.
	game._process(.15)
	check(t.health < initial and t.health > 0. and not t.ready, "Health drains gradually")
	var history := book.blood.marks
	check(history.size() == before + 2 and game._stains.multimesh.visible_instance_count == history.size(), "Trail follows motion")
	check(history[-1].left > history[-2].left and history[-1].at.distance_to(history[-2].at) > 1.5, "Separate fresh drop")
	var health: float = t.health
	var snapshot: Dictionary = bytes_to_var(var_to_bytes(book.snapshot(book.slots)))
	check(book.valid(snapshot), "Trail snapshot")
	var restored := Trade.new()
	restored.restore(snapshot, [])
	book = restored
	game.book = book
	game._players.clear()
	t = book.tracks[0]
	check(is_equal_approx(t.health, health), "Same health after Continue")
	check(is_equal_approx(book.blood.marks[-2].left, history[-2].left), "Age survives Continue")
	game._process(.2)
	check(game._players.get(t.item.id) == a, "Restore by resident identity")
	a.position += Vector3(120., 0., 0.)
	game._process(t.left + .2)
	check(t.health == 0. and t.at.distance_to(a.position) < .05, "Body at the distant final position")
	check(book.blood.marks.back().at.distance_to(t.at) < .3, "Fresh trail at the last position")
	check(t.ready and a.dead and book.pack.is_empty() and book.records.is_empty(), "Awaits pickup")
	check(book.needs(t.item).is_empty() and t in book.tracks, "Even a liftable body awaits physical pickup")
	check(book.xp > 0 and book.sightings[t.item.kind].count == 1, "First completion after escape")
	field.weather.rain = 1.
	game._process(30.)
	check(not book.blood.marks.is_empty(), "Rain cannot erase the trail in thirty seconds")
	game._process(151.)
	field.weather.rain = 0.
	check(book.blood.marks.is_empty() and t in book.tracks, "Rain clears marks while retaining the record")
	check(book.valid(book.snapshot(book.slots)), "Ready record survives its trail")


func journal() -> void:
	var first_xp := 0
	var first_id := ""
	var tier := 0
	for i in 2:
		if i:
			while Animal.Appearance.morph(serial + 1) != tier:
				serial += 1
		var a := resident(H.RAT)
		tier = Animal.Appearance.morph(serial)
		var before := book.xp
		var n := book.tracks.size()
		game.primary(true)
		game.update_focus(.22, false)
		check(not a.dead and book.tracks.size() == n, "Charge on press")
		game.update_focus(Encounter.CHARGE_TIME, false)
		check(game.charge == 1., "Charge capped at full")
		game.primary(false)
		check(game.charge < 0. and a.dead and book.tracks.size() == n + 1, "Resolve on release")
		var t: Dictionary = book.tracks.back()
		check(t.ready and t.item.kind == H.RAT, "Field record created immediately")
		check(book.pack.is_empty() and book.records.is_empty(), "No automatic remote pickup")
		var earned := book.xp - before
		if i == 0:
			first_xp = earned
			first_id = t.item.id
			check(earned == Trade.discovery_xp(H.RAT, tier, t.item.grams), "First award after observation")
		else:
			check(earned == Trade.repeat_xp(H.RAT, tier, t.item.grams), "Only the repeat award")
			check(earned > 0 and earned < first_xp, "Smaller repeat award for same variant")
		book.award(t.item, "encounter")
		check(book.xp == before + earned, "No duplicate award")
		check(book.sightings[H.RAT].count == i + 1, "Completed count")
		check(book.sightings[H.RAT].id == first_id, "Journal keeps first completed specimen")
		var saved: Dictionary = bytes_to_var(var_to_bytes(book.snapshot(book.slots)))
		var copy := Trade.new()
		check(copy.valid(saved), "Journal snapshot")
		copy.restore(saved, [])
		check(copy.sightings == book.sightings and copy.xp == book.xp, "Continue keeps XP")
		game._process(1.)
	check(Encounter.quality(22.) == 2 and Encounter.quality(56.) == 0, "Wear tiers")
	var b := resident(H.YELLOW_BACK)
	var n := book.tracks.size()
	game.attempt()
	game._process(1.)
	game.attempt()
	check(b.dead and book.tracks.size() == n + 1, "Quick continuation resolves once")
	check(book.valid(book.snapshot(book.slots)), "No duplicate identities")


func offscreen() -> void:
	game._process(1.)
	var before := book.tracks.size()
	var xp := book.xp
	var a := resident(H.YELLOW_BACK)
	game.attempt()
	check(book.tracks.size() == before + 1, "Open trail before streaming")
	var remaining: float = book.tracks.back().left
	clear(a)
	game._process(remaining + 1.)
	check(book.tracks.size() == before and book.xp == xp, "No extra record after streaming")


func mice() -> void:
	var mice_count := 0
	for k in H.NAMES.size():
		if not H.NAMES[k].ends_with("mouse"):
			continue
		mice_count += 1
		var required := Trade.max_health(H.MASS_MG[k] * .0013, k)
		check(required > 1.1 and required < 6.6, "Small health pool for " + H.NAMES[k])
	check(mice_count == 11, "Entire mouse roster")
	check(Trade.max_health(18000.) > Trade.max_health(1000.), "Duiker balance")
	game._process(2.)
	var a := resident(H.MOUSE)
	a.position.z = -5.
	var before := book.tracks.size()
	game.primary(true)
	game.primary(false)
	check(a.dead and book.tracks.size() == before + 1 and book.tracks.back().ready,
		"Single registered tap resolves a mouse encounter")
	print("Mouse species with low health ", mice_count)


func growing_record() -> void:
	var a := resident(H.GORILLA)
	a.life.progress = .65
	a.young = true
	a.grow()
	var item := Trade.Value.describe(a)
	item.young = a.young
	item.quality = 1
	var grams: float = item.grams
	a.grow(.35)
	game._begin_fall(a, {"item": item})
	check(Trade.Value.valid(item) and item.grams > grams and not item.young and item.quality == 1, "Freeze the latest weight after growth")
	clear(a)

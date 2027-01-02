extends "test_river_life.gd"
## A real river reach with an adult, two floating catches and a bank carcass.
## Keep the normal haul callbacks, including the two in-memory save generations.
var haul
var book: Trade
var croc: River.Resident
var camera: Camera3D


func leave_body(kind: int, id: int, at: Vector3) -> Dictionary:
	var fish := kind == Trade.River.BASE + River.Family.TIGER
	var item := Trade.Value._record(kind, id, 1., 3700. if fish else 78000.)
	item.quality = 2
	item.young = false
	item.taken = []
	Trade.Decay.stamp(item, world.clock.elapsed_days)
	var t := {"at": at, "item": item, "yaw": 0., "ready": true, "points": PackedVector3Array(),
		"progress": 1., "wear": 0., "left": 0.}
	book.tracks.append(t)
	haul.refresh()
	return t


func place(at: Vector3, yaw: float) -> void:
	croc.state = River.REST
	croc.position = at
	croc.rotation.y = yaw
	croc.calm = 0.
	croc.speed = 0.
	croc.appetite = .8
	croc.bank_path.clear()
	river._place(croc, 0.)


func approach(t: Dictionary, label: String) -> void:
	var start := croc.position
	var start_revision: int = session.saves.revision
	# Use the real decision loop, including warning priorities and the hunger gate.
	river._think = 0.
	river._physics_process(STEP)
	check(croc.state == River.SCAVENGE and is_same(t, croc.carrion), "Find " + label)
	var contact := false
	for i in 230:
		haul._physics_process(STEP)
		var prev := croc.position
		river._physics_process(STEP)
		check(prev.distance_to(croc.position) < .2, "Continuous approach " + label)
		if croc.bite > 0. and not contact:
			contact = true
			check(croc.target.is_equal_approx(t.at) and t in book.tracks, "Contact before pickup " + label)
			if camera:
				camera.position = t.at + (Vector3(2., 1.46, -.96) if label == "fish" else Vector3(-1.04, 2.42, -2.65))
				camera.look_at(t.at.lerp(croc.position, .53) + Vector3.UP * .12)
				await shot(label, "scavenge")
		if croc.state != River.SCAVENGE:
			break
	check(contact and start.distance_to(croc.position) > 1., "Moved to " + label)
	check(croc.state == River.RETREAT and croc.appetite == 0., "Fed on " + label)
	check(t not in book.tracks and not haul.bodies.has(t.item.id) and not haul._afloat.has(t.item.id),
		"Cleared field record and mesh " + label)
	check(session.saves.revision == start_revision + 1 and not haul.scavenge(t), "One meal, one save " + label)


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	player = world.player
	river = world.river_life
	haul = session.haul
	book = session.ledger
	for node in [player, session, world.wildlife, river, haul]:
		node.set_physics_process(false)
	for node in [session, session.encounter, world.shoals]:
		node.set_process(false)
	world.wildlife.population_seed = 61283
	world.clock.set_hour(12.5)
	world.weather.select_preset(5)
	var z: float = river.crocodiles(61283, world.clock.day).values()[0]
	var edge := Vector3(world.river_x(z) + world.half_width(z), 0., z)
	world.stream_ground(edge)
	player.position = world.surface_point(edge + Vector3.RIGHT * 12.)
	river._stream(edge)
	croc = river.active[0]
	await physics_frame
	await physics_frame
	if "--capture" in OS.get_cmdline_user_args():
		player.body.hide()
		world.minimap.hide()
		panel.hide()
		camera = Camera3D.new()
		world.add_child(camera)
		camera.current = true
		camera.fov = 41.
	var fish := Trade.River.BASE + River.Family.TIGER
	var channel := edge + Vector3.LEFT * 6.
	var t := leave_body(fish, 54378, channel)
	check(haul._afloat.has(t.item.id), "Fish on water")
	haul.surface_swimmer(t.item.id, channel + Vector3.DOWN * .35, 0.)
	check(not haul.can_scavenge(t), "Still rising")
	haul._physics_process(1.3)
	check(haul.can_scavenge(t), "Surfaced")
	place(channel + Vector3.BACK * 8., .93)
	t.loaded = true
	check(not river._find_carrion(croc), "Protected in cargo")
	t.loaded = false
	book.dragging = t.item.id
	check(not river._find_carrion(croc), "Protected in transit")
	book.dragging = ""
	book.falling[t.item.id] = true
	check(not river._find_carrion(croc), "Still falling")
	book.falling.clear()
	t.ready = false
	check(not river._find_carrion(croc), "Living individual")
	t.ready = true
	croc.appetite = .12
	river._feed(croc)
	check(croc.state == River.REST, "Sated crocodile")
	croc.appetite = .8
	var original: Vector3 = t.at
	await approach(t, "fish")
	check(t.at.z > original.z, "Followed the current")
	var stranded := leave_body(H.HOG, 43175, edge + Vector3.RIGHT * 2.48)
	place(edge + Vector3.LEFT * 3.6, -PI * .5)
	await approach(stranded, "bank")
	check(croc.position.x > edge.x, "Climbed onto land")
	for i in 180:
		river._move(croc, STEP, player.position, true)
		if croc.position.y < -.12:
			break
	check(croc.position.y < -.12, "Back into water after the meal")
	var saved := leave_body(fish, 27588, channel)
	place(channel + Vector3.BACK * 7., 0.)
	river._feed(croc)
	check(croc.state == River.SCAVENGE, "Returning to a new meal")
	player.position = world.surface_point(saved.at + Vector3.BACK)
	check(haul.interact() and book.pack.size() == 1, "Player gets there first")
	player.position = channel + Vector3.FORWARD * 4.
	check(haul.drop_item(0), "Dropped again before next decision")
	check(not haul.scavenge(saved), "Original record cannot claim the newly dropped fish")
	river._move(croc, STEP, player.position, true)
	check(croc.state == River.RETREAT and croc.appetite > .55, "Stale approach stops")
	check(haul.interact() and book.pack.size() == 1, "Dropped fish still available to pack")
	check(book.tracks.is_empty() and book.xp == Trade.XP.pack, "No extra awards")
	await load_game()
	tap(KEY_ENTER)
	check(session.active and session.ledger.tracks.is_empty() and session.ledger.pack.size() == 1,
		"Continue preserves both meals and player's pickup")
	if not failures:
		print("PASS hungry crocodile follows drifting fish, feeds on shore, returns, respects cargo and saves")
	quit(int(failures > 0))

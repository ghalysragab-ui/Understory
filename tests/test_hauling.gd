extends "test_expedition.gd"
## Full walk with in-memory save generations. Supply already recovered
## specimens so wildlife behaviour cannot affect this transport test.
## godot --headless --path game --fixed-fps 30 --script ../tests/test_hauling.gd
## For screenshots omit --headless and append -- --capture.
const Value := Trade.Value
const H := Value.H
const CAPTURE := "res://../build/haul/"


func specimen(k: int, grams: float) -> Dictionary:
	var id := 81279 + k
	var tier := Value.Appearance.morph(id)
	return {
		"id": H.IDS[k] + "/" + str(id), "kind": k, "name": H.NAMES[k],
		"variant": Value.VARIANT[tier], "rarity": Value.RARITY[tier], "grams": grams,
		"price": Value.price(k, grams, tier), "young": false, "quality": 2, "taken": []
	}


func capture_pose(label: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	for i in 2:
		await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path(CAPTURE)
	DirAccess.make_dir_recursive_absolute(folder)
	check(root.get_texture().get_image().save_png(folder + label + ".png") == OK, label)


func resume_walk() -> bool:
	tap(KEY_P)
	var revision: int = session.saves.revision
	await load_game()
	if session.previous.get("revision", -1) != revision:
		check(false, "Latest transport save was rejected")
		return false
	tap(KEY_ENTER)
	for i in 3:
		await physics_frame
	check(session.active and not session.saves.damaged, "Continue from the new title screen")
	return session.active


func check_range() -> void:
	var haul = session.haul
	var player = world.player
	var start: Vector3 = player.position
	player.position = Vector3(-1.42, .55, 30.42)
	# The lamp post obstructs the first test. The second is a parallel
	# line across an open part of the very same deck.
	check(not haul._reachable(Vector3(-1.42, .55, 28.55), haul.REACH), "Blocked by post")
	player.position = start
	check(haul._reachable(start + Vector3.FORWARD * 1.8, haul.REACH), "Clear reach")
	check(not haul._reachable(start + Vector3.FORWARD * 3., haul.REACH), "Beyond reach")


func check_modals() -> void:
	var inventory = world.inventory
	tap(KEY_SLASH)
	check(session.controls.visible and not inventory.is_processing_input(), "Controls active")
	tap(KEY_ESCAPE)
	check(not session.controls.visible and inventory.is_processing_input(), "Controls return")
	tap(KEY_O)
	check(session.journal and session.journal.visible and not inventory.is_processing_input(), "Journal active")
	tap(KEY_ESCAPE)
	check(session.journal and not session.journal.visible and inventory.is_processing_input(), "Journal return")
	check(inventory.visible and inventory.bag.shown, "Bag selection survives overlays")


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 4:
		await physics_frame
	if not session.active:
		check(false, "Enter walk")
		quit(1)
		return
	check_range()
	var heavy := specimen(H.HOG, 78000.)
	var light := specimen(H.RAT, 950.)
	var book: Trade = session.ledger
	var haul = session.haul
	var player = world.player
	check(book.credits == 100 and not book.owns(Trade.REINFORCEMENT), "Free starter leaves wallet and upgrade unchanged")
	check(book.cart_limit() == 150000. and book.cart_tier() == 1 and haul.barrow.tier == 1, "Starter tier")
	check(haul.barrow.visible and haul.near_cart() and book.cart_at == Trade.CART_HOME, "Starter parked at spawn")
	check("150 kg" in haul.hint(true, false), "Desk prompt shows starter capacity")
	# Park out of reach to isolate dragging and hand pickup.
	book.cart_at = player.position + Vector3.FORWARD * 10.
	book.pack.append(light)
	check(book.needs(heavy) != "" and book.can_drag(heavy), "Drag limit exceeds bag limit")
	var trail := {
		"at": player.position + Vector3.FORWARD * (haul.SPAWN_DISTANCE + 20.), "yaw": 0., "item": heavy,
		"ready": true, "points": PackedVector3Array(), "progress": 1., "wear": 0., "left": 0.
	}
	book.tracks.append(trail)
	haul.refresh()
	tap(KEY_Z)
	check(not haul.busy() and not haul.bodies.has(heavy.id), "No remote model or attachment")
	trail.at = player.position + Vector3.FORWARD * 1.68
	haul.refresh()
	var initial: Vector3 = trail.at
	var start: Vector3 = player.position
	check(haul.nearest() == trail and haul.bodies.has(heavy.id), "Walk-up interaction")
	check(haul.interact(false) and book.pack == [light] and not panel.trading, "In field, heavy body stays on ground")
	# At camp a body too large for the bag must not block the desk.
	# Leave the light item out of this interaction to avoid delivering it.
	book.pack.clear()
	tap(KEY_F)
	check(panel.trading and trail in book.tracks and book.records.is_empty(), "Desk accessible beside heavy body")
	tap(KEY_F)
	book.pack.append(light)
	tap(KEY_Z)
	check(haul.busy() and book.dragging == heavy.id, "Attach")
	check(haul.speed_limit() < player.WALK, "Reduced pace")
	key(KEY_S, true)
	key(KEY_SHIFT, true)
	tap(KEY_SPACE)
	for i in 90:
		await physics_frame
	key(KEY_SHIFT, false)
	key(KEY_S, false)
	check(player.position.z > start.z + .6 and player.position.z < start.z + 1.5, "Pull by walking backwards")
	check(absf(player.position.y - start.y) < .05, "No jumping under load")
	check(trail.at.z > initial.z + .4 and haul.busy(), "Body followed")
	check(player.position.distance_to(trail.at) <= haul._length() + .05, "Slack bounded")
	check(heavy.has("earned_drag"), "Moving a load earns experience")
	player.camera.rotation.x = -.78
	await capture_pose("haul-drag")
	var at: Vector3 = trail.at
	var xp := book.xp
	if not await resume_walk():
		quit(1)
		return
	haul = session.haul
	book = session.ledger
	player = world.player
	check(haul.busy() and book.dragging == heavy.id, "Continued mid-drag")
	check(book.pack.size() == 1 and book.tracks.size() == 1, "Separate cargo restored")
	var after := book.pack.front() as Dictionary
	check(after.age_days >= light.age_days, "Time in transit is retained")
	light.age_days = after.age_days
	check(after == light, "Same individual and freshness timestamp after Continue")
	light = after
	check(haul.bodies.has(heavy.id) and book.tracks[0].at.distance_to(at) < .05, "Saved position")
	tap(KEY_Z)
	check(not haul.busy() and book.dragging == "", "Release")
	var released: Vector3 = book.tracks[0].at
	var near: Vector3 = player.position
	player.position += Vector3.BACK * 1.7
	tap(KEY_Z)
	check(not haul.busy() and not haul.nearest() and not haul.interact(), "No distant pickup")
	check(book.tracks[0].at == released, "Release leaves cargo in place")
	player.position = near
	tap(KEY_Z)
	check(haul.busy() and book.xp == xp, "Reattach without duplicate reward")
	tap(KEY_F)
	check(not haul.busy() and not book.tracks and book.records.size() == 1, "Deliver to landing")
	check(book.records[0].id == heavy.id and not haul.bodies.has(heavy.id), "Retire correct model")
	tap(KEY_I)
	tap(KEY_B)
	check_modals()
	tap(KEY_F)
	check(book.pack == [light] and not panel.trading, "Inventory blocks field input")
	check(session.board.visible and not world.inventory.is_processing_input(), "Fieldwork opens over the bag")
	tap(KEY_ESCAPE)
	check(world.inventory.bag.shown and world.inventory.is_processing_input(), "Fieldwork returns to the bag")
	tap(KEY_ENTER)
	check(not book.pack and book.tracks.size() == 1, "Bag to ground")
	check(haul.bodies.has(light.id) and haul.nearest().get("item") == light, "Dropped body reachable")
	tap(KEY_I)
	player.camera.rotation.x = -.95
	await capture_pose("haul-release")
	if not await resume_walk():
		quit(1)
		return
	book = session.ledger
	check(book.pack.is_empty() and book.records.size() == 1, "Dropped and delivered states saved")
	check(book.dragging == "" and session.haul.bodies.has(light.id), "Ground model rebuilt")
	tap(KEY_F)
	check(book.pack.size() == 1 and book.tracks.is_empty(), "Pick back up")
	check(is_equal_approx(book.mass(), 950.) and book.used() == 1, "Mass and slots restored")
	# Resolve decay with the body attached to both the hand pose and ledger.
	var payload := book.records.pop_back() as Dictionary
	trail.item = payload
	trail.at = world.player.position + Vector3.FORWARD * 1.4
	book.tracks.append(trail)
	session.haul.refresh()
	tap(KEY_Z)
	check(session.haul.busy(), "Attach before expiry")
	world.clock.elapsed_days += 5.1
	session._age_bodies()
	check(not session.haul.busy() and not book.dragging and not session.haul.bodies, "Expired load lets go")
	if failures == 0:
		print("PASS hauling reach, drag physics, release, Continue, ground drop, bag, overlays and delivery")
	quit(0 if failures == 0 else 1)

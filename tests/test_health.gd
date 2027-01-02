extends "test_expedition.gd"
## Save compatibility, safe spaces, feedback, recovery and the actual defence
## signal path in the main scene. The test uses an isolated memory store.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const Defence := preload("res://fauna/defence.gd")
var contact_frame := 0


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var player = world.player
	var hp = player.health
	var wildlife = world.wildlife
	var store = session.saves
	var book = session.ledger
	# Use deterministic ticks for the single resident below, even during captures.
	player.set_physics_process(false)
	wildlife.set_physics_process(false)
	session.set_physics_process(false)
	var previous: Dictionary = store.latest(world, book)
	previous.erase("health")
	check(store._valid(previous, world, book), "Earlier walks without HP load")
	hp.restore(32)
	store.restore(previous, world, book)
	check(hp.points == 100, "Previous saves begin at full health")
	for invalid in [-1, 0, 101, 32., true]:
		previous.health = invalid
		check(not store._valid(previous, world, book), "Reject invalid HP")
	session._physics_process(.05)
	wildlife.contact.emit(H.CHIMP, int(Defence.PROFILE[H.CHIMP].w))
	check(not wildlife.defence_enabled and hp.points == 100, "Landing is safe")
	session.equip(0)
	await shot("landing", "guard")
	player.position = world.floor_point(-30.8, .47)
	player.rotation.y = PI * .5
	player.camera.rotation.x = -.16
	world.stream_ground(player.position)
	world.clock.select_preset(1)
	world.clock.advance(3.)
	world.weather.select_preset(5)
	world._process(0.)
	await physics_frame
	await physics_frame
	session._physics_process(.1)
	check(wildlife.defence_enabled, "Left camp")
	tap(KEY_I)
	session._physics_process(.1)
	wildlife.contact.emit(H.LEOPARD, 37)
	check(not wildlife.defence_enabled and hp.points == 100, "Reading the pack is safe")
	tap(KEY_I)
	tap(KEY_SLASH)
	session._physics_process(.1)
	wildlife.contact.emit(H.CHIMP, int(Defence.PROFILE[H.CHIMP].w))
	check(not wildlife.defence_enabled and hp.points == 100, "Controls are safe")
	tap(KEY_ESCAPE)
	session._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	session._physics_process(.1)
	wildlife.contact.emit(H.CHIMP, int(Defence.PROFILE[H.CHIMP].w))
	check(not wildlife.defence_enabled and hp.points == 100, "Inactive window is safe")
	session._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	session._physics_process(.1)
	await encounter()
	var after: int = hp.points
	check(after == 38, "Adult gorilla can hurt the player once")
	wildlife.contact.emit(H.CHIMP, int(Defence.PROFILE[H.CHIMP].w))
	check(hp.points == after, "Simultaneous contacts are capped")
	session._process(.01)
	var saved: Dictionary = store.latest(world, book)
	check(saved.health == after, "Contact autosaves with the walk")
	# The last ticks of the ape's recovery already count toward quiet time.
	check(is_equal_approx(hp.delay, hp.REST - (75 - contact_frame) / 30.), "Twelve seconds from actual contact")
	session._physics_process(hp.delay)
	check(hp.points == after, "No early regeneration")
	session._physics_process(2.)
	check(hp.points == after + 4, "Slow regeneration after quiet")
	hp.restore(100)
	store.restore(saved, world, book)
	check(hp.points == after, "Restore saved health")
	var inventory: Array = world.inventory.slots.duplicate()
	var credits: int = book.credits
	wildlife.contact.emit(H.LEOPARD, 37)
	check(hp.points == 1, "Reduced health")
	session._physics_process(2.)
	await capture("low")
	wildlife.contact.emit(H.CHIMP, int(Defence.PROFILE[H.CHIMP].w))
	check(hp.rescued and hp.points == 50 and player.position == player.START, "Returned to the landing")
	check(world.inventory.slots == inventory and book.credits == credits, "Keep possessions")
	session._process(.01)
	check(store.latest(world, book).health == 50, "Rescue saved at camp")
	session._physics_process(1.)
	await capture("rescued")
	session._physics_process(4.)
	check(hp.points == 100 and not wildlife.defence_enabled, "Full recovery at camp")
	if failures == 0:
		print("PASS health, older saves, menus, focus, gorilla warning, damage, rescue and regeneration")
	quit(0 if failures == 0 else 1)


func encounter(with_guard := false) -> void:
	var wild = world.wildlife
	var a := Animal.new()
	wild.add_child(a)
	var spot: Vector3 = world.floor_point(-33.54, .47)
	check(a.setup(world, H.GORILLA, spot, 911, 0), "Gorilla placement")
	a.position = a._floor(spot)
	a.home = a.position
	a._target = a.position
	a.rotation.y = -PI * .5
	wild.active.append(a)
	var trails: Array[Vector4] = []
	var player = world.player
	a.react_to_encounter(player.position, 4.)
	var hit := false
	for frame in 76:
		session._physics_process(1. / 30.)
		wild.defence.update(wild, 1. / 30.)
		a.tick(1. / 30., player.camera.global_position, 0., 1., trails)
		if frame == 23:
			check(player.health.points == 100 and player.health.message.contains("gorilla"), "Warning precedes contact")
			if with_guard:
				tap(KEY_TAB)
				check(session.ledger.supplies.guarding and not session.encounter.art.visible, "Guard takes over the hands")
				check(not player.health.message.contains("Tab"), "Guard prompt cleared")
				session.supply_art._process(.43)
				panel._process(.12)
				await shot("guard", "survival")
			else:
				await capture("warning")
		if with_guard and not hit and player.health.message.begins_with("Slice Back"):
			hit = true
			panel._process(.12)
			check(wild.defence.phase == Defence.RECOIL and session._leaves.visible, "Deflection startles the charging animal")
			await shot("blocked", "survival")
		if not with_guard and not hit and player.health.points < 100:
			hit = true
			contact_frame = frame
			print("Contact at tick ", frame, ", HP ", player.health.points)
			await capture("contact")
	check(hit and wild.defence.phase == Defence.IDLE, "Resident broke off after contact")
	if with_guard:
		check(not a.dead and a.state == Animal.FLEE and a._encounter_left > 9., "Resident retreats unharmed")
	wild.active.erase(a)
	a.free()


func capture(label: String) -> void:
	# Advance the slower hint and pin refreshes after each simulated time jump.
	panel._process(.1)
	world.minimap._process(.21)
	await shot(label, "guard")

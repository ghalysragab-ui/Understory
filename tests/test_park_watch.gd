extends "test_hauling.gd"
## In-memory main scene. Isolate patrol behaviour from wandering wildlife.
const Watch := preload("res://forest/park_watch.gd")
const DT := 1. / 60.
var park
var team
var player


func bind_session() -> void:
	park = session.park
	team = park.patrols
	player = world.player
	session.set_physics_process(false)
	player.set_physics_process(false)
	world.clock.set_hour(12.)
	world.weather.select_preset(5)
	session.equip(0)


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 3:
		await physics_frame
	bind_session()
	var old: Dictionary = session.saves.latest(world, session.ledger)
	check(old.has("park"), "New walk saves patrol state")
	old.erase("park")
	check(session.saves._valid(old, world, session.ledger), "Walk from before patrols")
	var p: Vector3 = player.position
	for h in [5., 6., 17., 19., 23.]:
		world.clock.set_hour(h)
		park.advance(DT, true)
		var num := 6 if h < 6. or h >= 19. else 8
		check(team.nearby(p, 18000.).size() == 4 * num, "Roster at %d" % h)
	world.clock.set_hour(12.)
	team.arrange_car(p + 201.*Vector3.LEFT, Vector3.BACK)
	park.advance(DT, true)
	check(0 not in park.fleet._cars and not marked(), "No outlying marker or audio")
	team.arrange_car(p + 199.*Vector3.LEFT, Vector3.BACK)
	park.advance(DT, true)
	check(0 in park.fleet._cars and marked(), "Marker and motor at boundary")
	var far = park.fleet._cars[0]
	check(not far.visual and far.motor.stream is AudioStreamWAV, "Audio before visible car")
	world.weather.muted = true
	park.advance(DT, true)
	check(not far.motor.playing, "Mute silences ranger motor")
	world.weather.muted = false
	if "--capture" in OS.get_cmdline_user_args():
		await render()
	# The actors below stand on a straight portion of the trail.
	player.position = world.surface_point(Vector3(0., 0., 20.))
	team.arrange(player.position + Vector3.BACK*3., Vector3.FORWARD)
	check(not park._visible(team.members(0)[0]), "Trunk interrupts view")
	var spot: Vector3 = world.surface_point(Vector3(-13., 0., 9.))
	player.position = spot
	var towards := Vector3(-8., 0., -2.).normalized()
	team.arrange(spot - towards*4., towards)
	var r: Dictionary = team.members(0)[0]
	check(park._visible(r), "Front row of patrol has a view")
	const Flora := preload("res://forest/flora.gd")
	var patch := Flora.new()
	patch.plant(Flora.COFFEE, spot - towards * .35, .7, 0.)
	patch.finish(world.flora)
	var cell := Vector2i(-1, 0)
	var old_patch = world.flora.patches.get(cell)
	world.flora.patches[cell] = patch
	player.set_height(player.LOW)
	check(park._visible(r), "Small shrubs do not hide a crouching player")
	player.set_height(player.EYE)
	check(park._visible(r), "Standing above the same patch")
	if old_patch:
		world.flora.patches[cell] = old_patch
	else:
		world.flora.patches.erase(cell)
	patch.free()
	var sample := specimen(H.HOG, 74000.)
	session.encounter.recorded.emit(sample, spot)
	check(team.pursuing == -1, "Ordinary encounter")
	session.equip(1)
	session.encounter._cue()
	check(park._noise_delay == 0. and team.pursuing < 0, "Silent starter")
	var restricted := specimen(H.CHIMP, 38000.)
	session.encounter.recorded.emit(restricted, spot)
	check(team.pursuing == 0, "Restricted encounter")
	if team.pursuing != 0:
		print("Staging: ", r.position, r.forward, spot, player.camera.position)
		quit(1)
		return
	check("rangers" in panel._note, "Visible patrol notice")
	# Losing an observation must keep the previous destination.
	var seen: Vector3 = park.last_known
	player.position = world.surface_point(spot + Vector3.LEFT * 76.)
	for i in 49:
		park.advance(DT, true)
	check(team.pursuing == -1 and park.remembered == 0 and team.members(0)[0].extended, "Crew searches")
	check(park.last_known.is_equal_approx(seen), "Memory stays with the sighting")
	var record: Dictionary = park.snapshot()
	check(Watch.valid(record), "Valid search")
	var broken := record.duplicate(true)
	broken.spot.x = INF
	check(not Watch.valid(broken), "Reject corrupt search position")
	check(session.save(), "Save in search")
	await load_game()
	tap(KEY_ENTER)
	bind_session()
	check(session.active and not session.saves.damaged, "Continue accepts ongoing search")
	check(park.remembered == 0 and park.last_known.is_equal_approx(seen), "Continue keeps memory")
	player.position = spot
	team.arrange(spot - towards*4., towards)
	park.advance(DT, true)
	check(team.pursuing == 0, "Recognised on return")
	var t: float = team.elapsed
	for i in 90:
		park.advance(DT, false)
	check(team.elapsed == t and player.health.points == 100, "Paused during menu")
	session.park_contact(Watch.POINTS)
	session._process(.62)
	var checkpoint: Dictionary = session.saves.latest(world, session.ledger)
	check(checkpoint.get("health") == 90 and Watch.valid(checkpoint.park), "Nonfatal contact checkpoint")
	player.health.restore(100)
	check_group_rate()
	# Report the entire encounter once through recovery.
	var lowest := 100
	for i in 200:
		park.advance(DT, true)
		lowest = mini(lowest, player.health.points)
		if player.health.rescued:
			break
	check(lowest < 100 and player.health.rescued, "Pulses and recovery")
	check(player.position == player.START and player.health.points == 50, "Safe return")
	check(team.pursuing < 0 and park.remembered == -1, "End pursuit")
	player.position = spot
	team.arrange(spot - towards*4., towards)
	var book: Trade = session.ledger
	book.cart_at = spot + towards*.75
	book.pushing = true
	book.tracks.append({"loaded": true, "ready": true, "item": sample, "at": spot})
	park._observe(spot)
	check(team.pursuing < 0, "Ordinary cart load")
	book.tracks[0].item = restricted
	park._observe(spot)
	check(team.pursuing == 0, "Restricted cart load")
	book.tracks.clear()
	book.pushing = false
	park.end_chase()
	team.arrange_car(spot + Vector3.FORWARD * 115., Vector3.BACK)
	check_audio_events()
	check(team.members(0)[0].investigating and team.pursuing == -1, "Noise gets checked separately")
	test_cadence()
	if not failures:
		print("PASS shifts, motor, map, wildlife, cart, sound, pursuit, search memory, saves, pulses, recovery")
	quit(int(failures > 0))


# Exercise the real audio callback for every design, including cached cues.
func check_audio_events() -> void:
	const SILENT := [1, 2, 10, 20, 22, 25, 28, 31]
	var book: Trade = session.ledger
	var equipped := book.equipped
	var reports := PackedVector3Array()
	var record := func(at: Vector3): reports.append(at)
	session.encounter.loud_event.connect(record)
	for id in Trade.GEAR:
		book.equipped = id
		for visit in 2:
			var before := reports.size()
			session.encounter._cue()
			check(reports.size() - before == (0 if id in SILENT else 1), "Audio event for " + Trade.NAMES[id])
			check(session.encounter._sound.stream != null, "Player audio for " + Trade.NAMES[id])
			session.encounter._sound.stop()
	check(reports.size() == 20 and reports[0] == player.position, "Patrol cue locations")
	session.encounter.loud_event.disconnect(record)
	book.equipped = equipped


# Restore HP between frames to measure a full second of contacts for
# each possible number of active crew members after the initial travel.
func check_group_rate() -> void:
	var cooldowns: Array = park._cooldown.duplicate()
	var rows: Array = team.members(0)
	check(rows.size() == 4, "Full crew at the start")
	for count in range(1, rows.size() + 1):
		park._stop_fx()
		for row in rows.slice(0, count):
			park._contacts[row.member] = row
			park._cooldown[row.member] = 0.
		var events := 0
		for i in 85:
			park._respond(DT)
			var points: int = 100 - player.health.points
			if i >= 25 and points > 0:
				check(points == count * 10, "Simultaneous contacts from %d rangers" % count)
				events += 1
			player.health.restore(100)
		check(events == 4, "Four contacts per ranger at group size %d" % count)
	park._cooldown = cooldowns
	park._stop_fx()
	park._check = 0.


func test_cadence() -> void:
	var hp = player.health
	hp.restore(100)
	for i in 4:
		hp.pulse(Watch.POINTS)
	check(hp.points == 60 and hp.stun == 0., "Four independent contacts")
	var fx = park.pulses[0]
	var actor := preload("res://forest/ranger_art.gd").new()
	world.add_child(actor)
	actor.setup(0)
	actor.position = player.position + Vector3.LEFT * 4.
	var count := 0
	for i in 78:
		if fx.animate(DT, player.camera.global_position):
			count += 1
		if i < 60 and i % 15 == 0:
			fx.start(actor)
	check(count == 4, "Four independent pulses arrive")
	fx.clear()
	actor.queue_free()


func marked() -> bool:
	for info in world.minimap.patrol_cars:
		if info.group == 0:
			return true
	return false


func render() -> void:
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.current = true
	camera.fov = 44.
	player.body.hide()
	world.minimap.hide()
	panel.hide()
	var centre: Vector3 = session.ledger.cart_at
	session.haul.barrow.hide()
	var heading := Vector3.FORWARD
	team.arrange_car(centre, heading)
	park.advance(0., false)
	camera.position = centre + Vector3(3.53, 2.1, -3.45)
	camera.look_at(centre + Vector3(0., 1.13, .22))
	await shot("vehicle", "rangers")
	world.clock.set_hour(21.5)
	world._process(0.)
	park.advance(0., false)
	await shot("vehicle-night", "rangers")
	world.clock.set_hour(16.6)
	world._process(0.)
	var spot: Vector3 = world.surface_point(Vector3(-2.56, 0., 23.8))
	team.arrange(spot, Vector3.BACK)
	park.advance(0., false)
	camera.position = spot + Vector3(.23, 1.63, 4.53)
	camera.look_at(spot + Vector3(0., .95, -.86))
	await shot("crew", "rangers")
	team.pursue(0)
	for i in 20:
		team.tick(DT, spot + Vector3.BACK*8., 8)
	park.advance(0., false)
	await shot("response", "rangers")
	var aim := Vector3(-13., 0., 9.)
	var facing := Vector3(-8.,0.,-2.).normalized()
	team.arrange(aim-facing*4., facing)
	park.advance(0., false)
	camera.position = world.surface_point(aim) + Vector3.UP*1.56
	camera.look_at(world.surface_point(aim-facing*5.) + Vector3.UP)
	await shot("trail", "rangers")
	team.pursue(0)
	for i in 20:
		team.tick(DT, aim, 8)
	for i in 4:
		var fx = park.pulses[i]
		fx.start(team.members(0)[i].art)
		fx.animate(.051 + .023*i, camera.position - Vector3.UP*.38)
	await shot("pulse", "rangers")
	park._stop_fx()
	var lead = team.members(0)[0].art
	camera.fov = 40.
	camera.position = lead.position + facing * 1.92 + facing.cross(Vector3.UP)*1.32 + Vector3.UP*1.32
	camera.look_at(lead.position + Vector3.UP*1.078 + facing*.12)
	await shot("uniform", "rangers")
	team.arrange_car(aim - facing*3.2, facing)
	park.advance(0., false)
	camera.fov = 42.
	camera.position = world.surface_point(aim + facing * 1.22 - facing.cross(Vector3.UP)*2.) + Vector3.UP*1.8
	camera.look_at(world.surface_point(aim - facing*3.3) + Vector3.UP * 1.22)
	await shot("road", "rangers")
	team.release()
	camera.queue_free()
	player.body.show()
	player.camera.current = true
	world.minimap.show()
	panel.show()
	session.haul.barrow.show()

extends "test_park_watch.gd"
## Stage the patrol and ledger in an isolated copy of the real scene.
const Foliage := preload("res://forest/flora.gd")
const CELL := Vector2i(-1, 0)
var spot: Vector3
var forward := Vector3(-8., 0., -2.).normalized()
var plants
var previous_patch


func stage() -> void:
	bind_session()
	session.encounter.set_process(false)
	spot = world.surface_point(Vector3(-13., 0., 9.))
	player.position = spot
	previous_patch = world.flora.patches.get(CELL)


func bush() -> void:
	plants = Foliage.new()
	plants.plant(Foliage.COFFEE, spot, 1.2, 0.)
	plants.finish(world.flora)
	world.flora.patches[CELL] = plants


func clear_bush() -> void:
	if previous_patch:
		world.flora.patches[CELL] = previous_patch
	else:
		world.flora.patches.erase(CELL)
	plants.free()


func field_record(kind: int, ready: bool) -> Dictionary:
	var row := specimen(kind, Value.MASS_MG[kind] * .001)
	return {"item": row, "at": spot + forward * 2., "ready": ready, "wear": 0.,
		"points": PackedVector3Array(), "progress": 1. if ready else .25, "left": 0. if ready else 9.}


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 4:
		await physics_frame
	stage()
	for group in team.COUNT:
		team.arrange_car(spot + Vector3.RIGHT * (400. + 50. * group), forward, group)
	team.arrange(spot - forward * 4., forward)
	var book: Trade = session.ledger
	var ordinary := field_record(H.HOG, true)
	var injured := field_record(H.ELEPHANT, false)
	check(Trade.restricted(injured.item) and not Trade.restricted(ordinary.item), "Expected wildlife categories")
	park.sound_event(spot)
	book.tracks.append(ordinary)
	park.advance(DT, true)
	check(team.members(0)[0].investigating and not team.members(0)[0].extended and team.pursuing < 0,
		"Sound and unrestricted wildlife alone cannot start a pursuit")
	injured.at = spot + forward * 300.
	book.tracks.append(injured)
	park._observe(spot)
	check(team.pursuing == -1 and park._reported.is_empty(), "Unseen record implicated a visible visitor")
	injured.at = spot + forward * 2.
	bush()
	park._observe(spot)
	var search: Dictionary = park.snapshot()
	var site: Dictionary = search.units.groups[0]
	check(team.pursuing < 0 and site.extended and site.sweep.size() == 8 and site.origin == injured.at,
		"Visible injury did not open the extended search without seeing the visitor")
	check(search.reported.get(injured.item.id) == 1 and Watch.valid(search), "Per-crew record not saved")
	search.reported[injured.item.id] = 1 << team.COUNT
	check(not Watch.valid(search), "Out-of-range report accepted")
	search.erase("reported")
	check(Watch.valid(search), "Older walks without reports rejected")
	for i in 18:
		park.advance(DT, true)
	# The stall timer resets normally as a ranger moves. Check the actual
	# search progress on either side of the second event without advancing time.
	var distance: float = team._units[0].closest
	park._noise_delay = 0.
	park.sound_event(spot - forward * 9.)
	park._observe(spot)
	check(team._units[0].origin == injured.at and distance < 10. and team._units[0].closest == distance,
		"Repeated noise or sighting restarted a confirmed search")
	check(team.pursuing < 0 and player.health.points == 100, "Unexpected player contact during search")
	book.tracks.erase(ordinary)
	book.credits = 6000
	check(session.save(), "Cannot save an active incident")
	clear_bush()
	await load_game()
	tap(KEY_ENTER)
	stage()
	check(session.active and not session.saves.damaged and team.members(0)[0].extended and
		park._reported.get(injured.item.id) == 1, "Continue lost injury search")
	book = session.ledger
	# The alert survives removal of the animal during the search.
	book.tracks.clear()
	park._observe(spot)
	check(team.pursuing == 0 and park._cooldown[0] == 0. and park._reported.is_empty(),
		"Missed the player after the crew found an injured elephant")
	park.advance(DT, true)
	check(not park._contacts.is_empty(), "No crew response after discovery")
	bush()
	for i in 60:
		park.advance(DT, true)
	check(team.pursuing < 0 and player.health.points == 100 and park._contacts.is_empty(),
		"Stale player contacts continued after hiding")
	clear_bush()
	team.arrange(spot - forward * 4., forward)
	park.end_chase()
	# A body found later, with no new sound or completion signal.
	var fallen := field_record(H.ELEPHANT, true)
	book.tracks.append(fallen)
	bush()
	park._observe(spot)
	check(team.pursuing == -1 and team.members(0)[0].extended and team._units[0].origin == fallen.at,
		"Late discovery of a completed record")
	team.arrange(spot - forward * 4., forward, 1)
	park._observe(spot)
	check(park._reported.get(fallen.item.id) == 3, "Second crew did not inspect independently")
	team.arrange_car(spot + Vector3.RIGHT * 400., forward, 1)
	clear_bush()
	park._observe(spot)
	check(team.pursuing == 0 and not park.theft_chase, "No ordinary pursuit after later discovery")
	session.park_contact(110)
	check(park.awaiting_bribe and session.bribe_panel.visible, "Confirmed wildlife case did not offer a bribe")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	park._observe(spot)
	check(book.credits == 1000 and team.dismissed(0) and team.pursuing < 0, "Bribe did not clear the pursuit")
	team.pursue(0, true)
	check(team.pursuing == 0 and not team.dismissed(0), "A fresh attack must end a paid departure")
	team.release()
	book.tracks.clear()
	check_river()
	if not failures:
		print("PASS noise, wildlife reports, search, cover, rediscovery, Continue, bribe and new provocation")
	quit(int(failures > 0))


func check_river() -> void:
	const River := preload("res://fauna/river_life.gd")
	var resident := River.Resident.new()
	resident.add_child(resident.rig)
	resident.family = River.Family.founder(Trade.River.NILE, 7454383, false)
	resident.hippo = false
	resident.position = spot + forward * 2.
	world.river_life.active.append(resident)
	var book: Trade = session.ledger
	team.arrange(spot - forward * 4., forward)
	park._check_wildlife()
	check(not team.members(0)[0].extended, "Healthy river resident flagged")
	book.river_hp[resident.family.key()] = {"day": world.clock.elapsed_days, "health": .8, "maximum": 100.}
	park._check_wildlife()
	check(team.members(0)[0].extended and team._units[0].origin == resident.position, "Missing river case")
	book.river_hp.clear()
	park._check_wildlife()
	check(park._reported.is_empty(), "Recovered river resident kept a stale report")
	world.river_life.active.erase(resident)
	resident.free()

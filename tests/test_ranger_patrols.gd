extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_ranger_patrols.gd
## Append -- --forest to check real roads and the western sweep as well.
const Patrols := preload("res://forest/ranger_patrols.gd")
const DT := 1. / 60.
const HERE := Vector3(125, .5, 14)
var failures := 0


class Field:
	extends "res://forest/basin.gd"

	func surface_point(at: Vector3) -> Vector3:
		at.y = -.6 if absf(at.x - HERE.x) < 1.6 and absf(at.z - 9.) < 1. else .5
		return at

	func surface_at(pos: Vector3) -> String:
		return "water" if pos.y < 0. else "soil"


func _initialize() -> void:
	run.call_deferred()


func check(value: bool, desc: String) -> void:
	if value:
		return
	failures += 1
	if failures < 8:
		push_error(desc)


func run() -> void:
	var field := Field.new()
	root.add_child(field)
	var patrols := Patrols.new()
	field.add_child(patrols)
	field.box_at(Vector3(HERE.x, 1.4, 4.), Vector3(2.2, 2.8, 1.2))
	await physics_frame
	await physics_frame
	patrols.configure(field, 1027)
	var centre := Vector3(800., .5, 0.)
	var cars := patrols.nearby_cars(centre, 18000.)
	check(cars.size() == 8, "Day shift")
	check(patrols.nearby(centre, 18000.).size() == 32, "Four crew per car")
	patrols.tick(2., centre, 6)
	check(patrols.nearby_cars(centre, 18000.).size() == 6, "Night shift")
	check(patrols.nearby(centre, 18000.).size() == 24, "Night crew")
	check(patrols.get_child_count() == 0, "No walking rigs while mounted")
	var moved := patrols.nearby_cars(centre, 18000.)
	for i in moved.size():
		check(moved[i].position.distance_to(cars[i].position) > 3., "Distant patrols keep moving")
	patrols.tick(DT, centre, 8)
	# A short private route facing a dry open road.
	patrols.arrange_car(HERE, Vector3.BACK)
	for i in 60:
		patrols.tick(DT, HERE + Vector3.LEFT * 8.)
	check(patrols.nearby_cars(HERE, 15.)[0].position.z > HERE.z + 3., "Local road movement")
	patrols.arrange_car(HERE, Vector3.FORWARD)
	var player := HERE + Vector3.FORWARD * 16.
	check(patrols.investigate(player, 0), "Investigation accepted")
	check(patrols.members(0)[0].mounted and patrols.members(0)[0].investigating, "Start by road")
	for i in 80:
		patrols.tick(DT, player)
	var car: Dictionary = patrols.nearby_cars(HERE, 10.)[0]
	check(car.investigating and not car.mounted and car.position.z > 10. and car.position.z < HERE.z, "Parked before the pool")
	check(patrols.get_child_count() == 4, "Walking crew streamed in together")
	var searching := patrols.snapshot()
	check(Patrols.valid(searching), "Investigation snapshot valid")
	patrols.pursue(0)
	check(not patrols.investigate(HERE, 0), "Investigation cannot interrupt pursuit")
	for i in 290:
		patrols.tick(DT, player)
		for person in patrols.members(0):
			var p: Vector3 = person.position
			check(p.y >= 0., "No ranger in deep water")
			check(absf(p.x - HERE.x) > 1.1 or absf(p.z - 4.) > .6, "No ranger in solid object")
			check(person.forward.is_normalized(), "Unit facing")
	var people := patrols.nearby(player, 5.)
	check(people.size() == 4 and people[0].art.visible, "Crew reached player on foot")
	var saved: Dictionary = bytes_to_var(var_to_bytes(patrols.snapshot()))
	check(Patrols.valid(saved), "Valid pursuit save")
	patrols.configure(field, 1027)
	patrols.restore(saved)
	check(patrols.pursuing == 0 and patrols.members(0)[0].position == people[0].position,
		"Pursuit and positions survive save")
	check(patrols.nearby_cars(car.position, .01).size() == 1, "Parked car restored")
	patrols.release()
	for i in 800:
		patrols.tick(DT, player)
	check(patrols.pursuing == -1 and patrols.members(0)[0].mounted, "Return to road after pursuit")
	patrols.restore(searching)
	var searched := 0.
	var span := 0.
	for i in 6900:
		patrols.tick(DT, player)
		if i % 30 != 0:
			continue
		var team := patrols.members(0)
		if team[0].mounted:
			break
		if team[0].investigating:
			searched += .5
			# Seat numbers no longer determine opposite assignments.
			for a in team:
				for b in team:
					span = maxf(span, a.position.distance_to(b.position))
		if i == 1800:
			var sweep := patrols.snapshot()
			check(Patrols.valid(sweep), "Save in the middle of a sweep")
			patrols.restore(sweep)
	check(patrols.members(0)[0].mounted, "Investigation ends without pursuit")
	check(searched > 45. and searched < 80. and span > 140., "Long, divided search")
	patrols.arrange_car(HERE, Vector3.BACK)
	patrols.pursue(0)
	for i in 240:
		patrols.tick(DT, HERE + Vector3.LEFT * 16., 8, HERE + Vector3.BACK * 10.)
	check(patrols.members(0)[0].position.z > HERE.z + 8., "Only follow last-known position")
	patrols.search_last_seen(HERE + Vector3.BACK * 10., 0)
	var extended := patrols.snapshot()
	check(patrols.pursuing == -1 and patrols.members(0)[0].extended and
		extended.groups[0].sweep.size() > searching.groups[0].sweep.size(), "Longer second pass")
	check(Patrols.valid(extended), "Extended save valid")
	saved.groups[0].crew.pop_back()
	check(not Patrols.valid(saved), "Incomplete save rejected")
	searching.groups[0].crew[0].at.x = INF
	check(not Patrols.valid(searching), "Nonfinite position rejected")
	check_coordination(patrols, field)
	check_departure(patrols, field)
	check_counters(patrols, field)
	if "--forest" in OS.get_cmdline_user_args():
		field.queue_free()
		await physics_frame
		await check_roads()
	if not failures:
		print("PASS shift count, streamed crews, adaptive search, spacing, pursuit, dry detours, return, settlement, counters and saves")
	quit(int(failures > 0))


func check_coordination(patrols: Patrols, field: Field) -> void:
	patrols.configure(field, 1027)
	var point := Vector3(245., .5, 120.)
	var front := Vector3.FORWARD
	var right := Vector3.RIGHT
	var positions := [point + front * 3., point - right * 3., point + right * 19.8, point - front * 3.]
	patrols.arrange(point - front * 20., front, 0, positions)
	patrols.investigate(point, 0)
	var u := patrols._units[0]
	var stop := point + right * 20.
	u.sweep = PackedVector3Array([stop, point + front * 21.])
	u.linger = .005
	patrols.tick(DT, point)
	check(u.sectors[2].is_equal_approx(stop), "Closest walker takes nearby stop")
	var first := u.crew[2].forward
	for i in 60:
		patrols.tick(DT, point)
	check(u.linger == 0. and u.crew[0].speed > 3., "First arrival does not freeze the search")
	check(u.crew[2].at.distance_to(stop) < .5 and first.dot(u.crew[2].forward) < .98, "Early arrival looks around")
	var saved := patrols.snapshot()
	check(not patrols.investigate(point + right, 0) and u.sectors == saved.groups[0].sectors,
		"Nearby repeat sound preserves assigned stops")
	patrols.restore(saved)
	u = patrols._units[0]
	check(u.sectors == saved.groups[0].sectors, "Continue preserves assigned stops")
	for i in [0, 1]:
		patrols.apply_points(0, i, Patrols.MAX_HP, -1)
	u.linger = .005
	patrols.tick(DT, point)
	check(u.sectors[2].distance_to(u.sectors[3]) > 41., "Two survivors divide the full circle")
	check(u.sweep.is_empty() and not patrols.investigate(point, 0), "Repeat sound preserves the final leg")
	patrols.arrange(point, front)
	patrols.pursue(0)
	var report := point + front * 25.
	for i in 180:
		patrols.tick(DT, point + Vector3.LEFT * 50., 8, report)
	check(u.crew[2].speed > 6. and u.crew[2].at.z < point.z - 14., "Reassigned lead closes on remembered position")
	check(u.crew[2].at.distance_to(u.crew[3].at) > 3., "Distinct paths during approach")
	for i in 120:
		patrols.tick(DT, point + Vector3.LEFT * 50., 8, report)
	check(u.crew[2].at.distance_to(report) < 1.1 and u.crew[3].forward.dot(u.crew[3].at.direction_to(report)) > .95,
		"Lead role transferred and both walkers face the saved location")


func check_departure(patrols: Patrols, field: Field) -> void:
	patrols.configure(field, 1027)
	var car := Vector3(210., .5, 0.)
	var visitor := car + Vector3.FORWARD * 14.
	patrols.arrange_car(car, Vector3.FORWARD, 7)
	patrols.pursue(7)
	for i in 120:
		patrols.tick(DT, visitor)
	var legacy := patrols.snapshot()
	for row in legacy.groups:
		row.erase("departing")
	check(Patrols.valid(legacy), "Previous patrol saves still accepted")
	patrols.dismiss(7)
	check(patrols.pursuing == -1 and patrols.dismissed(7) and not patrols.dismissed(0),
		"Settlement applies to the original crew")
	var leaving := patrols.snapshot()
	patrols.configure(field, 1027)
	patrols.restore(leaving)
	check(patrols.dismissed(7) and patrols.members(7)[0].returning, "Walking departure restored")
	check(not patrols.investigate(visitor, 7), "No new errand while boarding")
	patrols.search_last_seen(visitor, 7)
	patrols.pursue(7)
	check(patrols.pursuing == -1 and patrols.members(7)[0].returning, "Continue returning")
	for i in 480:
		patrols.tick(DT, visitor, 6)
		if patrols.members(7)[0].mounted:
			break
	check(patrols.members(7)[0].mounted and patrols.dismissed(7), "Depart after shift change")
	for i in 160:
		patrols.tick(DT, visitor, 6)
	check(patrols.members(7)[0].position.z > car.z + 2., "Drive away from visitor")
	var road := patrols.snapshot()
	patrols.configure(field, 1027)
	patrols.restore(road)
	check(patrols.dismissed(7) and not patrols.investigate(visitor, 7), "Driving departure restored")
	patrols.tick(DT, visitor + Vector3.RIGHT * 230., 6)
	check(not patrols.dismissed(7), "Clear once the car leaves the encounter area")
	patrols.restore(legacy)
	check(patrols.pursuing == 7 and not patrols.dismissed(7), "No settlement in legacy saves")
	patrols.release()
	check(not patrols.dismissed(7), "Ordinary release remains separate")
	legacy.groups[7].departing = true
	check(not Patrols.valid(legacy), "Reject conflicting chase and settlement")
	leaving.groups[7].departing = 1
	check(not Patrols.valid(leaving), "Reject invalid settlement value")


func check_counters(patrols: Patrols, field: Field) -> void:
	patrols.configure(field, 1027)
	var car := Vector3(210., .5, 0.)
	var visitor := car + Vector3.FORWARD * 14.
	patrols.arrange_car(car, Vector3.FORWARD)
	check(not patrols.counter(0, 0, 30), "No counter outside a pursuit")
	patrols.pursue(0)
	for i in 180:
		patrols.tick(DT, visitor)
	for person in patrols.members(0):
		check(person.hp == 300, "Each member starts with 300 HP")
	check(not patrols.counter(1, 0, 20) and not patrols.counter(0, 4, 20)
		and not patrols.counter(0, -1, 20) and not patrols.counter(0, 0, -1), "Invalid counter")
	check(patrols.counter(0, 0, 36) and patrols.counter(0, 1, 48), "Independent counters")
	var team := patrols.nearby(visitor, 6.)
	check(team.size() == 4 and team[0].hp == 264 and team[1].hp == 252 and team[2].hp == 300
		and team[3].hp == 300 and patrols.members(1)[0].hp == 300, "Only selected HP changed")
	var partial := patrols.snapshot()
	check(patrols.counter(0, 0, 280) and not patrols.counter(0, 0, 1), "Clamp and retire")
	check(partial.groups[0].conditions[0].hp == 264, "Snapshot independent of live HP")
	var saved: Dictionary = bytes_to_var(var_to_bytes(patrols.snapshot()))
	check(Patrols.valid(saved), "Individual HP save")
	patrols.restore(saved)
	for i in 300:
		patrols.tick(DT, visitor)
	team = patrols.members(0)
	check(team[0].hp == 0 and not team[0].pursuing and not team[0].investigating
		and team[0].position == saved.groups[0].fallen[0] and team[1].pursuing
		and team[1].position.distance_to(visitor) < 3., "One inactive while others continue")
	patrols.search_last_seen(visitor, 0)
	team = patrols.members(0)
	check(not team[0].investigating and team[1].investigating and team[1].hp == 252
		and not patrols.counter(0, 1, 100), "No reactivation during search")
	patrols.pursue(0)
	for i in range(1, 4):
		check(patrols.counter(0, i, 300), "Other members withdraw independently")
	check(patrols.pursuing == -1 and patrols.vacant(0), "Full defeat ends pursuit")
	for i in 480:
		patrols.tick(DT, visitor)
	var road := patrols.snapshot()
	patrols.restore(road)
	team = patrols.members(0)
	check(not team[0].mounted and team[0].hp == 0 and team[1].hp == 0, "No refresh at boarding")
	patrols.tick(DT, visitor + Vector3.RIGHT * 230.)
	for person in patrols.members(0):
		check(person.hp == 0, "Leaving the area cannot reset a defeated member")
	for row in saved.groups:
		row.erase("conditions")
		row.erase("fallen")
		row.erase("taken")
	check(Patrols.valid(saved), "HP optional in older saves")
	patrols.restore(saved)
	check(patrols.members(0)[0].hp == 300, "Older saves start with full HP")
	saved.groups[0].hp = PackedInt32Array([0, 34, 55, 100])
	check(Patrols.valid(saved), "Integer HP save")
	patrols.restore(saved)
	check(patrols.members(0)[0].hp == 0 and is_equal_approx(patrols.members(0)[1].hp, 102.)
		and patrols.members(0)[2].hp == 165. and patrols.members(0)[3].hp == 300., "Legacy meter migration")
	saved.groups[0].hp[0] = 101
	check(not Patrols.valid(saved), "HP over cap rejected")
	saved.groups[0].hp = PackedInt32Array([70])
	check(not Patrols.valid(saved), "Invalid crew HP length rejected")


func check_roads() -> void:
	var forest := preload("res://forest/expansion.gd").new()
	root.add_child(forest)
	forest.make_basin()
	# Keep the loaded collision tiles centred on the Mbau fork.
	forest.stream_ground(Vector3(-45, .5, 10))
	forest.populate()
	var patrols := Patrols.new()
	forest.add_child(patrols)
	await physics_frame
	await physics_frame
	patrols.configure(forest, 4812)
	var presence := 0.
	var landing := Vector3(0., .55, 31.)
	for unit in patrols._units:
		for metre in ceili(unit.length):
			var p := patrols._ground(unit.sample(metre))
			check(patrols._dry(p), "Dry patrol road %d at %s" % [unit.id, p])
			if unit.id == 0 and p.distance_to(landing) < 200.:
				presence += 1. / unit.length
	check(presence > .35 and presence < .45, "Occasional passage through the original walk")
	var west := patrols._units[0]
	for i in ceili(8. * west.length):
		west.cursor = i * .25
		west.at = west.sample(west.cursor)
		west.forward = patrols._tangent(west)
		check(patrols._road_clear(west), "Clear road at %s" % west.at)
	west.cursor = 0.
	west.at = west.sample(0.)
	west.forward = patrols._tangent(west)
	var completed := false
	for i in 16000:
		var before := west.cursor
		patrols.tick(DT, west.at + Vector3.LEFT * 9.)
		if west.cursor < before and before > 2. * west.length - 1.:
			completed = true
			break
		check(absf(west.cursor - before) < 1., "No premature reversal")
	check(completed, "Complete west road in both directions")
	west.cursor = 14.
	west.at = west.sample(14.)
	west.forward = patrols._tangent(west)
	var marker := forest.surface_point(Vector3(-27., .5, 12.))
	check(patrols.investigate(marker, 0), "Western approach")
	var walked := false
	for i in 9600:
		patrols.tick(DT, marker)
		walked = walked or west.mode == Patrols.INVESTIGATING
		if west.mode == Patrols.DRIVING:
			break
	check(walked and west.mode == Patrols.DRIVING, "All four return from the western sweep")
	print("West patrol %.2f m, %.2f%% of road in original landing neighbourhood" % [west.length, 100. * presence])

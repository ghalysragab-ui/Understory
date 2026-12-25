extends SceneTree
## Exercise all social species on actual forest geometry. No assertions
## about encounter frequency. Placements use the regular developer UI code.
const H := preload("res://fauna/habitats.gd")
const Party := preload("res://fauna/party.gd")
var failures := 0
var traces: Array[Vector4] = []


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		if failures < 15:
			push_error(label)


func run():
	var world = load("res://walk.tscn").instantiate()
	world.wildlife.population_seed = 61283
	root.add_child(world)
	world.wildlife.set_physics_process(false)
	world.player.set_physics_process(false)
	world.player.position = world.floor_point(-32., 4.6)
	world.developer.set_enabled(true)
	world.weather.rain = 0.
	await physics_frame
	await physics_frame
	var dev = world.developer
	var animals = world.wildlife
	var meals := {}
	var total := 0
	for k in Party.SOCIAL:
		if k in H.AQUATIC:
			world.player.position = world.player.START
		dev._random.seed = 102 + k
		world.clock.set_hour(
			22. if H.PERIOD[k] == H.NIGHT else (6. if H.PERIOD[k] == H.CREPUSCULAR else 12.)
		)
		world.player.rotation.y = 0.
		var result: String = dev.spawn_party(k)
		var group = animals.guests
		check(
			group.size() >= Party.SOCIAL[k].x and group.size() <= Party.SOCIAL[k].y,
			"Placement " + H.IDS[k] + " " + result
		)
		if group.is_empty():
			continue
		var guide = group[0]
		total += group.size()
		for a in group:
			check(a.party and a.party == guide.party and a.group.size() == group.size(), "Lost group")
			check(a.leader == null if a == guide else a.leader == guide, "Leader")
			check(a.mind._head is Node3D and a.young == a.rig.juvenile, "Wrong rig")
			if a.young:
				check(a.size < guide.size, "Juvenile size")
			a._hunger = .88
		var acted := false
		for i in 210:
			for a in group:
				a.tick(.10, Vector3(600, 50, 600), 0., 1., traces)
				if not a.mind.meal.is_empty():
					meals[a.mind.meal] = true
				if a.state == a.FORAGE or a._feeding > .15:
					acted = true
		check(acted, "Inactive group " + H.IDS[k])
		for a in group:
			check(a.position.is_finite() and a.mind._head.rotation.is_finite(), "Bad pose")
			check(
				a.branches or a.position.distance_to(guide.position) < a.party.spacing * 6.,
				"Group dispersed " + H.IDS[k]
			)
		dev.clear_spawned()
		check(animals.active.is_empty(), "Clear left stale animals")
		await physics_frame
	check(meals.size() >= 3, "Insufficient diet variety in forest fixture")
	print("Observed ", total, " animals with meals ", meals.keys())
	if failures == 0:
		print(
			"PASS all ",
			Party.SOCIAL.size(),
			" social species on live terrain, group relationships, poses, spacing, foraging and cleanup"
		)
	quit(1 if failures else 0)

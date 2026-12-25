extends SceneTree
## Controlled pursuit and diet checks. A disturbance is injected after each
## landing. Residence rolls and how likely a visitor is to see a bird are separate.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const FAR := Vector3(400, 2, 405)
const DT := 1. / 30.
var failures := 0
var traces: Array[Vector4] = []


func _initialize():
	run.call_deferred()


func check(ok: bool, msg: String):
	if not ok:
		failures += 1
		if failures < 12:
			push_error(msg)


func run():
	var world = load("res://walk.tscn").instantiate()
	world.wildlife.population_seed = 61283
	root.add_child(world)
	world.wildlife.set_physics_process(false)
	world.player.set_physics_process(false)
	await physics_frame
	await physics_frame
	for site in world.wildlife.sites:
		if site.kind in H.CANOPY and site.index < 3:
			chase(world, site)
	check_feeding(world)
	if failures == 0:
		print(
			"PASS repeated pursuit, continuous landings on real wood, exploration beyond the starting stand, feeding and vigilance"
		)
	quit(1 if failures else 0)


func chase(world, site):
	var animal := Animal.new()
	world.add_child(animal)
	var k: int = site.kind
	var label: String = "%s/%d" % [H.IDS[k], site.index]
	if not animal.setup(world, k, site.anchor, 1809 + k * 37 + site.index, 0):
		check(false, "No starting tree " + label)
		animal.free()
		return
	var path := []
	var farthest := 0.
	var outward := Vector3.FORWARD
	for leg in 7:
		var from := animal.position
		path.append(animal.branches.support)
		animal._notice(from - outward * 0.5 + Vector3.DOWN * 1.8)
		for frame in 260:
			animal.tick(DT, FAR, 0., 1., traces)
			if animal.state == Animal.SHELTER:
				break
		check(animal.state == Animal.SHELTER, "No landing " + label)
		check(animal.position.distance_to(from) > 3., "No escape " + label)
		if leg > 0:
			check(animal.branches.support != path[-2], "Reversed to previous tree " + label)
		var tree = animal.branches.support
		var limb := animal.branches.limb
		var tip := Geometry3D.get_closest_point_to_segment(
			animal.position, tree.sample(limb, 0.), tree.sample(limb, 1.)
		)
		check(animal.position.distance_to(tip) < 0.002, "Landed away from wood " + label)
		outward = from.direction_to(animal.position)
		farthest = maxf(farthest, animal.home.distance_to(animal.position))
	check(farthest > 62., "Did not leave the first pair of crowns " + label)
	check(animal._pressure > 0.5, "No pursuit response " + label)
	var haven := animal.position
	for i in 1500:
		animal.tick(DT, FAR, 0., 1., traces)
		if animal.state == Animal.REST:
			break
	check(animal.state == Animal.REST and animal.position == haven, "Flew back on a timer " + label)
	print(label, " farthest landing %.1f m" % farthest)
	animal.free()


func check_feeding(world):
	var heron := Animal.new()
	world.add_child(heron)
	check(heron.setup(world, H.HERON, Vector3(15, 0, 17), 66, 0), "Heron setup")
	heron._wait = 4.
	for i in 25:
		heron.tick(DT, FAR, 0., 1., traces)
	check(heron.rig.appetite > 0.5, "No feeding at the waterline")
	heron.position = heron._floor(Vector3(-25, 0, 0))
	heron._rest()
	for i in 24:
		heron.tick(DT, FAR, 0., 1., traces)
	check(heron.rig.appetite == 0., "Fishing on dry ground")
	heron.free()

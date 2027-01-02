extends "test_wheelbarrow.gd"
const Value := preload("res://fauna/valuation.gd")
const Family := preload("res://fauna/river_families.gd")
const River := Value.River
const Stow := preload("res://forest/barrow_load.gd")
const SHOTS := "res://../build/shots/barrow-load/"


func record(kind: int, number: int, young := false) -> Dictionary:
	if kind >= River.BASE:
		var family = Family.founder(kind-River.BASE, number, false)
		family.progress = .18 if young else 1.
		return Value.river_record(family)
	return {"kind":kind, "young":young, "id":H.IDS[kind]+"/"+str(number),
		"natural_scale":.54 if young else 1., "grams":H.MASS_MG[kind] * .001}


func run() -> void:
	root.add_child(cart)
	cart.setup()
	cart.set_tier(3)
	var nile := record(Stow.NILE, 425)
	var calf := record(Stow.NILE, 426, true)
	var hippo := record(Stow.NILE-1, 522)
	var bongo := record(H.BONGO, 1840)
	var hog := record(H.HOG, 1840)
	var bird := record(H.HORNBILL, 1840)
	var fish := record(River.BASE+1, 421)
	samples = [nile, calf, hippo, bongo, hog, bird, fish]
	if "--capture" in OS.get_cmdline_user_args():
		await renders()
	else:
		checks()
	quit(1 if failures else 0)


func checks() -> void:
	var snapshot := samples.duplicate(true)
	cart.load_records([samples[0]])
	var rider := cart._load.get_child(0) as Stow
	check(rider._head and rider._tail and rider._tip, "Flexible model")
	check(is_equal_approx(rider._body.scale.x, samples[0].natural_scale), "Preserve adult scale")
	var bounds := extents(rider)
	check(bounds.position.x < -1.25 and bounds.end.x > 1.25, "Overhang both sides")
	check(bounds.position.y > .04 and bounds.position.y < .38, "Tail hangs clear of the ground")
	check(bounds.end.z < .62, "Leave space at the handles")
	var nose := rider._head.to_global(Vector3(0., 0., -.91))
	check(nose.y < .86 and nose.y > .08, "Hanging muzzle")
	var tip := rider._tip.to_global(Vector3(0., 0., .35))
	var material := rider._body.material_override
	for part in [rider._head, rider._tail, rider._tip]:
		check(part.material_override == material, "Consistent hide")
	var torso := rider._body.mesh
	var head_rest := rider._head.rotation.x
	var maximum := 0.
	for i in 45:
		cart.roll(.052, true)
		maximum = maxf(maximum, absf(rider._head.rotation.x - head_rest))
		if i % 9 == 0:
			check(extents(rider).position.y > 0., "Rider clears ground in motion")
	check(maximum > .012 and tip.distance_to(rider._tip.to_global(Vector3(0., 0., .35))) > .01, "Joints follow wheel")
	for i in 40:
		cart.roll(0., false)
	check(is_equal_approx(rider._head.rotation.x, head_rest), "Settled head")
	check(tip.distance_to(rider._tip.to_global(Vector3(0., 0., .35))) < .001, "Settled tail")
	cart.set_tier(6)
	check(cart._load.get_child(0) == rider and rider._body.mesh == torso, "Upgrade without rebuilding")
	check(extents(rider).position.y > bounds.position.y, "Raised side rails")
	cart.load_records([samples[1]])
	var younger := extents(cart._load.get_child(0))
	check(younger.size.x < bounds.size.x * .8 and younger.size.x > 1., "Juvenile proportions")
	cart.load_records([samples[0], samples[1], samples[5], samples[6]])
	var before := []
	for model in cart._load.get_children():
		var packed := extents(model)
		check(packed.position.y > 0. and packed.end.z < Barrow.Motor.BED.z + .8, "Balanced mixed load")
		before.append(packed)
	check(before[0].size.x > 2. and before[1].size.x < before[0].size.x, "Recognisable family")
	cart.load_records([])
	cart.load_records(bytes_to_var(var_to_bytes([samples[0], samples[1], samples[5], samples[6]])))
	for i in 4:
		check(extents(cart._load.get_child(i)).is_equal_approx(before[i]), "Recreate mixed cargo")
	for sample in samples.slice(2):
		cart.load_records([sample])
		var packed := extents(cart._load.get_child(0))
		var width: float = packed.size.x
		if sample.kind in [Stow.NILE-1, H.BONGO, H.HOG]:
			check(width > 1.4, "Large silhouette " + str(sample.kind))
		else:
			check(width < .72 and packed.size.z < 1.03, "Small specimen")
		check(packed.end.z < Barrow.Motor.BED.z + 1., "Tailgate clearance")
	check(samples == snapshot, "Layout leaves saved entries untouched")
	# Exercise both age classes for the full catalogue. The tray and rail
	# poses must clear the ground and the push handles at either rail height.
	for kind in Value.IDS.size():
		for young in [false, true]:
			var row := record(kind, 2451 if young else 2452, young)
			cart.set_tier(1 if row.grams <= 150000. else 3)
			cart.load_records([row])
			var load_pose := cart._load.get_child(0) as Stow
			var box := extents(load_pose)
			var label := "%s, young=%s" % [Value.NAMES[kind], young]
			check(box.has_volume() and box.position.y > 0. and box.end.z < 1., "Clearance for " + label)
			if load_pose._on_rails:
				check(box.size.x >= .84, "Rail span for " + label)
			if kind in Stow.STRADDLE and not young:
				check_saddle(load_pose, box, label)
	if not failures:
		print("PASS barrow loads, overhang, hinged motion, age, mixed sizes and restoration")


func check_saddle(rider: Stow, box: AABB, label: String) -> void:
	check(box.position.x < -.53 and box.end.x > .53, "Hangs over both sides " + label)
	check(rider._joints.size() == 5, "Suspended head and four limbs " + label)
	for i in rider._joints.size():
		var joint := rider._joints[i]
		check(joint.material_override == rider._body.material_override, "Shared coat " + label)
		var pin := rider._pivots[i]
		rider.swing(1., 1.2)
		check(not joint.transform.is_equal_approx(Transform3D.IDENTITY), "Moving part " + label)
		check((joint.transform * pin).is_equal_approx(pin), "Stays attached " + label)
		rider.swing(0., 3.7)
		check(joint.transform.is_equal_approx(Transform3D.IDENTITY), "Settled part " + label)
	for phase in [0., PI * .5, PI, PI * 1.5]:
		rider.swing(1.45, phase)
		check(extents(rider).position.y > .03, "Clear of ground on bumps " + label)
	rider.swing(0., 0.)


func extents(rider: Stow) -> AABB:
	var result := AABB()
	for part: MeshInstance3D in rider.find_children("*","MeshInstance3D",true,false):
		if not part.visible:
			continue
		for vertex in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var p := cart.to_local(part.to_global(vertex))
			if result == AABB():
				result = AABB(p,Vector3.ZERO)
			else:
				result = result.expand(p)
	return result


func renders() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	var world = load("res://walk.tscn").instantiate()
	root.add_child(world)
	world.minimap.hide()
	world.player.set_physics_process(false)
	world.player.body.hide()
	world.clock.cycling = false
	world.clock.hour = 18.25
	cart.position = PARKED
	var lens := Camera3D.new()
	world.add_child(lens)
	lens.current = true
	lens.near = .04
	lens.fov = 53.
	cart.load_records([samples[0]])
	await show_load(lens,"nile",Vector3(-1.85,1.53,2.52))
	await show_load(lens,"curve",Vector3(1.6,2.62,-2.60))
	await show_load(lens,"profile",Vector3(0.,1.23,2.8))
	for i in 20:
		cart.roll(.07,true)
	lens.fov = 67.
	lens.position = PARKED + Vector3(0.,1.65,1.38)
	lens.rotation = Vector3(deg_to_rad(-7.5),0.,0.)
	await save("push")
	lens.rotation.x = deg_to_rad(-27.)
	await save("push-low")
	for i in 20:
		cart.roll(0.,false)
	lens.fov = 53.
	for kind in [H.GORILLA, H.BUFFALO, H.OKAPI, H.ELEPHANT, H.SITATUNGA, H.LEOPARD]:
		cart.load_records([record(kind, 1840)])
		await show_load(lens, H.IDS[kind], Vector3(-.88, 1.64, 2.53))
	for scenario in [["juvenile",1],["hippo",2],["bongo",3],["hog",4],["mix",0,1,5,6],
		["two",0,2],["four",0,2,3,4],["small",5,6]]:
		var group := []
		for i in scenario.slice(1):
			group.append(samples[i])
		cart.load_records(group)
		await show_load(lens,scenario[0],Vector3(-1.01,1.82,2.58))


func show_load(lens: Camera3D, label: String, offset: Vector3) -> void:
	lens.position = PARKED + offset
	lens.look_at(PARKED + Vector3(0.,.72,-.14))
	await save(label)


func save(label: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(SHOTS+label+".png") == OK,label)
	print("Rendered ", label)

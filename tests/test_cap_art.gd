extends SceneTree
## The light batch, colony locations and pick targets must stay in sync
## across harvesting and streaming. The optional captures use a live camera.
const Glade := preload("res://forest/glade_lights.gd")
const Caps := preload("res://forest/caps.gd")
const OUT := "res://../build/shots/caps/"
var failures := 0
var world
var field: Glade


func _initialize():
	run.call_deferred()


func check(ok: bool, text: String):
	if not ok:
		failures += 1
		push_error(text)


func find(id: int) -> Dictionary:
	for patch in field.clusters:
		if patch.id == id:
			return patch
	return {}


func run():
	world = preload("res://walk.tscn").instantiate()
	root.add_child(world)
	field = world.forest_lights
	world.player.set_physics_process(false)
	world.set_physics_process(false)
	await physics_frame
	await physics_frame
	var weights := [0, 0, 0, 0, 0, 0, 0]
	for i in 100:
		weights[Caps.wild_kind(i)] += 1
	check(weights == Caps.WEIGHTS and weights == [16, 9, 9, 32, 16, 2, 16], "Wild mushroom rarity")
	var seen := {}
	var distinct := {}
	for i in Glade.BANKS.size():
		var p: Vector2 = Glade.BANKS[i]
		field.update_patches(Vector3(p.x, 1., p.y))
		var patch := find(i + 1)
		check(not patch.is_empty(), "Missing bank %d" % i)
		if patch.is_empty():
			continue
		check(patch.kind == Glade.BANK_KINDS[i], "Starter kind")
		var growth: Vector3 = patch.at - world.surface_point(Vector3(p.x, 0., p.y))
		check(growth.length() > .25 and growth.length() < .54, "Aim at the main cap")
		distinct[patch.kind] = true
	check(distinct.size() == Caps.NAMES.size(), "All types found by the trail")
	field.update_patches(world.player.position)
	var starting := field.clusters.duplicate(true)
	var count := field._caps.visible_instance_count
	var light := field._lights.get_instance_transform(0)
	field.sync_harvest({1: 1.})
	check(find(1).is_empty() and not find(4).is_empty(), "Remove only the picked cluster")
	check(field._caps.visible_instance_count < count, "Harvest hides the mesh")
	check(field._lights.get_instance_transform(0) == light, "Harvest leaves fireflies alone")
	for i in 32:
		field.update_patches(Vector3(5900. * cos(i), 1., 5900. * sin(i)))
		check(field._halos.visible_instance_count == field.clusters.size(), "Active light count")
		for patch in field.clusters:
			check(patch.id >= 101 and patch.id <= 2250100, "Outer forest ID")
			check(not seen.has(patch.id), "Unique ID per colony")
			seen[patch.id] = patch.at
	check(seen.size() >= 40 and seen.size() < 190, "Outer forest has pickable patches")
	field.update_patches(world.player.position)
	check(find(1).is_empty(), "Harvest persists across travel")
	field.sync_harvest({})
	check(field.clusters == starting and field._caps.visible_instance_count == count, "Regrow in the same place")
	if "--capture" in OS.get_cmdline_user_args():
		await capture()
	if not failures:
		print("PASS seven luminous species, ", seen.size(), " distant colonies, coordinated harvest and regrowth")
	quit(int(failures > 0))


func capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var p = world.player
	world.minimap.hide()
	p.body.hide()
	world.weather.select_preset(5)
	for i in Caps.NAMES.size():
		var bank: Vector2 = Glade.BANKS[i]
		var to := Vector3(bank.x, 0., bank.y)
		field.update_patches(to)
		to = find(i + 1).at
		p.position = to + Vector3(-.32 if i == 0 else 0., .38, 1.12)
		p.camera.position = Vector3.ZERO
		p.camera.look_at(to - .07 * Vector3.UP)
		p.camera.fov = 42.
		for k in [3, 4]:
			world.clock.select_preset(k)
			world.clock.advance(3.)
			world._process(0.)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var path: String = OUT + Caps.NAMES[i] + ("-night" if k == 4 else "-dusk") + ".png"
			check(root.get_texture().get_image().save_png(path) == OK, path)

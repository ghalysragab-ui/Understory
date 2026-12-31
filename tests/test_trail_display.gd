extends "test_lodge.gd"
## godot --headless --path game --script ../tests/test_trail_display.gd
## For player-eye views run with a display at 1152x648 and append -- --capture.
const Rail := preload("res://forest/trail_display.gd")
const Atlas := Rail.Atlas


func run() -> void:
	var rail := Rail.new()
	var atlas := Atlas.new()
	rail.refresh(atlas)
	var empty: ArrayMesh = rail.mesh
	var first := empty.surface_get_array_len(0)
	var order := [1, 0, 2, 5, 3, 4, 6, 7]
	for i in order:
		atlas.cleared |= 1 << i
		atlas.last_day[i] = 1
		rail.refresh(atlas)
		check(rail.hung == atlas.cleared, "Correct socket")
		var current: ArrayMesh = rail.mesh
		check(current.get_surface_count() == 1, "All awards share one draw")
		check(current.surface_get_array_len(0) > first, "New medallion %d" % i)
		first = current.surface_get_array_len(0)
		var bound := current.get_aabb()
		check(bound.position.y >= 2.32 and bound.end.z < -1.70, "Above and behind the cases")
		rail.refresh(atlas)
		check(rail.mesh == current, "No remeshing on repeat")
	var saved := atlas.snapshot()
	check(Atlas.valid(saved), "Staged atlas accepted")
	atlas.restore({})
	rail.refresh(atlas)
	check(rail.hung == 0 and rail.mesh.get_aabb() == empty.get_aabb(), "Empty second slot")
	atlas.restore(saved)
	rail.refresh(atlas)
	check(rail.hung == 255, "All awards return after Continue")
	if "--capture" in OS.get_cmdline_user_args():
		world = load("res://walk.tscn").instantiate()
		root.add_child(world)
		world.add_child(lodge)
		lodge.setup(world)
		lodge.add_child(rail)
		lodge.furnish([1, 3, 2, 4])
		world.clock.cycling = false
		world.clock.hour = 18.25
		player = world.player
		player.set_physics_process(false)
		world.minimap.hide()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		var types := [H.ELEPHANT, H.HORNBILL, H.LEOPARD, H.OKAPI, H.CHIMP, H.FRUIT_BAT]
		for i in types.size():
			var k: int = types[i]
			var figure := Trophy.new()
			lodge.trophy_slots()[i].add_child(figure)
			figure.setup({"kind": k, "id": H.IDS[k] + "/" + str(i + 1),
				"name": H.NAMES[k], "young": false, "quality": i % 3}, world)
		await view("trail-cabin", 5.1, 34.5, -90., -4.)
		await view("trail-awards", 7.10, 34.5, -90., 19.)
		atlas.cleared = 7
		rail.refresh(atlas)
		await view("trail-three", 7.10, 34.5, -90., 19.)
	else:
		rail.free()
		lodge.free()
	if not failures:
		print("PASS eight atlas awards, gaps, repeat walks, slot changes and one draw")
	quit(1 if failures else 0)

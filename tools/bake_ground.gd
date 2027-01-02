extends SceneTree
## Run in the temporary Web staging project only. Keep the original height
## precision and the RGBA8 vertex colours Godot sends to the GPU.
const Stand := preload("res://forest/stand.gd")
const Walker := preload("res://walker.gd")
const TARGET := Stand.LANDING_GROUND


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var verify := args == PackedStringArray(["--verify"])
	if not verify:
		var path := ProjectSettings.globalize_path(TARGET)
		if args.size() != 1 or args[0].simplify_path() != path.simplify_path() or FileAccess.file_exists(path):
			push_error("Expected a new staging file at " + path)
			quit(1)
			return
	var world := Stand.new()
	root.add_child(world)
	world.add_child(world.flora)
	world.make_basin()
	var start := Time.get_ticks_usec()
	world.stream_ground(Walker.START)
	var elapsed := Time.get_ticks_usec() - start
	if not verify and not bake(world):
		push_error("Could not create " + TARGET)
		quit(1)
		return
	if verify and world._landing_tiles.is_empty():
		push_error("Pack did not load the initial ground")
		quit(1)
		return
	if not verify:
		world._landing_tiles = load(TARGET).get_meta("tiles")
	# Rebuild each tile by the other path. Every array, unrounded height and
	# collision sample must survive the round trip through the Web resource.
	if world._landing_tiles.size() != world.ground.size() or world.ground.is_empty():
		push_error("Missing initial ground tiles")
		quit(1)
		return
	if verify:
		world._landing_tiles.clear()
	for cell in world.ground:
		var built: MeshInstance3D = world.ground[cell]
		var samples: PackedFloat64Array = world._samples[cell]
		var other := world.terrain_tile(cell)
		var exact := samples == world._samples[cell] and built.mesh.surface_get_arrays(0) == other.mesh.surface_get_arrays(0)
		exact = exact and heights(built) == heights(other)
		other.free()
		if not exact:
			push_error("Ground mismatch at %s" % cell)
			quit(1)
			return
	print("Verified %d initial terrain tiles, %s %.1f ms" % [world.ground.size(), "packed" if verify else "generated", elapsed / 1000.])
	quit()


func heights(tile: MeshInstance3D) -> PackedFloat32Array:
	return tile.get_child(0).get_child(0).shape.map_data


func bake(world: Stand) -> bool:
	var resource := Resource.new()
	var entries := {}
	for key in world.ground:
		var tile: MeshInstance3D = world.ground[key]
		var surface := tile.mesh.surface_get_arrays(0)
		var rgba := PackedByteArray()
		for colour: Color in surface[Mesh.ARRAY_COLOR]:
			rgba.append(colour.r8)
			rgba.append(colour.g8)
			rgba.append(colour.b8)
			rgba.append(colour.a8)
		entries[key] = [world._samples[key], rgba, surface[Mesh.ARRAY_TEX_UV2]]
	resource.set_meta("tiles", entries)
	var flags := ResourceSaver.FLAG_COMPRESS | ResourceSaver.FLAG_OMIT_EDITOR_PROPERTIES
	return ResourceSaver.save(resource, TARGET, flags) == OK

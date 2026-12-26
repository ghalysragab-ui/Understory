extends SceneTree
## Check the navigable channel independently of wildlife and population seeds.
const Basin := preload("res://forest/stand.gd")
const Walker := preload("res://walker.gd")
var world := Basin.new()
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		if failures < 10:
			push_error(label)


func run():
	root.add_child(world)
	world.add_child(world.flora)
	world.make_basin()
	var bars := 0
	var narrow := INF
	var wide := 0.
	for z in range(-int(world.country.LIMIT), int(world.country.LIMIT) + 1, 2):
		if absi(z) < 260:
			continue
		var x := world.river_x(z)
		var width := world.half_width(z)
		narrow = minf(narrow, width * 2.)
		wide = maxf(wide, width * 2.)
		var y := world.height_at(x, z)
		check(y < -.1 and y >= -1.48, "Channel depth at %s" % z)
		for side: float in [-1., 1.]:
			if world.height_at(x + side * .59 * width, z) > .04:
				bars += 1
			var shelf := x + side * .97 * width
			var at := Vector3(shelf, world.height_at(shelf, z), z)
			check(world.surface_at(at) == "water", "Missing water at %s" % at)
	check(narrow > 14. and wide > 75., "Fords and pools have different spans")
	check(bars > 70, "Exposed sandbanks")
	print("Half-metre grids, river widths %.1f–%.1f m, %d exposed sand samples" % [narrow, wide, bars])
	for ford: float in Basin.FORDS:
		check(is_equal_approx(world.river_x(ford), 10.), "Displaced ford")
		for i in range(-25, 26):
			check(world.height_at(10. + i * .5, ford) > -.17, "Ford too deep at %s" % ford)
	for z: float in Basin.BENDS:
		var x := world.river_x(z)
		var width := world.half_width(z)
		check(width > 32. and world.height_at(x, z) < -1.18, "Narrow or shallow pool")
		world.stream_ground(Vector3(x, 0., z))
		for side: float in [-.97, 0., .97]:
			var at := Vector2(x + width * side, z)
			var tile := Vector2i((at / Basin.TILE).floor())
			check(world.ground.has(tile), "Missing tile %s" % tile)
			if not world.ground.has(tile):
				continue
			var surface: MeshInstance3D = world.ground[tile].get_node_or_null("Channel")
			check(surface != null, "Missing water mesh at %s" % at)
			if surface:
				var arrays := surface.mesh.surface_get_arrays(0)
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
				var span: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
				for j in range(0, vertices.size(), 53):
					var v := vertices[j]
					check(absf(uv[j].y + world.height_at(v.x, v.z)) < .001, "Incorrect shader depth")
					check(absf(span[j].x - world.half_width(v.z)) < .001, "Incorrect shader width")
		await physics_frame
	# Keep feet on the actual channel floor and the camera above the water.
	var player := Walker.new()
	world.add_child(player)
	var z: float = Basin.BENDS[0]
	var x := world.river_x(z)
	world.stream_ground(Vector3(x, 0., z))
	player.position = world.surface_point(Vector3(x, 0., z)) + Vector3.UP * .02
	player.keys = {KEY_C: true}
	for i in 60:
		await physics_frame
	check(player.is_on_floor() and player.position.y < -1.19, "Walker left channel bed")
	check(player.camera.global_position.y > .1, "Crouched camera under water")
	if failures == 0:
		print("PASS floodplain, ten fords, four pools, streamed surfaces and deep-water crouch")
	quit(1 if failures else 0)

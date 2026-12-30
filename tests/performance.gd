extends SceneTree
## godot --path game --audio-driver Dummy --disable-vsync --resolution 960x540 \
##   --script ../tests/performance.gd -- --samples=120 [--low] [--capture-dir=DIR]
##
## Sample evenly spaced viewpoints on three laps, warming up on a fourth
## unmeasured lap first. This tests rendering cost, not walker physics or speed.
## Use test_walk.gd for the continuous walk and movement checks.

var forest
var player
var samples := 120
var low := false
var capture_dir := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--low":
			low = true
		if arg.begins_with("--samples="):
			samples = maxi(1, arg.get_slice("=", 1).to_int())
		if arg.begins_with("--capture-dir="):
			capture_dir = arg.trim_prefix("--capture-dir=")
	run.call_deferred()


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("This test requires a real rendering device")
		quit(1)
		return
	if capture_dir and DirAccess.make_dir_recursive_absolute(capture_dir) != OK:
		push_error("Cannot create capture directory")
		quit(1)
		return
	seed(61283)
	forest = load("res://walk.tscn").instantiate()
	forest.wildlife.population_seed = 61283  # Match the populations across both quality settings.
	root.add_child(forest)
	forest.clock.select_preset(3)  # Compare every lap at the same light.
	if not "route" in forest or forest.route.size() < 3:
		push_error("No walkable route to benchmark")
		quit(1)
		return
	player = forest.player
	player.set_physics_process(false)
	if low:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_Q
		event.pressed = true
		player._input(event)
		event.pressed = false
		player._input(event)
	if forest.palette.high == low:
		push_error("Unexpected quality preset")
		quit(1)
		return
	var poses := camera_poses(forest.route)
	print("Godot %s, %s, %s, %s, %d samples/lap" % [
		Engine.get_version_info().string,
		RenderingServer.get_video_adapter_name(),
		root.size, "Low" if low else "High", samples])
	var elapsed := PackedFloat64Array()
	var calls := PackedFloat64Array()
	var capture_count := 0
	await RenderingServer.frame_post_draw
	var last := Time.get_ticks_usec()
	# Keep image readback and PNG encoding out of all timing runs.
	for lap in range(1 if capture_dir else 4):
		for pose in poses:
			player.transform = pose
			player.body.reset()
			await RenderingServer.frame_post_draw
			if capture_dir:
				var path := capture_dir.path_join("view-%03d.png" % capture_count)
				var image := root.get_texture().get_image()
				if image.save_png(path) != OK:
					push_error("Cannot save " + path)
					quit(1)
					return
				capture_count += 1
				continue
			var now := Time.get_ticks_usec()
			if lap > 0:
				elapsed.append((now - last) / 1000.0)
				calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			last = now
		if capture_dir:
			print("Saved %d route views in %s" % [capture_count, capture_dir])
			quit()
			return
		print("Lap %d (%s) Godot static memory %.2f MiB, render memory %.2f MiB" % [
			lap, "warmup" if lap == 0 else "measured",
			OS.get_static_memory_usage() / 1048576.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	elapsed.sort()
	calls.sort()
	var frame_ms := median(elapsed)
	if calls[-1] == 0 or frame_ms <= 0:
		push_error("Missing measurements")
		quit(1)
		return
	print("%d frames, median %.2f FPS (%.2f ms), p95 %.2f ms, draw calls median %.1f (range %d–%d)" % [
		elapsed.size(), 1000 / frame_ms, frame_ms, elapsed[ceili(elapsed.size() * 0.95) - 1],
		median(calls), calls[0], calls[-1]])
	quit()


func camera_poses(points: PackedVector2Array) -> Array[Transform3D]:
	var route := points.duplicate()
	if route[0] != route[-1]:
		route.append(route[0])
	var results: Array[Transform3D] = []
	var path := Curve2D.new()
	for point in route:
		path.add_point(point)
	var length := path.get_baked_length()
	for i in samples:
		var distance := length * i / samples
		var p := path.sample_baked(distance)
		var ahead := path.sample_baked(fmod(distance + 2.5, length))
		var dir := ahead - p
		var pos := Vector3(p.x, forest.height_at(p.x, p.y), p.y)
		results.append(Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.y)), pos))
	return results


func median(sorted: PackedFloat64Array) -> float:
	var i := floori(sorted.size() / 2.0)
	return sorted[i] if sorted.size() % 2 else (sorted[i - 1] + sorted[i]) * 0.5

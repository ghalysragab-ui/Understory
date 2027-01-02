extends SceneTree
## From repository root:
## godot --headless --path game --fixed-fps 60 --script ../tests/test_walk.gd

var failures := 0
var player
var forest
var surfaces := {}
var matching_rings := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	await test_controller()
	forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	player = forest.player
	player.step.connect(track_step)
	check(forest.clock.cycling and forest.weather.automatic, "Day and seasonal weather run from arrival")
	tap(KEY_T)
	await frames(20)
	check(forest.minimap.visible, "Map shown on arrival")
	tap(KEY_N)
	check(not forest.minimap.visible, "Hide map")
	tap(KEY_N)
	check(forest.minimap.visible, "Restore map")
	var atlas = forest.minimap
	check(atlas._trails.size() == 3 + forest.expeditions.size(), "Atlas includes all routes")
	check(atlas._shores.size() == forest.country.POOLS.size(), "All pond waterlines traced")
	for p in [Vector2(-6000, -6000), Vector2(6000, 6000)]:
		check(Rect2(12, 12, 164, 164).has_point(atlas._overview(p)), "Whole map fits overview")
	check(player.body._clock == forest.clock, "Watch uses the forest clock")
	if not "route" in forest or forest.route.size() < 3:
		push_error("No walkable route to verify")
		quit(1)
		return
	var route: PackedVector2Array = forest.route.duplicate()
	if route[-1] != route[0]:
		route.append(route[0])
	var length := 0.0
	for i in range(1, route.size()):
		length += route[i].distance_to(route[i - 1])
	print("Route projected length %.2f m over %d points" % [length, route.size()])
	check(length >= 180 and length <= 220, "Route outside 180–220 m")
	# Through the arch, around the river side of the split buttress and
	# back to the boards. This detour exercises the off-trail bank.
	var bend := route.slice(0, 5)
	bend.append_array(
		[
			Vector2(2.46, 18.02),
			Vector2(3.5, 19.3),
			Vector2(5.8, 20),
			Vector2(5.7, 25),
			Vector2(3.6, 28.6),
			Vector2(1.8, 29.1),
			Vector2(0, 31)
		]
	)
	await traverse(bend, "Split root")
	var outer := route.slice(0, 7)
	outer.append_array(forest.extension)
	outer.append(route[0])
	check(outer[7] == route[7] and outer[-2] == route[-2], "Outer trail joins the original loop")
	check(forest.height_at(85, 7) > 10.0, "Ridge rises above the valley")
	check(forest.height_at(-82, 24) < 0.0, "Backwater has a submerged floor")
	check(forest.weather._ambience._brush.max_db <= -17.0, "Close brush rustle cap")
	for foot in forest.weather._ambience._steps:
		check(foot.volume_db == -12.5 and foot.max_db == -12.5, "Reduced step gain and peak cap")
	await traverse(route, "Forward")
	route.reverse()
	await traverse(route, "Reverse")
	await traverse(outer, "Outer forward")
	outer.reverse()
	await traverse(outer, "Outer reverse")
	check(forest.ground.size() < 60, "Terrain still has distant tiles")
	check(forest.clock.hour == 18.25 and not forest.clock.cycling, "Sunset hold")
	await test_clock()
	if forest.weather:
		await test_weather()
	else:
		check(false, "Weather controller missing")
	if failures == 0:
		print("PASS controller, both directions, recovery, clock and weather")
	quit(0 if failures == 0 else 1)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func tap(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	player._input(event)
	event.pressed = false
	player._input(event)


func slab(parent: Node, center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = size
	body.position = center
	body.add_child(collider)
	parent.add_child(body)


func test_controller() -> void:
	var pad := Node3D.new()
	root.add_child(pad)
	slab(pad, Vector3(0, -0.5, 0), Vector3(90, 1, 90))
	player = load("res://walker.gd").new()
	pad.add_child(player)
	await frames(60)
	check(player.is_on_floor(), "Ground contact")
	check(is_equal_approx(player.camera.position.y, 1.65), "Standing eye height")
	for trial in [
		["Walk", {KEY_W: true}, 10, 2.55],
		["Diagonal", {KEY_W: true, KEY_A: true}, 1, 2.55],
		["Sprint", {KEY_D: true, KEY_SHIFT: true}, 1, 6.3],
		["Crouch", {KEY_W: true, KEY_C: true}, 1, 0.88],
		["Crouch sprint", {KEY_W: true, KEY_C: true, KEY_SHIFT: true}, 1, 2.05],
	]:
		var start: Vector3 = player.position
		player.keys = trial[1]
		await frames(trial[2] * Engine.physics_ticks_per_second)
		var actual := start.distance_to(player.position)
		var expected: float = trial[2] * trial[3]
		print("%s %.3f m in %d s" % [trial[0], actual, trial[2]])
		check(absf(actual - expected) <= 0.02 * expected, trial[0] + " speed")
	check(is_equal_approx(player.camera.position.y, 1.05), "Crouched eye height")
	player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(is_zero_approx(player.camera.v_offset), "Step motion cleared on focus loss")
	check(player.keys.is_empty(), "Key state after focus loss")
	var still: Vector3 = player.position
	slab(pad, still + Vector3(0, 1.56, 0), Vector3(2, 0.3, 2))
	await frames(40)
	check(still.distance_to(player.position) < 0.01, "No drift on focus loss")
	check(player.camera.position.y < 1.26, "No standing under cover")
	player.keys[KEY_W] = true
	player.keys[KEY_SHIFT] = true
	await frames(12)
	check(is_equal_approx(player.velocity.length(), 2.05), "Ceiling keeps sprint crouched")
	check(is_equal_approx(player.noise_gain(), .65), "Ceiling keeps footfalls low")
	await frames(120)
	player.clear_keys()
	check(is_equal_approx(player.camera.position.y, 1.65), "Stands up in open space")
	var deepest := 0.0
	var lowest_disabled := 0.0
	player.keys[KEY_W] = true
	for i in 60:
		await physics_frame
		deepest = minf(deepest, player.camera.v_offset)
	check(deepest < -0.009 and deepest >= -0.0111, "Subtle step dip")
	check(is_equal_approx(player.camera.position.y, player.EYE), "Movement preserves eye height")
	tap(KEY_B)
	for i in 60:
		await physics_frame
		lowest_disabled = minf(lowest_disabled, player.camera.v_offset)
	check(is_zero_approx(lowest_disabled), "Step motion switch")
	tap(KEY_B)
	player.keys.clear()
	await frames(16)
	check(is_zero_approx(player.camera.v_offset), "Camera settles when stationary")
	tap(KEY_SPACE)
	await frames(15)
	check(player.position.y > 0.25 and not player.is_on_floor(), "Grounded jump")
	tap(KEY_SPACE)
	await frames(5)
	check(player.velocity.y < 0, "No midair jump")
	await frames(45)
	check(player.is_on_floor(), "Landed")
	pad.queue_free()
	await physics_frame


func track_step(pos: Vector3) -> void:
	check(pos == player.body.joints[0] or pos == player.body.joints[1], "Contact at actual foot")
	var surface: String = forest.last_surface
	surfaces[surface] = surfaces.get(surface, 0) + 1
	if surface == "water":
		for ring in forest.rings:
			if ring.z == 0 and Vector2(ring.x, ring.y).is_equal_approx(Vector2(pos.x, pos.z)):
				matching_rings += 1
				break


func traverse(route: PackedVector2Array, label: String) -> void:
	# Steer through the authored waypoints using real collision and physics.
	tap(KEY_R)
	check(player.position.is_equal_approx(player.START), "Recover to landing")
	await frames(15)
	surfaces.clear()
	matching_rings = 0
	player.keys[KEY_W] = true
	var i := 0
	var best := INF
	var since_gain := 0
	var distance := 0.0
	var previous: Vector3 = player.position
	var hz := Engine.physics_ticks_per_second
	for tick in (510 if label.begins_with("Outer") else 180) * hz:
		var here := Vector2(player.position.x, player.position.z)
		var stride := previous.distance_to(player.position)
		if stride > 0.20 or not here.is_finite() or player.position.y < -3:
			check(false, "%s discontinuity at %s -> %s" % [label, previous, player.position])
			break
		distance += stride
		previous = player.position
		while i < route.size() and here.distance_to(route[i]) < 0.22:
			i += 1
			best = INF
		if i == route.size():
			print("%s reached landing, %.2f m in %.2f s" % [label, distance, float(tick) / hz])
			break
		var offset := route[i] - here
		if offset.length() < best - 0.005:
			best = offset.length()
			since_gain = tick
		if tick - since_gain > 2 * hz:
			print("%s blocked near %s aiming at point %d %s" % [label, player.position, i, route[i]])
			for j in player.get_slide_collision_count():
				var hit = player.get_slide_collision(j)
				print(
					"Contact ", hit.get_position(), " normal ", hit.get_normal(), " with ", hit.get_collider()
				)
			break
		player.rotation.y = atan2(-offset.x, -offset.y)
		await physics_frame
	player.clear_keys()
	await process_frame
	var map = forest.minimap
	var coords := Vector2(player.position.x, player.position.z)
	check(map._marker.position.distance_to(map._project(coords)) < 0.1, "Minimap follows position")
	check(is_equal_approx(map._marker.rotation, -player.rotation.y), "Minimap follows heading")
	check(i == route.size(), label + " route incomplete")
	print(label, " steps ", surfaces, ", matching water rings ", matching_rings)
	for surface in ["boards", "litter", "soil", "water"]:
		check(surfaces.has(surface), label + " missing footsteps on " + surface)
	check(matching_rings == surfaces.get("water", 0), "Footstep ring placement")
	player.rotation.y = 0
	player.keys[KEY_D] = true
	await frames(100)
	check(forest.path_distance(player.position.x, player.position.z) > 1.5, "Step off route")
	tap(KEY_R)
	check(player.position.is_equal_approx(player.START) and player.keys.is_empty(), "Recovery after sidestep")


func test_clock() -> void:
	var clock = forest.clock
	tap(KEY_1)
	clock.advance(1.5)
	var interrupted: float = clock.hour
	check(is_equal_approx(interrupted, 12.25), "Midway through dusk to dawn")
	tap(KEY_4)
	check(clock.hour == interrupted, "Preset interrupt without jump")
	clock.advance(3.0)
	check(clock.hour == 22.0, "Night preset")
	tap(KEY_T)
	clock.advance(150.0)
	check(is_zero_approx(clock.hour), "Cycle across midnight")
	tap(KEY_T)
	await frames(60)
	check(is_zero_approx(clock.hour) and not clock.cycling, "Pause at midnight")


func test_weather() -> void:
	var weather = forest.weather
	var hz := Engine.physics_ticks_per_second
	player.keys[KEY_W] = true
	await frames(hz)
	player.clear_keys()
	await frames(5)
	var origin: Vector3 = player.position
	check(origin.distance_to(player.START) > 1.0, "Walk away before weather switches")
	check(not weather.lightning and weather.rain == 0.0, "Clear start, lightning off")
	tap(KEY_6)
	await frames(hz * 4)
	check(weather.cover > 0.75 and weather.rain == 0.0, "Clouds without rain")
	tap(KEY_7)
	await frames(hz)
	check(weather.wind > 1.15 and weather.rain == 0.0, "Wind leads drops")
	await frames(hz * 4)
	check(weather.rain > 0.1 and weather.rain < 0.4, "Light rain")
	tap(KEY_8)
	await frames(hz * 7)
	check(weather.rain > 0.6 and weather.wetness > 0.5, "Heavy rain wets surfaces")
	tap(KEY_9)
	await frames(hz * 7)
	check(weather.wind > 2.5 and weather.rain == 1.0 and weather.flash == 0, "Storm without flash")
	tap(KEY_L)
	check(weather.lightning, "Lightning opt-in")
	tap(KEY_L)
	tap(KEY_5)
	await frames(hz * 4)
	check(weather.rain == 0.0 and weather.drips > 0.0 and weather.wetness > 0.0, "Post-shower drips")
	var soaked: float = weather.wetness
	await frames(hz * 4)
	check(weather.wetness < soaked, "Drying")
	tap(KEY_0)
	await frames(hz * 7)
	check(weather.mist > 0.8 and weather.rain == 0, "Post-rain mist")
	tap(KEY_G)
	check(weather.wind_mode != 0, "Wind intensity")
	tap(KEY_M)
	check(not AudioServer.is_bus_mute(0), "Map shortcut must not mute sound")
	tap(KEY_F4)
	check(AudioServer.is_bus_mute(0), "Mute")
	tap(KEY_F4)
	check(not AudioServer.is_bus_mute(0), "Unmute")
	check(is_zero_approx(forest.clock.hour), "Weather with paused clock")
	check(origin.distance_to(player.position) < 0.05, "Weather never resets player")
	tap(KEY_J)
	await frames(5 * hz)
	var here := Vector2(player.position.x, player.position.z)
	check(weather.rain_at(here) > 0.5 and weather.rain_at(here + Vector2(125, 0)) == 0.0, "Local shower")
	tap(KEY_Y)
	await frames(hz)
	check(forest.clock.month == 2 and weather.automatic, "Next month resumes seasonal weather")

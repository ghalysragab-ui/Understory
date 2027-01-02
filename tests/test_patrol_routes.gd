extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_patrol_routes.gd
const Routes := preload("res://forest/patrol_routes.gd")
const Patrols := preload("res://forest/ranger_patrols.gd")
const Basin := preload("res://forest/basin.gd")
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	var planner := Routes.new()
	var start := Vector3(2., 7., 0.)
	var stop := PackedVector2Array([Vector2(2., 0.)])
	var field := {"route": PackedVector2Array([Vector2.ZERO, Vector2(16., 0.), Vector2(16., 16.)]),
		"extension": PackedVector2Array([Vector2(16., 16.), Vector2(32., 16.)]),
		"frontier": PackedVector2Array([Vector2(36., 16.), Vector2(48., 16.)])}
	check(planner.route(field, start, Vector3(3., 0., 0.)) == stop and not planner._network,
		"A nearby goal should not build the graph")
	check(planner.route(null, start, Vector3.RIGHT * 20.) == stop and
		planner.route({"expeditions": []}, start, Vector3.RIGHT * 20.) == stop,
		"Missing roads must leave the car at its actual position")
	check(planner.route(field, start, Vector3(40., 0., 16.)) == stop, "Disconnected paths joined")
	check(planner.route(field, start, Vector3(6., 0., 1.)) ==
		PackedVector2Array([Vector2(2., 0.), Vector2(6., 0.)]), "Turned back on the same segment")
	check(planner.route(field, Vector3(3., .2, -1.), Vector3(29., 0., 18.)) ==
		PackedVector2Array([Vector2(3., -1.), Vector2(3., 0.), Vector2(16., 0.),
			Vector2(16., 16.), Vector2(29., 16.)]), "Missing fork, off-road start or projected stop")
	var world := Basin.new()
	var patrols := Patrols.new()
	patrols.configure(world, 1027)
	var timer := Time.get_ticks_usec()
	var at := Vector3(-22., 0., 12.)
	var first := planner.route(world, at, Vector3(1780., 0., -570.))
	check(first.size() > 2 and first[-1] == Vector2(1780., -570.), "Missing outer trail")
	var cold := Time.get_ticks_usec() - timer
	var graph := planner._network
	timer = Time.get_ticks_usec()
	for u in patrols._units:
		for v in patrols._units:
			var origin := u.sample(u.length * .3)
			var goal := v.sample(v.length * .7)
			var line := planner.route(world, origin, goal)
			check(line[0] == Vector2(origin.x, origin.z) and
				line[-1].distance_to(Vector2(goal.x, goal.z)) <= 10.,
				"Disconnected patrol routes %d and %d" % [u.id, v.id])
			for i in range(1, line.size()):
				var d := line[i - 1].distance_to(line[i])
				check(d > .009 and d < 34., "Degenerate segment or long shortcut on patrol route")
	var warm := Time.get_ticks_usec() - timer
	check(graph == planner._network, "Graph rebuilt on a moving destination")
	print("%d points, %.2f ms first route, %.2f ms mean across all pairs" %
		[graph.get_point_count(), cold / 1000., warm / (1000. * Patrols.COUNT * Patrols.COUNT)])
	patrols.free()
	world.free()
	if not failures:
		print("PASS linked patrol roads, partial segments, disconnected paths and graph reuse")
	quit(int(failures > 0))

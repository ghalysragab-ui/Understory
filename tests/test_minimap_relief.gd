extends SceneTree
## Move over the same diagonal track on both builds. The cost of verifying
## the overlap and clipping lies outside all timings. Supply -- --timing
## when running against an older PCK without rolling relief.
const Map := preload("res://minimap.gd")
var failed := false


class Rain:
	var rain_rate := 0.
	var cell_center := Vector2.ZERO
	var cell_radius := 0.

	func rain_at(p: Vector2) -> float:
		if cell_radius <= 0.:
			return rain_rate
		return rain_rate * preload("res://environment/climate.gd").footprint(p.distance_to(cell_center) / cell_radius)


class Basin:
	extends "res://forest/basin.gd"
	var player := Node3D.new()
	var clock := preload("res://environment/forest_clock.gd").new()
	var weather := Rain.new()


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func check_map(map, world) -> void:
	# Every refreshed sample, including the mip chain, must still equal
	# the original formula computed from scratch at the published centre.
	var raw: Image = map._terrain(world, map._noise, map.CELLS, map.PIXEL * map.CELLS, map._tile)
	raw.generate_mipmaps()
	check(raw.get_data() == map._samples.get_data(), "Rolling relief at %s" % map._tile)
	var expected: Array[PackedVector2Array] = []
	var extent: Vector2 = Vector2.ONE * (map.SIDE * 244. / map.METRES)
	var box := Rect2(map._overview(map._tile) - extent, extent * 2.)
	for line in map._trails:
		var run := PackedVector2Array()
		for point in line:
			if box.has_point(point):
				run.append(point)
			else:
				if run.size() > 1:
					expected.append(run)
				run = PackedVector2Array()
		if run.size() > 1:
			expected.append(run)
	check(expected == map._local_lines(), "Clipped paths at %s" % map._tile)


func report(label: String, series: PackedFloat64Array) -> void:
	series.sort()
	var total := 0.
	for x in series:
		total += x
	print("%s %d samples / mean %.4f ms / p99.9 %.3f ms / max %.3f ms / total %.2f ms" % [
		label, series.size(), total / series.size(), series[int(.999 * series.size())], series[-1], total])


func run() -> void:
	var timing := "--timing" in OS.get_cmdline_user_args()
	var basin := Basin.new()
	var map = Map.new()
	basin.player.position = Map.CAMP
	basin.add_child(basin.player)
	basin.add_child(map)
	root.add_child(basin)
	map.set_process(false)
	var points := 0
	for path in basin.expeditions:
		points += path.size()
	var start := Time.get_ticks_usec()
	map.setup(basin)
	var startup := Time.get_ticks_usec() - start
	var samples := PackedFloat64Array()
	var scans := PackedFloat64Array()
	var history := 0
	for i in 6800:
		basin.player.position = Map.CAMP + Vector3(.08, 0., .09) * i
		var previous: Vector2 = map._tile
		var t := Time.get_ticks_usec()
		map._process(1. / 60.)
		samples.append((Time.get_ticks_usec() - t) * .001)
		if previous != map._tile:
			var line_start := Time.get_ticks_usec()
			var lines: Array = map._local_lines()
			scans.append((Time.get_ticks_usec() - line_start) * .001)
			history = hash([history, map._tile, lines])
			if not timing:
				check_map(map, basin)
	print("Minimap setup %.3f ms / vertices %d / redraws %d / fingerprint %d" % [
		startup * .001, points, scans.size(), history])
	report("Updates", samples)
	report("Path clips", scans)
	if not timing:
		for p in [Vector2(0, 31), Vector2(0, -55), Vector2(-90, -55), Vector2(18, -55),
				Vector2(-67, -157), Vector2(-6000, 6000), Vector2(5999, -5999), Map.Country.ISLANDS]:
			basin.player.position = Vector3(p.x, 0., p.y)
			map._process(.2)
			check_map(map, basin)
		# Compare a uniform shower and an out-of-range shower to a full
		# per-pixel weather query, including every antialias border pixel.
		for rate in [.035, .51, .79, 1.]:
			basin.weather.rain_rate = rate
			basin.weather.cell_radius = 0.
			map._update_rain()
			check(map._rain_image(rate).get_data() == map._rain_image(-1.).get_data(), "Uniform rain")
		basin.weather.cell_radius = 80.
		map._update_rain()
		check(map._rain_image(0.).get_data() == map._rain_image(-1.).get_data(), "Distant rain")
		basin.weather.cell_center = map._center
		map._update_rain()
		check(map.get("_uniform_rain") < 0., "Localised rain keeps its boundary")
	basin.free()
	if not failed:
		print("PASS minimap replay")
	quit(int(failed))

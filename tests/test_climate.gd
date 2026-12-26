extends SceneTree
## godot --headless --path game --script ../tests/test_climate.gd
const Clock = preload("res://environment/forest_clock.gd")
const Climate = preload("res://environment/climate.gd")
const Weather = preload("res://environment/weather.gd")


class Forest:
	extends Node3D
	var clock = Clock.new()


var failed := false


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	check_years()
	var world := Forest.new()
	root.add_child(world)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2, 31)
	world.add_child(camera)
	var sky := Weather.new()
	world.add_child(sky)
	sky.setup(world, camera)
	var clock = world.clock
	clock.toggle_cycle()
	sky._process(0.1)
	check(sky.automatic and sky.rain == 0 and sky.cover < 0.1, "Clear January opening")
	check_local(sky, camera)
	check(sky.automatic, "Passing shower hands back to calendar")
	# With an 8,486 m storm margin the 13 January front crosses around 03:29.
	clock.advance((12 * 24.0 - clock.hour + 3.49) * 75.0)
	sky._process(4.0)
	check(clock.day == 12 and sky.month == 1, "13 January")
	check(sky.rain > 0.08 and sky.cell_radius > 0, "Natural rain at the landing")
	check(sky.rain_at(Vector2(-180, 180)) > 0, "A wide front reaches the far bank")
	var baseline := sky.rain
	clock.toggle_cycle()
	var strength := sky.breeze.strength
	var changing := false
	for i in 120:
		sky._process(0.1)
		changing = changing or sky.breeze.strength != strength
	check(changing and baseline == sky.rain, "Holding the hour preserves rain and permits gusts")
	sky.select_preset(5)
	clock.next_month()
	sky._process(5.0)
	check(sky.month == 2 and sky.rain == 0 and not sky.automatic, "Manual weather survives date change")
	check(sky.drips > 0 and sky.wetness > 0, "Water persists after rain")
	sky.select_preset(9)
	sky._process(7.0)
	check(sky.rain_at(Vector2(-5999, 5999)) == 1 and sky.rain == 1, "Storm override is global")
	check(sky.wind == 3 and sky.flash == 0, "Nominal storm strength, flashes off")
	# Soil that has never been in view must also remember the storm.
	var asleep := Vector2(-5992, 5992)
	check(sky.wetness_at(asleep) > .95, "Storm wets the opposite corner")
	camera.position = Vector3(asleep.x, 2, asleep.y)
	sky._process(.1)
	check(sky.wetness > .95 and sky.drips > .95, "Wet soil and canopy on arrival at far corner")
	sky.toggle_auto()
	sky._process(5.0)
	check(sky.automatic and sky._climate.date == clock.day, "Rejoin current forecast")
	world.free()
	if not failed:
		print("PASS climate, calendar, held gusts, local rain, soil retention and overrides")
	quit(1 if failed else 0)


func check_local(sky, camera: Camera3D) -> void:
	var here := Vector2(0, 31)
	var elsewhere := Vector2(5998, -5998)
	sky.local_shower()
	for i in 40:
		sky._process(0.25)
	var first: Vector2 = sky.cell_center
	check(sky.rain > 0.7 and sky.wetness_at(here) > 0.8, "Passing shower soaks the landing")
	check(sky.rain_at(elsewhere) == 0 and sky.wetness_at(elsewhere) == 0, "Dry at a distance")
	var edge: float = sky.rain_at(first + Vector2.RIGHT * sky.cell_radius * 0.75)
	check(edge > 0 and edge < sky.rain_rate, "Feathered edge")
	camera.position = Vector3(elsewhere.x, 2.0, elsewhere.y)
	sky._process(0.25)
	check(sky.rain == 0 and sky.wetness == 0 and sky.drips == 0, "Listener leaves shower")
	camera.position = Vector3(0, 2, 31)
	for i in 113:
		sky._process(0.25)
	check(sky.cell_center.distance_to(first) > sky.cell_radius, "Front has crossed")
	check(sky.rain == 0 and sky.wetness > 0.55 and sky.drips > 0, "Wet trail behind the front")
	for i in 68:
		sky._process(0.25)
	check(sky.wetness_at(elsewhere) == 0, "Passing shower did not soak distant ground")
	check(sky.automatic, "Passing shower returns to calendar after crossing")
	sky.local_shower()
	sky._process(5.0)
	sky.toggle_auto()
	sky._process(0.25)
	check(sky.rain > 0 and sky.rain_at(elsewhere) == 0, "Cancelled cell fades locally")
	sky._process(3.0)
	check(sky.rain == 0 and sky.wetness_at(elsewhere) == 0, "No spurious distant rain")


func check_years() -> void:
	# Integrate at a fixed rain gauge, independent of where the player walks.
	# A grazing pass with <0.1 mm at this point does not count as a wet day.
	var clock := Clock.new()
	clock.toggle_cycle()
	var climate := Climate.new()
	var repeat := Climate.new()
	var days := PackedInt32Array()
	var amounts := PackedFloat64Array()
	days.resize(12)
	amounts.resize(12)
	var coverage := {}
	var sizes := {}
	var total := 0.0
	var wet_days := 0
	const GAUGE := Vector2(0, 31)
	const SAMPLES := 60
	while clock.year <= 200:
		climate.plan(clock)
		repeat.plan(clock)
		check(climate.radius == repeat.radius and climate.onset == repeat.onset, "Repeatability")
		if climate.peak > 0:
			check(climate.radius > 0 and climate.duration > 0, "Natural fronts have a finite extent")
			sizes[roundi(climate.radius)] = true
			var mm := 0.0
			for i in SAMPLES:
				var phase := (i + 0.5) / SAMPLES
				mm += climate.mm_per_hour(GAUGE, phase) * climate.duration / SAMPLES
				if clock.year == 1 and i % 3 == 0:
					var count := 0
					for x in range(-5760, 5761, 1920):
						for z in range(-5760, 5761, 1920):
							if climate.mm_per_hour(Vector2(x, z), phase) > 0.1:
								count += 1
					coverage[count] = true
			if mm >= 0.1:
				days[clock.month - 1] += 1
				wet_days += 1
			amounts[clock.month - 1] += mm
			total += mm
		clock.advance(1800)
	check(clock.day == 73048, "Leap days and non-leap century")
	check(coverage.has(0) and coverage.has(49) and coverage.size() > 35, "Continuous spatial coverage")
	check(sizes.size() > 1000, "Range of storm scales")
	for i in 12:
		var actual := days[i] / 200.0
		var depth := amounts[i] / 200.0
		check(absf(actual - Climate.WET_DAYS[i]) < 1.0, "Wet days in month %d" % (i + 1))
		check(absf(depth / Climate.MONTHLY_MM[i] - 1.0) < 0.10, "Depth in month %d" % (i + 1))
		print("%s  %.2f days, %.1f mm" % [Clock.MONTH_NAMES[i], actual, depth])
	check(is_equal_approx(Climate.season(12, 1.0), Climate.season(1, 0.0)), "Continuous new year")
	print(
		(
			"200 years, gauge mean %.2f wet days, %.2f mm. First year had %d distinct coverages on 49 probes."
			% [wet_days / 200.0, total / 200.0, coverage.size()]
		)
	)

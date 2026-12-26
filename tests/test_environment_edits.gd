extends SceneTree
## godot --headless --path game --script ../tests/test_environment_edits.gd
const Clock := preload("res://environment/forest_clock.gd")
const Weather := preload("res://environment/weather.gd")
var failed := false


class Forest:
	extends Node3D
	var clock := Clock.new()


func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		failed = true


func _initialize():
	run.call_deferred()


func run():
	var clock := Clock.new()
	clock.toggle_cycle()
	clock.advance(30 * Clock.DAY_SECONDS)
	clock.set_month(2)
	check(clock.day == 58 and clock.day_of_month == 28 and clock.cycling, "Common February")
	clock.set_month(1)
	check(clock.day == 27, "January after rewind")
	clock.advance(1098 * Clock.DAY_SECONDS)
	clock.set_month(2)
	check(clock.year == 4 and clock.day == 1154 and clock.day_of_month == 29, "Leap February")
	clock.set_month(12)
	check(clock.day == 1458 and clock.day_of_month == 29, "December in a leap year")
	clock.set_hour(24.)
	check(not clock.cycling and clock.hour == 0. and clock.day == 1458, "Hold midnight")
	clock.select_preset(2)
	clock.advance(1.)
	clock.set_hour(4.25)
	clock.advance(30.)
	check(clock.hour == 4.25, "Interrupt preset")

	var world := Forest.new()
	root.add_child(world)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(0, 2, 31)
	var sky := Weather.new()
	world.add_child(sky)
	sky.setup(world, camera)
	clock = world.clock
	clock.toggle_cycle()
	clock.advance(12 * Clock.DAY_SECONDS)
	# Same 13 January front as the full 12 km climate regression.
	clock.set_hour(3.49)
	sky.refresh_forecast()
	sky._process(5.)
	check(sky.rain > 0.08, "Current storm while held")
	clock.set_hour(14.5)
	sky.refresh_forecast()
	sky._process(5.)
	check(sky.rain == 0., "Same-day held edit resamples the storm")
	sky.select_preset(5)
	sky._process(7.)
	var warm := sky.temperature
	clock.set_hour(5.5)
	sky.refresh_forecast()
	check(not sky.automatic and sky.temperature < warm - 5., "Dawn with manual sky")
	var dry := sky.moisture
	clock.set_month(4)
	sky.refresh_forecast()
	check(sky.automatic and sky.month == 4 and sky.moisture > dry, "Wet season while held")
	clock.set_hour(14.5)
	sky.select_preset(5)
	sky._process(7.)
	var clear := sky.temperature
	sky.select_preset(9)
	sky._process(7.)
	check(sky.temperature < clear - 3. and sky.wetness > 0.99, "Storm cooling")
	sky.select_preset(5)
	sky._process(7.)
	var start := sky.wetness
	sky.set_temperature(2.)
	sky._process(1.)
	var cold_loss := start - sky.wetness
	check(not sky.automatic_temp and sky.temperature == 14. and sky.mist > 0.5, "Cold mist")
	start = sky.wetness
	sky.set_temperature(46.)
	sky._process(1.)
	check(sky.temperature == 38. and start - sky.wetness > 2. * cold_loss, "Warm drying")
	sky.auto_temperature()
	check(sky.automatic_temp and sky.temperature == clear and sky.mist == 0., "Restore climate")
	world.free()
	if not failed:
		print("PASS calendar edits, held forecasts, natural temperatures, mist and evaporation")
	quit(1 if failed else 0)

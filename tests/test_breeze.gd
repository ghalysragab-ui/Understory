extends SceneTree
## Run with godot --headless --path game --script ../tests/test_breeze.gd
const Breeze := preload("res://environment/breeze.gd")
const DT := 1.0 / 60.0
var failed := false


func check(condition: bool, label: String) -> void:
	if not condition and not failed:
		failed = true
		push_error(label)


func _initialize() -> void:
	var fair := Breeze.new()
	var storm := Breeze.new()
	var night := Breeze.new()
	var still := 0
	var veered := false
	var exposure := Vector3.ZERO
	for i in 5400:
		var last := fair.strength
		var bearing := fair.direction
		fair.advance(DT, 1.0, 14.0, 1)
		storm.advance(DT, 3.0, 14.0, 1)
		night.advance(DT, 1.0, 2.0, 7)
		exposure += Vector3(fair.strength, storm.strength, night.strength)
		if fair.strength == 0.0:
			still += 1
		if absf(fair.direction.y) > 0.4 and fair.strength > 0.55:
			veered = true
		check(storm.strength <= 3.0 and storm.strength >= 0.0, "Storm speed limits")
		check(absf(fair.strength - last) <= DT * 3.21, "Bounded acceleration")
		check(fair.direction.is_normalized(), "Unit bearing")
		check(absf(fair.direction.angle_to(bearing)) < DT * 1.21, "Smooth veering")
	check(still > 600 and still < 4200, "True lulls and gusts with the clock held")
	check(veered, "Changes in gust direction")
	check(exposure.y > exposure.x * 2.0 and exposure.x > exposure.z, "Weather and time bias")
	fair.front()
	for i in 72:
		fair.advance(DT, 1.0, 14.0, 1)
	check(fair.strength > 1.5, "Outflow precedes the shower")
	for air in [fair, night, storm]:
		air.free()
	if not failed:
		print("PASS wind, fronts, lulls and day/night bias. Mean speeds ", exposure / 5400)
	quit(int(failed))

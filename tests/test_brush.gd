extends SceneTree
## Run with godot --headless --path game --script ../tests/test_brush.gd
const Flora := preload("res://forest/flora.gd")
const DT := 1.0 / 60.0
var failed := false


func check(condition: bool, label: String) -> void:
	if not condition:
		failed = true
		push_error(label)


func pose(x: float, height := 0.0) -> PackedVector3Array:
	var joints := PackedVector3Array(
		[
			Vector3(-0.12, 0.05, 0.0),
			Vector3(0.12, 0.05, 0.0),
			Vector3(-0.12, 0.5, 0.0),
			Vector3(0.12, 0.5, 0.0),
			Vector3(-0.32, 0.83, 0.0),
			Vector3(0.32, 0.83, 0.0),
			Vector3(0.0, 0.9, 0.0),
			Vector3(0.0, 1.4, 0.0)
		]
	)
	for i in joints.size():
		joints[i] += Vector3(x, height, 0)
	return joints


func _initialize() -> void:
	var plants := Flora.new()
	plants.plant(Flora.ROSETTE, Vector3.ZERO, 1.0, 0)
	plants.plant(Flora.ROSETTE, Vector3(4, 0, 4), 1.0, 0)
	plants.finish()
	var before := plants._poses[0]
	check(not plants.interact(DT, pose(1.2)), "No contact outside the plant")
	check(not plants.interact(DT, pose(0.5, 1.0)), "No contact above the plant")
	check(plants._bends.is_empty(), "Only physical contact can bend a plant")
	# Reach the downturned tip of the first leaf with just one boot.
	var boot := pose(1.2)
	boot[0] = Vector3(0.81, 0.076, 0)
	check(plants.interact(DT, boot), "Boot brushing a low leaf produces one rustle")
	var first: Vector4 = plants._bends.get(0, Vector4.ZERO)
	check(first.x > 0, "Front blade folds downward under foot pressure")
	for i in 40:
		check(not plants.interact(DT, boot), "Still foot does not repeatedly rustle")
	var held: Vector4 = plants._bends.get(0, Vector4.ZERO)
	check(held.x > first.x, "Bend eases into contact")
	check(not plants._bends.has(1), "Untouched neighbor in same render batch stays still")
	plants.interact(DT, pose(8.0))
	var recovery: Vector4 = plants._bends.get(0, Vector4.ZERO)
	check(recovery.x > 0.0 and recovery.x < held.x, "Release is damped")
	var rebound := 0.
	for i in 100:
		plants.interact(DT, pose(8.0))
		rebound = minf(rebound, plants._bends.get(0, Vector4.ZERO).x)
	check(plants._bends.is_empty(), "Released foliage settles even outside the contact grid")
	check(rebound < -.001 and rebound > -.18 * held.x, "One restrained elastic return")
	check(plants._velocities.is_empty(), "No stale spring velocities")
	check(before == plants._poses[0], "Root transform unchanged")
	var hand := pose(1.2)
	hand[4] = Vector3(0.47, 0.37, 0)
	check(plants.interact(DT, hand), "Touch with a low hand")
	plants.free()

	# Probe every growth habit across a contact-cell boundary. Release must
	# also work when the skeleton is missing during reset or scene teardown.
	for kind in Flora.HEIGHT.size():
		var stand := Flora.new()
		stand.plant(kind, Vector3(-5.02, 0, 0), 1.0, 0.41)
		stand.finish()
		check(stand.interact(DT, pose(-4.96)), "Body reaches growth habit %d" % kind)
		for i in 80:
			stand.interact(DT, PackedVector3Array())
		check(stand._bends.is_empty(), "Recovery for growth habit %d" % kind)
		stand.free()
	if not failed:
		print("PASS physical brush, sound gating, rooted motion and recovery")
	quit(1 if failed else 0)

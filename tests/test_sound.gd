extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_sound.gd
## Checks active voices and routing. Listening quality requires separate review.


class Bank:
	extends "res://forest/basin.gd"

	func river_x(_z: float) -> float:
		return 6.0

	func half_width(_z: float) -> float:
		return 5.0


var mix := preload("res://environment/ambience.gd").new()
var failed := false


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true


func _initialize() -> void:
	run.call_deferred()


func settle(rain := 0.0, drips := 0.0) -> void:
	for frame in 90:
		mix.mix(1.0, rain, drips, 1.0 / 60.0)
		await physics_frame


func run() -> void:
	var bank := Bank.new()
	var camera := Camera3D.new()
	root.add_child(bank)
	bank.add_child(camera)
	camera.position = Vector3(0, 2, 31)
	bank.add_child(mix)
	mix.setup(bank, camera)
	await settle()
	check(not mix._river.playing and not mix._canopy.playing, "Silent before click")
	mix.start()
	await settle()
	check(mix._river.playing and not mix._canopy.playing, "Only the river at the landing")
	check(not mix._drips.playing and not mix._shower.playing, "No dry-weather rain loops")
	camera.position.x = -3.0
	await settle()
	check(mix._river.playing and mix._canopy.playing, "Smooth overlap at the forest edge")
	# Halfway through the fade the combined power must stay above the
	# quieter endpoint, even when the gust subsides completely.
	camera.position.x = -3.3
	for i in 90:
		mix.mix(0., 0., 0., 1.0 / 60.)
		await physics_frame
	var power := db_to_linear(mix._river.volume_db) ** 2 + db_to_linear(mix._canopy.volume_db) ** 2
	check(power > 0.067 ** 2, "Dip at edge of river during calm weather")
	camera.position.x = -20.0
	await settle()
	check(not mix._river.playing and mix._canopy.playing, "Only the canopy inland")
	camera.position = Vector3(bank.MARSH.x, 2, bank.MARSH.y)
	await settle()
	check(mix._river.playing and mix._water_gain < 0.1, "Quiet backwater")
	camera.position = Vector3(bank.fall_bank, 2, bank.Cascade.FALL_Z)
	await settle()
	check(mix._river.playing and mix._water_gain > 0.11, "Cascade rush")
	for surface in mix.STEPS:
		mix.step(camera.position - Vector3.UP, surface)
		await physics_frame
		check(not mix._brush.playing, "Footsteps alone cannot trigger a brush sound")
		check(mix.STEPS[surface].get_length() < 0.23, "Step fits a brisk stride")
	var at := camera.position - Vector3.UP
	for gait in [[.22, -18.74], [.65, -15.3], [1., -12.5], [2.25, -12.5]]:
		var next := mix._steps[mix._step_index]
		mix.step(at, "soil", gait[0])
		check(is_equal_approx(next.volume_db, gait[1]), "Footfall loudness for gain %s" % gait[0])
		check(next.max_db == next.volume_db, "Lowering the ear cannot amplify a soft stride")
	mix.brush_contact(at)
	await physics_frame
	mix.brush_contact(at + Vector3.RIGHT)
	check(mix._brush.playing and mix._brush.global_position == at, "One rustle per contact group")
	await settle(1.0, 1.0)
	check(mix._shower.playing and not mix._drips.playing, "Rain masks after-drips")
	check(not mix._canopy.playing and not mix._river.playing, "Storm replaces ambient wash")
	await settle(0.0, 1.0)
	check(mix._drips.playing and not mix._shower.playing, "Only residual drips after rain")
	await settle()
	check(not mix._drips.playing, "Residual drip loop stops when dry")
	bank.queue_free()
	# The audio driver drains in wall time even when simulation runs at fixed FPS.
	for i in 15:
		await process_frame
		OS.delay_msec(20)
	if not failed:
		print("PASS ambience, edge crossfade, brush gating, short footsteps and weather")
	quit(1 if failed else 0)

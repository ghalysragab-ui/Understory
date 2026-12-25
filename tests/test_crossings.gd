extends SceneTree
## Controlled escape choices using the same low barriers at different scales.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Crossing := preload("res://fauna/crossing.gd")
const FAR := Vector3(300, 2, 302)
var failures := 0
var traces: Array[Vector4] = []


class Field:
	extends "res://forest/stand.gd"
	var clock := {"hour": 12., "day": 0}
	var weather := {"rain": 0.}

	func height_at(_x: float, _z: float) -> float:
		return 0.3

	func path_distance(_x: float, _z: float, _original := false) -> float:
		return 5.


var field := Field.new()


func _initialize():
	run.call_deferred()


func check(ok: bool, text: String):
	if not ok:
		failures += 1
		if failures <= 10:
			push_error(text)


func run():
	root.add_child(field)
	field.add_child(field.flora)
	field.box_at(Vector3(0, -0.2, 0), Vector3(90, 1, 90))
	field.box_at(Vector3(0, 0.42, 0), Vector3(5, 0.24, 0.24))
	field.box_at(Vector3(7, 0.319, 0), Vector3(3, 0.038, 0.051))
	field.box_at(Vector3(14, 0.42, 0), Vector3(4, 0.24, 0.24))
	field.box_at(Vector3(14, 1.13, 0), Vector3(4, 0.08, 1.6))
	field.column(Vector3(21, 0.3, 0), 0.41, 5.)
	var tree := Field.Timber.new(608)
	tree.plank(Vector3.ZERO, 0., 1.22, 3.2, 0.32, Field.Timber.ROOT)
	# Keep the low root beyond a fleeing mouse's detour from the tall barrier.
	field.root_collisions(tree, Vector3(-14, 0.3, 0), 0., 1., 1.)
	await physics_frame
	await physics_frame
	var hog := resident(H.HOG, 0., 1.35)
	var mouse := resident(H.MOUSE, 0., 0.47)
	var small := resident(H.MOUSE, 7., 0.47)
	var blocked := resident(H.HOG, 14., 1.35)
	var trunk := resident(H.HOG, 21., 1.35)
	var buttress := resident(H.HOG, -11.48, 1.6)
	check(
		Crossing.find(mouse, Vector3(0, 0.3, 0.17), Vector3.FORWARD, 0.11) == null, "Mouse scaled tall root"
	)
	check(
		Crossing.find(blocked, Vector3(14, 0.3, 0.40), Vector3.FORWARD, 0.28) == null, "Jump through canopy"
	)
	check(Crossing.find(trunk, Vector3(21, 0.3, 0.74), Vector3.FORWARD, 0.28) == null, "Jump through trunk")
	sprint(hog, "hog", true)
	sprint(mouse, "mouse", false)
	sprint(small, "mouse over twig", true)
	sprint(buttress, "hog over curved buttress", true)
	test_traits()
	if not failures:
		print(
			"PASS body-sized leaps, height limits, low ceiling, trunk, curled root, safe landing and unique stable coats"
		)
	quit(1 if failures else 0)


func resident(k: int, x: float, z: float, seed_id := 57) -> Animal:
	var animal := Animal.new()
	field.add_child(animal)
	var spot := Vector3(x, 0.3, z)
	check(animal.setup(field, k, spot, seed_id, 0), "setup")
	animal.position = spot
	animal.home = spot
	animal.rotation.y = 0.
	return animal


func sprint(a: Animal, label: String, should_leap: bool):
	a._notice(a.position + Vector3.BACK * 0.32)
	var highest := 0.
	var frames := 0
	var landed := false
	var compressed := false
	for i in 150:
		a.tick(1. / 60., FAR, 0., 1., traces)
		highest = maxf(highest, a.position.y - 0.3)
		if a.rig.compression > 0.1 and frames == 0:
			compressed = true
		if a.rig.jump_phase >= 0.:
			frames += 1
			if frames == 3:
				a._notice(a.position + Vector3.RIGHT * 0.5)
			check(not a._blocked(a.position), "Body intersects wood during " + label)
		elif frames > 0:
			landed = true
			break
		elif not should_leap:
			# A faster mouse may round the whole barrier before settling.
			# Check every step past its face, including the first one.
			if a.position.z <= 0.12:
				check(absf(a.position.x) > 2.5, "Cut through the barrier " + label)
			if a.state == Animal.SHELTER:
				break
		elif a.state == Animal.SHELTER:
			break
	print(label, " peak ", highest, " air frames ", frames, " position ", a.position)
	check((frames > 0) == should_leap, "Wrong crossing " + label)
	if should_leap:
		check(landed and a.position.z < 0. and absf(a.position.y - 0.3) < 0.002, "Unsafe landing " + label)
		check(compressed and a.rig.compression > 0., "Missing anticipation or impact " + label)
	else:
		check(absf(a.position.x) > 0.1, "No detour " + label)


func test_traits():
	var first := resident(H.HOG, 24., 1., 8910)
	var same := resident(H.HOG, 25., 1., 8910)
	var other := resident(H.HOG, 26., 1., 8911)
	check(
		first.rig.traits == same.rig.traits and first.rig.traits != other.rig.traits, "Unstable variation"
	)
	for k in H.IDS.size():
		var a := Animal.model(k, Vector3.ONE)
		var b := Animal.model(k, -Vector3.ONE)
		check(a.get_child(0).mesh == b.get_child(0).mesh, "Lost shared mesh")
		check(
			a._material.get_shader_parameter("colouring") != b._material.get_shader_parameter("colouring"),
			"Shared tint"
		)
		for frame in 30:
			a.jump_phase = float(frame) / 29.
			a.animate(1., 0.3, 1., 0., 0.)
			for part in a.find_children("*", "MeshInstance3D", true, false):
				check(part.transform.is_finite(), "Nonfinite " + H.IDS[k])
		a.free()
		b.free()

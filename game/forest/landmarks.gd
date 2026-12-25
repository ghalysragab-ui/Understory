extends "res://forest/trees.gd"


func split():
	# Root arch crosses the warm trail and returns to earth on the far side.
	var arch := [
		Vector3(-4.65, -0.69, 0.42),
		Vector3(-4.13, 1.53, 0.30),
		Vector3(-2.57, 3.39, 0.11),
		Vector3(-0.88, 5.34, 0),
		Vector3(0, 7, 0)
	]
	limb(arch, [0.62, 0.43, 0.48, 0.70, 0.51], BARK, 10)
	limb([Vector3(-6, -0.4, -0.29), Vector3(-4.95, 1.05, 0.28), arch[2]], [0.3, 0.33, 0.28], ROOT, 7)
	limb(
		[
			Vector3(0, -0.9, 0),
			Vector3(-0.33, 1.5, 0.0),
			Vector3(0.1, 4.37, 0),
			Vector3(-0.6, 8.72, 0.2),
			Vector3(0.6, 12, -0.3),
			UP * 17
		],
		[1.29, 0.82, 0.89, 0.79, 0.61, 0.27],
		BARK,
		13,
		0.22
	)
	limb([UP * 3, Vector3(2.4, 6.7, -0.7), Vector3(3, 10, -0.6)], [0.41, 0.25, 0.14], BARK)
	limb([UP * 6.9, Vector3(-3.1, 9, 0.55), Vector3(-6, 10.1, 4.14)], [0.74, 0.52, 0.32], ROOT)
	hanging(Vector3(-6, 10.1, 4.14), UP * 7, 5.48)
	for i in 4:
		canopy(UP * 16 + radial(i * 2) * 3.1, 4.8, 0.72, false)
	canopy(Vector3(-6, 10.1, 4.14), 4.5, 0.31, false)
	for values in [
		[0.34, 5.5, 3.28, 0.68],
		[1.09, 3.3, 3.35, 0.61],
		[2.04, 4.3, 2.5, 0.44],
		[-0.93, 3.2, 3.23, 0.68],
		[-2.1, 3.61, 2.35, 0.46]
	]:
		plank(Vector3.ZERO, values[0], values[1], values[2], values[3], ROOT)

	# Small pockets of rainwater collect in the split root.
	epiphyte(Vector3(-3.65, 2.44, .33), 1.75, 1.14)
	epiphyte(Vector3(-.62, 2.53, .46), 1.46, .91)
	epiphyte(Vector3(.71, 3.70, .31), .91, 1.07)
	epiphyte(Vector3(.11, 1.34, -.53), -1.4, .83)


func windthrow():
	# Uprooted fan and matching shattered stem, in local coordinates.
	var base := Vector3(0, 1.14, 0)
	dome(base, Vector3(1.1, 1.83, 2.41), Color(0.31, 0.131, 0.124, 0.5), 10, 0.34)
	for i in 24:
		var a := rand(-0.52, PI + 0.57)
		var d := Vector3(rand(-0.38, 0.18), sin(a), cos(a))
		var elbow := base + d * rand(1.48, 2.6)
		var end := elbow + d * rand(0.5, 1.9) + Vector3(rand(-0.7, 0.35), 0.5, 0)
		limb([base, elbow, end, end + Vector3(-0.32, 0.55, 0.2)], [0.31, 0.13, 0.062, 0.01], ROOT, 6)
		limb([elbow, elbow + radial(a) * 0.7 + UP * 0.5], [0.11, 0.016], WOOD, 5)
		dome(elbow, Vector3(0.24, 0.19, 0.26), Color(0.235, 0.113, 0.132, 0.5), 6)
	var end := Vector3(9.8, 0.64, 0.3)
	limb([base, Vector3(4, 0.88, 0.36), end], [1.1, 0.81, 0.65], ROOT, 12)
	for i in 9:
		var tip := end + Vector3(0, cos(i * 0.7), sin(i * 0.7)) * 0.47
		limb([tip - Vector3.RIGHT * 0.6, tip + Vector3.RIGHT * rand(0.24, 1.6)], [0.25, 0.01], WOOD, 5)
	limb([Vector3(4, 0.8, 0.36), Vector3(5, 2.3, 0.1), Vector3(6, 2.9, 0.4)], [0.35, 0.23, 0.03], ROOT)

	# Exposed hair roots hang down from soil still bound in the plate.
	for i in 39:
		var a := rand(0.03, PI)
		var joint := base + Vector3(0.36, 1.15 * sin(a), 1.46 * cos(a))
		var tip := joint + Vector3(rand(0.27, 0.86), rand(-0.53, 0.98), rand(-0.86, 0.86))
		var tail := tip + Vector3(0.17, -rand(0.32, 1.32), 0.2)
		limb([joint, tip, tail], [0.087, 0.032, 0.007], VINE, 4)
	for i in 17:
		var pos := Vector3(rand(1.15, 8.81), rand(1.48, 1.74), rand(0.10, 0.55))
		for j in 5:
			leaf(pos, j * 2.41, rand(0.23, 0.54), 0.11, rand(-0.29, 0.39), Color(0.19, 0.39, 0.11, 0.2))

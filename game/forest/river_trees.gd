extends "res://forest/trees.gd"
## Shared canopy meshes for different stands. The rock occupies slot six.
const OIL := 7
const FIG := 8
const FLUSH := 9
const FORK := 10


func grow(kind: int):
	if kind == OIL:
		_palm()
		return
	var fig := kind == FIG
	var flush := kind == FLUSH
	var a := rand(0., TAU)
	radius = 0.71 if fig else (0.47 if flush else 0.24)
	var h := 13.2 if fig else (21. if flush else 7.1)
	var d := radial(a)
	var bark := Color("504055") if fig else (Color("593849") if flush else Color("394356"))
	stem = PackedVector3Array(
		[-UP * 0.74, UP * 1.5, UP * h * 0.37 + d * 0.35, UP * h * 0.63 - d * 0.48, UP * h * 0.9 + d * 0.88]
	)
	limb(Array(stem), [radius * 1.36, radius, radius * 0.83, radius * 0.66, radius * 0.33], bark, 9)
	if fig:
		# Twisted strangler roots, epiphytic nests and shelves of bracket fungi.
		for i in 9:
			var trace := []
			var widths := []
			for j in 10:
				var t := j / 9.
				var q := radial(a + i * 2.4 + 1.8 * t + 0.37 * sin(7. * t + i))
				trace.append(q * (0.51 + 0.84 * pow(1. - t, 5.)) + UP * (t * 6.4 - 0.39) + d * 0.31 * t)
				widths.append(0.216 - 0.121 * t)
			limb(trace, widths, bark.lerp(Color("a77952"), i * 0.045), 6)
			if i % 2 == 0:
				plank(Vector3.ZERO, a + i * 2.4, rand(1.3, 2.9), rand(1.64, 2.7), 0.31, bark)
		for i in 7:
			var side := radial(a + sin(i * 2.4) * 0.37)
			var p := side * 0.82 + UP * (0.59 + i * 0.16)
			dome(p, Vector3(0.31, 0.058, 0.24), Color(0.77, 0.41, 0.23, 0.7), 8)
			dome(p + UP * 0.026, Vector3(0.29, 0.044, 0.23), Color(0.36, 0.105, 0.105, 0.7), 8)
		for i in 3:
			var epiphyte := UP * (2.2 + 1.23 * i) + radial(a + i * 2.4) * 0.67
			for j in 13:
				leaf(
					epiphyte,
					j * 2.4,
					0.32 + 0.7 * j / 13.,
					0.082,
					0.54 - 0.05 * j,
					Color(0.32, 0.64, 0.14, 0.2),
					4
				)
	for j in 6 if fig else 4:
		var out := radial(a + 2.4 * j)
		var base := stem[2].lerp(stem[3], j * 0.11)
		var span := rand(3.8, 6.2) if fig else (4.1 if flush else 2.1)
		var tip := stem[-1] + out * span + UP * rand(-1.5, 1.38)
		var elbow := base.lerp(tip, 0.52) + out * span * 0.22
		limb([base, elbow, tip], [radius * 0.57, radius * 0.37, radius * 0.13], bark, 6)
		_span(elbow, tip, radius * 0.37, radius * 0.13)
		var tone := Color(0.026, 0.26, 0.19, 0.) if fig else Color(0.10, 0.41, 0.23, 0.)
		if flush:
			tone = Color(0.25, 0.37, 0.11, 0.).lerp(Color(0.82, 0.21, 0.077, 0.), rand(0.08, 0.85))
		for k in 5:
			var r := span * rand(0.28, 0.56)
			dome(
				tip + radial(k * 2.4) * span * 0.29 + UP * rand(-0.33, 0.74),
				Vector3(r, 0.42 * r, r * 1.12),
				tone * rand(0.67, 1.14),
				7
			)
		if fig:
			hanging(elbow, tip, rand(1.7, 3.3))
			for k in 4:
				var peg := elbow.lerp(tip, k / 5.)
				var end := peg - UP * rand(1.42, 4.3)
				limb([peg, peg.lerp(end, 0.6) + out * 0.15, end], [0.054, 0.03, 0.009], VINE, 4)
	# A lower, living fruiting limb also gives animals a usable perch.
	var origin := stem[1].lerp(stem[2], clampf(1.4 / (stem[2].y - 1.5), 0., 1.))
	var low := origin - d * 1.56 + UP * 0.47
	var end := low - d * 1.42 + UP * 0.38
	limb([origin, low, end], [0.16, 0.10, 0.032], bark, 6)
	_span(low, end, 0.10, 0.032)
	for j in 11:
		leaf(end, j * 2.4, rand(0.49, 1.24), 0.135, rand(-0.16, 0.51), Color(0.08, 0.38, 0.15, 0.19), 3)


func _palm():
	radius = 0.31
	var head := Vector3(0.59, 7.6, 0.09)
	stem = PackedVector3Array([-UP * 0.8, UP * 1.26, Vector3(0.34, 4., 0.), head])
	limb(Array(stem), [0.58, 0.32, 0.24, 0.36], Color("533941"), 9)
	for i in 18:
		var d := radial(i * 2.4)
		var p := head - UP * (0.15 + 0.057 * i)
		limb([p, p + d * 0.49 + UP * 0.24], [0.24, 0.101], Color("824336"), 5)
		if i % 4 == 0:
			dome(p + d * 0.51, Vector3(0.26, 0.33, 0.24), Color(0.81, 0.24, 0.035, 0.72), 6)
		var slope := i / 17.
		var side := d.cross(UP)
		var last := head
		for j in 12:
			var u := (j + 1.) / 12.
			var point := (
				head
				+ d * u * (3.98 - 1.71 * slope)
				+ UP * (1.37 * sin(PI * u) + u * (-1.51 + 4.11 * slope))
			)
			limb([last, point], [0.085 - 0.06 * u, 0.079 - 0.06 * u], Color("ac8631"), 4)
			if i < 7 and j == 2:
				_span(last, point, 0.075, 0.064)
			for sign_side in [-1., 1.]:
				var length := (0.13 + 0.74 * sin(PI * u)) * rand(0.71, 1.21)
				var blade: Vector3 = side * sign_side * length + d * 0.47 - UP * (0.26 + 0.41 * length)
				var tone := Color(0.03, 0.24, 0.15, 0.19).lerp(
					Color(0.53, 0.73, 0.19, 0.19), rand(0., 0.69) + slope * 0.22
				)
				var start := v.size()
				add(last, UP, 0, 0, tone)
				add(point, UP, 0, 0, tone)
				add(last + blade * 0.52 + UP * 0.24, UP, -0.9, 0.5, tone)
				add(point + blade * 0.52 + UP * 0.24, UP, 0.9, 0.5, tone)
				add(point + blade, UP, 0, 1, tone)
				idx.append_array(
					[
						start,
						start + 1,
						start + 2,
						start + 2,
						start + 1,
						start + 3,
						start + 2,
						start + 3,
						start + 4
					]
				)
				coarse.append_array([start, start + 1, start + 4])
			last = point

extends "res://forest/brush.gd"

enum { MBAU, CYNOMETRA, JULBERNARDIA, MUSANGA, SAPLING, DISTANT }
const BARK := Color("24274d")
const ROOT := Color("313158")
const WOOD := Color("bd5936")
const VINE := Color(0.085, 0.048, 0.126, 0.82)
var supports := []
var radius: float
var segments: Array[PackedVector3Array] = []
var stem := PackedVector3Array()


# Store the walkable upper surface along the length of a tapered branch.
func _span(a: Vector3, b: Vector3, start: float, end: float):
	segments.append(PackedVector3Array([a + UP * start, b + UP * end]))


func canopy(pos: Vector3, r: float, light: float, far: bool):
	var pigment := Color(0.014, 0.18, 0.193, 0.).lerp(Color(0.094, 0.39, 0.22, 0.), light)
	dome(pos, Vector3(r, r * 0.42, r * 0.86), pigment, 8)
	for j in 3 if far else 5:
		var dir := radial(j * 2.4)
		var tuft := pos + dir * r * rand(0.55, 0.84) + UP * rand(-0.14, 0.32) * r
		var width := r * rand(0.33, 0.63)
		var tint := pigment * rand(0.73, 1.29)
		dome(tuft, Vector3(width, width * 0.65, width), tint, 5)
		if not far and j % 3 == 0:
			for k in 4:
				leaf(
					tuft,
					j * 2.4 + (k - 1.5) * 0.8,
					width * rand(.93, 1.49),
					width * .30,
					-width * .64,
					pigment,
					4
				)


func umbrella(pos: Vector3, a: float):
	for i in 6:
		var d := radial(a + i * 1.05)
		var tip := pos + d * rand(0.61, 1.35) + UP * rand(0.27, 1.1)
		limb([pos, tip], [0.046, 0.022], Color("93853a"), 4)
		for j in 8:
			var c := Color(0.17, 0.44, 0.09, 0.2).lerp(Color(0.64, 0.72, 0.08, 0.2), rand(0, 1))
			leaf(tip, j * PI * 0.25, rand(0.6, 1.1), rand(0.12, 0.21), rand(-0.46, -0.12), c, 3)


func hanging(p: Vector3, q: Vector3, drop: float):
	var pts := []
	var sizes := []
	for i in 17:
		var t := i / 16.0
		var arc := p.lerp(q, t) + Vector3(sin(t * TAU) * 0.4, -sin(t * PI) * drop, sin(t * PI) * 0.35)
		pts.append(arc)
		sizes.append(0.041 + sin(t * PI) * 0.021)
	limb(pts, sizes, VINE, 5)


func tree(kind: int):
	var far := kind == DISTANT
	var pioneer := kind == MUSANGA
	var radius_table := [0.64, 0.69, 0.44, 0.225, 0.175, 0.46]
	radius = radius_table[kind]
	var r := radius
	var h: float = [23., 18., 15., 9., 7.8, 16.][kind] * rand(0.88, 1.14)
	var a := rand(0, TAU)
	var lean := radial(a) * h * rand(0.025, 0.145)
	if kind == MBAU:
		lean *= 0.28
	var bark := BARK.lerp(ROOT, rng.randf())
	if pioneer:
		bark = Color("685063")
	var trunk := [
		Vector3(0, -0.93, 0),
		UP * 1.3,
		UP * h * 0.41 + lean * 0.23,
		UP * h * 0.68 + lean * 0.71,
		UP * h * 0.90 + lean
	]
	if pioneer:
		trunk[0] = UP * 1.06
	stem = PackedVector3Array(trunk)
	limb(trunk, [r * 1.54, r * 1.03, r * 0.86, r * 0.69, r * 0.36], bark, 6 if far else 10, 0.17)
	if kind in [MBAU, CYNOMETRA, JULBERNARDIA]:
		for j in 7 if kind == CYNOMETRA else 5:
			var angle := a + TAU * j / (7 if kind == CYNOMETRA else 5) + rand(-0.26, 0.26)
			var length := r * rand(3.0, 6.7)
			var rise := r * rand(3.6, 7.0)
			if kind == MBAU:
				rise *= 0.56
				length *= 0.74
			plank(Vector3.ZERO, angle, rise, length, r * 0.61, bark)
	elif pioneer:
		for j in 9:
			var dir := radial(j * TAU / 9)
			var reach := rand(0.88, 1.36)
			limb(
				[UP * rand(1.25, 2.4), dir * reach * 0.49 + UP * 0.85, dir * reach - UP * 0.57],
				[0.15, 0.093, 0.041],
				bark,
				5
			)
			supports.append(Vector3(j * TAU / 9, reach, 1.9))
	var span: float = [4.7, 4.4, 4.0, 1.85, 1.9, 4.3][kind]
	for j in 3 if far or pioneer else 5:
		var dir := radial(a + 2.4 * j)
		var joint: Vector3 = trunk[3].lerp(trunk[4], rand(0., 0.84))
		var tip: Vector3 = trunk[4] + UP * h * rand(-0.07, 0.13) + dir * span * rand(0.38, 1.04)
		var elbow: Vector3 = joint.lerp(tip, 0.58) + dir * span * 0.18
		limb([joint, elbow, tip], [r * 0.65, r * 0.34, r * 0.11], bark, 5)
		_span(elbow, tip, r * 0.34, r * 0.11)
		if pioneer:
			umbrella(tip, j * 1.31)
		else:
			canopy(tip, span * rand(0.52, 0.88), rand(0., 1.), far)
		if j == 1 and kind in [CYNOMETRA, JULBERNARDIA]:
			hanging(tip, trunk[2], tip.y * 0.54)
			hanging(elbow, trunk[3], elbow.y * 0.39)
	if kind == CYNOMETRA:
		var branch: Vector3 = trunk[2] + radial(a) * 4.5 + UP
		limb([trunk[2], branch - UP * 0.75, branch], [0.29, 0.16, 0.06], ROOT)
		_span(trunk[2].lerp(branch - UP * 0.75, 0.33), branch - UP * 0.75, 0.25, 0.16)
		canopy(branch, 2.2, 0.47, false)
		hanging(branch, trunk[2], 5.1)

	# Low lateral growth on the shade trees. These forks are part of the
	# instanced tree mesh, independent of which animals inhabit this forest.
	if kind in [JULBERNARDIA, CYNOMETRA, DISTANT, SAPLING]:
		var base: Vector3 = trunk[1].lerp(trunk[2], (3.48 - trunk[1].y) / (trunk[2].y - trunk[1].y))
		var out := radial(a + 1.74)
		var side := out.cross(UP)
		var fork := base + out * (r + 0.42) + UP * rand(0.34, 0.77)
		var bend := fork + out * rand(1.22, 1.86) + side * 0.38 + UP * rand(0., 0.41)
		var spur := fork + side * rand(0.76, 1.31) + out * 0.51 + UP * 0.27
		limb([base, fork, bend, bend + out * 0.64 + UP * 0.53], [0.155, 0.106, 0.066, 0.009], bark, 6)
		limb([fork, spur, spur + side * 0.48 + UP * 0.25], [0.10, 0.056, 0.011], bark, 5)
		_span(fork, bend, 0.106, 0.066)
		_span(fork, spur, 0.106, 0.056)
		for edge: Vector3 in [bend + out * 0.64 + UP * 0.53, spur + side * 0.48 + UP * 0.25]:
			for i in 3:
				leaf(edge, i * 2.09, 0.34, 0.082, 0.1, Color(0.12, 0.34, 0.19, 0.2))

	# Small bird's-nest ferns occupy sheltered forks. Their geometry
	# belongs to the trunk batch and drops away with the coarse tree LOD.
	if kind == CYNOMETRA:
		epiphyte(trunk[1].lerp(trunk[2], .24) + radial(a) * r * .69, a, .79)
	elif kind == MBAU:
		epiphyte(trunk[1].lerp(trunk[2], .17) - radial(a) * r * .69, a + PI, .62)


func epiphyte(base: Vector3, angle: float, size: float) -> void:
	# Older fronds fall over the lip of the nest while young ones
	# remain curled upright. All blades start inside the supporting limb.
	for i in 13:
		var age := i / 12.
		var azimuth := angle + 1.31 * sin(i * 2.4)
		var dir := radial(azimuth)
		var reach := (.32 + .65 * age + .057 * cos(i * 4.2)) * size
		var rise := (.76 - 1.27 * age + .1 * sin(i * 3.5)) * size
		var arch := (.21 + .26 * age) * size
		var pigment := Color(.47, .78, .092, .24).lerp(Color(.025, .33, .21, .24), sqrt(age))
		var side := dir.cross(UP)
		for j in 9:
			var t := j / 8.
			var wave := .19 * sin(i + t * 13.)
			var axis := side.rotated(dir, .53 * sin(i * 7.4 + 3. * t) + wave)
			var d := dir * reach + UP * (rise + arch * 4. * (1. - 2. * t))
			var normal := axis.cross(d).normalized()
			var p := base + dir * reach * t + UP * (rise * t + arch * 4. * t * (1. - t))
			var width := size * .089 * sqrt(maxf(.001, sin(t * PI))) * (1. + wave)
			for k in 3:
				var x := k - 1.
				var edge := axis * x - normal * absf(x) * .27
				add(p + edge * width, (normal + axis * x * .43).normalized(), x, t, pigment)
				if j and k:
					bridge(v.size() - 1, 3)

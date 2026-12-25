extends "res://fauna/figure.gd"

const INK := Color("16172f")
const SLATE := Color("343756")
const IVORY := Color("fff5ce")
const PEARL := Color("d9e2ef")
const ORCHID := Color("8f4f89")
const TEAL := Color("398883")
const RUSSET := Color("d74332")
const GOLD := Color("ffb63f")
const ASH := Color("827c80")

var _horn := false
var _ibis := false
var _height: float
var _half: float
var _chest: MeshInstance3D
var _neck: MeshInstance3D
var _head: MeshInstance3D
var _tail: MeshInstance3D
var _fold: Array[MeshInstance3D] = []
var _arms: Array[MeshInstance3D] = []
var _hands: Array[MeshInstance3D] = []
var _thighs: Array[MeshInstance3D] = []
var _shins: Array[MeshInstance3D] = []
var _feet: Array[MeshInstance3D] = []


func build(id: String) -> void:
	_horn = id == "bycanistes_subcylindricus"
	_ibis = id == "bostrychia_hagedash"
	assert(_horn or _ibis or id == "agelastes_niger")
	_height = 0.139 if _horn else (0.208 if _ibis else 0.153)
	_half = 0.64 if _horn else (0.605 if _ibis else 0.365)
	_chest = part(self, Vector3(0, _height, 0))
	var down := PEARL if _horn else (Color("827573") if _ibis else SLATE)
	var size := (
		Vector3(0.078, 0.086, 0.17)
		if _horn
		else (Vector3(0.086, 0.093, 0.18) if _ibis else Vector3(0.074, 0.091, 0.128))
	)
	ell(_chest, Vector3(0, -0.008, 0.008), size, down, Vector3(0.11, 0, 0), 14, 9)
	ell(_chest, Vector3(0, 0.028, 0), size * Vector3(1.02, 0.82, 1.05), Color("574e58") if _ibis else INK)
	if _horn:
		ell(_chest, Vector3(0, 0.023, -0.094), Vector3(0.079, 0.086, 0.091), INK)
	_neck = part(_chest, Vector3(0, 0.022, -0.112 if _horn else (-0.105 if _ibis else -0.08)))
	var crown := (
		Vector3(0, 0.111, -0.054)
		if _horn
		else (Vector3(0, 0.187, -0.066) if _ibis else Vector3(0, 0.11, -0.042))
	)
	_head = part(_neck, crown)
	if _horn:
		_hornbill(crown)
	elif _ibis:
		_hadada(crown)
	else:
		_guineafowl(crown)
	_tail = part(_chest, Vector3(0, 0.025, size.z * 0.59))
	var length := 0.253 if _horn else (0.162 if _ibis else 0.136)
	ell(_tail, Vector3(0, -0.007, length * 0.46), Vector3(0.067, 0.016, length * 0.51), INK)
	for j in range(-4, 5):
		var tip := Vector3(j * 0.017, -absf(j) * 0.004, length - absf(j) * 0.009)
		var root := Vector3(j * 0.009, 0.0, 0.0)
		var dark := INK if j % 2 == 0 else SLATE
		_feather(_tail, root, tip, Vector3(0.021, 0, 0), dark, IVORY if _horn and absi(j) > 1 else dark)
	for s in [-1, 1]:
		_wings(s, size)
		_leg(s)


func _eye(s: float, at: Vector3, r: float, iris: Color) -> void:
	for layer in 4:
		var radius: float = r * [1.23, 1.0, 0.65, 0.24][layer]
		var col: Color = [INK, iris, Color("0c0914"), IVORY][layer]
		var c := at + Vector3(s * layer * 0.22 * r, 0, 0)
		if layer == 3:
			c += Vector3(0, 0.32, -0.22) * r
		ell(_head, c, Vector3(0.35 * radius, radius, radius), col, Vector3.ZERO, 9, 5)


func _hornbill(c: Vector3) -> void:
	tube(_neck, [Vector3(0, 0, 0.025), c * 0.45, c], [0.069, 0.055, 0.042], INK, 10)
	ell(_head, Vector3(0, 0, 0.006), Vector3(0.047, 0.052, 0.061), INK)
	# Fluted pale casque on a deep, decurved bill.
	tube(
		_head,
		[
			Vector3(0, 0, -0.026),
			Vector3(0, 0.002, -0.068),
			Vector3(0, 0, -0.115),
			Vector3(0, -0.011, -0.149),
			Vector3(0, -0.026, -0.17)
		],
		[Vector2(0.023, 0.025), Vector2(0.021, 0.027), Vector2(0.015, 0.022), Vector2(0.01, 0.013), 0.002],
		Color("383145"),
		10
	)
	tube(
		_head,
		[
			Vector3(0, 0.029, -0.025),
			Vector3(0, 0.046, -0.061),
			Vector3(0, 0.049, -0.096),
			Vector3(0, 0.041, -0.116),
			Vector3(0, 0.018, -0.122)
		],
		[0.016, Vector2(0.021, 0.026), Vector2(0.019, 0.024), 0.016, 0.007],
		Color("eed292"),
		10
	)
	for s in [-1, 1]:
		tube(
			_head,
			[
				Vector3(s * 0.021, 0.023, -0.038),
				Vector3(s * 0.019, 0.026, -0.077),
				Vector3(s * 0.013, 0.016, -0.126)
			],
			[0.006, 0.004, 0.001],
			Color("9c794d")
		)
		tube(
			_head,
			[
				Vector3(s * 0.021, -0.008, -0.041),
				Vector3(s * 0.021, -0.006, -0.074),
				Vector3(s * 0.014, -0.007, -0.117),
				Vector3(s * 0.005, -0.021, -0.16)
			],
			[0.002, 0.002, 0.0017, 0.0006],
			Color("100d1d")
		)
		ell(_head, Vector3(s * 0.043, 0.003, -0.008), Vector3(0.006, 0.016, 0.021), Color("708095"))
		_eye(s, Vector3(s * 0.048, 0.009, -0.01), 0.0085, Color("d56735"))
		for j in 4:
			tri(
				_head,
				Vector3(s * 0.042, 0.028 - j * 0.01, 0.014),
				Vector3(s * 0.042, 0.018 - j * 0.01, 0.017),
				Vector3(s * 0.034, 0.011 - j * 0.012, 0.066),
				SLATE
			)


func _hadada(c: Vector3) -> void:
	tube(
		_neck,
		[
			Vector3(0, 0, 0.02),
			Vector3(0, 0.058, -0.022),
			Vector3(0, 0.113, -0.015),
			Vector3(0, 0.159, -0.029),
			c
		],
		[0.056, 0.045, 0.033, 0.032, 0.033],
		Color("947f78"),
		11
	)
	ell(_head, Vector3(0, 0, -0.005), Vector3(0.036, 0.039, 0.048), Color("776665"))
	tube(
		_head,
		[
			Vector3(0, 0.001, -0.03),
			Vector3(0, 0, -0.06),
			Vector3(0, -0.008, -0.099),
			Vector3(0, -0.026, -0.138),
			Vector3(0, -0.056, -0.172)
		],
		[Vector2(0.016, 0.019), 0.011, 0.009, 0.006, 0.0018],
		INK,
		9
	)
	tube(
		_head,
		[
			Vector3(0, 0.017, -0.036),
			Vector3(0, 0.011, -0.064),
			Vector3(0, 0, -0.1),
			Vector3(0, -0.019, -0.13)
		],
		[0.005, 0.0038, 0.003, 0.0008],
		RUSSET
	)
	for s in [-1, 1]:
		tube(
			_head,
			[
				Vector3(s * 0.021, -0.011, -0.036),
				Vector3(s * 0.034, -0.011, -0.011),
				Vector3(s * 0.033, -0.012, 0.012),
				Vector3(s * 0.021, -0.015, 0.035)
			],
			[0.002, 0.004, 0.004, 0.001],
			IVORY
		)
		_eye(s, Vector3(s * 0.033, 0.006, -0.017), 0.006, Color("ef884f"))


func _guineafowl(c: Vector3) -> void:
	tube(_neck, [Vector3(0, 0, 0), c * 0.48, c * 0.82, c], [0.052, 0.037, 0.026, 0.024], INK, 10)
	tube(_neck, [c * 0.60 + Vector3(0, 0, -0.014), c * 0.86, c], [0.015, 0.03, 0.028], Color("a62330"))
	ell(_head, Vector3(0, 0, 0.002), Vector3(0.032, 0.037, 0.039), RUSSET)
	tube(
		_head,
		[Vector3(0, 0.0, -0.025), Vector3(0, -0.002, -0.047), Vector3(0, -0.012, -0.061)],
		[0.014, 0.009, 0.0015],
		Color("b69973")
	)
	for s in [-1, 1]:
		ell(_head, Vector3(s * 0.019, -0.026, -0.014), Vector3(0.008, 0.018, 0.011), Color("bb2531"))
		_eye(s, Vector3(s * 0.029, 0.007, -0.011), 0.0068, GOLD)
		for i in 3:
			tri(
				_head,
				Vector3(s * 0.015, 0.031, i * 0.007),
				Vector3(0, 0.032, i * 0.007),
				Vector3(s * 0.008, 0.041, i * 0.007 + 0.014),
				Color("5e2231")
			)


# Vane folded over a raised shaft with a tapered tip.
func _feather(p: MeshInstance3D, a: Vector3, b: Vector3, edge: Vector3, base: Color, tip: Color) -> void:
	var lift := edge.cross(b - a).normalized() * 0.004
	if lift.y < 0:
		lift = -lift
	for side in [-1, 1]:
		var e: Vector3 = edge * side
		var root := a + e * 0.6
		var mid := a.lerp(b, 0.57)
		var point := b.lerp(a, 0.09) + e * 0.57
		tri(p, a, root, mid + lift, base)
		tri(p, root, mid + e, mid + lift, base)
		tri(p, mid + lift, mid + e, point, tip)
		tri(p, mid + lift, point, b, tip)


func _wings(s: float, size: Vector3) -> void:
	var pivot := Vector3(s * size.x * 0.66, 0.038, -size.z * 0.51)
	var folded := part(_chest, pivot)
	_fold.append(folded)
	var pigment := Color("47405a") if _ibis else Color("252845")
	ell(
		folded,
		Vector3(s * 0.016, -0.002, size.z * 0.54),
		Vector3(0.028, 0.061, size.z * 0.95),
		pigment,
		Vector3(0.09, 0, 0)
	)
	for row in 2:
		for j in 6:
			var z := size.z * (0.13 + row * 0.39 + j * 0.11)
			var a := Vector3(s * (0.037 + row * 0.004), 0.046 - j * 0.016, z)
			var b := Vector3(s * (0.017 - row * 0.014), 0.021 - j * 0.019, z + size.z * (0.58 + row * 0.31))
			var shade: Color = [SLATE, INK, Color("373451")][j % 3]
			if _ibis and row == 0:
				shade = [TEAL, Color("386d79"), ORCHID][j % 3]
			_feather(
				folded, a, b, Vector3(s * 0.008, 0.018, 0), shade, IVORY if _horn and row == 1 else shade
			)
	if _ibis:
		for i in 6:
			ell(
				folded,
				Vector3(s * 0.042, 0.026 - i * 0.009, 0.022 + i * 0.014),
				Vector3(0.004, 0.011, 0.041),
				TEAL if i < 3 else ORCHID,
				Vector3(0.35, 0, 0),
				7,
				4
			)
	var arm := part(_chest, pivot)
	var reach := _half - absf(pivot.x)
	var hand := part(arm, Vector3(s * reach * 0.48, 0.012, -0.035))
	_arms.append(arm)
	_hands.append(hand)
	ell(hand, Vector3(s * reach * 0.14, 0, 0.057), Vector3(reach * 0.22, 0.016, 0.082), pigment)
	ell(arm, Vector3(s * reach * 0.225, 0, 0.024), Vector3(reach * 0.31, 0.031, 0.086), pigment)
	for i in 9:
		var f := i / 8.0
		var a := Vector3(s * f * reach * 0.46, 0.009, -f * 0.038)
		var b := Vector3(s * (0.05 + f * 0.55) * reach, -0.006, reach * (0.36 + sin(f * PI) * 0.055))
		_feather(
			arm,
			a,
			b,
			Vector3(reach * 0.048, 0, 0),
			TEAL if _ibis and i % 2 == 0 else pigment,
			PEARL if _horn else SLATE
		)
	for i in 10:
		var f := i / 9.0
		var a := Vector3(0, 0, 0.095 * f)
		var b := Vector3(s * reach * (0.52 - 0.28 * f * f), -0.023 * f, reach * (0.07 + 0.44 * f))
		var shade := INK if i % 2 == 0 else SLATE
		_feather(hand, a, b, Vector3(-s * f * 0.022, 0, reach * 0.043), PEARL if _horn else pigment, shade)


func _leg(s: float) -> void:
	var skin := Color("8d5254") if _ibis else ASH
	var thigh := part(self, Vector3.ZERO)
	var shin := part(self, Vector3.ZERO)
	var foot := part(self, Vector3.ZERO)
	_thighs.append(thigh)
	_shins.append(shin)
	_feet.append(foot)
	tube(
		thigh,
		[Vector3.ZERO, Vector3(0, -0.043, 0), Vector3(0, -0.1, 0)],
		[0.022, 0.015, 0.006],
		Color("765f62") if _ibis else INK
	)
	tube(shin, [Vector3.ZERO, Vector3(0, -0.067, 0), Vector3(0, -0.1, 0)], [0.007, 0.0045, 0.006], skin)
	for i in range(-1, 3):
		var toe := (
			Vector3(i * 0.025, 0, -0.05 + absf(i) * 0.011) if i < 2 else Vector3(-s * 0.004, 0, 0.026)
		)
		tube(foot, [Vector3.ZERO, toe * 0.56 + Vector3(0, 0.002, 0), toe], [0.005, 0.0035, 0.001], skin, 5)


func _bone(node: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	node.position = a
	node.basis = Basis(Quaternion(Vector3.DOWN, (b - a).normalized())).scaled_local(
		Vector3(1, a.distance_to(b) * 10, 1)
	)


func animate(time: float, phase: float, motion: float, alert: float, flight: float) -> void:
	var wave := sin(time * 2.7)
	var step := motion * (1.0 - flight)
	var feeding := (
		smoothstep(-0.22, 0.81, sin(time * 1.36)) * (1.0 - alert) * (1.0 - motion) * (1.0 - flight)
	)
	feeding *= appetite * (0.91 + 0.09 * sin(time * 11.7))
	var bow := feeding * (0.19 if _horn else (0.28 if _ibis else 0.53))
	var flap := time * (19.5 if _horn else 24.2)
	var beats := 1.0 - smoothstep(0.42, 0.92, sin(time * 2.34)) if _horn else 1.0
	var stroke := sin(flap) * beats
	_chest.position.y = (_height + wave * 0.003 + step * 0.011 * absf(cos(phase)) - flight * 0.015 * stroke)
	_chest.rotation.x = 0.045 * alert - bow - 0.12 * step + flight * 0.05
	_neck.rotation.x = (
		-feeding * (0.56 if _horn else (1.20 if _ibis else 1.32))
		- step * (0.17 + 0.12 * sin(phase * 2.0))
		- flight * (1.15 if _ibis else 0.66)
	)
	_head.rotation.x = (
		-_neck.rotation.x - _chest.rotation.x - 0.08 - 0.047 * wave - feeding * (0.61 if _ibis else 1.04)
	)
	_head.rotation.y = (
		(0.36 * sin(time * 1.7) + 0.16 * sin(time * 3.5)) * (1.0 - feeding) * (1.0 - flight)
	)
	_tail.rotation.x = lerpf(
		(0.28 if _horn else 0.14) + step * 0.07 * sin(phase * 2.0) - 0.12 * feeding, 0.07 * stroke, flight
	)
	_tail.rotation.y = 0.063 * wave
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_fold[i].visible = flight < 0.76
		_fold[i].rotation.z = s * (0.025 * wave + flight * 0.85)
		_arms[i].visible = flight > 0.015
		_arms[i].rotation = Vector3(0, -s * (1.0 - flight) * 1.17, s * (0.16 + stroke * 0.86))
		_arms[i].scale.x = 0.08 + flight * 0.92
		_hands[i].rotation.z = s * 0.39 * sin(flap - 1.12) * beats
		var toe := Vector3(
			s * 0.036, 0.005 + 0.047 * step * maxf(0.0, s * cos(phase)), -s * step * sin(phase) * 0.093
		)
		if not _ibis and not _horn:
			toe.z += maxf(0.0, -s * wave) * feeding * 0.052
		var knee := _chest.position + Vector3(s * 0.035, -0.044, -0.015)
		var hock := Vector3(s * 0.036, 0.061 if _horn else 0.079, 0.028) + toe * Vector3(0, 0.58, 0.55)
		hock = hock.lerp(knee + Vector3(0, -0.024, 0.091 if _ibis else 0.055), flight)
		toe = toe.lerp(hock + Vector3(0, -0.01, 0.077 if _ibis else -0.033), flight)
		_bone(_thighs[i], knee, hock)
		_bone(_shins[i], hock, toe)
		_feet[i].position = toe
		_feet[i].rotation.x = flight * (2.96 if _ibis else 0.5)

extends "res://fauna/figure.gd"

const Habitat := preload("res://fauna/habitats.gd")
const INK := Color("16172f")
const SLATE := Color("343756")
const IVORY := Color("fff5ce")
const PEARL := Color("d9e2ef")
const ORCHID := Color("8f4f89")
const TEAL := Color("398883")
const RUSSET := Color("d74332")
const GOLD := Color("ffb63f")
const ASH := Color("827c80")

var _stride: float
var _width: float
var _joint: Vector3
var _socket: Vector3
var _rate: float
var _wader: bool
var _roost: bool
var _last_time := -1.
var _last_flight := 0.
var _spread := 0.
var _horn := false
var _ibis := false
var _height: float
var _half: float
# Compose the species-specific posture with flight, breathing and head
# compensation before submitting each joint's final rotation to Godot.
var _chest_turn: Vector3
var _neck_turn: Vector3
var _head_turn: Vector3
var _tail_turn: Vector3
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
	_configure(id, size, 19.5 if _horn else (24.2 if _ibis else 32.0))


func _eye(s: float, at: Vector3, r: float, iris: Color, raptor := false) -> void:
	var gaze := Vector3(.67 * s, .045, -.74) if raptor else Vector3(.87 * s, .03, -.47)
	var profile := Vector3(1.15, .965, .148) if raptor else Vector3(1.06, 1., .08)
	sculpt_eye(
		_head, at - Vector3.RIGHT * s * r * .12, r, gaze, iris, profile,
		Vector2(.512, .61) if raptor else Vector2(.59, .63)
	)
	if not _draft.has(_head):
		return
	# A cream hairline above the iris tapers into a few short feathers
	# behind the eye. They turn back around the skull with the cheek.
	var arc := Vector3(-gaze.z * s, 0., absf(gaze.x)) * r
	var paint := iris.lerp(IVORY, .64)
	tube(
		_head,
		[at - arc * 1.02 + Vector3.UP * .71 * r,
		 at - arc * .46 + Vector3.UP * 1.296 * r,
		 at + arc * .29 + Vector3.UP * 1.355 * r,
		 at + arc * 1.39 + Vector3.UP * .97 * r - gaze * .22 * r],
		[.055 * r, .119 * r, .18 * r, .043 * r], paint, 5
	)
	for i in 5:
		var a := .71 - i * .31
		var axis := arc * cos(a) + Vector3.UP * sin(a) * r
		var root := at + axis * 1.14
		var tip := root + arc * (.975 - i * .07) + Vector3.UP * sin(a) * r * .67
		tri(
			_head, root + gaze * r * .22, root + Vector3.DOWN * .29 * r,
			tip - gaze * r * .226, paint if i % 2 else INK.lerp(iris, .33)
		)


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
		fleck(_head, Vector3(.021 * s, .012, -.068), Vector3(s, .37, -.08), Vector2(.006, .0024), INK)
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
		fleck(_head, Vector3(.012 * s, .006, -.055), Vector3(s, .26, -.17), Vector2(.004, .0016), SLATE)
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
		fleck(_head, Vector3(.011 * s, .0035, -.04), Vector3(s, .46, -.27), Vector2(.0025, .0014), INK)
		tube(
			_head,
			[Vector3(.014 * s, -.002, -.031), Vector3(.009 * s, -.005, -.047), Vector3(.001 * s, -.012, -.061)],
			[.0003, .00094, .00014], INK, 5
		)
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
	if not _draft.has(p):
		return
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


func _wings(s: float, size: Vector3, mantle := Color.TRANSPARENT) -> void:
	var pivot := Vector3(s * size.x * 0.66, 0.038, -size.z * 0.51)
	var folded := part(_chest, pivot)
	_fold.append(folded)
	var arm := part(_chest, pivot)
	var reach := _half - absf(pivot.x)
	var hand := part(arm, Vector3(s * reach * 0.48, 0.012, -0.035))
	_arms.append(arm)
	_hands.append(hand)
	if not _draft.has(folded):
		return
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
	ell(
		hand, Vector3(s * reach * 0.14, 0, 0.057), Vector3(reach * 0.22, 0.016, 0.082),
		pigment if mantle.a == 0. else mantle
	)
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
	if not _draft.has(thigh):
		return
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
	var span := b - a
	var axis := Basis(Quaternion(Vector3.DOWN, span.normalized()))
	node.transform = Transform3D(axis.scaled_local(Vector3(1, span.length() * 10, 1)), a)


# Each model reuses a species mesh, but not its stance, proportions or cadence.
func _configure(id: String, radius: Vector3, rate: float) -> void:
	var species := Habitat.IDS.find(id)
	_stride = Habitat.STRIDE[species]
	_wader = species in Habitat.WADERS
	_roost = species in Habitat.CANOPY
	_rate = rate * (1.0 + traits.x * 0.041)
	_width = radius.x * (0.425 + traits.y * 0.026)
	_joint = Vector3(_width, -radius.y * 0.46, -0.012)
	_socket = _neck.position
	_head.scale = Vector3(1.0 + 0.034 * traits.x, 1.0 + 0.045 * traits.z, 1.0 + 0.05 * traits.y)
	_tail.scale = Vector3(1.0 + 0.074 * traits.z, 1., 1.0 + 0.057 * traits.x)
	for hand in _hands:
		hand.scale = Vector3(1. + 0.063 * traits.x, 1., 1. + 0.061 * traits.y)


func animate(time: float, phase: float, motion: float, alert: float, flight: float) -> void:
	var t := time + traits.y * 0.57
	var hop := clampf(jump_phase, 0., 1.)
	var lift := sin(PI * hop)
	var tuck := smoothstep(0., 0.26, hop) * (1. - smoothstep(0.62, 1., hop))
	var running := smoothstep(0.47, 0.94, motion)
	var crouch := compression if jump_phase < 0. else 1. - smoothstep(0., 0.18, minf(hop, 1. - hop))
	var walk := smoothstep(0., 0.26, motion) * (1. - flight) * (1. - tuck) * (1. - crouch)
	var idle := (1. - motion) * (1. - alert) * (1. - flight) * (1. - lift) * (1. - crouch)
	# Brake with a nose-up flare. Primaries finish folding after the feet meet
	# the perch, even on a short flight where the last tick spans touchdown.
	var dt := time - _last_time
	if dt < 0. or dt > 0.38:
		_spread = 0.
		_last_flight = 0.
		dt = 0.
	var braking := flight < _last_flight
	var flare := (1. - flight) if braking else 0.
	# Extend both feet together when leaving or reaching a branch.
	if braking or (_roost and flight > 0.):
		walk = 0.
	_last_time = time
	_last_flight = flight
	var assist := (0.62 if _height < 0.18 else 0.74) + 0.23 * running
	var open := maxf(smoothstep(0., 0.91, flight), assist * smoothstep(0., 0.82, lift))
	_spread = maxf(open, _spread - dt * 5.4)
	var brake := maxf(flare * _spread, _spread - open)
	# A quick climb, broader power stroke and a relaxed gliding interval.
	var beat := time * _rate + traits.z
	var strength := 1.
	if _roost:
		strength -= 0.94 * smoothstep(0.36, 0.93, sin(t * 1.93)) * smoothstep(0.75, 1., flight)
	if jump_phase >= 0.:
		beat = hop * TAU * 1.22 + 0.64
	var stroke := sin(beat + 0.16 * cos(beat)) * strength
	var air := maxf(flight, lift)
	var body_step := -cos(phase * 2. - 2.9 + 1.1 * running)
	var rise := walk * body_step * (0.005 + 0.006 * running) - 0.013 * air * stroke
	var pitch := 0.034 * sin(phase * 2. - 0.21) * walk + 0.046 * air * cos(beat) * strength
	_chest.position = Vector3(
		0.008 * walk * sin(phase),
		_height + 0.0024 * sin(t * 2.5) + rise - crouch * _height * 0.15,
		0.
	)
	_chest_turn = Vector3(
		(
			0.05 * alert
			- 0.125 * motion * walk
			+ 0.062 * air + .59 * climb * flight
			+ 0.23 * brake
			+ pitch
			+ lift * (0.21 - 0.4 * hop)
			- 0.14 * crouch
		),
		-0.048 * walk * cos(phase),
		.051 * walk * sin(phase) + .068 * flight * sin(t * 2.6) + (.068 + .36 * flight) * steer
	)
	# The head holds briefly and then thrusts forward twice per stride.
	# Compensate for the bounce of the shoulder and the roll of the breast.
	var thrust := sin(phase * 2.0) - 0.4 * sin(phase * 4.0)
	_neck.position = (
		_socket + Vector3(0., -0.75 * (rise - pitch * _socket.z), 0.014 * walk * thrust)
	)
	_neck_turn = Vector3(
		-0.16 * walk - 0.042 * walk * thrust + 0.064 * traits.z, -_chest_turn.y * 0.78, 0.
	)
	_head_turn = Vector3(
		-0.079 + 0.038 * sin(t * 2.37),
		(0.35 * tanh(3. * sin(t * 1.63)) + 0.12 * sin(t * 3.27)) * idle,
		0.067 * sin(t * 1.73) * idle
	)
	_tail_turn = Vector3(
		(
			lerpf(0.15 + walk * 0.071 * sin(phase * 2. - 0.9), 0.09 * stroke, air)
			+ 0.11 * brake
			+ traits.y * 0.052
		),
		.057 * sin(t * 2.58) - .08 * walk * cos(phase) - .32 * steer,
		-_chest_turn.z * 0.66
	)
	_tail.scale.x = (1. + 0.074 * traits.z) * (1. + 0.24 * brake + 0.11 * lift)
	_posture(t, idle, alert, flight)
	_head_turn.x -= _chest_turn.x + _neck_turn.x
	_head_turn.y += .26 * steer
	_head_turn.z -= _chest_turn.z
	_chest.rotation = _chest_turn
	_neck.rotation = _neck_turn
	_head.rotation = _head_turn
	_tail.rotation = _tail_turn
	_wing_pose(t, beat, stroke, strength, brake)
	for i in 2:
		_plant(i, phase, walk, running, flight, brake, tuck)


func _posture(t: float, idle: float, _alert: float, flight: float) -> void:
	var feed := (
		smoothstep(-0.22, 0.81, sin(t * 1.36)) * appetite * idle * (0.91 + 0.09 * sin(t * 11.7))
	)
	_chest_turn.x -= feed * (0.19 if _horn else (0.28 if _ibis else 0.53))
	_neck_turn.x -= (
		feed * (0.56 if _horn else (1.2 if _ibis else 1.32)) + flight * (1.15 if _ibis else 0.66)
	)
	_head_turn.x -= feed * (0.61 if _ibis else 1.04)
	_head_turn.y *= 1. - feed
	_tail_turn.x += (0.13 if _horn else 0.) * (1. - flight) - 0.12 * feed


func _wing_pose(
	t: float, beat: float, stroke: float, strength: float, brake: float
) -> void:
	var unfurl := smoothstep(0., 1., _spread)
	var cover := 1. - smoothstep(0., 0.68, _spread)
	# Left and right sides use the same beat, with mirrored angles.
	var folded := cover > 0.03
	var open := _spread > 0.016
	var size := Vector3(1., 1., 1. + 0.053 * traits.x) * (0.22 + cover * 0.78)
	var tilt := 0.029 * sin(2.9 * t) + unfurl * 0.72
	for i in 2:
		_fold[i].visible = folded
		if folded:
			var side := 2. * i - 1.
			_fold[i].scale = size
			_fold[i].rotation = Vector3(0., side * unfurl * 0.59, side * tilt)
		_arms[i].visible = open
	if not open:
		return
	# Sweep back and flex through the wrist on recovery. On the downstroke
	# the primaries lag behind the wrist, then extend into the airstream.
	var recovery := smoothstep(-0.65, 0.84, cos(beat)) * strength
	var fan := 1. - unfurl
	var stroke_angle := lerpf(0.36, 0.18 + 0.89 * stroke, unfurl) + 0.41 * brake
	if jump_phase >= 0.:
		stroke_angle = maxf(stroke_angle, -0.35)
	var pitch := 0.17 * recovery + 0.21 * brake
	var sweep := 1.26 * fan + 0.08 * recovery - 0.21 * brake
	var extension := Vector3(
		(0.21 + 0.79 * unfurl) * (1. - 0.13 * recovery), 0.45 + 0.55 * unfurl, 0.28 + 0.72 * unfurl
	)
	var wrist := 0.43 * recovery + 0.29 * fan - 0.13 * brake
	var tip := 0.36 * sin(beat - 1.18) * strength - 0.24 * recovery + 0.12 * brake
	for i in 2:
		var s := 2. * i - 1.
		_arms[i].rotation = Vector3(pitch, -s * sweep, s * stroke_angle)
		_arms[i].scale = extension
		_hands[i].rotation = Vector3(-0.24 * recovery, -s * wrist, s * tip)


# Linear rearward travel in stance matches the distance advanced by the
# controller. In swing, flex the hock, clear the toes and extend before plant.
func _plant(
	i: int, phase: float, walk: float, run: float, flight: float, brake: float, tuck: float
) -> void:
	var s := i * 2. - 1.
	var toe := Vector3(s * _width, 0.006, 0.)
	var curl := 0.
	if walk != 0.:
		var cycle := fposmod(phase / TAU + i * 0.5, 1.)
		var stance := lerpf(0.55, 0.32, run)
		var swing := clampf((cycle - stance) / (1. - stance), 0., 1.)
		var reach := cycle - stance * 0.5 - smoothstep(0., 1., swing)
		var lift := sin(PI * swing) * walk
		toe.z = reach * _stride * (1. + 0.6 * run) * walk
		toe.y += lift * (0.079 if _wader else 0.044 + run * 0.017)
		curl = -0.61 * lift * cos(swing * PI)
	# A hidden knee within the feathered thigh follows the breast. At full
	# reach, move it within the body so that both lower bones stay rigid.
	var knee := _chest.transform * Vector3(s * _joint.x, _joint.y, _joint.z)
	var length := (_height + _joint.y) * 0.65
	var airborne := smoothstep(0.12, 0.94, flight)
	if airborne > 0.:
		var tucked := knee + Vector3(0., -length * 0.46, 0.022 + s * 0.008)
		if _wader:
			tucked = knee + Vector3(0., -length * 0.35, length * 1.88)
		toe = toe.lerp(tucked, airborne)
		curl = lerpf(curl, -2.86 if _wader else -0.74, airborne)
	toe.z -= 0.053 * brake * (1. - airborne)
	if tuck > 0.:
		var target := knee + Vector3(0., -length * 0.60, (0.5 - jump_phase) * 0.17 + s * 0.017)
		toe = toe.lerp(target, tuck)
		curl = lerpf(curl, -0.91 + 1.21 * jump_phase, tuck)
	var line := toe - knee
	if line.length_squared() > 3.96 * length * length:
		line = line.normalized() * 1.99 * length
		knee = toe - line
	var behind := Vector3(0., line.z, -line.y).normalized()
	var hock := (
		knee + line * 0.5 + behind * sqrt(maxf(0., length * length - line.length_squared() * 0.25))
	)
	_bone(_thighs[i], knee, hock)
	_bone(_shins[i], hock, toe)
	_feet[i].position = toe
	_feet[i].rotation = Vector3(curl, -s * (0.12 + 0.06 * traits.x), 0.)

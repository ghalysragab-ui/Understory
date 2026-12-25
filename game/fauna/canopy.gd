extends "res://fauna/birds.gd"
## Perch, riverbank and understory birds. Reuse the wing skeleton, articulated
## ankles, eye and feather construction from the first three species.
const PEAFOWL := "afropavo_congensis"
const TURACO := "corythaeola_cristata"
const OWL := "scotopelia_peli"
const HERON := "tigriornis_leucolopha"
const COBALT := Color("2443a2")
const JADE := Color("217f73")
const AZURE := Color("3e88c0")
const HONEY := Color("cf8445")
const GINGER := Color("a64b2d")
const UMBER := Color("482635")
const BUFF := Color("f2c486")

var _species: String
var _mantle: Color
var _trim: Color
var _bar: Color
var _ribs: Vector3
var _elbow: MeshInstance3D
var _crest: MeshInstance3D


func build(id: String) -> void:
	_species = id
	match id:
		PEAFOWL:
			_body(
				0.217,
				0.55,
				Vector3(0.096, 0.113, 0.189),
				COBALT,
				JADE,
				Color("156070"),
				Color("63af86")
			)
			_peafowl()
		TURACO:
			_body(
				0.154,
				0.58,
				Vector3(0.079, 0.094, 0.159),
				Color("cad453"),
				AZURE,
				Color("245384"),
				Color("64bcc5")
			)
			_turaco()
		OWL:
			_body(0.224, 0.765, Vector3(0.137, 0.172, 0.172), BUFF, GINGER, UMBER, HONEY)
			_fishing_owl()
		HERON:
			_body(
				0.226,
				0.545,
				Vector3(0.079, 0.088, 0.161),
				Color("c8aa80"),
				Color("624448"),
				UMBER,
				Color("c88b53")
			)
			_tiger_heron()
		_:
			push_error("Unknown canopy bird " + id)
			return
	_plumes()
	for s in [-1.0, 1.0]:
		_coverts(s)
		_talons(s)


func _body(
	height: float, span: float, size: Vector3, breast: Color, back: Color, dark: Color, light: Color
):
	_height = height
	_half = span
	_ribs = size
	_mantle = back
	_trim = dark
	_bar = light
	_chest = part(self, Vector3(0, height, 0))
	ell(_chest, Vector3.ZERO, size, breast, Vector3(0.15, 0, 0), 14, 9)
	ell(_chest, Vector3(0, 0.029, 0.016), size * Vector3(1.0, 0.8, 1.02), back)
	_neck = part(_chest, Vector3(0, 0.03, -size.z * 0.63))


func _peafowl():
	_head = part(_neck, Vector3(0, 0.151, -0.067))
	tube(
		_neck,
		[
			Vector3(0, 0, 0.014),
			Vector3(0, 0.062, -0.035),
			Vector3(0, 0.106, -0.041),
			_head.position
		],
		[0.086, 0.066, 0.045, 0.031],
		COBALT,
		11
	)
	ell(_head, Vector3(0, 0, 0), Vector3(0.043, 0.048, 0.051), Color("202b56"))
	ell(
		_head,
		Vector3(0, -0.046, -0.008),
		Vector3(0.032, 0.047, 0.022),
		RUSSET,
		Vector3(-0.35, 0, 0)
	)
	tube(
		_head,
		[Vector3(0, 0, -0.035), Vector3(0, 0, -0.064), Vector3(0, -0.011, -0.082)],
		[0.016, 0.01, 0.001],
		Color("d7b492")
	)
	for s in [-1.0, 1.0]:
		ell(
			_head, Vector3(s * 0.039, -0.004, -0.014), Vector3(0.006, 0.018, 0.024), Color("716d93")
		)
		_eye(s, Vector3(s * 0.043, 0.004, -0.014), 0.008, Color("ae643b"))
		for j in 5:
			var tip := Vector3(s * (0.008 + j * 0.002), 0.112 - j * 0.004, -0.001 + j * 0.012)
			_feather(
				_head,
				Vector3(s * 0.004, 0.036, 0.01),
				tip,
				Vector3(0.004, 0, 0.009),
				BUFF if j < 3 else INK,
				IVORY if j < 3 else SLATE
			)
			_feather(
				_neck,
				Vector3(s * 0.052, 0.024, -0.077),
				Vector3(s * 0.055, 0.07, -0.074 + j * 0.009),
				Vector3(0.009, 0, 0.007),
				COBALT,
				TEAL
			)


func _turaco():
	_head = part(_neck, Vector3(0, 0.109, -0.051))
	tube(
		_neck,
		[Vector3(0, 0, 0.025), Vector3(0, 0.058, -0.024), _head.position],
		[0.068, 0.053, 0.038],
		AZURE,
		11
	)
	ell(_chest, Vector3(0, -0.043, 0.087), Vector3(0.063, 0.052, 0.093), Color("b04632"))
	ell(_head, Vector3(0, 0, 0), Vector3(0.043, 0.046, 0.055), AZURE)
	ell(_head, Vector3(0, -0.031, -0.018), Vector3(0.036, 0.023, 0.034), Color("84c4cf"))
	tube(
		_head,
		[Vector3(0, -0.003, -0.036), Vector3(0, 0.001, -0.058), Vector3(0, -0.006, -0.076)],
		[0.021, 0.02, 0.013],
		GOLD,
		9
	)
	tube(
		_head,
		[Vector3(0, -0.006, -0.075), Vector3(0, -0.012, -0.085), Vector3(0, -0.025, -0.092)],
		[0.014, 0.01, 0.001],
		Color("ff5227")
	)
	_crest = part(_head, Vector3(0, 0.025, 0.006))
	for s in [-1.0, 1.0]:
		_eye(s, Vector3(s * 0.04, 0.006, -0.017), 0.009, Color("892937"))
		for j in 7:
			var a := Vector3(s * 0.011, 0, -0.027 + j * 0.008)
			var b := Vector3(s * 0.019, 0.052 - pow(j - 2.0, 2) * 0.0013, 0.001 + j * 0.014)
			_feather(_crest, a, b, Vector3(0.01, 0, 0.012), INK, SLATE if j % 2 else INK)
			_feather(
				_head,
				Vector3(s * 0.038, 0.017 - j * 0.006, -0.004),
				Vector3(s * 0.033, 0.008 - j * 0.008, 0.061),
				Vector3(s * 0.004, 0.008, 0),
				AZURE,
				Color("5078ab")
			)


func _fishing_owl():
	_head = part(_neck, Vector3(0, 0.132, 0.006))
	_neck.position = Vector3(0, 0.055, -0.066)
	ell(_neck, Vector3(0, 0.054, 0), Vector3(0.112, 0.105, 0.11), HONEY)
	ell(_head, Vector3(0, 0, 0.016), Vector3(0.124, 0.106, 0.107), HONEY, Vector3.ZERO, 16, 10)
	for s in [-1.0, 1.0]:
		var eye := Vector3(s * 0.049, 0.008, -0.096)
		ell(_head, eye + Vector3(0, -0.007, 0.033), Vector3(0.063, 0.072, 0.043), Color("e2a163"))
		ell(_head, eye, Vector3(0.029, 0.031, 0.012), Color("653731"))
		ell(_head, eye + Vector3(0, 0, -0.01), Vector3(0.023, 0.024, 0.012), Color("110e20"))
		ell(_head, eye + Vector3(-0.006, 0.009, -0.021), Vector3(0.005, 0.005, 0.002), IVORY)
		tube(
			_head,
			[
				Vector3(s * 0.009, 0.016, -0.097),
				Vector3(s * 0.053, 0.042, -0.105),
				Vector3(s * 0.097, 0.038, -0.078)
			],
			[0.007, 0.011, 0.002],
			BUFF
		)
		for j in 6:
			var angle: float = -1.03 + j * 0.33
			var ray := Vector3(s * cos(angle), sin(angle), 0)
			_feather(
				_head,
				eye + ray * 0.032,
				eye + ray * 0.064 + Vector3(0, 0, 0.017),
				Vector3(-sin(angle) * 0.008, s * cos(angle) * 0.008, 0),
				HONEY,
				UMBER
			)
		for j in 7:
			var x: float = s * (j + 0.5) * 0.014
			var y := 0.103 * sqrt(1.0 - x * x / 0.016)
			ell(
				_head,
				Vector3(x, y, -0.002),
				Vector3(0.005, 0.004, 0.027),
				UMBER,
				Vector3.ZERO,
				5,
				3
			)
	# Breast marks lie along the curved barrel, narrowing under the chin.
	for row in 5:
		for j in range(-3, 4):
			var x := j * 0.028 + 0.009 * (row % 2)
			var y := row * 0.036 - 0.097 + 0.004 * sin(j * 3.4)
			var z := -0.172 * sqrt(1.0 - x * x / 0.0188 - y * y / 0.0296)
			var tone := UMBER if (j + row) % 3 else GINGER
			tube(
				_chest,
				[
					Vector3(x, y + 0.018, z - 0.018 * y / z),
					Vector3(x, y, z),
					Vector3(x * 0.97, y - 0.018, z + 0.018 * y / z)
				],
				[0.002, 0.007, 0.001],
				tone,
				6
			)
	tube(
		_head,
		[
			Vector3(0, -0.012, -0.079),
			Vector3(0, -0.017, -0.116),
			Vector3(0, -0.038, -0.132),
			Vector3(0, -0.063, -0.125)
		],
		[0.023, 0.021, 0.012, 0.001],
		Color("47323b")
	)


func _tiger_heron():
	# Two rotating segments keep the neck length fixed through a strike.
	_elbow = part(_neck, Vector3(0, 0.118, 0.018))
	_head = part(_elbow, Vector3(0, 0.107, -0.087))
	tube(
		_neck,
		[Vector3(0, 0, 0.026), Vector3(0, 0.038, -0.028), _elbow.position],
		[0.068, 0.056, 0.031],
		HONEY,
		10
	)
	tube(
		_elbow,
		[Vector3(0, -0.006, 0), Vector3(0, 0.055, -0.018), _head.position],
		[0.032, 0.034, 0.028],
		Color("b56a3e"),
		10
	)
	ell(_head, Vector3(0, 0, 0), Vector3(0.038, 0.039, 0.061), Color("905136"))
	ell(_head, Vector3(0, 0.021, 0.005), Vector3(0.039, 0.026, 0.063), UMBER)
	tube(
		_head,
		[Vector3(0, 0, -0.041), Vector3(0, -0.006, -0.091), Vector3(0, -0.012, -0.151)],
		[0.014, 0.01, 0.001],
		Color("d69843")
	)
	tube(
		_head,
		[Vector3(0, 0.009, -0.041), Vector3(0, 0.001, -0.097), Vector3(0, -0.012, -0.151)],
		[0.011, 0.007, 0.001],
		INK
	)
	_crest = part(_head, Vector3(0, 0.032, 0.013))
	for s in [-1.0, 1.0]:
		_eye(s, Vector3(s * 0.033, 0.007, -0.026), 0.0085, GOLD)
		for j in 4:
			var a := Vector3(s * 0.033, -0.002 - j * 0.007, -0.016)
			_feather(
				_head,
				a,
				a + Vector3(-s * 0.013, -0.006, 0.08),
				Vector3(0, 0.006, 0),
				BUFF,
				UMBER if j % 2 else BUFF
			)
			_feather(
				_crest,
				Vector3(s * 0.008, 0, 0),
				Vector3(s * j * 0.006, 0.013 - j * 0.005, 0.081 - j * 0.007),
				Vector3(0.009, 0.003, 0),
				IVORY,
				PEARL
			)
		for j in 7:
			var t := j / 7.0
			var low := Vector3(s * (0.057 - t * 0.026), 0.038 + t * 0.078, -0.028 + t * 0.045)
			var high := Vector3(s * 0.032, 0.012 + t * 0.076, -0.003 - 0.052 * t * t)
			for node in [_neck, _elbow]:
				var at := high if node == _elbow else low
				tube(
					node,
					[
						at + Vector3(-s * 0.012, 0.003, -0.026),
						at,
						at + Vector3(-s * 0.013, 0.006, 0.025)
					],
					[0.002, 0.004, 0.001],
					UMBER if j % 2 == 0 else BUFF,
					5
				)


func _plumes():
	var fan := _species == PEAFOWL
	var blue := _species == TURACO
	var length: float = {PEAFOWL: 0.16, TURACO: 0.367, OWL: 0.217, HERON: 0.121}[_species]
	_tail = part(_chest, Vector3(0, 0.028, _ribs.z * 0.69))
	ell(_tail, Vector3(0, -0.004, length * 0.38), Vector3(0.063, 0.019, length * 0.43), _trim)
	for j in range(-6, 7):
		var angle := j * (0.202 if fan else 0.043)
		var ray := Vector3(sin(angle), 0, cos(angle))
		var edge := Vector3(ray.z, 0, -ray.x)
		var tip := ray * (length - absf(j) * 0.004) + Vector3(j * 0.003, -0.002 * absf(j), 0)
		var start := Vector3(j * 0.005, 0, 0)
		var hue := _mantle if j % 2 else _trim
		if blue:
			# Blue central rectrices, pale outer vanes and a broad dark band.
			var base := Color("ccd968") if absi(j) > 3 else hue
			tube(
				_tail,
				[start, tip * 0.69, tip * 0.79, tip * 0.99],
				[0.012, 0.009, 0.006, 0.001],
				INK if absi(j) > 3 else _mantle,
				6
			)
			_feather(_tail, start, tip * 0.83, edge * 0.026, base, base)
			_feather(_tail, tip * 0.67, tip, edge * 0.02, INK, _bar if absi(j) > 2 else INK)
		else:
			_feather(_tail, start, tip, edge * 0.027, hue, _trim)
		if fan:
			var angle_v := Vector3(0, angle, 0)
			ell(
				_tail,
				tip * 0.81 + Vector3(0, 0.004, 0),
				Vector3(0.016, 0.006, 0.031),
				Color("297f93"),
				angle_v,
				7,
				4
			)
			ell(
				_tail,
				tip * 0.86 + Vector3(0, 0.008, 0),
				Vector3(0.011, 0.004, 0.019),
				INK,
				angle_v,
				7,
				4
			)


func _coverts(s: float):
	_wings(s, _ribs)
	var fold := _fold.back() as MeshInstance3D
	var arm := _arms.back() as MeshInstance3D
	var reach := _half - absf(arm.position.x)
	var height := 0.095 if _species == OWL else 0.071
	var x := _ribs.x * 0.3
	ell(
		fold,
		Vector3(s * x, 0, _ribs.z * 0.56),
		Vector3(0.031, height, _ribs.z * 0.98),
		_mantle,
		Vector3(0.08, 0, 0)
	)
	for row in 3:
		for j in 6:
			var f := j / 5.0
			var shade := _mantle if (row + j) % 2 else _trim
			var a := Vector3(
				s * (x + 0.026),
				height * (0.68 - f * 1.12),
				(0.05 + row * 0.32 + f * 0.26) * _ribs.z
			)
			var b := a + Vector3(-s * row * 0.008, -height * 0.4, _ribs.z * (0.48 + row * 0.18))
			_feather(fold, a, b, Vector3(s * 0.007, 0.018, 0), shade, _bar if row != 2 else _trim)
			if _species == HERON or _species == OWL:
				for m in 2:
					var p := a.lerp(b, 0.26 + m * 0.36) + Vector3(s * 0.006, 0, 0)
					tri(
						fold,
						p + Vector3(0, 0.011, 0),
						p + Vector3(0, -0.01, 0.001),
						p + Vector3(0, 0.002, 0.019),
						_bar if m else UMBER
					)
	# Cover the leading edge all the way to the wrist.
	ell(
		arm, Vector3(s * reach * 0.225, 0.006, 0.012), Vector3(reach * 0.318, 0.033, 0.086), _mantle
	)
	for j in 10:
		var a := Vector3(s * reach * (j * 0.048), 0.037, -0.002)
		var b := a + Vector3(s * reach * 0.093, -0.038, reach * 0.295)
		_feather(arm, a, b, Vector3(reach * 0.039, 0, 0), _mantle, _trim if j % 2 else _bar)


func _talons(s: float):
	var leg := Color("817455") if _species != OWL else Color("e9ae64")
	_leg(s)
	if _species == HERON:
		tube(
			_thighs.back(),
			[Vector3.ZERO, Vector3(0, -0.043, 0), Vector3(0, -0.1, 0)],
			[0.023, 0.016, 0.007],
			Color("886e4a")
		)
	var shin := _shins.back() as MeshInstance3D
	tube(
		shin, [Vector3.ZERO, Vector3(0, -0.08, 0), Vector3(0, -0.1, 0)], [0.008, 0.005, 0.007], leg
	)
	var foot := _feet.back() as MeshInstance3D
	for j in range(-1, 2):
		var end := Vector3(j * 0.025, 0, -0.05 + absf(j) * 0.011)
		var width := 0.009 if _species == OWL else 0.005
		tube(
			foot,
			[Vector3.ZERO, end * 0.63 + Vector3(0, 0.006, 0), end],
			[width, width * 0.95, 0.004],
			leg
		)
		tube(
			foot,
			[end, end + Vector3(0, 0, -0.009), end + Vector3(0, -0.006, -0.014)],
			[0.004, 0.003, 0.001],
			INK,
			5
		)


func animate(time: float, phase: float, motion: float, alert: float, flight: float) -> void:
	var idle := (1.0 - alert) * (1.0 - motion) * (1.0 - flight)
	var step := motion * (1.0 - flight)
	var watch := smoothstep(0.08, 0.94, sin(1.23 * time)) * idle
	var lift := smoothstep(0.28, 0.92, cos(0.96 * time))
	var beats := 1.0 - smoothstep(0.36, 0.89, sin(time * 1.97)) if _species == TURACO else 1.0
	var flap := time * (14.0 if _species == OWL else (18.0 if _species == HERON else 22.8))
	var stroke := sin(flap) * beats
	_chest.position.y = (
		_height
		+ 0.003 * sin(time * 2.4)
		+ 0.012 * step * absf(cos(phase))
		- flight * 0.016 * stroke
	)
	_chest.rotation.x = 0.056 * alert - 0.12 * step + 0.045 * flight
	_head.rotation.y = sin(time * 1.67) * 0.47 * (1.0 - flight) * (1.0 - watch)
	_tail.rotation.x = (
		0.14 * (1.0 - flight) + 0.091 * step * cos(phase * 2) + flight * 0.08 * stroke
	)
	_tail.rotation.y = 0.058 * sin(time * 2.58)
	var pitch := -0.07 + sin(time * 2.38) * 0.038
	match _species:
		PEAFOWL:
			var display := lift * idle
			var peck := appetite * watch * (1.0 - lift) * (0.93 + 0.07 * sin(10 * time))
			_tail.position.y = 0.028 + 0.027 * display
			_tail.rotation.x = -0.11 - 1.22 * display - 0.13 * peck
			_tail.scale.x = 0.43 + 0.57 * display
			_chest.rotation.x += 0.085 * display - 0.6 * peck
			_neck.rotation.x = -1.24 * peck - step * (0.24 + 0.17 * sin(phase * 2.0))
			pitch -= peck * 1.04
		TURACO:
			_neck.rotation.x = -0.18 * step - 0.55 * flight - watch * 0.5 * appetite
			_crest.rotation.x = -0.47 + 0.49 * alert + 0.21 * sin(4.0 * time)
			_tail.rotation.x += 0.29 * (1.0 - flight) + 0.08 * sin(3.8 * time)
			pitch -= 0.52 * watch * appetite
		OWL:
			_neck.rotation.x = -watch * 0.17 - 1.23 * flight
			_head.rotation.y = 1.52 * tanh(2.37 * sin(time * 0.86)) * (1.0 - flight) * (1.0 - alert)
			_head.rotation.z = 0.25 * watch
			pitch -= watch * 0.37
			_tail.rotation.x += 0.59 * (1.0 - flight)
		HERON:
			var strike := appetite * smoothstep(0.9, 1.0, sin(1.23 * time)) * idle
			_chest.rotation.x -= 0.22 * strike
			_neck.rotation.x = 0.15 - 1.62 * strike - 0.61 * flight
			_elbow.rotation.x = (
				-0.42 - 0.32 * strike + 0.39 * alert * (1.0 - flight) - 0.46 * flight
			)
			_crest.rotation.x = 0.46 * alert - 0.19
			pitch -= 0.29 * watch + 0.72 * strike
			pitch -= _elbow.rotation.x
	_head.rotation.x = pitch - _chest.rotation.x - _neck.rotation.x
	for i in 2:
		var s: float = 2 * i - 1
		var spread := smoothstep(0.0, 1.0, flight)
		_fold[i].visible = spread < 0.74
		_fold[i].rotation.z = s * (0.02 * sin(time * 3.0) + spread * 0.9)
		_arms[i].visible = spread > 0.012
		_arms[i].rotation = Vector3(0, -s * (1.0 - spread) * 1.25, s * (0.13 + stroke * 0.92))
		_arms[i].scale.x = 0.08 + spread * 0.92
		_hands[i].rotation.z = s * 0.42 * sin(flap - 0.94) * beats
		var wade := _species == HERON
		var foot_up := maxf(0.0, s * cos(phase)) * step
		var toe := Vector3(
			s * _ribs.x * 0.41,
			0.006 + foot_up * (0.082 if wade else 0.05),
			-s * step * sin(phase) * 0.102
		)
		var knee := _chest.position + Vector3(toe.x, -_ribs.y * 0.57, -0.01)
		var hock := (
			Vector3(toe.x, 0.093 if _species == PEAFOWL else 0.07, 0.03)
			+ toe * Vector3(0, 0.64, 0.54)
		)
		hock = hock.lerp(knee + Vector3(0, 0, 0.103 if wade else 0.06), flight)
		toe = toe.lerp(hock + Vector3(0, -0.027, 0.08 if wade else -0.038), flight)
		_bone(_thighs[i], knee, hock)
		_bone(_shins[i], hock, toe)
		_feet[i].position = toe
		_feet[i].rotation.x = flight * (2.62 if wade else 0.49) - foot_up * 0.45

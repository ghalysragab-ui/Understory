extends "res://fauna/small.gd"
## PanTHERIA WR05, adult head and body length in metres. The joints use
## hundredths of this length, as in the other small mammal rigs.
const HEAD_BODY := {"colomys_goslingi": 0.12462, "lemniscomys_striatus": 0.10279}
const PALE := Color("f8d996")
const BRINDLE := Color("493033")

var _wader := false
var _fans: Array[MeshInstance3D] = []


func build(id: String) -> void:
	_unit = HEAD_BODY[id] * 0.01
	_wader = id == "colomys_goslingi"
	_mouse = not _wader
	_shoulder = 30 if _wader else 24
	_hip = 31 if _wader else 24
	_back = Color("322637") if _wader else Color("885028")
	_flank = Color("59383a") if _wader else Color("c47d37")
	_bib = Color("fbebd4") if _wader else Color("ecd0a1")
	_body = part(self, Vector3.ZERO)
	_body.scale = Vector3.ONE * _unit
	_coat()
	_face = part(_body, Vector3(0, _shoulder, -16))
	_head()
	_tail = part(_body, Vector3(0, _hip, 44))
	_build_tail()
	for side in [-1.0, 1.0]:
		_limb(side, false)
		if _wader:
			_whiskers(side)
			_hind_foot(side)
		else:
			_limb(side, true)

	if _mouse:
		# The narrow centre stripe continues across the crown.
		tube(
			_face,
			[Vector3(0, 10.6, 1), Vector3(0, 12.8, -4), Vector3(0, 11.5, -11), Vector3(0, 8, -16)],
			[1, 1.45, 1.3, 0.08],
			BRINDLE
		)


func _coat() -> void:
	# A level spine keeps the markings registered to each elliptical cross
	# section. Water rats carry a high, narrow abdomen above the shallows.
	var depth := 1.07 if _wader else 1.12
	var z := [-25, -19, -12, -4, 4, 12, 20, 28, 36, 43, 48, 50]
	var girth := [3., 10., 13., 13.9, 14.2, 14.9, 15.7, 16.2, 15.3, 12.5, 7.5, 0.4]
	if _wader:
		girth = [3., 11., 13., 14., 13.8, 13.5, 14.3, 15.2, 14.7, 12., 7., 0.4]
	var spine := []
	var widths := []
	var underside := []
	var pale_widths := []
	for i in z.size():
		var w: float = girth[i]
		var p := Vector3(0, _shoulder, z[i])
		spine.append(p)
		widths.append(Vector2(w, depth * w))
		underside.append(p - Vector3.UP * w * (0.34 if _wader else 0.48))
		pale_widths.append(Vector2(0.99 * w, w * (0.84 if _wader else 0.7)))
	tube(_body, spine, widths, _flank, 20)
	tube(_body, underside, pale_widths, _bib, 16)
	if _wader:
		for i in spine.size():
			var w: float = girth[i]
			spine[i].y += 0.28 * w
			widths[i] = Vector2(w * 0.95, w * 0.84)
		tube(_body, spine, widths, _back, 16)
		# Broken cool highlights on the dark glossy guard coat.
		for side in [-1.0, 1.0]:
			for i in [2, 3, 6, 7]:
				var n := Vector3(side * 0.86, 0.37, 0)
				var start: Vector3 = spine[i] + n * girth[i]
				var end: Vector3 = spine[i + 1] + n * girth[i + 1]
				tri(_body, start, start + Vector3(side * 0.8, -1.5, 2), end, Color("885958"))
		return

	# Lemniscomys striatus has a solid dark midline flanked by longitudinal
	# rows of discontinuous light marks. Each dash follows a local tangent.
	var centre := []
	for i in range(1, 11):
		centre.append(spine[i] + Vector3.UP * (girth[i] * depth - 0.72))
	tube(_body, centre, [1.7, 2, 2.2, 2.3, 2.35, 2.45, 2.45, 2.1, 1.7, 0.32], INK)
	for side in [-1.0, 1.0]:
		for row in 4:
			var angle := 0.36 + 0.335 * row
			var n := Vector3(side * sin(angle), cos(angle) * depth, 0)
			for i in range(1 + int(row >= 2), 10):
				var a: Vector3 = spine[i] + n * (girth[i] - 0.14)
				var b: Vector3 = spine[i + 1] + n * (girth[i + 1] - 0.14)
				var centre_t := 0.48 + 0.14 * sin(i * 2.89 + row * 1.7)
				var size := 1.13 - 0.08 * row
				var shade := Vector3(side * 0.22, -0.53, 0)
				var c := a.lerp(b, centre_t)
				tube(_body, [a + shade, c + shade, b + shade], [0.1, size * 1.44, 0.1], BRINDLE, 5)
				tube(
					_body,
					[a.lerp(c, 0.09), c + n * 0.37, c.lerp(b, 0.78)],
					[0.24, size * 1.12, 0.08],
					PALE,
					6
				)


func _ear(side: float) -> void:
	var h := 9.5 if _wader else 6.2
	var ear := part(_face, Vector3(side * 8.8, 7.8, -2.8))
	_ears.append(ear)
	var rim := Vector3(side * h * 0.33, h * 0.63, 0)
	var tilt := Vector3(-0.19, -side * 0.82, -side * 0.34)
	ell(ear, rim, Vector3(0.81, 1.0, 0.28) * h, _back, tilt)
	ell(
		ear,
		rim + Vector3(side * 0.14, 0, -0.14) * h,
		Vector3(0.69, 0.88, 0.18) * h,
		Color("ad625c") if _wader else Color("d88863"),
		tilt
	)
	ell(ear, rim + Vector3(side * 0.23, -0.21, -0.20) * h, Vector3(0.41, 0.55, 0.1) * h, BRINDLE, tilt, 8, 5)


func _whiskers(side: float) -> void:
	var fan := part(_face, Vector3(side * 5.8, -6.9, -25))
	_fans.append(fan)
	ell(fan, Vector3.ZERO, Vector3(2.35, 3.25, 4.4), _bib)
	for i in 6:
		var root := Vector3(side, -0.9 + i * 0.42, i * 0.65 - 2)
		var mid := Vector3(side * (12.0 + 0.88 * i), 0.6 + i * 1.4, -11 + i * 3.2)
		var end := Vector3(side * (20 + 1.61 * i), -9 + 2.9 * i, -20 + 6.8 * i)
		tube(fan, [root, mid, end], [0.36, 0.25, 0.025], _bib if i % 2 else Color("c4a89e"), 4)


func _hind_foot(side: float) -> void:
	# Tall folded hind leg with a long heel and splayed toes, no webbing.
	var leg := part(_body, Vector3(side * 9.9, _hip, 29))
	_legs.append(leg)
	var hock := Vector3(side * 3.2, 4.1 - _hip, 10)
	var knuckles := Vector3(side * 4.5, 2.0 - _hip, -7)
	ell(leg, Vector3(0, -4.1, 0), Vector3(6.7, 13, 9.3), _flank, Vector3(0.51, 0, 0))
	tube(leg, [Vector3.ZERO, Vector3(side * 2, -14, -4), hock], [6.1, 4.6, 2.45], _flank)
	tube(leg, [hock, hock.lerp(knuckles, 0.64), knuckles], [2.15, 2.26, Vector2(3.4, 1.71)], _bib)
	for i in range(-2, 3):
		var tip := knuckles + Vector3(side * i * 2.45, -1.16, -10.0 + i * i * 0.81)
		tube(leg, [knuckles, tip, tip + Vector3.FORWARD * 1.5], [1.18, 0.59, 0.07], Color("e1ac98"), 5)


func _build_tail() -> void:
	var joint := Vector3(13, 5 - _hip, 58)
	var end := 65.0 if _wader else 48.0
	var coat := _back if _wader else Color("8a4b36")
	_tip = part(_tail, joint)
	tube(
		_tail,
		[Vector3.ZERO, Vector3(1, -4, 13), Vector3(4, 14 - _hip, 27), Vector3(11, 6 - _hip, 43), joint],
		[3.65, 2.47, 2.08, 1.93, 1.73],
		coat,
		8
	)
	tube(
		_tip,
		[
			Vector3(0, 0, -0.91),
			Vector3(-1.5, -0.9, end * 0.22),
			Vector3(-11, -1.65, end * 0.56),
			Vector3(-17, -1.44, end * 0.82),
			Vector3(-16, 0, end)
		],
		[1.82, 1.54, 1.07, 0.66, 0.15],
		coat,
		8
	)


func animate(time: float, phase: float, motion: float, alert: float, flight: float) -> void:
	super(time, phase, motion, alert, flight)
	var idle := (1.0 - motion) * (1.0 - alert)
	# Compensate for the reach of the foreclaws at toe-off.
	for i in [0, 2]:
		_legs[i].position.y += 2.94 * maxf(0.0, -sin(_legs[i].rotation.x))
	if _wader:
		# Lower the long whiskers towards the water. Pause, then sweep across
		# the surface and bring the nearer forepaw up to the nose.
		var search := 0.5 + 0.5 * sin(time * 2.58)
		var dip := appetite * smoothstep(0.1, 0.97, search) * idle
		_face.rotation.x -= 0.373 * dip
		_face.rotation.y += sin(time * 4.96) * dip * 0.28
		_tail.rotation.x -= 0.12 * motion
		for i in 2:
			var side := 1.0 if i == 0 else -1.0
			_fans[i].rotation.y = side * (0.19 * sin(time * 17.0) * idle + 0.5 * motion)
			_fans[i].rotation.z = -side * (0.355 * dip + 0.036 * sin(11 * time))
			var paw := _legs[i * 2]
			var scoop := appetite * pow(maxf(0, sin(time * 2.58 + i * PI + 0.8)), 5) * idle
			paw.position.y += scoop * 10
			paw.rotation.x += scoop * 0.42
			var heel := _legs[i * 2 + 1]
			heel.position.y += 6.9 * absf(sin(heel.rotation.x))
	else:
		var listen := idle * pow(maxf(0, sin(time * 1.93)), 4)
		_face.rotation.x += listen * 0.27
		_face.rotation.z = listen * 0.16 * sin(time * 1.28)
		_tail.rotation.x -= 0.165 * motion
		_tip.rotation.x = (0.07 * cos(phase) - 0.04) * motion - 0.11 * listen

extends "res://fauna/small.gd"
const Sizes := preload("res://fauna/mammals_scale.gd")
## Species coats are built on a continuous spine. Geometry is in hundredths
## of adult head-body length, on the articulated small-mammal skeleton.
enum { SQUIRREL, GLIDER, SHREW, HERO, CLIMBER, HOPPER, MOUSE, DORMOUSE, BRUSH, RAT, TARGET }
# Dorsum, flank, underside, pinna height, exposed tail / head-body, cadence.
const PELT := {
	"protoxerus_stangeri": [SQUIRREL, "46383e", "875938", "ffd6a1", 5.2, 1.13, .81],
	"heliosciurus_rufobrachium": [SQUIRREL, "4f4144", "87614b", "ffcf9b", 4.7, 1.14, 1.11],
	"anomalurus_derbianus": [GLIDER, "563938", "86625c", "f3d6b7", 5.7, .875, .867],
	"crocidura_congobelgica": [SHREW, "272132", "533839", "986b5e", 2.7, .59, .872],
	"crocidura_denti": [SHREW, "493038", "905847", "c7a080", 3.7, .67, 1.19],
	"crocidura_hildegardeae": [SHREW, "67443a", "986141", "e7aa6c", 2.9, .623, 1.08],
	"crocidura_latona": [SHREW, "3e2d36", "75584c", "d2a37f", 3.2, .52, 1.31],
	"scutisorex_somereni": [HERO, "4d363d", "7c5745", "cca375", 2.3, .49, .62],
	"dendromus_mystacalis": [CLIMBER, "893427", "c16936", "ffe6b4", 7.8, 1.36, 1.28],
	"deomys_ferrugineus": [HOPPER, "872c23", "c15928", "ffdda7", 9.1, 1.31, .932],
	"funisciurus_anerythrus": [SQUIRREL, "6f422c", "a97746", "ffe3a6", 5.1, .971, 1.16],
	"grammomys_kuru": [CLIMBER, "836044", "bd8555", "f7e2bf", 9.7, 1.543, 1.02],
	"graphiurus_lorraineus": [DORMOUSE, "62515b", "89737a", "efd6b7", 7.4, .825, .87],
	"hylomyscus_aeta": [CLIMBER, "533b3f", "95634a", "efd4a6", 10.44, 1.37, .921],
	"hylomyscus_parvus": [CLIMBER, "8c654f", "ba8654", "ffdfaa", 8.86, 1.43, 1.216],
	"hylomyscus_stella": [CLIMBER, "825943", "b47448", "fff4df", 8.04, 1.47, 1.097],
	"lophuromys_dudui": [BRUSH, "352635", "5a3830", "a3694c", 5.36, .593, .931],
	"lophuromys_luteogaster": [BRUSH, "5a3634", "9b5529", "ffc350", 6.79, .748, 1.074],
	"malacomys_longipes": [HOPPER, "483743", "82524a", "f1c8af", 11.52, 1.24, .794],
	"mus_minutoides": [MOUSE, "9d512e", "e69340", "ffedca", 7.31, .885, 1.46],
	"oenomys_hypoxanthus": [CLIMBER, "513633", "98634c", "ffe7c8", 6.91, 1.157, .85],
	"praomys_misonnei": [MOUSE, "755243", "aa7964", "ebd3b0", 8.67, 1.118, 1.055],
	"praomys_verschureni": [MOUSE, "473644", "796069", "ebd1b7", 7.883, 1.342, 1.128],
	"rattus_rattus": [RAT, "282335", "514246", "c79b84", 7.147, 1.159, .754],
	"stochomys_longicaudatus": [TARGET, "54323b", "995631", "ebac67", 6.171, 1.403, .826]
}
var _id: String
var _shape: int
var _span: float
var _height: float
var _tail_ratio: float
var _rate: float
var _bristles: Array[MeshInstance3D] = []
var _nose_tip: MeshInstance3D
var _nut: MeshInstance3D
var _sail: Array[MeshInstance3D] = []
var _tufted: bool
var _sun: bool
var _rope: bool
var _rust: bool


func build(id: String):
	_id = id
	var info: Array = PELT[id]
	var m: Vector3 = Sizes.DIM[id]
	_unit = m.z * .00001
	_shape = info[0]
	_back = Color(info[1])
	_flank = Color(info[2])
	_bib = Color(info[3])
	_height = info[4]
	_tail_ratio = info[5]
	_rate = info[6]
	_sun = id == "heliosciurus_rufobrachium"
	_rope = id == "funisciurus_anerythrus"
	_rust = id == "oenomys_hypoxanthus"
	_shrew = _shape in [SHREW, HERO]
	_rat = _shape in [RAT, BRUSH, TARGET]
	_squirrel = _shape == SQUIRREL
	_mouse = not (_shrew or _rat or _squirrel)
	_tufted = _shape in [SQUIRREL, DORMOUSE, GLIDER]
	_span = m.y * 100. / m.z
	_shoulder = m.x * 100. / m.z - _span * .897
	_hip = _shoulder + (4.13 if _shape == HOPPER else -2.4 if _squirrel else .268)
	_body = part(self, Vector3.ZERO)
	_body.scale = Vector3.ONE * _unit
	_fleece()
	_face = part(_body, Vector3(0, _shoulder + (4. if _squirrel else 1.2), -16.))
	_head()
	_features()
	_tail = part(_body, Vector3(0, _hip + 1., 43.))
	if _squirrel:
		_brush()
		_tail.scale.x = 1.27 if not _rope else .851
		_tail.scale.y = 1.173 if id == "protoxerus_stangeri" else .893
	elif _tufted:
		_plume()
	else:
		_whip()
	for side: float in [-1., 1.]:
		for rear in [false, true]:
			_limb(side, rear)
	if _shape == GLIDER:
		_membranes()
	_proportions()
	var head_factor := (
		.9
		if _shape == CLIMBER and _id == "hylomyscus_parvus"
		else 1.08 if _shape == DORMOUSE else 1.
	)
	_face.scale.x *= head_factor
	_face.scale.y *= head_factor
	for ear in _ears:
		ear.scale *= _height / (2.9 if _shrew else 7.9 if _mouse else 5.9 if _rat else 4.5)
	if _shape == HOPPER:
		for j in [1, 3]:
			_paws[j].scale.z *= 1.38


func _fleece():
	if not _draft.has(_body):
		return
	var skin: Piece = _draft[_body]
	var spine := [-25., -19., -11., -2., 7., 17., 26., 35., 43., 48., 50.]
	var shape := [.38, .683, .874, .931, .973, .992, 1., .939, .793, .468, .081]
	var rows := 24
	for j in spine.size():
		var z: float = spine[j]
		var y := lerpf(_shoulder, _hip, smoothstep(-10, 24, z)) + 1.29 * sin(j * .314)
		var w: float = _span * shape[j]
		if _shape == HERO:
			w *= 1.037 + .021 * cos(2.83 * j)
		for i in rows:
			var a := TAU * i / rows
			var v := cos(a)
			var n := Vector3(sin(a), v, 0)
			var point := Vector3(0, y, z) + n * Vector3(w, w * .986, 0)
			if _shape == HERO:
				point.y += maxf(0, v) * 1.58
			if _shape == HOPPER:
				point.y += smoothstep(-3., 31., z) * 2.979
			if _id == "hylomyscus_parvus" or _id == "crocidura_denti":
				point.x *= .937
				point.y -= 1.146 * smoothstep(-1., 18., z)
			if _id == "praomys_verschureni":
				point.y += sin(j * .627) * 1.1
			var coat := _back.lerp(_flank, smoothstep(.036, .63, 1. - v))
			coat = coat.lerp(_bib, smoothstep(.25, .61, -v))
			var flank := mini(i, rows - i)
			if _rope and flank == 5:
				coat = Color("ffecaf")
			if _rope and flank in [3, 6]:
				coat = INK
			if _id == "dendromus_mystacalis" and flank == 0:
				coat = INK
			if _shape == GLIDER and flank < 2:
				coat = Color("3c3039")
			if _shape == HERO and flank < 2:
				coat = _back.lightened(.119)
			skin.vertex(point, n, coat)
		if j:
			skin.stitch(skin.points.size() - 2 * rows, rows)
	for j in range(1, 8):
		for i in range(-5, 6):
			var k := j * rows + posmod(i, rows)
			var root := skin.points[k]
			var n := skin.normals[k]
			var tangent := n.cross(Vector3.BACK)
			var rnd := sin(i * 32.34 + j * 22.43)
			var extra := .384 + .354 * rnd
			if _shape == TARGET:
				extra = 2.83 + .957 * rnd
			if _shape == BRUSH:
				extra = 1.773 + .87 * rnd
			if _shape == HERO:
				extra = .936
			if juvenile:
				extra *= .396
			var fur := skin.pigment[k].lightened(.091 + .06 * rnd)
			var b := root + n * (extra * .57) + Vector3.BACK * 2.8
			var tip := skin.points[k + rows] + n * extra
			if _shape == TARGET:
				tip += Vector3.BACK * (6.3 + rnd)
				fur = INK if (i + j) % 3 else _bib
			tri(_body, root - tangent * .393, b + tangent * .46, tip, fur)
			if _shape == TARGET:
				tube(_body, [root, b, tip], [.168, .112, .01], fur, 4)


func _head():
	if not _shrew:
		super._head()
		return
	# The last part of the snout is its own joint, pivoting ahead of the
	# whisker pads. The hero shrew has a particularly massive skull.
	var crown := 13.7 if _shape == HERO else 10.96 if _id == "crocidura_denti" else 12.04
	var width := 8.6 if _shape == HERO else 7.45
	var tip := Vector3(0, -12.1, -27.8)
	tube(
		_face,
		[
			Vector3.BACK * 7.,
			Vector3(0, .91, -3.),
			Vector3(0, -.56, -11.),
			Vector3(0, -3.14, -18.),
			Vector3(0, -8.397, -23.3),
			tip
		],
		[
			Vector2(width, width),
			Vector2(crown, crown),
			Vector2(width + 2., 10.31),
			Vector2(width, 6.71),
			Vector2(4.77, 4.36),
			2.779
		],
		_flank,
		13
	)
	ell(_face, Vector3(0, 3.74, -5.), Vector3(crown * .93, 8.35, 10.9), _back, Vector3(-.226, 0, 0))
	tube(
		_face,
		[Vector3(0, -6., -2.), Vector3(0, -8.3, -11.), Vector3(0, -12., -23.)],
		[6.71, 4.29, .91],
		_bib,
		8
	)
	for s: float in [-1., 1.]:
		_eye(s)
		_ear(s)
		if not _draft.has(_face):
			continue
		for j in 6:
			var a := Vector3(s * 3.418, -9. + .52 * j, -23. + j * .37)
			tri(
				_face,
				a,
				a + Vector3.UP * .194,
				a + Vector3(s * (13.1 + .861 * j), 1.463 * j - 3., -7. + j * 2.97),
				_bib
			)
		tube(
			_face,
			[
				Vector3(s * 6.177, 5., -16.),
				Vector3(s * 8.87, 6.84, -10.),
				Vector3(s * 10., 5.84, -5.)
			],
			[.14, .947, .187],
			_flank.lightened(.257),
			5
		)


func _features():
	if _shrew:
		_nose_tip = part(_face, Vector3(0, -12.1, -27.8))
		tube(
			_nose_tip,
			[Vector3.ZERO, Vector3(0, -2.74, -3.32), Vector3(0, -3.6, -5.74)],
			[2.71, 1.87, .94],
			_flank,
			8
		)
		ell(_nose_tip, Vector3(0, -3.6, -5.48), Vector3(1.79, 1.12, 1.53), ROSE, Vector3.ZERO, 7, 5)
	if _squirrel or _shape in [HOPPER, CLIMBER, MOUSE]:
		_nut = part(_face, Vector3(0, -8.4 if _squirrel else -12.1, -28.))
		ell(_nut, Vector3.ZERO, Vector3(3., 3.64, 2.81), Color("bd5e28"), Vector3.ZERO, 9, 6)
		ell(
			_nut, Vector3.UP * 1.26, Vector3(3.047, 2.01, 2.91), Color("ffce75"), Vector3.ZERO, 8, 5
		)
		_nut.visible = false
	for s: float in [-1., 1.]:
		if _shape in [GLIDER, DORMOUSE]:
			tube(
				_face,
				[
					Vector3(s * 9.2, 4., -4.),
					Vector3(s * 10.7, 2.8, -13.),
					Vector3(s * 7.1, 1.6, -20.)
				],
				[1.4, 4.27, .61],
				INK,
				9
			)
		if _rust and s > 0.:
			tube(
				_face,
				[
					Vector3(0, 7., -9),
					Vector3(0, 3., -17.),
					Vector3(0, -4., -24.),
					Vector3(0, -8., -31.)
				],
				[5.19, 6.38, 5.91, 3.14],
				Color("cf5929"),
				10
			)
		if _rope:
			tube(
				_face,
				[Vector3(0, 9, -12), Vector3(s * 6.8, 8., -9.), Vector3(s * 10., 6., -5.)],
				[.6, 1.01, .61],
				_bib,
				6
			)
		var whisker := part(
			_face,
			Vector3(
				s * (3.6 if _shrew else 5.6), -11 if _shrew else -5. if _squirrel else -8.4, -24.1
			)
		)
		_bristles.append(whisker)
		if not _draft.has(whisker):
			continue
		for j in 4:
			var length: float = (
				(27. if _id == "praomys_misonnei" else 19. if _shape == HOPPER else 14.7)
				+ 1.2 * sin(j * 4.35)
			)
			tube(
				whisker,
				[
					Vector3(0, j * .5, j * .63),
					Vector3(s * length * .4, 1.8 + j * 1.4, j * 1.73 - 3),
					Vector3(s * length, j * 3.4 - 2., j * 6.3 - 7.4)
				],
				[.196, .12, .014],
				_bib,
				4
			)
	if _shape == CLIMBER and _id != "grammomys_kuru":
		tube(
			_face,
			[Vector3(0, 11.23, 0), Vector3(0, 12.1, -7), Vector3(0, 6.5, -18)],
			[.73, 1.36, .17],
			INK if _id == "dendromus_mystacalis" else _back.lightened(.229),
			6
		)


func _limb(side: float, rear: bool):
	super._limb(side, rear)
	if _sun or _shape == GLIDER or _shape == RAT:
		for limb in [_legs[-1], _shins[-1]]:
			if _draft.has(limb):
				var data: Piece = _draft[limb]
				data.pigment.fill(Color("ce4921") if _sun else _back)


func _paw(paw: MeshInstance3D, side: float, rear: bool):
	super._paw(paw, side, rear)
	if _shape in [CLIMBER, DORMOUSE, GLIDER, SQUIRREL]:
		var mid := Vector3(side * 2., -1.11, -7.)
		tube(
			paw,
			[
				mid,
				mid + Vector3(1.74 * side, -.48, -2.47),
				mid + Vector3(2.74 * side, -1.73, -1.76)
			],
			[.83, .692, .142],
			_bib,
			5
		)
	if _shape == HOPPER and rear:
		for i in 3:
			tube(
				paw,
				[
					Vector3(0, -1.7, -8),
					Vector3(2. * i - 2., -2.39, -15),
					Vector3(3. * i - 3., -2.61, -22 + abs(i - 1))
				],
				[.86, .684, .113],
				_bib,
				5
			)


func _whip():
	# A light climbing mouse hooks the tip back upward. The ground rats
	# carry their heavier tails in a shallow S along the litter.
	var length := 100. * _tail_ratio
	var curl := _shape == CLIMBER
	var offset := 3.2 if _shrew else 7.41 if curl else 13.14
	var r := 2.113 if _shape in [HERO, BRUSH] else 1.33 if _shrew else 1.67
	var bare := _shape in [RAT, TARGET, HOPPER]
	var color := _back.lerp(Color("b67066"), .39 if bare else .211)
	var split := Vector3(offset, 5.28 - _hip, length * .559)
	_tip = part(_tail, split)
	if not _draft.has(_tip):
		return
	var lumbar := [
		Vector3.ZERO,
		Vector3(0, -2.1, length * .121),
		Vector3(.19 * offset, 16.2 - _hip, length * .241),
		Vector3(offset * .482, 9.41 - _hip, length * .357),
		Vector3(offset * .849, 6.78 - _hip, length * .476),
		split
	]
	tube(_tail, lumbar, [3.91, 1.54 * r, 1.31 * r, 1.16 * r, r * .996, r * .94], color, 9)
	var ends := [
		Vector3(0, 0, -.6),
		Vector3(-offset * .163, -1.268, length * .096),
		Vector3(-offset * .734, -2.16, length * .194),
		Vector3(-offset * 1.166, -1.93, length * .277),
		Vector3(-offset * 1.276, -.29, length * .358),
		Vector3(-offset * 1.13, 6.684 if curl else .36, length * .421),
		Vector3(-offset * .824, 11.527 if curl else 1.791, length * .445)
	]
	tube(
		_tip,
		ends,
		[r * .966, r * .857, r * .68, r * .516, r * .41, r * .31, .096],
		color.lightened(.12),
		8
	)
	if _id in ["hylomyscus_stella", "lophuromys_luteogaster", "stochomys_longicaudatus"]:
		tube(_tip, ends.slice(-3), [r * .416, r * .379, .141], _bib, 7)
	if bare:
		for i in 4:
			for j in 4:
				var a: Vector3 = lumbar[i + 1]
				var b: Vector3 = lumbar[i + 2]
				var w: float = r * (1.55 - .154 * (i + .249 * j))
				tube(_tail, [a.lerp(b, j * .25), a.lerp(b, j * .25 + .038)], [w, w], _back, 7)
	if _shrew:
		for i in 3:
			for j in 3:
				var a: Vector3 = lumbar[i + 1]
				var b: Vector3 = lumbar[i + 2]
				var u := a.lerp(b, .311 * j)
				tri(_tail, u, u + Vector3.UP * 1.71, u + Vector3(1.967, 3.05, 5.67), _bib)


func _plume():
	var split := Vector3(0, 8., 36.)
	_tip = part(_tail, split)
	if not _draft.has(_tip):
		return
	var r := 7.8 if _shape == DORMOUSE else 4.9
	tube(_tail, [Vector3.ZERO, Vector3(0, -1., 18.), split], [4., r * .824, r], _back, 10)
	var end := Vector3(5., 18., 48.)
	tube(
		_tip,
		[Vector3.FORWARD * 3, Vector3(0, 9., 13.), Vector3(2., 18., 33.), end],
		[r, r * 1.164, r * .96, .54],
		_back,
		11
	)
	for i in 11:
		var d := Vector3(cos(i * .571), sin(i * .571), 0.)
		var center := Vector3(0, 9, 13)
		tube(
			_tip,
			[
				d * r * .886,
				center + d * r,
				Vector3(2., 18., 33.) + d * r * .894,
				end + d * r * .702
			],
			[1.5, 2., 1.7, .1],
			_flank if i % 3 else _bib,
			5
		)


func _membranes():
	# Derby's anomalure spreads a separate supported flank membrane on a
	# glide. The spars run back from both forearms towards the outer heels.
	for s: float in [-1., 1.]:
		var sheet := part(_body, Vector3(12.64 * s, _shoulder, -9.))
		_sail.append(sheet)
		if not _draft.has(sheet):
			continue
		for j in 7:
			var u := j / 7.
			var v := (j + 1) / 7.
			var p := Vector3(-3. * s, 0, 39. * u)
			var q := Vector3(-3. * s, 0, 39. * v)
			var a := Vector3(s * (19. + 8. * sin(PI * u)), u * 4. - 4., -9. + 55. * u)
			var b := Vector3(s * (19. + 8. * sin(PI * v)), v * 4. - 4., -9. + 55. * v)
			tri(sheet, p, a, b, _flank if j % 2 else _back.lightened(.13))
			tri(sheet, p, b, q, _flank)
			tube(sheet, [a, b], [1.4, 1.37], _bib, 6)
			tube(sheet, [p, a], [.584, .33], _back, 4)


func _stride(i: int, phase: float, drive: float, bound: float, air: float, scoop: float):
	super._stride(i, phase, drive, bound, air, scoop)
	if _shape != GLIDER or air <= .001:
		return
	var side: float = 1. if i >= 2 else -1.
	var root := _body.transform * _sockets[i] / _unit
	var paw: Vector3 = _paws[i].position / _unit
	var grip := Vector3(side * 32., _shoulder - 5., 37. if i % 2 else -18.)
	paw = paw.lerp(_body.transform * grip / _unit, air)
	var elbow := root.lerp(paw, .524) + Vector3(side * 2., 3., -2.)
	_link(_legs[i], root, elbow)
	_link(_shins[i], elbow, paw)
	_paws[i].position = paw * _unit


func stage_traits(id: String) -> Vector4:
	if juvenile:
		_face.scale *= Vector3(1.123, 1.082, .891)
		_tail.scale.z *= .842
		for ear in _ears:
			ear.scale *= 1.149
	return Sizes.coat(self, id, Appearance.Coat.AGOUTI, .815 if _shrew else 1.)


func animate(time: float, phase: float, motion: float, alert: float, flight: float):
	var t := time * _rate
	super.animate(t, phase, motion, alert, flight)
	var idle := (1. - motion) * (1. - alert)
	if _shape == CLIMBER:
		_tip.rotation.x -= .243 * idle * (.52 + .48 * sin(t * 2.34))
	if _shape == BRUSH:
		_ears[0].rotation.y += .25 * idle * sin(t * 4.87)
	if _shape == HERO:
		_face.rotation.y *= .611
		_ears[1].rotation.z = .267 * sin(t * 5.358)
	if _shape == HOPPER:
		# Stretch the rear stroke and let the heel lead at push-off.
		for i in [1, 3]:
			_paws[i].scale.z *= 1.178

	var probe := appetite * idle
	if _nose_tip:
		_nose_tip.rotation = Vector3(.073 * sin(21. * t), .198 * sin(12.7 * t), 0.)
		_face.rotation.y += .214 * probe * sin(t * 4.19)
	if _nut:
		_nut.visible = probe > .46 and sin(t * 3.53) > .022
		_nut.rotation.x = sin(t * 17.37) * .386
		_face.rotation.x += .113 * probe * sin(t * 3.53)
	if _shape == DORMOUSE:
		_tail.rotation.x -= .261 + .21 * sin(time * 1.15)
	if _shape == HOPPER:
		_face.rotation.z = .131 * sin(4. * time) * idle
	if _squirrel:
		_tip.rotation.x += .197 * sin(t * 2.82) * idle
	var spread := smoothstep(.012, .183, jump_phase) * (1. - smoothstep(.816, 1., jump_phase))
	if _shape == GLIDER:
		_tail.rotation.x = -.157 * spread
		for wing in _sail:
			wing.scale.x = .095 + .905 * spread
			wing.rotation.z = .057 * sin(phase) * spread
	for j in 2:
		_bristles[j].rotation.y = (
			(1. if j else -1.) * (.144 * sin(16.3 * t + j * .972) * idle - .21 * motion)
		)

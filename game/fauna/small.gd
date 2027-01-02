extends "res://fauna/figure.gd"
## The sculpting unit is one hundredth of the resting nose-to-rump length.
## Scale the complete rig once so the joints, markings and gait scale together.
const LENGTH := {
	"crocidura_olivieri": 0.10811,
	"cricetomys_emini": 0.335,
	"praomys_jacksoni": 0.105,
	"paraxerus_boehmi": 0.12562
}
const INK := Color("1b162b")
const GLINT := Color("fff9d9")
const ROSE := Color("ca786b")

var _unit: float
var _shrew: bool
var _rat: bool
var _squirrel: bool
var _mouse: bool
var _wader: bool
var _shins: Array[MeshInstance3D]
var _paws: Array[MeshInstance3D]
var _sockets: Array[Vector3]
var _back: Color
var _flank: Color
var _bib: Color
var _shoulder: float
var _hip: float
var _body: MeshInstance3D
var _face: MeshInstance3D
var _ears: Array[MeshInstance3D]
var _legs: Array[MeshInstance3D]
var _tail: MeshInstance3D
var _tip: MeshInstance3D


func build(id: String) -> void:
	_unit = LENGTH[id] * 0.01
	_shrew = id == "crocidura_olivieri"
	_rat = id == "cricetomys_emini"
	_squirrel = id == "paraxerus_boehmi"
	_mouse = id == "praomys_jacksoni"
	if _shrew:
		_back = Color("493744")
		_flank = Color("765458")
		_bib = Color("ac816e")
		_shoulder = 22
		_hip = 21
	elif _rat:
		_back = Color("5c382e")
		_flank = Color("995937")
		_bib = Color("f6dfb1")
		_shoulder = 24
		_hip = 26
	elif _squirrel:
		_back = Color("884327")
		_flank = Color("ce7234")
		_bib = Color("ffe3a1")
		_shoulder = 30
		_hip = 26
	else:
		_back = Color("67504d")
		_flank = Color("9e7b66")
		_bib = Color("dec7ad")
		_shoulder = 26
		_hip = 26
	_body = part(self, Vector3.ZERO)
	_body.scale = Vector3.ONE * _unit
	_torso()
	_face = part(_body, Vector3(0, _shoulder + (6 if _squirrel else 1), -16))
	_head()
	_tail = part(_body, Vector3(0, _hip + 1, 43))
	if _squirrel:
		_brush()
	else:
		_whip()
	for side in [-1.0, 1.0]:
		_limb(side, false)
		_limb(side, true)
	_proportions()


func _torso() -> void:
	if not _draft.has(_body):
		return
	# Sloping shoulders, deep chest, slight waist, and a full rounded rump.
	var front := 15.2 if _shrew else (12.0 if _squirrel else 13.0)
	var rump := 14.0 if _shrew else (15.5 if _squirrel else 17.0)
	var z := [-27, -20, -10, 2, 15, 26, 36, 45, 50]
	var width := [
		4.0, front * 0.78, front, front * 1.03, rump * 0.94, rump, rump * 0.94, rump * 0.67, 1.0
	]
	var points := []
	var shell := []
	var belly := []
	var mantle := []
	var crown := []
	for i in z.size():
		var w: float = width[i]
		var y := lerpf(_shoulder, _hip, smoothstep(-8, 25, z[i])) + sin(i * PI / 8) * 1.9
		var p := Vector3(0, y, z[i])
		points.append(p)
		shell.append(Vector2(w, w * 1.13))
		belly.append(p - Vector3.UP * w * 0.55)
		mantle.append(p + Vector3.UP * w * 0.36)
		crown.append(Vector2(w * 0.88, w * 0.86))
	tube(_body, points, shell, _flank, 14)
	tube(_body, mantle, crown, _back, 14)
	var lining := []
	for w in width:
		lining.append(Vector2(w * 0.94, w * 0.68))
	tube(_body, belly, lining, _bib, 12)
	for side in [-1.0, 1.0]:
		var stripe := []
		var flash := []
		var hem := []
		for i in range(1, 8):
			var w: float = width[i]
			stripe.append(points[i] + Vector3(side * 0.71, 0.91, 0) * w)
			flash.append(points[i] + Vector3(side * 0.84, 0.69, 0) * w)
			hem.append(points[i] + Vector3(side * 0.93, 0.46, 0) * w)
		if _squirrel:
			tube(_body, stripe, [0.1, 1.5, 2.1, 2.3, 2.1, 1.6, 0.1], INK)
			tube(_body, flash, [0.1, 1.4, 1.9, 2.1, 1.9, 1.5, 0.1], Color("ffe69c"))
			tube(_body, hem, [0.1, 1.5, 1.7, 2.0, 1.6, 1.1, 0.1], Color("412636"))
		else:
			# Short flicks follow the lay of the coat.
			for i in [1, 2, 3, 4]:
				var p: Vector3 = flash[i]
				var q: Vector3 = hem[i]
				tri(_body, p, p + Vector3(side, -1.2, 0), flash[i + 1], _flank.lightened(0.15))
				tri(_body, q, q + Vector3(0.6 * side, -1.2, 2), hem[i + 1], _back)


func _head() -> void:
	for side in [-1., 1.]:
		_ear(side)
	if not _draft.has(_face):
		return
	# The shrew's long flexible snout hangs close to the litter. The other
	# three have a short bridge with a contrasting lip and whisker pads.
	var nose_y := -15.0 if _shrew else (-4.0 if _squirrel else -8.0)
	var brow := 8.3 if _shrew else (10.0 if _rat else 11.0)
	var path := [
		Vector3(0, 0, 7),
		Vector3(0, 1, -4),
		Vector3(0, 1, -11),
		Vector3(0, nose_y * 0.25, -18),
		Vector3(0, nose_y * 0.74, -26),
		Vector3(0, nose_y, -32)
	]
	var sizes := [
		Vector2(7, 7),
		Vector2(12.2, 12.7),
		Vector2(brow + 1, brow + 1),
		Vector2(brow * 0.81, brow * 0.78),
		Vector2(3.4, 3.7) if _shrew else Vector2(6.6, 5.7),
		Vector2(1.2, 1.2) if _shrew else Vector2(2.9, 2.7)
	]
	tube(_face, path, sizes, _flank, 12)
	ell(_face, Vector3(0, 3.7, -5), Vector3(10.1, 8.35, 11), _back, Vector3(-0.22, 0, 0))
	var lip := Vector3(0, nose_y - 1.0, -23.5)
	if not _shrew:
		ell(_face, lip, Vector3(6.3, 4.55, 8.3), _bib)
		ell(_face, Vector3(0, -5.85, -14), Vector3(8.95, 5.9, 14.5), _bib, Vector3(-0.22, 0, 0))
	var nose := Vector3(0, nose_y, -32.2)
	ell(
		_face,
		nose,
		Vector3(2.1, 1.55, 1.9) if _shrew else Vector3(2.7, 2, 1.8),
		INK if _squirrel else ROSE
	)
	for side in [-1.0, 1.0]:
		ell(
			_face,
			nose + Vector3(side * 1.1, 0, -1.42),
			Vector3(0.56, 0.37, 0.39),
			INK,
			Vector3.ZERO,
			6,
			4
		)
		if not _shrew:
			# A cleft lip turns under each whisker pad.
			tube(
				_face,
				[nose + Vector3(0., -1.2, -.62), nose + Vector3(0., -3., .92),
				 nose + Vector3(2.8 * side, -3.18, 1.98),
				 nose + Vector3(5.83 * side, -2.06, 5.17)],
				[.09, .24, .27, .061], INK, 5
			)
			for i in 4:
				var p := Vector3(side * (3.71 + i * .788), -1.19 + .542 * (i % 2), 2. + 1.39 * i)
				fleck(_face, nose + p, Vector3(side, .05, -.54), Vector2(.223, .175), INK)
		if _rat:
			ell(_face, Vector3(side * 7.1, -3.4, -9), Vector3(6.4, 7.5, 10), _flank)
			ell(_face, Vector3(side * 7, -6.1, -10), Vector3(5.9, 5.7, 10), _bib)
		_eye(side)
		for j in 3:
			var base := Vector3(side * (3 if _shrew else 5.2), nose_y + 0.7, -26 + j)
			var mid := base + Vector3(side * 6, 1.6 + j * 1.1, -3 + j * 2)
			var end := base + Vector3(side * (13 + j * 1.7), -2 + j * 3.3, -6 + j * 6)
			tube(_face, [base, mid, end], [0.23, 0.17, 0.02], _bib, 4)


func _eye(side: float) -> void:
	var size := 1.52 if _shrew else (2.75 if _rat else (3.62 if _mouse else 3.3))
	var at := Vector3(side * (8.0 if _shrew else (9.6 if _rat else 10.2)), 2.8, -15.2)
	var gaze := Vector3(side * 0.84, 0.1, -0.52)
	if not _shrew:
		var temple := Vector3(side * 10.1, 2.1, -4)
		tube(
			_face,
			[at - Vector3(3.5 * side, .3, 5.5), at - gaze * 1.29, temple],
			[.076, 1.74, .19], _back
		)
		tube(
			_face,
			[at + Vector3(-2.4 * side, 1.2, -5), at + Vector3(-.39 * side, 3.82, -1.69),
			 at + Vector3(.25 * side, 4.27, 1.95), temple + Vector3.UP * 3.3],
			[0.2, .92, 1.12, 0.3],
			_bib
		)
	sculpt_eye(
		_face, at, size * 1.03, gaze, Color("7a462f"), Vector3(1.05, 1., .098), Vector2(.81, .83)
	)


func _ear(side: float) -> void:
	var h := 2.9 if _shrew else (7.9 if _mouse else (5.9 if _rat else 4.5))
	var ear := part(_face, Vector3(side * 9.0, 6 if _shrew else 8.5, -3))
	_ears.append(ear)
	if not _draft.has(ear):
		return
	var rim := Vector3(side * h * 0.38, h * 0.58, 0)
	var tilt := Vector3(-0.18, -side * 0.67, -side * 0.36)
	ell(ear, rim, Vector3(0.85, 1.0, 0.28) * h, _back, tilt)
	ell(
		ear,
		rim + Vector3(side * 0.115, 0, -0.14) * h,
		Vector3(0.68, 0.84, 0.19) * h,
		ROSE if not _squirrel else Color("eaa363"),
		tilt
	)
	ell(
		ear,
		rim + Vector3(side * 0.14, -0.19, -0.245) * h,
		Vector3(0.42, 0.54, 0.12) * h,
		Color("773e42"),
		tilt,
		8,
		5
	)


func _limb(side: float, rear: bool) -> void:
	var h := _hip if rear else _shoulder
	_sockets.append(Vector3(side * (10.3 if rear else 9.0), h, 30 if rear else -10))
	# These pieces are siblings. A moving shoulder can flex over a planted
	# wrist without the scale of one link propagating through the skeleton.
	var upper := part(self, Vector3.ZERO)
	var lower := part(self, Vector3.ZERO)
	var paw := part(self, Vector3.ZERO)
	_legs.append(upper)
	_shins.append(lower)
	_paws.append(paw)
	if not _draft.has(paw):
		return
	var mid := Vector3.DOWN * 7
	var end := Vector3.DOWN * 14
	if rear:
		ell(upper, Vector3(0, -4, 1), Vector3(7.3, 10.8, 9.7), _flank, Vector3(0.12, 0, 0))
	tube(upper, [Vector3.ZERO, mid, end], [6.2, 5.6, 4.4], _flank)
	ell(upper, end, Vector3.ONE * 4.4, _flank, Vector3.ZERO, 7, 4)
	tube(lower, [Vector3.ZERO, mid, end], [4.35, 3.0, 1.85], _flank)
	ell(paw, Vector3.ZERO, Vector3(1.95, 1.8, 2.3), _flank, Vector3.ZERO, 7, 4)
	_paw(paw, side, rear)


func _paw(paw: MeshInstance3D, side: float, rear: bool):
	var toes := Vector3(side * 0.8, -1.7, -13 if rear else -9)
	var pad := _flank.lightened(0.15) if _squirrel else _bib.lerp(ROSE, 0.33)
	tube(paw, [Vector3.ZERO, toes * 0.63, toes], [1.9, 2.15, 1.25], pad)
	for i in [-1.0, 0.0, 1.0]:
		var tip := toes + Vector3(i * 2, -0.9, -2.6 + absf(i))
		tube(paw, [toes * 0.7, tip, tip + Vector3.FORWARD], [0.9, 0.62, 0.06], pad, 5)


func _proportions():
	# Keep painted highlights in body lengths on hundredth-scale rigs.
	_material.set_shader_parameter("joint_scale", .0022)
	# Only pivot transforms vary. Every individual shares its species meshes.
	for ear in _ears:
		ear.scale = Vector3(1.0 + 0.055 * traits.x, 1.0 + 0.13 * traits.x, 1.0)
	_face.scale = Vector3.ONE * (1.0 + 0.027 * traits.z)
	_tail.scale.z = 1.0 + 0.064 * traits.y
	_tip.scale.z = 1.0 + 0.047 * traits.y
	for i in 4:
		_stride(i, 0., 0., 0., 0., 0.)


func _whip() -> void:
	var root := Color("624552") if _shrew else Color("814e46")
	var length := 0.62 if _shrew else 1.0
	var radius := 1.7 if _mouse else 2.2
	var joint := Vector3(13 * length, 5.5 - _hip, 61 * length)
	_tip = part(_tail, joint)
	if not _draft.has(_tip):
		return
	tube(
		_tail,
		[
			Vector3.ZERO,
			Vector3(0, -4, 11 * length),
			Vector3(4, 12 - _hip, 24 * length),
			Vector3(11 * length, 6 - _hip, 43 * length),
			joint
		],
		[4.0, radius * 1.32, radius * 1.16, radius, radius * 0.94],
		root,
		8
	)
	tube(
		_tip,
		[
			Vector3(0, 0, -1.2),
			Vector3(-2.8, -1.8, 15 * length),
			Vector3(-11 * length, -3, 36 * length),
			Vector3(-17 * length, -2.5, 53 * length),
			Vector3(-15 * length, 0, 66 * length)
		],
		[radius, radius * 0.83, radius * 0.68, radius * 0.42, 0.24],
		_bib if _rat else root.lightened(0.11),
		8
	)


func _brush() -> void:
	# The squirrel's plume bends twice. Copper-edged guards taper over a dark
	# core and form a broken, pointed outline even in silhouette.
	var joint := Vector3(0, 33, 26)
	_tip = part(_tail, joint)
	if not _draft.has(_tip):
		return
	tube(
		_tail,
		[Vector3.ZERO, Vector3(0, 2, 12), Vector3(0, 14, 23), joint],
		[5, 6, 8, 9.7],
		_back,
		11
	)
	var path := [
		Vector3(0, -5, 0),
		Vector3(0, 6, -0.5),
		Vector3(0, 17, -6),
		Vector3(0, 23, -20),
		Vector3(0, 21, -33),
		Vector3(0, 10, -46),
		Vector3(0, -3, -50)
	]
	tube(_tip, path, [8, 10, 11, 11.5, 10, 7, 0.4], Color("633032"), 12)
	for side in [-1.0, 1.0]:
		for j in range(1, 6):
			var p: Vector3 = path[j]
			var tangent: Vector3 = (path[j + 1] - path[j - 1]).normalized()
			var out := tangent.cross(Vector3.RIGHT)
			var r := 10.0 if j < 5 else 7.0
			for i in [-1.0, 0.0, 1.0]:
				var start: Vector3 = (
					p + (Vector3.RIGHT * side * (0.93 - 0.36 * absf(i)) + out * (i * 0.65)) * r
				)
				var mid: Vector3 = start + tangent * 4.2 + out * i * 2.2
				var end: Vector3 = start + tangent * 13.7 + out * i * 3.5
				tube(
					_tip,
					[start, mid, end],
					[1.9, 2.3, 0.08],
					Color("ef9c46") if i > 0 else (_flank if i < 0 else _back),
					5
				)


func _link(node: MeshInstance3D, a: Vector3, b: Vector3):
	var delta := b - a
	var orient := Basis(Quaternion(Vector3.DOWN, delta.normalized()))
	orient.y *= delta.length() / 14.0
	node.transform = Transform3D(orient.scaled(Vector3.ONE * _unit), a * _unit)


# Solve the paired upper and lower links in the sagittal plane. The elbow
# folds toward the rump and the hind knee toward the chest.
func _stride(i: int, phase: float, drive: float, bound: float, air: float, scoop: float):
	var rear := i % 2 == 1
	var side := -1.0 if i < 2 else 1.0
	var root := _sockets[i]
	var high := _wader and rear
	var sole := 4.1 if high else 3.32
	var toe := 28.5 if high else (16.6 if rear else 12.6)
	var forward := 0.
	var lift := 0.
	var pitch := 0.
	if drive != 0.:
		var offset := 0.5 if rear else 0.0
		if i >= 2:
			offset += lerpf(0.5, 0.062, bound)
		var step := fposmod(phase / TAU + offset, 1.0)
		var stance := lerpf(0.46, 0.26, drive)
		var swing := clampf((step - stance) / (1.0 - stance), 0, 1)
		var sweep := 2.0 * minf(1.0, step / stance) - 1.0 - 2.0 * smoothstep(0, 1, swing)
		var arc := sin(PI * swing)
		var reach := (0.65 + 0.14 * bound) * root.y * drive
		forward = sweep * reach
		lift = arc * (5.2 + 4.4 * bound) * drive
		pitch = -sin(TAU * swing) * drive * (0.26 if rear else 0.36)
	if air > 0:
		# Hind feet finish the push, fold under the belly and come forward.
		# Forepaws gather first and open out in anticipation of landing.
		var extend := smoothstep(0.3, 0.89, jump_phase)
		var gather := sin(PI * jump_phase)
		var stretch := lerpf(25., -5., extend) if rear else lerpf(-4., -22., extend)
		forward = lerpf(forward, stretch + side * 1.2, air)
		lift = lerpf(lift, 0.9 + gather * (5. if rear else 8.), air)
		pitch = lerpf(pitch, (-0.21 if rear else -0.55) * (1. - extend) + 0.15 * extend, air)
	lift += scoop * 11.
	forward -= scoop * 10.
	pitch += scoop * 0.38
	# A rolling paw pivots about its toes at push-off. Keep even the long
	# toes of a water rat above the contact plane.
	var ankle := Vector3(
		root.x + side * 3.,
		sole + lift + maxf(0., -sin(pitch)) * toe,
		root.z + (10. if high else (5. if rear else -2.)) + forward
	)
	var socket := (_body.transform * root) / _unit
	var delta := ankle - socket
	var bend := Vector3(0, delta.z, -delta.y).normalized() * (-1. if rear else 1.)
	var length := root.y * (0.56 if rear else 0.505)
	var fold := sqrt(maxf(2.25, length * length - delta.length_squared() * 0.25))
	var elbow := socket.lerp(ankle, 0.5) + bend * fold
	elbow.y = maxf(elbow.y, 5.6)
	_link(_legs[i], socket, elbow)
	_link(_shins[i], elbow, ankle)
	_paws[i].transform = Transform3D(
		Basis(Vector3.RIGHT, pitch).scaled(Vector3.ONE * _unit), ankle * _unit
	)


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	var jump := maxf(0., jump_phase)
	var air := smoothstep(0., 0.15, jump) * (1.0 - smoothstep(0.84, 1., jump))
	var effort := motion * (1. - compression)
	var idle := (1. - alert) * (1. - motion) * (1. - air) * (1. - compression)
	var rhythm := time * (1. + traits.z * 0.055)
	var breath := sin(rhythm * (6.2 if _shrew else 4.5))
	var sniff := sin(rhythm * (15 if _shrew else 11)) * (0.53 + 0.47 * sin(rhythm * 3.2))
	# Transition from a diagonal trot to staggered pairs as speed rises.
	var bound := smoothstep(0.35, 0.77, motion) if _mouse or _squirrel else 0.
	var pulse := phase - 0.85
	var pitch := -bound * 0.081 * cos(pulse)
	var bounce := effort * (1.2 + 2.6 * bound) * (0.5 - 0.5 * cos(pulse * 2))
	bounce += breath * 0.39 * idle - compression * 2.25 + 5.1 * air
	pitch = pitch * effort * (1. - air) + 0.266 * sin(TAU * jump) * air + 0.026 * alert
	var sway := 0.044 * sin(phase) * effort * (1. - bound) * (1. - air)
	var center := Vector3(0, _shoulder, 10)
	_body.rotation = Vector3(pitch, sway * .68 + .108*steer, sway + .074*steer)
	_body.position = _unit * (center + Vector3.UP * bounce) - _body.basis * center
	var dip := (0.052 if _shrew else 0.15) * appetite * absf(sniff)
	var pitch_head := (
		0.25 * alert
		+ (0.038 * sniff + 0.019 * breath - dip) * idle
		+ 0.035 * traits.z
		- pitch * 0.62
		+ 0.035 * sin(pulse - 0.53) * effort
		+ air * 0.11
	)
	var yaw_head := (sin(rhythm * 2.25) * 0.22 + 0.06 * sniff) * idle - sway * .4 + .166 * steer
	_face.rotation = Vector3(pitch_head, yaw_head, -sway * 0.77)
	for i in 2:
		var twitch := pow(maxf(0., sin(rhythm * 2.17 + 1.86 * i)), 12.)
		var ear := _ears[i]
		var turn := ear.rotation
		turn.x = 0.19 * alert + 0.42 * motion + 0.28 * air - 0.35 * twitch
		turn.y = (1. if i == 0 else -1.) * (0.22 * alert + 0.46 * twitch)
		ear.rotation = turn
	for i in 4:
		var scoop := 0.
		if _wader and i % 2 == 0:
			scoop = appetite * pow(maxf(0, sin(time * 2.58 + i * PI * 0.5 + 0.8)), 5) * idle
		_stride(i, phase, effort, bound, air, scoop)
	var tail_turn := _tail.rotation
	var tip_turn := _tip.rotation
	if _squirrel:
		var flick := pow(maxf(0., sin(2.7 * rhythm)), 8.)
		tail_turn.x = 0.59 * motion + 0.14 * flick - 0.08 * alert + 0.14 * air - pitch * 0.88
		tip_turn.x = (
			motion * (0.38 + 0.19 * sin(pulse - 0.94)) + 0.23 * flick + 0.12 * traits.y + 0.27 * air
		)
		tail_turn.z = sin(2.9 * rhythm) * 0.18
		tip_turn.y = sin(3.6 * rhythm) * .12 - .26 * steer
	else:
		tail_turn.y = sin(rhythm * 1.58) * .067 + cos(pulse) * motion * .135 - .36 * steer
		tip_turn.y = (
			sin(rhythm * 2.23 - 0.84) * 0.14 + sin(pulse) * motion * 0.19 + 0.076 * traits.y
		)
		tail_turn.x = -0.012 - 0.09 * motion - 0.05 * alert - pitch * 1.65 - compression * 0.09
		tip_turn.x = -0.042 * motion * cos(pulse - 1.1) - 0.11 * air
	_tail.rotation = tail_turn
	_tip.rotation = tip_turn

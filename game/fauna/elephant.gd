extends "res://fauna/herbivores.gd"
## Loxodonta cyclotis. Round ears, narrow downward tusks and a long
## prehensile trunk. The supporting legs remain columns even at speed.
const HIDE := Color("635668")
const DUST := Color("976f67")
const FOLD := Color("383147")
const EARTH := Color("a9725e")
const TUSK := Color("f3d49a")
const REACH := .196
var drink_lift := 0.
var _trunk: Array[MeshInstance3D] = []
var _tusks: Array[MeshInstance3D] = []


func build(id: String) -> void:
	_kind = id
	_body = part(self, Vector3.ZERO)
	_barrel(
		HIDE,
		[
			Vector4(-1.427, 1.383, 2.198, .36),
			Vector4(-1.184, .944, 2.418, .589),
			Vector4(-.841, .811, 2.454, .692),
			Vector4(-.322, .72, 2.346, .741),
			Vector4(.247, .68, 2.341, .77),
			Vector4(.804, .75, 2.404, .737),
			Vector4(1.245, .92, 2.337, .598),
			Vector4(1.518, 1.143, 2.143, .441),
			Vector4(1.651, 1.38, 1.938, .197)
		]
	)
	for s in [-1., 1.]:
		for j in 9:
			var z := -1.04 + .087 * j if j < 4 else .174 + .147 * (j - 4)
			var a := .753 + .177 * (j % 3)
			var b := a + .689 + .307 * sin(1.321 * j)
			var skew := .14 * sin(2.651 * j)
			var point := _skin(z + skew * .5, .5 * (a + b), s)
			tube(_body, [_skin(z, a, s), point, _skin(z + skew, b, s)], [.002, .011, .001], FOLD, 4)
			tube(
				_body,
				[point + Vector3.BACK * .021, _skin(z + skew + .029, b, s)],
				[.008, .001],
				DUST,
				4
			)
	_brow()
	_columns()
	_switch(Vector3(0, 1.932, 1.529), 1.38, .062, HIDE)
	_proportions(.33, 0., .252)


func _brow():
	_neck = part(_body, Vector3(0, 1.785, -1.091))
	ell(_neck, Vector3(0, .036, -.077), Vector3(.543, .49, .52), FOLD)
	_face = part(_neck, Vector3(0, .119, -.361))
	ell(
		_face, Vector3(0, .017, -.108), Vector3(.522, .592, .514), HIDE, Vector3(-.34, 0, 0), 15, 10
	)
	ell(_face, Vector3(0, .24, -.293), Vector3(.431, .361, .39), HIDE, Vector3.ZERO, 13, 9)
	ell(_face, Vector3(0, -.248, -.341), Vector3(.342, .337, .246), DUST)
	# The folds above the trunk are arcs on the forehead ellipsoid.
	for row in 3:
		var fold := []
		for i in range(-4, 5):
			var x := i * (.063 + row * .009)
			var y := .171 + .069 * row + .031 * cos(i * .94 + row * .6)
			var z := -.296 - .39 * sqrt(1. - x * x / .186 - (y - .24) * (y - .24) / .13)
			fold.append(Vector3(x, y, z))
		tube(_face, fold, [.001, .006, .008, .007, .009, .007, .006, .004, .001], HIDE.lerp(FOLD, .52), 5)
	for s in [-1., 1.]:
		_ear_fan(s)
		ell(_face, Vector3(.343 * s, -.202, -.355), Vector3(.153, .265, .179), HIDE)
		_eye(s, Vector3(.392 * s, .042, -.458), .044)
		tube(
			_face,
			[
				Vector3(s * .479, .092, -.267),
				Vector3(s * .385, .127, -.471),
				Vector3(s * .251, .172, -.61)
			],
			[.024, .051, .006],
			DUST,
			8
		)
		tube(
			_face,
			[
				Vector3(s * .487, .012, -.268),
				Vector3(s * .419, -.038, -.416),
				Vector3(s * .272, -.045, -.537)
			],
			[.003, .018, .006],
			FOLD
		)
		for i in 3:
			var rise := .049 - .027 * i
			tube(
				_face,
				[Vector3(s * .424, rise, -.416), Vector3(s * .454, rise - .014, -.375),
				 Vector3(s * .468, rise + .018 * (1 - i), -.326)],
				[.002, .007, .001], FOLD, 5
			)
		var tusk := part(_face, Vector3(s * .335, -.298, -.413))
		_tusks.append(tusk)
		tusk.scale.y = 1. + .154 * traits.y
		tusk.rotation.x = -.053 * traits.z
		if juvenile:
			tusk.scale *= Vector3(.55, .203, .238)
		tube(
			tusk,
			[
				Vector3.ZERO,
				Vector3(s * .03, -.18, -.07),
				Vector3(s * .057, -.49, -.231),
				Vector3(s * .049, -.822, -.448),
				Vector3(s * .019, -1.02, -.617)
			],
			[.111, .084, .063, .037, .003],
			TUSK,
			11
		)
		tube(tusk, [Vector3.UP * .053, Vector3(s * .031, -.152, -.054)], [.145, .096], DUST, 10)
	_proboscis()


# A shallow cupped disc. Veins radiate from the attachment to the ear rim.
func _ear_fan(s: float):
	var fan := part(_face, Vector3(s * .356, .13, -.062))
	_ears.append(fan)
	var root := Vector3.ZERO
	var center := Vector3(.354 * s, -.18, .008)
	var edges: Array[Vector3] = []
	for i in 21:
		var a := TAU * i / 21.
		var x := (.371 + .491 * sin(a)) * (.92 + .194 * cos(a))
		edges.append(
			Vector3(x * s, -.169 + .641 * cos(a), .144 + .067 * sin(a) + .057 * sin(4. * a))
		)
	for j in edges.size():
		var a := edges[j]
		var b := edges[(j + 1) % edges.size()]
		var u := a.lerp(center, .076)
		var v := b.lerp(center, .076)
		tri(fan, center, u, v, Color("83626a") if j % 3 else Color("785d6d"))
		tri(fan, u, v, a, FOLD)
		tri(fan, a, v, b, FOLD)
		if j % 2 == 0 and j < 13:
			tube(
				fan,
				[root, center * .71 + Vector3.FORWARD * .012, u * .914],
				[.014, .008, .001],
				DUST,
				4
			)


func _proboscis():
	var parent := _face
	for i in 9:
		var link := part(parent, Vector3(0, .072, -.581) if i == 0 else Vector3.DOWN * REACH)
		parent = link
		_trunk.append(link)
		var r := .056 + .179 * pow(1. - float(i) / 9., 1.28)
		var end := .056 + .179 * pow(1. - float(i + 1) / 9., 1.28)
		tube(
			link,
			[
				Vector3.UP * .062,
				Vector3.ZERO,
				Vector3.DOWN * REACH * .55,
				Vector3.DOWN * REACH * 1.12
			],
			[r * .97, r, lerpf(r, end, .5), end],
			HIDE,
			12
		)
		for j in 3:
			var at := Vector3.DOWN * REACH * (j + .49) / 3.
			var width := lerpf(r, end, (j + .49) / 3.)
			var band := [
				at + Vector3(-.847, .041, -.576) * width,
				at + Vector3(-.486, -.033, -.892) * width,
				at + Vector3(0, -.071, -1.02) * width,
				at + Vector3(.486, -.031, -.892) * width,
				at + Vector3(.847, .067, -.576) * width
			]
			tube(link, band, [.001, .006, .009, .006, .001], DUST if j == 1 else FOLD, 4)
		if i == 8:
			for s in [-1., 1.]:
				ell(link, Vector3(.026 * s, -.215, .0), Vector3(.018, .012, .023), INK)
				ell(link, Vector3(0, -.222, .051 * s), Vector3(.024, .051, .019), DUST)


func _columns():
	_foot = .127
	for i in 4:
		var fore := i < 2
		var s := 1. if i % 2 else -1.
		var socket := Vector3(s * (.409 if fore else .443), 1.60, -.912 if fore else 1.042)
		_sockets.append(socket)
		var thigh := part(self, socket)
		_upper.append(thigh)
		var shin := part(thigh, Vector3.DOWN * .75)
		_lower.append(shin)
		var sole := part(shin, Vector3.DOWN * .75)
		_hooves.append(sole)
		tube(
			thigh,
			[
				Vector3.UP * .479,
				Vector3.UP * .19,
				Vector3.DOWN * .279,
				Vector3.DOWN * .661,
				Vector3.DOWN * .842
			],
			[.168, .342, .314, .233, .202],
			HIDE,
			12
		)
		ell(thigh, Vector3.DOWN * .65, Vector3(.224, .219, .249), HIDE)
		tube(
			shin,
			[Vector3.UP * .071, Vector3.DOWN * .198, Vector3.DOWN * .443, Vector3.DOWN * .733],
			[.219, .203, .186, .211],
			HIDE,
			12
		)
		for j in 3:
			var pos := Vector3.DOWN * (.126 + .037 * j)
			tube(
				shin,
				[
					pos + Vector3(-.183, 0., -.098),
					pos + Vector3(-.091, .014, -.198),
					pos + Vector3(.06, .018, -.208),
					pos + Vector3(.192, .0, -.088)
				],
				[.004, .011, .007, .001],
				FOLD if j % 2 else DUST,
				5
			)
		tube(
			sole,
			[Vector3.UP * .163, Vector3.UP * .071, Vector3.DOWN * .087, Vector3.DOWN * _foot],
			[.191, .207, .242, .23],
			DUST,
			13
		)
		var toes := 5 if fore else 4
		for j in toes:
			var a := (float(j) - (toes - 1) * .5) * .61
			ell(
				sole,
				Vector3(.208 * sin(a), -.076, -.214 * cos(a)),
				Vector3(.059, .048, .039),
				Color("b8977d"),
				Vector3(0, -a, 0),
				7,
				4
			)


func _walk_columns(time: float, phase: float, motion: float):
	var stride := smoothstep(.0, .32, motion)
	var sway := lerpf(.025 * sin(time * 1.07), .074 * sin(phase - .279), stride)
	var bob := lerpf(.009 * sin(time * 1.56), -.036 - .031 * cos(phase * 2.), stride)
	var pivot := Vector3.UP * 1.6
	var turn := Basis.from_euler(
		Vector3(.014 * stride * sin(phase * 2.), .027 * stride * sin(phase), -.32 * sway)
	)
	_body.transform = Transform3D(turn, pivot - turn * pivot + Vector3(sway, bob, 0))
	for i in 4:
		var fore := i < 2
		var u := fposmod(phase / TAU + (.237 if not fore else 0.) + .5 * (i % 2), 1.)
		var contact := .619 - .132 * motion
		var swing := clampf((u - contact) / (1. - contact), 0., 1.)
		var sweep := 1. - 2. * u / contact if u < contact else -cos(swing * PI)
		var reach := lerpf(.127 if i % 2 else -.127, sweep * _distance * contact * .472, stride)
		var lift := sin(swing * PI) * stride * (.132 + .109 * motion)
		var hip := _body.transform * _sockets[i] - Vector3.BACK * reach * (.24 if fore else .2)
		var foot := Vector3(hip.x, _foot + lift, _sockets[i].z - reach)
		var delta := foot - hip
		var bend := acos(clampf(delta.length() / 1.50, 0., 1.)) * (-1. if fore else 1.)
		var angle := atan2(-delta.z, -delta.y) + bend
		_upper[i].position = hip
		_upper[i].rotation.x = angle
		_lower[i].rotation.x = -2. * bend
		_hooves[i].rotation.x = 2. * bend - angle - .231 * lift


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	_walk_columns(time, phase, motion)
	var t := time * (.88 + .073 * traits.z)
	var feed := appetite * (1. - alert) * (1. - smoothstep(0., .41, motion))
	var gather := maxf(drink_lift, feed * smoothstep(.08, .97, sin(t)))
	var sway := sin(phase - .94) * motion
	_neck.rotation = Vector3(.033 * cos(phase * 2. - .74) * motion + .071 * alert, .055 * sway, 0.)
	_neck.rotation.x -= .27 * drinking
	_face.rotation = Vector3(0., (.048 + .128 * alert) * sin(t * 1.72), .026 * cos(t * 1.22))
	for i in 2:
		var s := 1. if i else -1.
		var spread := .36 * pow(.5 + .5 * sin(2.43 * t - .31 * i), 4.) + .288 * alert
		_ears[i].rotation = Vector3(
			.086 * sway, s * (spread - .81 + .122 * sway), s * (.099 * spread - .047)
		)
	_tail.rotation = Vector3(-.42 - .12 * sway, 0, .32 * cos(t * 2.) + .23 * sin(phase) * motion)
	_tuft.rotation.z = .41 * sin(t * 3. - 1.12)
	_tuft.rotation.x = .22 * motion * sin(phase - 1.595)
	# Individual links trail the head. Gather a mouthful by turning the
	# distal half back towards the chin, then unroll to probe the ground.
	for i in 9:
		var u := i / 8.
		var lag := sin(phase - 2.8 * u) * motion
		var bend := .279 + .189 * motion if i == 0 else -.064 + .075 * u + .061 * lag
		bend += alert * .121 * (1. - u) + .054 * sin(2.71 * t - 3.1 * u) * u
		bend -= gather * .665 * smoothstep(.08, .54, u)
		bend = lerpf(bend, .41 if i == 0 else .009 * sin(PI * u), drinking)
		_trunk[i].rotation = Vector3(
			bend, .071 * sin(t - u), .043 * sin(t * 1.33 - 1.56 * u) + .03 * lag
		)
	# Compensate for the actual incline under the feet as the last
	# trunk segment meets the surface. Keep the chain at full length.
	if drinking > .68:
		var tip := _trunk[-1].to_global(Vector3.DOWN * REACH)
		var reach := tip - _neck.global_position
		var arm := Vector2(reach.x, reach.z).length()
		var correction := clampf(-tip.y / maxf(.5, arm), -.28, .28)
		_neck.rotation.x += correction * smoothstep(.68, 1., drinking)

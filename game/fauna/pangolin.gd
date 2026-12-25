extends "res://fauna/herbivores.gd"
## Smutsia gigantea. The shell is tiled along the actual curved back and
## articulated tail. A crease and two planes catch different light on each scale.
const LOAM := Color("543638")
const KERATIN := Color("995b41")
const RIDGE := Color("e8ad6a")
const MUD := Color("392a36")
var _links: Array[MeshInstance3D] = []
var _scrape := 0.
var _beat := 0.


func build(id: String) -> void:
	_kind = id
	_body = part(self, Vector3.ZERO)
	_barrel(
		LOAM,
		[
			Vector4(-.226, .182, .299, .075),
			Vector4(-.17, .117, .358, .139),
			Vector4(-.088, .102, .398, .175),
			Vector4(.041, .113, .44, .203),
			Vector4(.136, .124, .442, .197),
			Vector4(.227, .119, .403, .174),
			Vector4(.286, .136, .352, .146),
			Vector4(.334, .155, .295, .113)
		]
	)
	if _draft.has(_body):
		for row in 9:
			var z := -.209 + row * .062
			for i in range(-5, 6):
				var a := (i + .5 * (row % 2)) * .347
				var normal := Vector3(sin(a), cos(a), 0)
				var p := _skin(z, absf(a), signf(a))
				var up := (
					(_skin(z + .029, absf(a), signf(a)) - _skin(z - .029, absf(a), signf(a)))
					. normalized()
				)
				_plate(_body, p, normal, up, .021 + .017 * sin(PI * (row + 1) / 11.), .092, row + i)
	_snout()
	_tail_shell()
	_claws()
	_proportions(.38, .07, .263)
	_tail.scale = Vector3(1., 1., 1. + .065 * traits.y)
	_neck.scale = Vector3(1., 1., 1. + .075 * traits.z)


func _plate(p: MeshInstance3D, at: Vector3, n: Vector3, t: Vector3, w: float, l: float, salt: int):
	var x := n.cross(t).normalized() * w
	var keel := at + t * l * .46 + n * l * .19
	var tip := at + t * l + n * l * .183
	var a := at - x * .61
	var b := at + x * .61
	var c := at - x + t * l * .49 + n * l * .102
	var d := at + x + t * l * .49 + n * l * .102
	var tint := LOAM.lerp(KERATIN, .65 + .33 * cos(salt * 2.59))
	tri(p, a, b, keel, LOAM)
	tri(p, a, keel, c, tint)
	tri(p, b, d, keel, tint.lerp(RIDGE, .22))
	tri(p, c, keel, tip, tint.lerp(MUD, .24))
	tri(p, keel, d, tip, tint)
	tri(p, keel - .088 * x, keel + .06 * x, tip, tint.lerp(RIDGE, .63))
	tri(p, c, c - n * l * .063, tip, MUD)
	tri(p, d, tip, d - n * l * .063, MUD)


func _snout():
	_neck = part(_body, Vector3(0, .249, -.175))
	tube(
		_neck,
		[Vector3.BACK * .038, Vector3.FORWARD * .064, Vector3(0, -.025, -.137)],
		[.105, .102, .066],
		LOAM,
		12
	)
	_face = part(_neck, Vector3(0, -.023, -.126))
	tube(
		_face,
		[
			Vector3.BACK * .05,
			Vector3.ZERO,
			Vector3(0, -.002, -.065),
			Vector3(0, -.031, -.148),
			Vector3(0, -.046, -.201)
		],
		[.049, .077, .06, .034, .017],
		Color("bf7952"),
		12
	)
	for s in [-1., 1.]:
		_eye(s, Vector3(s * .054, .001, -.088), .012)
		ell(_face, Vector3(s * .071, -.004, -.019), Vector3(.006, .014, .009), MUD)
		tube(
			_face,
			[Vector3(.033 * s, -.049, -.144), Vector3(.012 * s, -.053, -.2)],
			[.001, .004],
			INK
		)
	ell(_face, Vector3(0, -.041, -.201), Vector3(.02, .014, .014), INK)
	_jaw = part(_face, Vector3(0, -.04, -.132))
	tube(
		_jaw,
		[Vector3.ZERO, Vector3(0, -.016, -.071), Vector3(0, -.056, -.103)],
		[.007, .005, .002],
		Color("f3917d")
	)
	for i in 5:
		for j in range(-3, 4):
			var a := (j + .5 * (i % 2)) * .416
			var n := Vector3(sin(a), cos(a), 0)
			_plate(
				_neck,
				Vector3(0, -.017 + i * .005, -.124 + i * .031) + n * (.073 + .007 * i),
				n,
				Vector3.BACK,
				.023,
				.051,
				i + j
			)


func _tail_shell():
	var parent := _body
	for j in 7:
		var link := part(parent, Vector3(0, .212, .269) if j == 0 else Vector3.BACK * .104)
		if j == 0:
			_tail = link
		parent = link
		_links.append(link)
		var r := .151 - .0195 * j
		var end := r - .0195
		tube(
			link,
			[Vector3.FORWARD * .024, Vector3.ZERO, Vector3.BACK * .11],
			[Vector2(r, .67 * r), Vector2(r, .67 * r), Vector2(end, .67 * end)],
			LOAM,
			12
		)
		if not _draft.has(link):
			continue
		for row in 2:
			for i in range(-3, 4):
				var a := (i + .5 * (row % 2)) * .54
				var n := Vector3(sin(a), cos(a), 0.)
				var p := (
					Vector3(n.x, n.y * .67, 0.) * (r - row * .00975) + Vector3.BACK * row * .052
				)
				_plate(
					link,
					p,
					n,
					(Vector3.BACK - n * .155).normalized(),
					r * .275,
					.085 - .003 * j,
					i + j + row
				)


func _claws():
	_foot = .021
	_leg = .124
	for i in 4:
		var s := 1. if i % 2 else -1.
		_chain(Vector3(.108 * s, .232, -.133 if i < 2 else .201))
		ell(_upper[i], Vector3.DOWN * .04, Vector3(.067, .096, .064), LOAM)
		tube(
			_lower[i],
			[Vector3.UP * .028, Vector3.DOWN * .023, Vector3.DOWN * .063],
			[.045, .041, .038],
			MUD
		)
		tube(_cannons[i], [Vector3.ZERO, Vector3.DOWN * .076], [.039, .028], LOAM)
		ell(_hooves[i], Vector3.ZERO, Vector3(.036, .021, .038), MUD)
		for toe in 3:
			var x := (toe - 1) * .018
			var l := (.074 if toe == 1 else .067) if i < 2 else .046
			tube(
				_hooves[i],
				[Vector3(x, .006, -.022), Vector3(x, .003, -l * .79), Vector3(x, -.018, -l)],
				[.012, .007, .001],
				BONE
			)


func _place(i: int, hip: Vector3, goal: Vector3, fold: float, flex: float):
	if i < 2:
		var t := _beat + i * PI
		goal.z += .059 * cos(t) * _scrape
		goal.y += .042 * maxf(0., sin(t)) * _scrape
	super._place(i, hip, goal, fold, flex * .34)


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	_beat = time * (6.7 + traits.z * .48)
	_scrape = (
		appetite
		* (1. - alert)
		* (1. - smoothstep(.01, .32, motion))
		* smoothstep(-.3, .5, sin(time * 1.75))
	)
	_stride(time, phase, motion)
	var hide := alert * (1. - motion)
	_neck.rotation = Vector3(
		-.12 - .265 * _scrape - .52 * hide, .14 * sin(time * 2.5) * (1. - hide), 0.
	)
	_face.rotation = Vector3(
		.13 - .05 * _scrape * sin(_beat) + .34 * hide, .18 * sin(_beat * .51) * _scrape, 0.
	)
	_jaw.scale.z = .56 + .44 * cos(_beat * 1.4) * _scrape
	_jaw.rotation.x = 1.28 * (1. - _scrape)
	for i in _links.size():
		var u := i / 6.
		var sweep := .078 * sin(phase - 2.02 * u) * motion + .04 * cos(time * 1.47 - u)
		var tilt := .31 - .062 * motion if i == 0 else -.064 * u
		_links[i].rotation = Vector3(
			tilt, sweep + hide * (.31 + .10 * u), .035 * sin(_beat * .23 - u)
		)

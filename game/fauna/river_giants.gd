extends "res://fauna/figure.gd"
## Ground pivot under the ribs. One continuous hide across each articulated
## piece. The four age/species combinations share their baked meshes.
const Life := preload("res://fauna/life.gd")
const SKIN := preload("res://fauna/river_skin.gdshader")
const INK := Color("20172f")
const IVORY := Color("ffe5b0")
const BERRY := Color("a64554")
const SLATE := Color("655365")
const PLUM := Color("8f626a")
const RUSSET := Color("bc7771")
const JADE := Color("486353")
const MOSS := Color("8c9955")
const PINE := Color("283f42")
const SAND := Color("d1b372")

var _hippo: bool
var _body: MeshInstance3D
var _head: MeshInstance3D
var _jaw: MeshInstance3D
var _ears: Array[MeshInstance3D] = []
var _tail: Array[MeshInstance3D] = []
var _legs: Array[MeshInstance3D] = []
var _phase: float


func setup(hippo: bool, young: bool, seed_id: int):
	_hippo = hippo
	juvenile = young
	var rand := RandomNumberGenerator.new()
	rand.seed = seed_id
	_phase = rand.randf() * TAU
	_key = ("river/hippo" if hippo else "river/nile") + ("/calf" if young else "")
	_meshes = _library.get(_key, [])
	_material = ShaderMaterial.new()
	_material.shader = SKIN
	_material.set_shader_parameter(
		"animal", Vector4(float(hippo), float(young), _phase, rand.randf_range(-1., 1.))
	)
	var build := Life.build_scale(rand.randf())
	_body = part(self, Vector3.ZERO)
	if hippo:
		_hippopotamus()
	else:
		_crocodile()
	if not _draft.is_empty():
		bake()
	_parts.clear()
	set_growth(build * (.54 if juvenile else 1.), 0. if juvenile else 1.)
	pose(0., 0., 0., 0.)


func set_growth(size: float, maturity: float):
	scale = Vector3.ONE * size
	_head.scale = Vector3(1. + .045 * cos(_phase), 1., 1. + .025 * sin(_phase))
	if juvenile:
		_head.scale *= Vector3(1.12, 1.07, 1.04).lerp(Vector3.ONE, maturity)


func waterline() -> float:
	return (1.24 if _hippo else .49) * scale.y


# Each section defines longitudinal position, underside, crown and half
# width. A rounded rectangle section gives the jaws their broad, flat bite.
func _hide(
	part_mesh: MeshInstance3D,
	cuts: Array[Vector4],
	upper: Color,
	lower: Color,
	roundness := 1.,
	steps := 22
):
	if not _draft.has(part_mesh):
		return
	var mesh_data: Piece = _draft[part_mesh]
	for j in cuts.size():
		var prev := cuts[maxi(j - 1, 0)]
		var next := cuts[mini(j + 1, cuts.size() - 1)]
		var row := cuts[j]
		for i in steps:
			var d := Vector2.from_angle(i * TAU / steps)
			var v := d.sign() * Vector2(pow(absf(d.x), roundness), pow(absf(d.y), roundness))
			var h := .5 + .5 * v.y
			var tangent := Vector3(
				v.x * (next.w - prev.w), lerpf(next.y - prev.y, next.z - prev.z, h), next.x - prev.x
			)
			var normal := (
				d.sign() * Vector2(pow(absf(d.x), 2. - roundness), pow(absf(d.y), 2. - roundness))
			)
			var arc := Vector3(-normal.y * row.w, normal.x * (row.z - row.y) * .5, 0)
			var color := upper.lerp(lower, 1. - smoothstep(.16, .58, h))
			mesh_data.vertex(
				Vector3(v.x * row.w, lerpf(row.y, row.z, h), row.x),
				arc.cross(tangent).normalized(),
				color
			)
		if j:
			mesh_data.stitch(mesh_data.points.size() - 2 * steps, steps)
		if j == 0 or j == cuts.size() - 1:
			var start := mesh_data.points.size() - steps
			for k in range(1, steps - 1):
				mesh_data.indices.append_array([start, start + k, start + k + 1])


func _eye(side: float, eye: Vector3, r: float):
	var look := Vector3(.79 * side, .19, -.59) if _hippo else Vector3(.72 * side, .044, -.70)
	var pupil := Vector2(.76, .71) if _hippo else Vector2(.242, .866)
	sculpt_eye(
		_head, eye + look * (r * .39), r * 1.23, look,
		Color("c17a3f") if _hippo else Color("f9be47"), Vector3(1.165, .972, .064), pupil
	)


func _hippopotamus():
	_hide(
		_body,
		[
			Vector4(-1.31, .84, 1.32, .28),
			Vector4(-1.16, .62, 1.445, .5),
			Vector4(-.94, .52, 1.56, .594),
			Vector4(-.78, .46, 1.61, .625),
			Vector4(-.71, .46, 1.596, .616),
			Vector4(-.58, .413, 1.627, .682),
			Vector4(-.3, .35, 1.637, .733),
			Vector4(.04, .324, 1.62, .782),
			Vector4(.38, .35, 1.61, .762),
			Vector4(.7, .404, 1.613, .71),
			Vector4(.98, .472, 1.56, .63),
			Vector4(1.22, .55, 1.46, .51),
			Vector4(1.37, .7, 1.32, .357),
			Vector4(1.45, .85, 1.17, .21),
			Vector4(1.49, .96, 1.076, .069)
		],
		SLATE,
		PLUM,
		.96,
		28
	)
	var stump := part(_body, Vector3(0, 1.29, 1.31))
	_tail.append(stump)
	tube(
		stump,
		[Vector3.ZERO, Vector3(0, -.12, .155), Vector3(0, -.34, .232), Vector3(0, -.455, .255)],
		[.077, .065, .038, .01],
		SLATE
	)
	for i in 7:
		var x := .011 * (i - 3)
		tube(
			stump,
			[
				Vector3(0, -.29, .21),
				Vector3(x, -.44, .251),
				Vector3(x * 1.4, -.512 + .013 * cos(i), .273)
			],
			[.013, .009, .002],
			INK,
			4
		)
	_head = part(_body, Vector3(0, 1.03, -1.013))
	_hide(
		_head,
		[
			Vector4(-1.29, .09, .246, .093),
			Vector4(-1.255, -.01, .31, .279),
			Vector4(-1.19, -.075, .386, .382),
			Vector4(-1.08, -.095, .419, .439),
			Vector4(-.929, -.067, .42, .46),
			Vector4(-.786, -.033, .41, .429),
			Vector4(-.66, .008, .438, .409),
			Vector4(-.518, .012, .559, .426),
			Vector4(-.407, .023, .613, .465),
			Vector4(-.235, -.065, .641, .523),
			Vector4(-.04, -.27, .592, .551),
			Vector4(.135, -.325, .518, .47),
			Vector4(.31, -.268, .439, .334)
		],
		PLUM,
		RUSSET,
		.744,
		26
	)
	_jaw = part(_head, Vector3.ZERO)
	_hide(
		_jaw,
		[
			Vector4(-1.19, -.189, -.088, .12),
			Vector4(-1.12, -.274, -.07, .275),
			Vector4(-.98, -.336, -.052, .341),
			Vector4(-.807, -.378, .013, .391),
			Vector4(-.59, -.373, .058, .417),
			Vector4(-.404, -.366, .102, .456),
			Vector4(-.209, -.382, .131, .524),
			Vector4(-.04, -.37, .165, .536),
			Vector4(.147, -.279, .159, .35)
		],
		RUSSET,
		PLUM,
		.75
	)
	ell(
		_head,
		Vector3(0, .01, -.623),
		Vector3(.305, .075, .55),
		Color("642441"),
		Vector3(-.124, 0, 0),
		16
	)
	ell(_jaw, Vector3(0, .008, -.65), Vector3(.309, .082, .485), BERRY, Vector3(-.104, 0, 0), 18)
	ell(
		_jaw,
		Vector3(0, .063, -.545),
		Vector3(.227, .079, .378),
		Color("eb7476"),
		Vector3(-.125, 0, 0),
		16
	)
	for s: float in [-1., 1.]:
		# Broad nostrils with a raised rim and flecked muzzle.
		var snout := Vector3(.221 * s, .372, -1.106)
		ell(_head, snout, Vector3(.137, .112, .14), RUSSET)
		ell(
			_head,
			snout + Vector3(.018 * s, .073, -.063),
			Vector3(.08, .036, .079),
			INK,
			Vector3(-.71, 0, -.16 * s)
		)
		# Rolled upper lip curves around the muzzle and meets the jaw hinge.
		tube(
			_head,
			[Vector3(.052 * s, -.075, -1.191), Vector3(.216 * s, -.063, -1.183),
			 Vector3(.333 * s, -.044, -1.111), Vector3(.386 * s, -.019, -.944),
			 Vector3(.411 * s, .064, -.758), Vector3(.408 * s, .099, -.597),
			 Vector3(.438 * s, .103, -.399)],
			[.002, .012, .015, .019, .016, .015, .004], INK, 6
		)
		tube(
			_head,
			[snout + Vector3(-.069 * s, .073, -.075), snout + Vector3(-.048 * s, .111, -.03),
			 snout + Vector3(.047 * s, .114, -.005), snout + Vector3(.106 * s, .059, -.049)],
			[.003, .011, .016, .002], RUSSET.lightened(.17), 6
		)
		var ear := part(_head, Vector3(.379 * s, .481, -.023))
		_ears.append(ear)
		ell(
			ear,
			Vector3(.076 * s, .101, 0),
			Vector3(.104, .159, .066),
			SLATE,
			Vector3(0, 0, -.64 * s)
		)
		ell(
			ear,
			Vector3(.088 * s, .121, -.037),
			Vector3(.08, .106, .036),
			RUSSET,
			Vector3(0, 0, -.64 * s)
		)
		var ridge := Vector3(.349 * s, .514, -.392)
		ell(_head, ridge, Vector3(.134, .162, .153), PLUM)
		_eye(s, ridge + Vector3(.078 * s, .032, -.103), .041 if juvenile else .036)
		tube(
			_head,
			[
				ridge + Vector3(.139 * s, .023, .037),
				ridge + Vector3(.128 * s, .079, -.073),
				ridge + Vector3(.082 * s, .093, -.115),
				ridge + Vector3(-.024 * s, .071, -.137)
			],
			[.012, .033, .025, .006],
			RUSSET
		)
		# The prominent curved lower canines fit outside the upper pair.
		if not juvenile:
			tube(
				_jaw,
				[
					Vector3(.229 * s, -.149, -.92),
					Vector3(.298 * s, .049, -1.014),
					Vector3(.317 * s, .174, -1.04),
					Vector3(.285 * s, .266, -1.009)
				],
				[.067, .055, .033, .003],
				IVORY,
				10
			)
			tube(
				_head,
				[
					Vector3(.232 * s, .064, -.868),
					Vector3(.243 * s, -.116, -.934),
					Vector3(.229 * s, -.222, -.932)
				],
				[.052, .038, .003],
				IVORY,
				9
			)
		for i in 2:
			var x := (.056 + .093 * i) * s
			tube(_jaw, [Vector3(x, -.102, -1.), Vector3(x, .045, -1.15)], [.04, .029], IVORY, 8)
		for z: float in [-.672, .834]:
			var leg := part(_body, Vector3(s * .437, .791, z))
			_legs.append(leg)
			tube(
				leg,
				[
					Vector3(0, .413, 0),
					Vector3(0, .147, 0),
					Vector3(0, -.071, 0),
					Vector3(0, -.32, .038),
					Vector3(0, -.465, .048),
					Vector3(0, -.545, .049),
					Vector3(0, -.586, .043),
					Vector3(0, -.664, .01),
					Vector3(0, -.728, -.029),
					Vector3(0, -.771, -.03)
				],
				[.073, .248, .271, .22, .184, .171, .186, .181, .197, Vector2(.184, .207)],
				SLATE,
				16
			)
			for i in 4:
				var a := (i - 1.5) * .568
				var toe := Vector3(.151 * sin(a), -.703, -.022 - .171 * cos(a))
				ell(leg, toe, Vector3(.082, .091, .104), PLUM, Vector3.ZERO, 9, 6)
				ell(
					leg,
					toe + Vector3(.054 * sin(a), -.034, -.082 * cos(a)),
					Vector3(.054, .045, .041),
					Color("aa8980"),
					Vector3(-.3, -a, 0),
					7,
					5
				)


# Swept osteoderms merge into paired rails towards the end of the tail.
func _plate(p: MeshInstance3D, c: Vector3, width: float, height: float, depth: float, color: Color):
	tube(
		p,
		[c, c + Vector3(0, .47 * height, depth * .25), c + Vector3(0, height, .68 * depth)],
		[
			Vector2(width, depth),
			Vector2(width * .63, depth * .71),
			Vector2(width * .13, depth * .28)
		],
		color,
		6
	)


func _crocodile():
	_hide(
		_body,
		[
			Vector4(-.997, .268, .49, .132),
			Vector4(-.868, .217, .539, .194),
			Vector4(-.712, .201, .566, .208),
			Vector4(-.556, .161, .583, .24),
			Vector4(-.327, .126, .609, .289),
			Vector4(.037, .111, .614, .348),
			Vector4(.331, .121, .593, .323),
			Vector4(.57, .141, .538, .271),
			Vector4(.736, .157, .506, .223),
			Vector4(.852, .176, .479, .187)
		],
		JADE,
		SAND,
		.835
	)
	for j in 13:
		var z := -.735 + j * .12
		var height := .592 - .15 * pow(z + .161, 2)
		for row in [-1.5, -.5, .5, 1.5]:
			var outside: bool = absf(row) > 1.
			var color := MOSS if (j + int(outside)) % 4 > 0 else PINE
			_plate(
				_body,
				Vector3(row * .083, height - (.027 if outside else 0.), z),
				.047,
				.093 if outside else .072,
				.084,
				color
			)
	# Each tail section overlaps the next by one scale. The final third
	# flattens into a deep blade which drives the lateral swimming stroke.
	var base := Vector3(0, .334, .743)
	var previous: Node3D = _body
	for i in 6:
		var fin := part(previous, base)
		_tail.append(fin)
		previous = fin
		var t := float(i) / 6.
		var w := lerpf(.215, .016, pow(t, .782))
		var tip := lerpf(.215, .016, pow(t + 1. / 6., .782))
		var h := .17 - .145 * pow(t, 1.62)
		var end := .17 - .145 * pow(t + 1. / 6., 1.62)
		_hide(
			fin,
			[
				Vector4(-.058, -h * .79, h * .76, w * .79),
				Vector4(.018, -h, h, w),
				Vector4(.184, -(h + end) * .496, (h + end) * .496, (w + tip) * .5),
				Vector4(.326, -end, end, tip),
				Vector4(.374, -end * .86, end * .86, tip * .77)
			],
			PINE if i % 2 else JADE,
			MOSS,
			.97,
			12
		)
		for j in 3:
			var q := j * .33
			var x := .573 * lerpf(w, tip, q)
			var c := Vector3(x, .82 * lerpf(h, end, q), j * .112)
			var tone := JADE if i % 2 else MOSS
			if i < 3:
				for s in [-1., 1.]:
					_plate(fin, Vector3(c.x * s, c.y, c.z), .034, .086, .068, tone)
			else:
				_plate(fin, Vector3(0, c.y, c.z), .026, .092 * (1. - q * t), .066, tone)
		base = Vector3(0, 0, .346)
	_head = part(_body, Vector3(0, .393, -.824))
	_hide(
		_head,
		[
			Vector4(-.921, .001, .082, .031),
			Vector4(-.898, -.018, .118, .079),
			Vector4(-.853, -.024, .144, .105),
			Vector4(-.781, .007, .121, .107),
			Vector4(-.701, .021, .112, .096),
			Vector4(-.602, -.004, .109, .113),
			Vector4(-.479, -.022, .125, .122),
			Vector4(-.369, -.003, .154, .149),
			Vector4(-.28, .009, .188, .179),
			Vector4(-.195, .005, .201, .202),
			Vector4(-.072, -.034, .19, .219),
			Vector4(.087, -.104, .152, .2),
			Vector4(.186, -.07, .111, .127)
		],
		JADE,
		MOSS,
		.647
	)
	_jaw = part(_head, Vector3.ZERO)
	_hide(
		_jaw,
		[
			Vector4(-.869, -.072, -.04, .038),
			Vector4(-.825, -.095, -.018, .081),
			Vector4(-.72, -.076, .017, .084),
			Vector4(-.61, -.093, -.007, .092),
			Vector4(-.481, -.111, -.02, .111),
			Vector4(-.341, -.115, -.002, .146),
			Vector4(-.204, -.137, .022, .187),
			Vector4(-.072, -.139, .022, .212),
			Vector4(.049, -.122, .022, .183),
			Vector4(.147, -.084, .013, .098)
		],
		SAND,
		Color("edd2a1"),
		.72,
		16
	)
	ell(_head, Vector3(0, .006, -.431), Vector3(.102, .029, .458), Color("84434c"))
	ell(_jaw, Vector3(0, .002, -.417), Vector3(.108, .029, .393), Color("de8964"))
	for s: float in [-1., 1.]:
		var brow := Vector3(.118 * s, .164, -.194)
		ell(_head, brow, Vector3(.081, .081, .117), MOSS)
		_eye(s, brow + Vector3(.045 * s, .019, -.074), .0266)
		for i in 5:
			var p := brow + Vector3(s * (.063 + .004 * i), .006 - .004 * i, -.066 + .021 * i)
			fleck(_head, p, Vector3(.86 * s, -.13, -.53), Vector2(.007, .004), SAND)
		tube(
			_head,
			[
				brow + Vector3(.041 * s, .02, -.127),
				brow + Vector3(.042 * s, .068, -.075),
				brow + Vector3(.03 * s, .074, .013),
				brow + Vector3(.014 * s, .018, .142)
			],
			[.006, .022, .027, .015],
			JADE
		)
		tube(
			_head,
			[
				Vector3(.039 * s, .132, -.856),
				Vector3(.064 * s, .109, -.637),
				Vector3(.086 * s, .128, -.399),
				brow
			],
			[.014, .013, .016, .029],
			MOSS
		)
		var nose := Vector3(.047 * s, .139, -.851)
		ell(_head, nose, Vector3(.037, .034, .049), JADE, Vector3.ZERO, 8, 6)
		ell(
			_head,
			nose + Vector3(.012 * s, .021, -.017),
			Vector3(.02, .014, .024),
			INK,
			Vector3(-.64, 0, -.197 * s),
			7,
			5
		)
		for i in 14:
			var t := i / 13.
			var x := s * (.089 + .076 * t * t - .012 * cos(t * TAU * 1.29))
			var z := -.881 + .622 * t
			var y := -.007 - .017 * cos(t * TAU * 1.59)
			var a := Vector3(x, y + .043, z)
			var length := .112 if i == 2 or i == 8 else .077 + .016 * cos(i * 2.)
			tube(
				_head,
				[
					a,
					a + Vector3(.005 * s, -length * .5, .002),
					a + Vector3(-.004 * s, -length, .014)
				],
				[.015, .009, .001],
				IVORY,
				6
			)
			var b := Vector3(x * .907, y - .038, z + .024)
			if i == 3:
				b.x = .097 * s
			tube(
				_jaw,
				[b, b + Vector3(-.003 * s, .124 if i == 3 else .075, -.004)],
				[.014, .001],
				IVORY,
				6
			)
		for z: float in [-.507, .527]:
			var rear := z > 0.
			var leg := part(_body, Vector3(.191 * s, .315, z))
			_legs.append(leg)
			var offset := -.098 if rear else .085
			var elbow := Vector3(.195 * s, -.07, offset)
			var foot := Vector3((.316 if rear else .265) * s, -.273, offset * .36)
			tube(
				leg,
				[Vector3(-.064 * s, .043, 0), elbow * .59, elbow, elbow.lerp(foot, .33), foot],
				[.096, .111 if rear else .081, .073, .062, .046],
				JADE,
				9
			)
			ell(leg, foot, Vector3(.079, .039, .089), JADE, Vector3.ZERO, 9, 5)
			for j in 4:
				var a := (j - 1.33) * .528
				var tip := foot + Vector3(s * .146 * sin(a), -.03, -.152 * cos(a))
				tube(leg, [foot, foot.lerp(tip, .58), tip], [.028, .021, .006], MOSS, 6)
				tube(leg, [tip, tip + Vector3(.013 * s, -.007, -.031)], [.01, .001], INK, 5)


func pose(age: float, pace: float, threat: float, immersion: float):
	# No separate timer. The controller supplies the gait phase in seconds.
	var t := age + _phase
	var breath := sin(t * 2.08)
	var beat := t * (8.1 if _hippo else 8.8)
	var step := pace * (1. - immersion)
	var swim := pace * immersion
	var roll := sin(beat) * step
	_body.position.y = .006 * breath + .024 * absf(roll) + immersion * .024 * sin(t * 1.62)
	_body.rotation.z = .019 * roll
	_head.rotation.y = .041 * sin(.96 * t) - .04 * roll
	for i in 4:
		var stride := beat + (PI if i == 1 or i == 2 else 0.)
		var leg := _legs[i]
		var reach := .53 if _hippo else .68
		leg.rotation.x = reach * step * sin(stride) - immersion * (.48 + .28 * pace * cos(stride))
		leg.position.y = (.791 if _hippo else .315) + step * .064 * maxf(0., cos(stride))
		if not _hippo:
			# Sweep each splayed foot under its shoulder on dry land.
			# Lower the planted side as the limbs swing away from vertical.
			var sweep := sin(stride) * step
			leg.rotation.y = (.53 if i >= 2 else -.53) * sweep
			leg.position.y -= .059 * sweep * sweep
	if _hippo:
		_head.rotation.x = .022 * breath - .058 * roll + immersion * .091 + .387 * threat
		_jaw.rotation.x = -.02 - threat * (.919 + .059 * sin(t * 6.))
		_tail[0].rotation.z = .33 * sin(3.6 * t) + .32 * roll
		for i in 2:
			var flap := pow(maxf(0., cos(t * 1.93 + i * .29)), 22.)
			_ears[i].rotation.x = flap * sin(t * 24.) * .78 - .63 * threat
			_ears[i].rotation.z = (flap * .69 + .089 * breath) * (1. if i == 0 else -1.)
	else:
		_body.rotation.y = .113 * roll
		_head.rotation.x = .018 * breath + .031 * immersion + .166 * threat
		_jaw.rotation.x = -.012 - .546 * threat
		for i in _tail.size():
			var wave := sin(t * 4.36 - .614 * i)
			_tail[i].rotation.y = (
				.063 * sin(t * 1.09 - i * .39) + wave * (.164 * swim + .087 * step)
			)
			_tail[i].rotation.x = (1. - immersion) * (.233 if i == 0 else -.029)

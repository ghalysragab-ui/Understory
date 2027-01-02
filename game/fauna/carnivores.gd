extends "res://fauna/herbivores.gd"
## Forest carnivores. The back profiles, skulls, pelage, proportions and
## timing vary by species. Paw placement uses the shared mammal foot solver.
const CIVET := "civettictis_civetta"
const GENET := "genetta_servalina"
const MARSH := "atilax_paludinosus"
const CAT := "caracal_aurata"
const OAT := Color("d0a379")
const SILT := Color("786060")
const GOLD := Color("c6602c")
const SEPIA := Color("612d29")
const UMBER := Color("493440")
const ASH := Color("5c494c")
const STRAW_TIP := Color("f5ce95")
const LINKS := 7
var _plume: Array[MeshInstance3D] = []
var _feed := 0.
var _paw := 0.


func build(id: String) -> void:
	_kind = id
	_body = part(self, Vector3.ZERO)
	match id:
		CIVET:
			_civet()
			_proportions(.74, .26, .204)
		GENET:
			_genet()
			_proportions(1.02, .97, .23)
		MARSH:
			_mongoose()
			_proportions(.72, .39, .255)
		CAT:
			_golden_cat()
			_proportions(1.07, .82, .183)


# A thin coat on these smaller bodies prevents the spots floating at a silhouette.
func _skin(z: float, arc: float, side: float) -> Vector3:
	return super._skin(z, arc, side) - Vector3(sin(arc) * side, cos(arc), 0.) * .0038


# Irregular spots hug the changing surface instead of using flat decals.
func _spot(z: float, arc: float, side: float, width: float, height: float, c: Color, slant: float):
	var center := _skin(z, arc, side)
	var a := _skin(z + width, arc, side)
	for i in range(1, 9):
		var u := i * PI * .25
		var t := sin(u) * height
		var b := _skin(
			z + cos(u) * width * (.94 + .06 * cos(3. * u)) + slant * sin(u) * width, arc + t, side
		)
		tri(_body, center, a, b, c)
		a = b


func _civet():
	_barrel(
		OAT,
		[
			Vector4(-.242, .209, .307, .035),
			Vector4(-.183, .146, .361, .087),
			Vector4(-.117, .149, .372, .11),
			Vector4(-.02, .148, .369, .122),
			Vector4(.067, .156, .382, .123),
			Vector4(.166, .168, .408, .127),
			Vector4(.222, .173, .412, .121),
			Vector4(.278, .186, .377, .092),
			Vector4(.321, .247, .323, .046)
		]
	)
	for side: float in _draft_sides():
		for j in 3:
			for i in 6:
				var z := -.083 + i * .066 + .025 * sin(j * 3.17 + side) + .013 * cos(i * .91 + j)
				var arc := .54 + j * .575 + .076 * sin(float(i) * 2.7 + side + 1.17 * j)
				_spot(
					z,
					arc,
					side,
					.022 + .008 * sin(i * 4. + side),
					.219 + .065 * sin(i + side),
					INK,
					.42 * sin(i)
				)
		for j in 2:
			var z := -.206 + .056 * j
			for i in 8:
				var a := .42 + i * .221
				var x := z + .026 * sin(a)
				_stripe(
					side,
					Vector2(x - .017, a),
					Vector2(x + .017, a),
					Vector2(x - .018, a + .23),
					Vector2(x + .017, a + .23),
					INK
				)
	# The long spinal mane tilts up when a civet raises its back.
	_crest = part(_body, Vector3(0, .355, -.18))
	for i in 35 if _draft.has(_crest) else 0:
		var point := _skin(-.182 + .013 * i, .01, 1.) - _crest.position
		for j in 3:
			var p := point + Vector3(.018 * (j - 1), -.028, 0)
			var crest_tip := p + Vector3(.016 * (j - 1), .063 + .013 * cos(i * 1.81 + j), .063)
			tri(
				_crest,
				p - Vector3.RIGHT * .019,
				p + Vector3.RIGHT * .017,
				crest_tip,
				INK if j else UMBER
			)
			tri(_crest, p - Vector3.BACK * .026, p + Vector3.BACK * .012, crest_tip, INK)
	_skull(Vector3(0, .269, -.161), Vector3(0, .003, -.146), .104, .077, .134, Color("d9ba95"))
	for side: float in [-1., 1.]:
		tube(
			_neck,
			[
				Vector3(.063 * side, .049, -.048),
				Vector3(.091 * side, .008, -.067),
				Vector3(.071 * side, -.045, -.09),
				Vector3(0, -.070, -.115)
			],
			[.036, .021, .017, .011],
			INK,
			8
		)
		_round_ear(side, .077, .043)
	_brush(Vector3(0, .286, .294), .408, .048, 6)
	_paws(.255, .077, -.159, .205, .024, .053)


func _genet():
	_barrel(
		Color("bc8354"),
		[
			Vector4(-.159, .108, .174, .028),
			Vector4(-.119, .082, .19, .051),
			Vector4(-.054, .082, .194, .059),
			Vector4(.022, .079, .185, .063),
			Vector4(.09, .092, .198, .065),
			Vector4(.145, .083, .211, .07),
			Vector4(.194, .115, .19, .048),
			Vector4(.212, .14, .161, .018)
		]
	)
	for side: float in _draft_sides():
		for j in 4:
			for i in 11:
				var z := -.125 + .029 * i + .008 * sin(i * 1.74 + side * j)
				var arc := .49 + j * .43 + .095 * cos(i * 1.15 + j + side)
				_spot(
					z,
					arc,
					side,
					.008 + .002 * sin(i * 3. + j),
					.14 + .022 * sin(i + j),
					BLACK,
					.31 * sin(i * 2. + side)
				)
		# Dark line running from the nape towards the long ringed tail.
		for i in 18:
			var z := -.135 + .018 * i
			_stripe(
				side,
				Vector2(z, 0),
				Vector2(z, .17),
				Vector2(z + .019, 0),
				Vector2(z + .019, .17),
				BLACK
			)
	_skull(Vector3(0, .141, -.11), Vector3(0, .022, -.078), .051, .044, .071, Color("ba885e"))
	for side: float in [-1., 1.]:
		_leaf_ear(side, .044, Vector3(.029, .043, .013), .029)
		tube(
			_neck,
			[
				Vector3(.029 * side, .031, -.012),
				Vector3(.044 * side, .024, -.035),
				Vector3(.036 * side, .024, -.066)
			],
			[.005, .006, .003],
			INK,
			6
		)
	_brush(Vector3(0, .155, .186), .465, .03, 9)
	_paws(.131, .042, -.106, .141, .013, .024)


func _mongoose():
	_barrel(
		UMBER,
		[
			Vector4(-.163, .101, .163, .038),
			Vector4(-.123, .062, .201, .067),
			Vector4(-.067, .063, .214, .074),
			Vector4(.022, .066, .218, .083),
			Vector4(.105, .071, .228, .086),
			Vector4(.153, .067, .217, .078),
			Vector4(.198, .101, .206, .047),
			Vector4(.22, .131, .183, .021)
		]
	)
	# Coarse, grizzled guard hairs. Each stroke points towards the rump.
	for side: float in _draft_sides():
		for i in 17:
			for j in 8:
				var z := -.144 + .019 * i + .009 * cos(j * 4.23 + i)
				var a := .14 + j * .258 + .076 * sin(i * 1.83)
				var p := _skin(z, a, side)
				var q := _skin(z + .024, a + .14, side)
				tri(
					_body,
					p,
					_skin(z, a + .125, side),
					q + Vector3(.003 * side, -.006, .015),
					Color("976457") if (i + j) % 4 == 0 else ASH
				)
	_skull(Vector3(0, .141, -.115), Vector3(0, -.004, -.075), .065, .049, .072, Color("5d4040"))
	for side: float in [-1., 1.]:
		_round_ear(side, .049, .014)
		tube(
			_face,
			[
				Vector3(.037 * side, -.018, -.065),
				Vector3(.041 * side, -.031, -.034),
				Vector3(.045 * side, -.041, .006)
			],
			[.005, .009, .006],
			Color("bd9471"),
			6
		)
	_brush(Vector3(0, .16, .189), .34, .046, 0)
	_paws(.125, .051, -.115, .139, .014, .032)


func _golden_cat():
	_barrel(
		GOLD,
		[
			Vector4(-.243, .227, .366, .043),
			Vector4(-.183, .162, .435, .107),
			Vector4(-.087, .155, .443, .127),
			Vector4(.011, .178, .422, .135),
			Vector4(.093, .19, .423, .129),
			Vector4(.208, .188, .451, .144),
			Vector4(.267, .187, .448, .127),
			Vector4(.309, .22, .405, .097),
			Vector4(.338, .267, .34, .027)
		]
	)
	for side: float in _draft_sides():
		# Dark stippling on the lower flanks, lightening towards the belly.
		for i in 9:
			for j in 3:
				var z := -.132 + .048 * i + .012 * sin(1.39 * i + j)
				var arc := 1.68 + j * .316 + .12 * sin(i * 2.9 + j)
				_spot(
					z,
					arc,
					side,
					.01 + .006 * j,
					.07 + .031 * j,
					SEPIA if j else Color("96361e"),
					.27
				)
	_skull(Vector3(0, .314, -.158), Vector3(0, .061, -.147), .119, .101, .118, GOLD)
	for side: float in [-1., 1.]:
		_round_ear(side, .103, .047)
		ell(
			_face,
			Vector3(.06 * side, .046, -.048),
			Vector3(.043, .042, .064),
			GOLD,
			Vector3(.23, 0, 0)
		)
		tube(
			_face,
			[
				Vector3(.091 * side, .011, -.065),
				Vector3(.094 * side, -.019, -.045),
				Vector3(.072 * side, -.048, -.037)
			],
			[.007, .009, .003],
			SEPIA,
			6
		)
		# Longer cheek fur, dark lips and pale split muzzle.
		for j in 6:
			var p := Vector3(.084 * side, -.014 - .006 * j, -.053 + j * .008)
			tri(
				_face,
				p + Vector3.UP * .023,
				p + Vector3.BACK * .023,
				p + Vector3(.014 * side, -.049, .029),
				Color("e29256") if j % 3 else PALE
			)
	_brush(Vector3(0, .348, .291), .293, .037, 0)
	_paws(.307, .088, -.168, .222, .031, .067)


func _skull(socket: Vector3, end: Vector3, width: float, r: float, length: float, fur: Color):
	var cat := _kind == CAT
	var masked := _kind == CIVET or _kind == GENET
	_neck = part(_body, socket)
	tube(
		_neck,
		[end * (-.19), Vector3.ZERO, end * .58, end],
		[width * .77, width, .82 * width, r * .83],
		fur,
		11
	)
	_face = part(_neck, end)
	ell(_face, Vector3(0, 0, -r * .18), Vector3(r, r * (.95 if cat else .83), r * 1.02), fur)
	var nose := Vector3(0, -r * (.19 if cat else .41), -length)
	tube(
		_face,
		[Vector3.ZERO, nose * .58, nose],
		[r * .83, r * (.67 if cat else .61), r * .287],
		fur,
		10
	)
	_jaw = part(_face, Vector3(0, -.51 * r, -.61 * r))
	tube(
		_jaw,
		[Vector3.ZERO, nose - _jaw.position + Vector3(0, -r * .34, r * .14)],
		[r * .36, r * .23],
		BONE if cat or masked else SILT,
		8
	)
	for side: float in [-1., 1.]:
		if masked:
			tube(
				_face,
				[
					Vector3(.84 * side, .018, .22) * r,
					Vector3(.834 * side, .053, -.41) * r,
					Vector3(.612 * side, .019, -.84) * r,
					Vector3(.31 * side, -.19, -1.31) * r
				],
				[r * .179, r * .32, r * .26, r * .17],
				INK,
				9
			)
			tube(
				_face,
				[
					Vector3(.841 * side, .33, -.18) * r,
					Vector3(.637 * side, .413, -.59) * r,
					Vector3(.36 * side, .264, -1.) * r
				],
				[r * .068, r * .113, r * .047],
				BONE
			)
		var pad := nose + Vector3(side * .316, -.21, .201) * r
		ell(
			_face,
			pad,
			Vector3(.34 if cat else .218, .28, .34) * r,
			BONE if cat or masked else SILT,
			Vector3.ZERO,
			8,
			5
		)
		var eye := (
			Vector3(.734 * side, .156, -.805) * r if cat else Vector3(.799 * side, .066, -.691) * r
		)
		if masked:
			eye.x *= 1.035
			eye.z -= r * .094
		elif cat:
			eye.x *= .907
			eye.z -= r * .113
		var gaze := Vector3(side * (.41 if cat else .666), .07, -.82)
		var iris := Color("d2b357") if cat else Color("cc8246")
		sculpt_eye(
			_face, eye, r * (.244 if cat else .211), gaze, iris, Vector3(1.12, .94, .136),
			Vector2(.459, .772) if cat or _kind == GENET else Vector2(.681, .72)
		)
		_cat_muzzle(side, nose, r, pad, Vector3(.34 if cat else .218, .28, .34) * r)
	ell(
		_face,
		nose,
		Vector3(.281, .184, .16) * r,
		Color("301929") if cat else BLACK,
		Vector3(-.23, 0, 0),
		8,
		5
	)


# Root each long whisker at a pore on the curved pad. A line separates
# the cheeks from the jaw even as the latter opens to feed.
func _cat_muzzle(s: float, nose: Vector3, r: float, pad: Vector3, size: Vector3):
	if not _draft.has(_face):
		return
	var wide := size.x > .39 * r
	var mid := nose + Vector3(0, -.18, -.11) * r
	var lip := Vector3(pad.x * .251, pad.y - size.y * .52, pad.z - size.z * .657)
	var cleft := Vector3(0, lip.y + .083 * r, nose.z - r * .022)
	if s > 0.:
		tube(
			_face, [nose + Vector3(0, .001, -.148) * r, mid, cleft],
			[.006 * r, .036 * r, .024 * r], INK, 5
		)
	tube(
		_face,
		[cleft, lip, pad + size * Vector3(s * .058, -.794, -.621),
		 pad + size * Vector3(s * .59, -.717, -.379), pad + size * Vector3(s * .86, -.28, .212)],
		[.021 * r, .035 * r, .038 * r, .031 * r, .008 * r], INK, 5
	)
	var nostril := nose + Vector3(s * .163, -.024, -.133) * r
	fleck(_face, nostril, Vector3(.3 * s, 0., -.95), Vector2(.089, .04) * r, BLACK, s * -.37)
	for i in 6:
		var yaw := .226 + (i % 3) * .247
		var rise := .213 - .297 * (i / 3) - .032 * (i % 3)
		var n := Vector3(s * sin(yaw), rise, -cos(yaw)).normalized()
		var p := pad + size * n
		fleck(_face, p, n / size, Vector2(.025, .019) * r, INK)
		var arc := Vector3(s * .506, .103 - i * .034, -.043 + .068 * (i % 3)) * r
		var end := Vector3(
			s * ((.896 if wide else 1.191) + .078 * cos(i * 1.31)),
			.138 - i * .082, .151 * sin(i * 1.38)
		) * r
		tube(_face, [p, p + arc, p + end], [.007 * r, .004 * r, .0007 * r], PEARL, 3)


func _round_ear(side: float, r: float, width: float):
	var pin := part(_face, Vector3(.638 * side, .465, -.032) * r)
	_ears.append(pin)
	var tip := Vector3(.43 * side, .698, 0.) * width
	ell(pin, tip, Vector3(.81, 1., .394) * width, INK, Vector3(0, 0, -.33 * side), 10, 6)
	ell(
		pin,
		tip + Vector3.FORWARD * width * .31,
		Vector3(.609, .81, .153) * width,
		EAR,
		Vector3(0, 0, -.33 * side),
		9,
		5
	)
	ell(
		pin,
		tip + Vector3.BACK * width * .35,
		Vector3(.509, .35, .11) * width,
		STRAW_TIP,
		Vector3.ZERO,
		8,
		4
	)


func _brush(root: Vector3, length: float, radius: float, bands: int):
	var parent := _body
	var step := Vector3.BACK * length / LINKS
	for i in LINKS:
		var link := part(parent, root if i == 0 else step)
		_plume.append(link)
		parent = link
		for j in 4:
			var t := (i + j * .25) / LINKS
			var shade := _coat
			if bands > 0:
				shade = INK if floori(t * bands * 2.) % 2 == 1 else OAT
			elif _kind == CAT:
				if t > .804:
					shade = SEPIA
				elif t > .39 and j == 3:
					shade = Color("ad4426")
			elif _kind == MARSH and t > .82:
				shade = INK
			var a := _brush_radius(t) * radius
			var b := _brush_radius(t + .25 / LINKS) * radius
			tube(
				link,
				[step * (.25 * j - .061 if j == 0 else .25 * j), step * .25 * (j + 1)],
				[a, b],
				shade,
				8
			)
	_tail = _plume[0]


func _brush_radius(t: float) -> float:
	if _kind == MARSH:
		return pow(maxf(0., 1. - t), .79) + .04
	return (.86 + .12 * sin(PI * t)) * (1. - .91 * smoothstep(.84, 1., t))


func _paws(hip: float, x: float, front: float, rear: float, pad: float, r: float):
	_foot = pad
	_leg = (hip - pad) * .561
	var cat := _kind == CAT
	for i in 4:
		var fore := i < 2
		var side := 1. if i % 2 else -1.
		_chain(Vector3(x * side, hip, front if fore else rear))
		var upper := _upper[i]
		var paw := _hooves[i]
		var knee := Vector3.DOWN * _leg
		var width := r * (.84 if fore else 1.12)
		var tone := SEPIA if cat else INK
		var cuff := GOLD if cat else tone
		tube(
			upper,
			[Vector3.UP * width * .61, Vector3.ZERO, knee * .46, knee],
			[width * .58, width * 1.14, width * .83, width * .45],
			_coat,
			10
		)
		tube(_lower[i], [Vector3.UP * .18 * r, knee * SHIN], [r * .49, r * .38], cuff, 8)
		tube(_cannons[i], [Vector3.UP * .127 * r, knee * (1. - SHIN)], [r * .41, r * .334], cuff, 8)
		if _kind != MARSH:
			for j in 3:
				var pos := Vector3(
					width * side * (.94 - .114 * j),
					-_leg * (.25 + j * .15),
					width * .19 * cos(i + j * 3.)
				)
				ell(upper, pos, Vector3(.155, .17, .238) * r, tone, Vector3.ZERO, 6, 4)
		ell(
			paw,
			Vector3(0, .041, -.24) * pad,
			Vector3(1.18, .964, 1.32) * pad,
			cuff,
			Vector3.ZERO,
			8,
			5
		)
		for j in 4:
			var toe := Vector3((j - 1.5) * .505, -.47, -1.12 + .135 * absf(j - 1.5)) * pad
			ell(paw, toe, Vector3(.324, .53, .633) * pad, cuff, Vector3.ZERO, 7, 4)
			if _kind == MARSH:
				tube(
					paw, [toe, toe + Vector3(0, -.28, -.81) * pad], [pad * .18, pad * .019], PALE, 5
				)


# The mongoose tests the riverbed with alternate forepaws. Only a paw
# actually scooping leaves the planted position chosen by the gait solver.
func _place(i: int, hip: Vector3, goal: Vector3, fold: float, flex: float):
	if i < 2 and _kind == MARSH and _feed > 0.:
		var scoop := _paw + i * PI
		goal.z += .052 * sin(scoop) * _feed
		goal.y += .028 * maxf(0., cos(scoop)) * _feed
	super._place(i, hip, goal, fold, flex)


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	_feed = (
		appetite
		* (1. - alert)
		* (1. - smoothstep(.05, .39, motion))
		* smoothstep(-.27, .5, sin(1.97 * time + traits.x))
	)
	_paw = time * 6.31
	_stride(time, phase, motion)
	var stride := sin(phase) * motion
	var sniff := sin(time * 11.41) * _feed
	var calm := (1. - motion) * (1. - alert)
	var look := sin(time * 1.99 + traits.z)
	var neck_turn := Vector3(.092 * stride + .121 * alert, .17 * look * calm + .029 * stride, 0.)
	var face_turn := Vector3(.057 * sniff, .16 * alert * look, 0.)
	_jaw.rotation.x = -.075 * _feed - .061 * sniff
	for j in 2:
		var side := 1. if j else -1.
		var flick := pow(maxf(0., cos(time * 3.6 + j * 2.7)), 13.)
		_ear_turns[j] = Vector3(
			-.39 * motion + .27 * alert, side * (.172 + .51 * flick), -.29 * side * flick
		)
	match _kind:
		CIVET:
			neck_turn.x -= .631 * _feed
			neck_turn.y += .201 * sin(time * 2.74) * _feed
			_crest.rotation.x = -.036 * alert + .012 * stride
		GENET:
			neck_turn.x -= .64 * _feed + .15 * motion
			face_turn.z = .107 * look * calm
		MARSH:
			neck_turn.x -= .47 * _feed
			neck_turn.y += .27 * sin(_paw) * _feed
		CAT:
			neck_turn.x -= 1.11 * _feed + .088 * motion
			face_turn.y += .284 * calm * (1. - _feed) * sin(time * 1.39)
			face_turn.x += .146 * _feed + .051 * alert
	_follow(time, phase, motion, neck_turn, face_turn)
	# A travelling wave from root to tip, with a tight curl on the cat and
	# a sweeping counterbalance on the long ringed tail of the genet.
	for i in LINKS:
		var u := i / float(LINKS - 1)
		var flick := sin(time * (2.14 + .28 * traits.z) - u * 2.34)
		var curl := .18 * sin(u * 5. + time * 2.01) + .123 * stride
		var arc := .45 * (1. - motion) - .19 * alert
		if _kind == GENET:
			curl *= .91
			arc = -.011 - .16 * alert - .25 * motion
		elif _kind == MARSH:
			curl *= .52
			arc = .302 * (1. - motion) - .08 * motion
		elif _kind == CAT:
			curl -= .37 * smoothstep(.62, 1., u)
		_plume[i].rotation = Vector3(
			arc if i == 0 else curl * .56, .135 * flick + .13 * sin(phase - 2.38 * u) * motion, 0.
		)

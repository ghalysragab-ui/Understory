extends "res://fauna/birds.gd"
## Painted forest birds. Share the foot, wrist and braking mechanics of the
## first flock. Each species has its own bill, neck, plumage and feeding stroke.
const SKY := Color("6ccacc")
const AZURITE := Color("407799")
const LICHEN := Color("656134")
const MOSS := Color("35574d")
const BRONZE := Color("927448")
const CARMINE := Color("b04244")
var _crest: MeshInstance3D
var _bill: MeshInstance3D
var _sac: MeshInstance3D
var _fig: MeshInstance3D


func build(id: String) -> void:
	_horn = id == "ceratogymna_atrata"
	_ibis = id == "bostrychia_olivacea"
	_height = .169 if _horn else .181 if _ibis else .158
	_half = .686 if _horn else .518 if _ibis else .375
	var size := (
		Vector3(.099, .116, .196)
		if _horn
		else Vector3(.076, .085, .157) if _ibis else Vector3(.095, .102, .142)
	)
	_chest = part(self, Vector3.UP * _height)
	ell(_chest, Vector3.ZERO, size, Color("403346") if _ibis else INK, Vector3(.107, 0, 0), 14, 10)
	ell(
		_chest,
		Vector3.UP * .023,
		size * Vector3(1.03, .866, 1.026),
		MOSS if _ibis else Color("222645"),
		Vector3(.08, 0, 0),
		13,
		8
	)
	_neck = part(_chest, Vector3(0, .033, -size.z * .648))
	if _horn:
		_black_casque()
	elif _ibis:
		_olive()
	else:
		_plumed()
	_fan(size)
	for s: float in [-1., 1.]:
		_wings(s, size, MOSS if _ibis else INK)
		_leg(s)
		if _ibis:
			_bronze_coverts(_fold[-1], s)
		elif not _horn:
			_pearls(_fold[-1], s)
		else:
			for j in 5:
				var root := Vector3(.038 * s, .029 - .012 * j, .024 + .012 * j)
				_feather(
					_fold[-1],
					root,
					root + Vector3(-.006 * s, -.029, .106),
					Vector3(s * .005, .013, 0),
					INK,
					Color("464663")
				)
	_configure(id, size, 18.1 if _horn else 25.3 if _ibis else 34.1)
	_crest.scale = Vector3(1. + traits.x * .107, 1. + traits.z * .113, 1. + traits.y * .062)
	if juvenile:
		_crest.scale *= Vector3(.741, .483, .67)


func _fan(size: Vector3):
	_tail = part(_chest, Vector3(0, .029, size.z * .643))
	var l := .294 if _horn else .133 if _ibis else .115
	for i in range(-5, 6):
		var tip := Vector3(.015 * i, -.008 - .004 * absf(i), l - .011 * absf(i))
		var base := Vector3(.008 * i, 0, 0)
		_feather(
			_tail, base, tip, Vector3(.019, 0, 0), INK, IVORY if _horn and absi(i) > 1 else SLATE
		)
		if _horn:
			_feather(_tail, base, base.lerp(tip, .739), Vector3(.020, 0, 0), INK, INK)


# Each large quill has a visible shaft and a soft, pointed vane.
func _plumed():
	var c := Vector3(0, .108, -.054)
	_head = part(_neck, c)
	tube(_neck, [Vector3.BACK * .032, c * .359, c * .643, c], [.065, .058, .037, .031], INK, 11)
	tube(_neck, [c * .535, c * .724, c * .933, c], [.042, .028, .029, .029], AZURITE, 12)
	ell(_head, Vector3.ZERO, Vector3(.033, .041, .046), SKY)
	ell(_head, Vector3(0, .022, .003), Vector3(.037, .028, .047), INK)
	_crest = part(_head, Vector3(0, .031, -.006))
	for i in 19:
		var a := i * 2.4
		var radial := Vector3(sin(a), 0, cos(a))
		var root := radial * .012
		var tip := radial * .036 + Vector3(0, .067 + .016 * sin(i * 3.71), .027)
		_feather(
			_crest, root, tip, Vector3(cos(a), 0, -sin(a)) * .011, INK, SLATE if i % 3 else INK
		)
		tri(_crest, root - Vector3.RIGHT * .005, root + Vector3.RIGHT * .004, tip, INK)
	tube(
		_head,
		[Vector3(0, -.004, -.024), Vector3(0, -.008, -.055), Vector3(0, -.019, -.079)],
		[.019, .012, .002],
		Color("d5a679"),
		9
	)
	_bill = part(_head, Vector3(0, -.016, -.039))
	tube(_bill, [Vector3.ZERO, Vector3(0, -.006, -.039)], [.009, .002], BRONZE)
	for s: float in [-1., 1.]:
		ell(_head, Vector3(.029 * s, -.004, -.013), Vector3(.008, .021, .026), AZURITE)
		_eye(s, Vector3(.035 * s, .004, -.012), .009, Color("fe6b33"))
		tube(
			_head,
			[
				Vector3(.018 * s, -.01, -.039),
				Vector3(.025 * s, -.027, -.021),
				Vector3(.032 * s, -.037, .007)
			],
			[.004, .006, .002],
			Color("cfefe1")
		)
		ell(_head, Vector3(.028 * s, -.028, .009), Vector3(.009, .016, .011), Color("494564"))
		for j in 4:
			var p := c * (.14 + .098 * j)
			for i in 6:
				var a := -1.11 + i * .416
				var v := p + Vector3(s * cos(a), sin(a) * .46, sin(a) * .89) * (.064 - .0051 * j)
				ell(_neck, v, Vector3(.003, .0032, .0031), PEARL, Vector3.ZERO, 5, 2)


func _pearls(wing: MeshInstance3D, s: float):
	for j in 7:
		for i in 9:
			var z := (i - 4. + .41 * (j % 2)) * .026 + .003 * cos(i * 3.25 + j)
			var y := (j - 3.) * .015 + .002 * sin(j * 1.461 + i)
			var radius := 1. - pow(z / .135, 2) - pow(y / .061, 2)
			if radius < .115:
				continue
			var p := Vector3(s * (.019 + .028 * sqrt(radius)), y - .002 - .09 * z, .077 + z)
			ell(
				wing,
				p,
				Vector3(.0026, .0047 + .0006 * sin(i), .0051 + .0007 * cos(j * 2.2 + i)),
				PEARL if j % 3 else Color("a1b6dd"),
				Vector3.ZERO,
				5,
				2
			)
	# A pale margin on the forward primaries only shows in flight.
	for i in 8:
		var a := Vector3(s * i * .014, .017, .017 + i * .013)
		_feather(
			_hands[-1], a, a + Vector3(.078 * s, 0, .019), Vector3(0, .004, .006), SLATE, IVORY
		)


func _olive():
	var c := Vector3(0, .137, -.077)
	_head = part(_neck, c)
	tube(
		_neck,
		[
			Vector3.BACK * .038,
			Vector3(0, .01, -.025),
			Vector3(0, .053, -.073),
			Vector3(0, .11, -.075),
			c
		],
		[.064, .055, .044, .032, .028],
		Color("72504b"),
		11
	)
	ell(_head, Vector3.ZERO, Vector3(.034, .038, .046), Color("795749"))
	_crest = part(_head, Vector3(0, .013, .024))
	for i in 8:
		var root := Vector3(.006 * (i - 3), 0., .0)
		_feather(
			_crest,
			root,
			root + Vector3(.004 * (i - 3), -.054 + .016 * sin(i * 3.), .047),
			Vector3(.008, .006, 0),
			BRONZE,
			Color("503345")
		)
	# Separate inner and outer curves let the mandible part during a probe.
	var bill := [
		Vector3(0, .003, -.033),
		Vector3(0, .001, -.078),
		Vector3(0, -.011, -.116),
		Vector3(0, -.029, -.148),
		Vector3(0, -.061, -.177)
	]
	tube(_head, bill, [.015, .011, .008, .005, .0015], Color("bb5147"), 9)
	_bill = part(_head, Vector3(0, -.009, -.032))
	tube(
		_bill,
		[
			Vector3.ZERO,
			Vector3(0, -.003, -.045),
			Vector3(0, -.011, -.081),
			Vector3(0, -.028, -.113),
			Vector3(0, -.052, -.143)
		],
		[.009, .007, .006, .004, .0015],
		Color("662c43")
	)
	for s: float in [-1., 1.]:
		tube(
			_head,
			[
				Vector3(s * .012, .004, -.051),
				Vector3(.032 * s, .003, -.011),
				Vector3(.029 * s, -.003, .017)
			],
			[.008, .012, .003],
			CARMINE
		)
		_eye(s, Vector3(.041 * s, .006, -.013), .008, GOLD)
		for i in 7:
			var a := i * .74
			var p := Vector3(.031 * s, .077 - .007 * i, -.098 + .003 * i)
			tri(
				_neck,
				p,
				p + Vector3(.007 * s, .011, 0),
				p + Vector3(.009 * s, -.026, .016 + .011 * sin(a)),
				BRONZE
			)


func _bronze_coverts(wing: MeshInstance3D, s: float):
	for j in 3:
		for i in 6:
			var a := Vector3(s * (.046 - .002 * j), .049 - .016 * i, .011 + .043 * j + .012 * i)
			var b := a + Vector3(s * (.002 - .007 * j), -.023, .082)
			var tone: Color = [
				BRONZE, LICHEN, MOSS, Color("357867"), Color("174958"), Color("513a5e")
			][i]
			_feather(wing, a, b, Vector3(s * .006, .013, 0), tone, tone.lerp(INK, .35))


func _black_casque():
	var c := Vector3(0, .166, -.066)
	_head = part(_neck, c)
	tube(_neck, [Vector3.BACK * .042, c * .328, c * .687, c], [.101, .087, .073, .059], INK, 14)
	ell(_head, Vector3(0, .014, .016), Vector3(.076, .077, .091), INK, Vector3.ZERO, 12, 9)
	# Male casque has a high hollow arch with a nearly vertical leading face.
	_crest = part(_head, Vector3(0, .038, -.013))
	tube(
		_crest,
		[
			Vector3(0, .023, .02),
			Vector3(0, .047, -.037),
			Vector3(0, .061, -.086),
			Vector3(0, .068, -.127),
			Vector3(0, .048, -.151)
		],
		[
			Vector2(.037, .023),
			Vector2(.042, .039),
			Vector2(.044, .047),
			Vector2(.042, .049),
			Vector2(.031, .031)
		],
		Color("272335"),
		13
	)
	tube(
		_head,
		[
			Vector3(0, .027, -.017),
			Vector3(0, .025, -.084),
			Vector3(0, .02, -.148),
			Vector3(0, .005, -.209),
			Vector3(0, -.036, -.266)
		],
		[
			Vector2(.053, .044),
			Vector2(.048, .052),
			Vector2(.038, .042),
			Vector2(.024, .032),
			Vector2(.002, .004)
		],
		Color("736259"),
		13
	)
	_bill = part(_head, Vector3(0, -.021, -.032))
	tube(
		_bill,
		[Vector3.ZERO, Vector3(0, -.01, -.079), Vector3(0, -.008, -.155), Vector3(0, -.013, -.229)],
		[.037, .026, .014, .002],
		Color("473d47"),
		10
	)
	_sac = part(_head, Vector3(0, -.036, -.019))
	tube(
		_sac,
		[
			Vector3.ZERO,
			Vector3(0, -.041, -.013),
			Vector3(0, -.086, -.017),
			Vector3(0, -.121, -.019)
		],
		[.045, .035, .022, .007],
		AZURITE,
		10
	)
	_fig = part(_head, Vector3.ZERO)
	ell(_fig, Vector3.ZERO, Vector3(.018, .016, .017), Color("e06539"))
	for s: float in [-1., 1.]:
		ell(_head, Vector3(.057 * s, .012, -.019), Vector3(.021, .045, .051), AZURITE)
		tube(
			_head,
			[
				Vector3(.063 * s, -.009, -.017),
				Vector3(.054 * s, -.048, -.042),
				Vector3(.031 * s, -.106, -.051)
			],
			[.014, .013, .002],
			SKY
		)
		tube(
			_head,
			[
				Vector3(.05 * s, .043, -.062),
				Vector3(.041 * s, .036, -.132),
				Vector3(.026 * s, .01, -.212)
			],
			[.003, .004, .001],
			BRONZE
		)
		_eye(s, Vector3(.074 * s, .023, -.017), .014, Color("cb7744"))
		for i in 9:
			var a := Vector3(.053 * s, .054 - .011 * i, .026)
			_feather(
				_head,
				a,
				a + Vector3(.009 * s, -.039 - .009 * cos(i), .069),
				Vector3(.004 * s, .011, 0),
				INK,
				SLATE
			)


func _posture(t: float, idle: float, alert: float, flight: float) -> void:
	var nibble := appetite * idle
	if _horn:
		# A brief toss from the tip of the open bill towards the throat.
		var u := fposmod(t * .392, 1.)
		var ready := smoothstep(.08, .32, u) * (1. - smoothstep(.36, .51, u))
		var toss := smoothstep(.356, .54, u) * (1. - smoothstep(.65, .89, u))
		_neck.rotation.x += (-.572 * ready + .29 * toss) * nibble - .66 * flight
		_head.rotation.x += (-.57 * ready + 1.07 * toss) * nibble
		_bill.rotation.x = -.35 * nibble * smoothstep(.28, .38, u) * (1. - smoothstep(.564, .64, u))
		_sac.rotation.x = -.24 * sin(3.71 * t) - .45 * nibble * toss
		_fig.visible = nibble > .58 and u > .29 and u < .616
		var f := smoothstep(.361, .604, u)
		_fig.position = Vector3(0, -.052 + .012 * f - .053 * sin(f * PI), lerpf(-.238, -.039, f))
		_tail.rotation.x += .124 * (1. - flight)
	elif _ibis:
		var probe := nibble * smoothstep(-.26, .73, sin(t * 1.66)) * (.959 + .041 * cos(t * 12.4))
		_chest.rotation.x -= .283 * probe
		_neck.rotation.x -= (.871 + .054 * traits.z - .035 * traits.y) * probe + 1.26 * flight
		_head.rotation.x -= .571 * probe
		_head.rotation.y *= 1. - probe
		_bill.rotation.x = -.069 * probe * (.5 + .5 * sin(t * 15.))
	else:
		var peck := (
			nibble * pow(.5 + .5 * cos(t * 7.92), 2.) * smoothstep(-.64, .124, sin(t * 2.68))
		)
		_chest.rotation.x -= .490 * peck
		_neck.rotation.x -= (1.064 + .056 * traits.z - .036 * traits.y) * peck + .68 * flight
		_head.rotation.x -= 1.184 * peck
		_head.rotation.y *= 1. - peck
		_crest.rotation.x = -.123 * alert + .146 * peck + .098 * sin(t * 9.) * (1. - idle)
		_bill.rotation.x = -.144 * peck

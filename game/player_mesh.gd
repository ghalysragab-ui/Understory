extends RefCounted
## Hand-built sections in metres. Each articulated garment and its seams,
## fasteners and equipment share one surface and the same joint transform.
const MOSS := Color("687946")
const PINE := Color("384936")
const SAGE := Color("a4a55c")
const SHADE := Color("222733")
const CANVAS := Color("a8834c")
const KHAKI := Color("80613c")
const HIDE := Color("88462b")
const EDGE := Color("c07940")
const DARK := Color("49252a")
const SOLE := Color("29222e")
const BRASS := Color("efb754")
const FLAX := Color("ffe09a")
const SKIN := Color("ac5736")
const PALM := Color("c27948")
const TOP := Color("cf8d59")
const NIGHT := Color("122134")
const ARM_LENGTH := 0.308
const WATCH_CENTER := Vector3(0., .062, -.043)

var _material := ShaderMaterial.new()
var _mesh: SurfaceTool
var _index := 0
var _length := 1.0


func _init():
	_material.shader = preload("res://player.gdshader")


func attach(parent: Node3D, part: String, side := 1.0) -> MeshInstance3D:
	_mesh = SurfaceTool.new()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_index = 0
	_length = 1.0
	match part:
		"torso":
			_jacket()
		"vest":
			_vest()
		"bracer":
			_length = ARM_LENGTH
			_bracer(side)
		"head":
			_hat()
		"thigh":
			_length = 0.432
			_trousers(side)
		"shin":
			_length = 0.432
			_gaiter()
		"foot":
			_boot(side)
		"arm":
			_length = ARM_LENGTH
			_sleeve(side)
		"forearm":
			_length = ARM_LENGTH
			_forearm(side)
		"hour":
			_cord(Vector3.ZERO, Vector3.DOWN * .011, .0016, FLAX)
		"minute":
			_cord(Vector3.ZERO, Vector3.DOWN * .016, .0013, FLAX)
		"hand":
			_hand(side)
	_mesh.generate_normals()
	var piece := MeshInstance3D.new()
	piece.mesh = _mesh.commit()
	piece.material_override = _material
	parent.add_child(piece)
	return piece


# Elliptical rings [height, half-width, half-depth, z offset, pigment].
# Power below 1 squares off toes, pouch flaps and the belt buckle.
func _loft(
	rows: Array, at := Vector3.ZERO, power := 1.0, sides := 14, axis := Basis.IDENTITY
) -> void:
	for j in rows.size():
		var ring: Array = rows[j]
		var tint: Color = ring[4]
		for i in sides:
			var angle := TAU * i / sides
			var x := cos(angle)
			var z := sin(angle)
			if power != 1.0:
				x = signf(x) * pow(absf(x), power)
				z = signf(z) * pow(absf(z), power)
			var point := at + axis * Vector3(x * ring[1], ring[0], z * ring[2] + ring[3])
			point.y /= _length
			_mesh.set_color(tint)
			_mesh.add_vertex(point)
			if j:
				var a := _index + i
				var b := _index + (i + 1) % sides
				for k in [a - sides, b - sides, b, a - sides, b, a]:
					_mesh.add_index(k)
		_index += sides


func _block(at: Vector3, half: Vector3, tint: Color, yaw := 0.) -> void:
	var x := half.x
	var y := half.y
	var z := half.z
	var lip := minf(y * 0.32, 0.006)
	_loft(
		[
			[-y, 0., 0., 0., tint],
			[-y + lip, x, z, 0., tint],
			[y - lip, x, z, 0., tint],
			[y, 0., 0., 0., tint]
		],
		at,
		0.23,
		12,
		Basis(Vector3.UP, yaw)
	)


func _cord(a: Vector3, b: Vector3, radius: float, tint: Color, depth := 0.) -> void:
	var up := a.direction_to(b)
	var right := (Vector3.FORWARD if absf(up.x) > 0.97 else Vector3.RIGHT).slide(up).normalized()
	var d := depth if depth > 0. else radius
	var axis := Basis(right, up, right.cross(up))
	_loft([[0., radius, d, 0., tint], [a.distance_to(b), radius, d, 0., tint]], a, 1., 8, axis)


func _button(at: Vector3, r: float, tint := BRASS) -> void:
	_loft(
		[
			[-r, 0., 0., 0., tint],
			[-0.42 * r, r, r, 0., tint],
			[0.42 * r, r, r, 0., tint],
			[r, 0., 0., 0., tint]
		],
		at,
		1.,
		8
	)


func _jacket():
	_loft(
		[
			[-.10, 0, 0, 0, KHAKI],
			[-.078, .145, .099, .014, KHAKI],
			[.005, .176, .135, .01, KHAKI],
			[.099, .155, .119, 0., KHAKI],
			[.106, .165, .129, 0., PINE],
			[.137, .166, .128, 0., MOSS],
			[.163, .153, .113, .002, PINE],
			[.184, .164, .117, -.002, MOSS],
			[.26, .163, .126, -.004, MOSS],
			[.367, .192, .134, -.009, MOSS],
			[.446, .201, .132, -.01, MOSS],
			[.459, .204, .134, -.01, PINE],
			[.514, .218, .105, 0., PINE],
			[.55, .163, .092, .008, MOSS],
			[.582, .073, .076, .006, PINE],
			[.59, 0, 0, 0, PINE]
		],
		Vector3.ZERO,
		0.88,
		18
	)
	# Canvas placket and two welt pockets.
	_cord(Vector3(0, .105, -.129), Vector3(0, .463, -.147), .014, PINE, .006)
	for i in 5:
		_button(Vector3(0, .17 + i * .063, -.137 - i * .0034), .006)
	for s in [-1., 1.]:
		var yaw: float = -s * 0.29
		_block(Vector3(s * .087, .349, -.129), Vector3(.062, .06, .017), PINE, yaw)
		_block(Vector3(s * .087, .371, -.14), Vector3(.064, .021, .014), MOSS, yaw)
		_button(Vector3(s * .087, .36, -.155), .0065)
	# Leather belt, keeper loops and a small field pouch.
	_loft(
		[
			[.026, .179, .139, .005, DARK],
			[.034, .18, .141, .005, EDGE],
			[.042, .181, .142, .005, HIDE],
			[.083, .175, .136, 0., HIDE],
			[.089, .174, .132, 0., EDGE],
			[.094, .165, .124, 0., DARK]
		],
		Vector3.ZERO,
		0.9,
		18
	)
	_block(Vector3(0, .058, -.142), Vector3(.047, .031, .009), BRASS)
	_block(Vector3(0, .058, -.15), Vector3(.035, .021, .005), DARK)
	_block(Vector3(-.017, .057, -.157), Vector3(.023, .004, .003), BRASS)
	_block(Vector3(-.087, .061, -.121), Vector3(.012, .04, .011), EDGE, 0.32)
	var pouch := Vector3(.142, .024, -.101)
	_block(pouch, Vector3(.066, .066, .036), DARK, -.54)
	_block(pouch + Vector3(.009, .027, -.017), Vector3(.067, .032, .029), HIDE, -.54)
	_button(pouch + Vector3(.028, .015, -.043), .009)
	# A chest strap curves from shoulder to the hip satchel.
	var strap := [
		Vector3(-.135, .559, -.061),
		Vector3(-.085, .465, -.142),
		Vector3(-.039, .39, -.164),
		Vector3(.108, .134, -.126),
		Vector3(.14, .071, -.112)
	]
	for i in range(1, strap.size()):
		var d: Vector3 = strap[i - 1].direction_to(strap[i])
		_cord(strap[i - 1] - d * .011, strap[i] + d * .011, .028, DARK, .011)
		_cord(
			strap[i - 1] - d * .009 + Vector3.FORWARD * .004,
			strap[i] + d * .009 + Vector3.FORWARD * .004,
			.025,
			HIDE,
			.01
		)
	_cord(Vector3(.034, .269, -.164), Vector3(.049, .243, -.161), .033, BRASS, .012)


func _hat():
	# Only the head's shadow renders in the first-person camera.
	_loft(
		[
			[-.176, 0, 0, 0, SKIN],
			[-.146, .067, .075, .009, SKIN],
			[-.047, .069, .078, .011, SKIN],
			[-.027, .084, .107, -.012, SKIN],
			[.082, .095, .114, -.011, SKIN],
			[.134, .074, .097, 0, DARK],
			[.153, 0, 0, 0, DARK]
		]
	)
	_loft(
		[
			[.081, .103, .124, 0., PINE],
			[.075, .19, .214, 0., PINE],
			[.085, .192, .216, 0., MOSS],
			[.098, .108, .125, 0., HIDE],
			[.132, .103, .125, 0., HIDE],
			[.136, .101, .125, 0., MOSS],
			[.184, .087, .097, 0., MOSS],
			[.19, 0., 0., 0., MOSS]
		],
		Vector3.ZERO,
		0.94,
		20
	)


func _trousers(s: float):
	_loft(
		[
			[-.059, 0, 0, -.008, KHAKI],
			[-.037, .067, .07, -.011, KHAKI],
			[.026, .073, .084, -.012, KHAKI],
			[.059, .075, .084, -.005, PINE],
			[.071, .078, .091, -.006, CANVAS],
			[.09, .073, .084, -.002, KHAKI],
			[.129, .085, .097, -.012, CANVAS],
			[.193, .088, .105, -.007, CANVAS],
			[.227, .09, .106, -.012, KHAKI],
			[.236, .094, .111, -.007, CANVAS],
			[.342, .103, .123, .006, CANVAS],
			[.441, .095, .115, .012, KHAKI],
			[.496, 0, 0, .013, KHAKI]
		]
	)
	# Reinforced knee and a gusseted cargo pocket on the outer seam.
	_block(Vector3(0, .018, -.075), Vector3(.055, .044, .021), KHAKI)
	_block(Vector3(s * .081, .207, -.031), Vector3(.061, .082, .026), KHAKI, -s * 1.24)
	_block(Vector3(s * .092, .26, -.034), Vector3(.063, .026, .024), CANVAS, -s * 1.24)
	_button(Vector3(s * .111, .254, -.062), .006)
	_cord(Vector3(s * .058, .08, -.064), Vector3(s * .071, .341, -.085), .0035, KHAKI)


func _gaiter():
	_loft(
		[
			[-.025, 0, 0, 0, DARK],
			[0., .054, .065, 0., DARK],
			[.073, .059, .065, 0., HIDE],
			[.089, .062, .067, .002, EDGE],
			[.096, .059, .069, .004, DARK],
			[.125, .061, .068, .003, DARK],
			[.134, .063, .071, .004, KHAKI],
			[.15, .068, .078, 0., CANVAS],
			[.17, .059, .074, .006, KHAKI],
			[.225, .068, .082, .015, CANVAS],
			[.302, .074, .088, .019, CANVAS],
			[.36, .061, .069, .005, KHAKI],
			[.37, .067, .077, .004, CANVAS],
			[.412, .058, .068, .005, KHAKI],
			[.47, 0, 0, 0, KHAKI]
		]
	)


func _boot(s: float):
	_loft(
		[
			[0, 0, 0, 0, SOLE],
			[.003, .06, .14, 0., SOLE],
			[.023, .065, .146, 0., SOLE],
			[.029, .064, .144, 0., EDGE],
			[.034, .063, .142, 0., DARK],
			[.05, .061, .14, 0., DARK],
			[.069, .061, .135, .002, HIDE],
			[.083, .057, .118, .009, HIDE],
			[.106, .051, .09, .028, HIDE],
			[.137, .053, .064, .051, DARK],
			[.15, .049, .062, .058, DARK],
			[.155, 0., 0., .059, DARK]
		],
		Vector3.ZERO,
		.72,
		16
	)
	_block(Vector3(0, .067, -.103), Vector3(.053, .014, .037), DARK)
	for i in 5:
		var p := Vector3(0, .088 + i * .013, -.089 + i * .022)
		for side in [-1., 1.]:
			var eye := p + Vector3(side * .028, 0., 0.)
			_button(eye, .005, EDGE)
			if i < 4:
				_cord(eye, p + Vector3(-side * .028, .013, .022), .0034, BRASS)
	_block(Vector3(.049 * s, .103, .064), Vector3(.011, .017, .03), HIDE)


func _sleeve(s: float):
	_loft(
		[
			[-.055, 0., 0., 0., PINE],
			[-.027, .053, .055, 0., MOSS],
			[.017, .058, .059, -.001, MOSS],
			[.046, .052, .057, -.004, PINE],
			[.071, .061, .064, -.002, MOSS],
			[.128, .064, .072, -.008, MOSS],
			[.219, .072, .075, -.001, MOSS],
			[.236, .076, .08, 0., PINE],
			[.307, .073, .077, 0., PINE],
			[.347, .058, .061, 0., MOSS],
			[.37, 0., 0., 0., MOSS]
		]
	)
	_block(Vector3(s * .068, .181, -.009), Vector3(.011, .031, .027), PINE)
	for i in 2:
		_cord(
			Vector3(s * .08, .157 + i * .019, -.025),
			Vector3(s * .08, .176 + i * .019, .01),
			.004,
			BRASS
		)


func _forearm(s: float):
	_loft(
		[
			[-.024, 0, 0, 0, SKIN],
			[0., .032, .038, 0., PALM],
			[.056, .034, .039, 0., SKIN],
			[.137, .043, .05, 0., SKIN],
			[.167, .049, .054, 0., PALM],
			[.194, .049, .053, 0., SKIN]
		]
	)
	# Turned-back cuffs, with a sunlight-catching selvedge.
	_loft(
		[
			[.155, .046, .052, 0., PINE],
			[.162, .054, .061, 0., KHAKI],
			[.176, .057, .063, -.002, SAGE],
			[.19, .056, .062, -.002, SAGE],
			[.197, .053, .06, 0., PINE],
			[.209, .059, .064, 0., MOSS],
			[.228, .061, .066, .001, MOSS],
			[.236, .055, .06, .002, PINE],
			[.253, .058, .064, 0., MOSS],
			[.28, .052, .058, 0., PINE],
			[.313, .051, .055, 0., MOSS],
			[.345, 0., 0., 0., MOSS]
		]
	)
	if s < 0.:
		_watch()
	else:
		_loft(
			[
				[.025, .034, .039, 0, DARK],
				[.032, .037, .042, 0, HIDE],
				[.051, .038, .043, 0, HIDE],
				[.055, .037, .042, 0, EDGE],
				[.059, .035, .04, 0, DARK]
			]
		)
		_block(Vector3(-.012, .042, -.04), Vector3(.014, .01, .0035), BRASS, .23)
		_button(Vector3(-.012, .042, -.044), .005, DARK)


func _watch():
	_loft(
		[
			[.04, .035, .04, 0, DARK],
			[.045, .038, .043, 0, HIDE],
			[.072, .039, .044, 0, HIDE],
			[.078, .038, .043, 0, EDGE],
			[.083, .036, .042, 0, DARK]
		]
	)
	var at := WATCH_CENTER
	_loft(
		[
			[-.007, .027, .027, 0, DARK],
			[.004, .027, .027, 0, BRASS],
			[.01, .024, .024, 0, FLAX],
			[.011, .021, .021, 0, NIGHT],
			[.011, 0, 0, 0, NIGHT]
		],
		at,
		1.,
		20,
		Basis(Vector3.RIGHT, -PI * .5)
	)
	at.z -= .012
	for i in 12:
		var r := Vector2.from_angle(TAU * i / 12.)
		var toward := Vector3(r.x, r.y, 0)
		_cord(at + toward * .016, at + toward * .02, .0011, FLAX)
	_button(at, .0035, Color("eb5729"))


func _hand(s: float):
	# Four separate curled fingers with staggered lengths and a thumb pad.
	_loft(
		[
			[-.099, 0., 0., 0., PALM],
			[-.088, .021, .043, .001, PALM],
			[-.065, .026, .047, 0., SKIN],
			[-.041, .029, .045, -.002, PALM],
			[-.01, .03, .037, 0., PALM],
			[.02, .025, .03, 0., SKIN]
		]
	)
	for i in 4:
		var length: float = [.079, .086, .078, .062][i]
		var z := -.031 + i * .021
		var at := Vector3(0., -.074, z)
		var axis := Basis(Vector3.BACK, -s * (.06 + i * .055))
		_loft(
			[
				[-length, 0., 0., 0., TOP],
				[-length + .008, .009, .009, .003, TOP],
				[-length * .62, .01, .01, .002, SKIN],
				[-length * .53, .011, .01, .001, PALM],
				[-.012, .013, .011, 0., SKIN],
				[.01, .016, .011, 0., PALM],
				[.022, 0., 0., 0., SKIN]
			],
			at,
			1.,
			9,
			axis
		)
		_button(Vector3(s * .014, -.075, z), .0105, PALM)
	_loft(
		[
			[-.086, 0, 0., 0., TOP],
			[-.078, .012, .013, 0., TOP],
			[-.052, .014, .014, 0., SKIN],
			[-.033, .017, .018, .006, PALM],
			[-.012, .019, .023, .011, PALM],
			[.012, 0., 0., .013, SKIN]
		],
		Vector3(-s * .016, -.022, -.036),
		1.,
		10,
		Basis(Vector3.RIGHT, .39) * Basis(Vector3.BACK, -s * .32)
	)

# Rounded quilts wrapping around the chest. The ridges are separate so the
# sky and lantern catch their piping from a downward, grazing angle.
func _vest():
	const FERN := Color("257267")
	const SHALE := Color("183444")
	const KELP := Color("296056")
	const MINT := Color("59c29b")
	var tiers := [[.135, .178, .155], [.225, .184, .166],
		[.31, .202, .181], [.396, .215, .181], [.47, .213, .169]]
	for i in range(1, tiers.size()):
		var a: Array = tiers[i-1]
		var b: Array = tiers[i]
		_loft([
			[a[0], a[1] - .006, a[2] - .003, -.008, SHADE],
			[a[0] + .007, a[1], a[2], -.008, SHALE],
			[a[0] + .013, a[1] + .002, a[2] + .003, -.008, KELP],
			[b[0] - .021, b[1] + .002, b[2] + .004, -.008, FERN],
			[b[0] - .014, b[1] + .002, b[2] + .004, -.008, MINT],
			[b[0] - .011, b[1] + .002, b[2] + .004, -.008, KELP],
			[b[0] - .005, b[1], b[2], -.008, SHALE],
			[b[0], b[1] - .006, b[2] - .003, -.008, SHADE],
		], Vector3.ZERO, .8, 22)
	for side in [-1., 1.]:
		var from := Vector3(side * .105, .368, -.179)
		var mid := Vector3(side * .126, .468, -.159)
		var to := Vector3(side * .14, .563, -.058)
		for segment in [[from, mid], [mid, to]]:
			var start: Vector3 = segment[0]
			var end: Vector3 = segment[1]
			_cord(start, end, .03, DARK, .012)
			_cord(start + Vector3.FORWARD * .006, end + Vector3.FORWARD * .006, .026, HIDE, .01)
			for x in [-.021, .021]:
				var offset := Vector3(x, 0., -.014)
				_cord(start + offset, end + offset, .0015, EDGE)
		_block(from.lerp(mid, .54) + Vector3.FORWARD * .013, Vector3(.032, .018, .013), BRASS)
		_block(from.lerp(mid, .54) + Vector3.FORWARD * .022, Vector3(.023, .011, .008), DARK)
	for i in range(1, tiers.size()):
		var start: Array = tiers[i - 1]
		var end: Array = tiers[i]
		var low := Vector3(0, start[0], -start[2] - .016)
		var high := Vector3(0, end[0], -end[2] - .016)
		_cord(low, high, .021, SHALE, .008)
		_cord(low + Vector3.FORWARD * .006, high + Vector3.FORWARD * .006, .004, BRASS)
		_button(low.lerp(high, .7) + Vector3.FORWARD * .008, .009, EDGE)


func _bracer(side: float):
	const SEA := Color("297d74")
	const GRASS := Color("85d6ac")
	# Leave room for the watch on the left.
	var end := .085 if side < 0. else .059
	_loft([
		[end, .038, .045, 0., DARK],
		[end + .003, .043, .049, 0., EDGE],
		[end + .011, .043, .05, 0., HIDE],
		[end + .014, .043, .05, 0., BRASS],
		[end + .017, .043, .05, 0., DARK],
		[.132, .05, .055, 0., HIDE],
		[.138, .052, .058, 0., DARK],
		[.145, .052, .058, 0., SEA],
		[.148, .052, .059, 0., GRASS],
		[.155, .053, .06, 0., SEA],
		[.158, .052, .059, 0., DARK],
		[.161, .045, .052, 0., SHADE],
	])
	var center := Vector3(0., .121, -.054)
	for sign_x in [-1., 1.]:
		var corner := center + Vector3(.016 * sign_x, 0., .003)
		_cord(corner, center + Vector3(0., .016, -.002), .002, BRASS)
		_cord(corner, center + Vector3(0., -.016, .002), .002, BRASS)
	_button(center, .007, SEA)

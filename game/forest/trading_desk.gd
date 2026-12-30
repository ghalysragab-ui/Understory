extends Node3D
## Right edge of the landing. Local +Z faces the customer, Y=0 is the
## countertop. All joinery and small wares share one static mesh.
const CENTRE := Vector3(1.55, 1.49, 30.45)
const FACING := -1.18
const SIZE := Vector3(1.6, .94, .76)
const WOOD := 1
const BRASS := 2
const WEAVE := 3
const GLASS := 4
const IRON := Color("1d1a32")
const OAK := Color("844536")
const RIM := Color("be7145")
const GOLD := Color("e49d3d")
const EDGE := Color("ffe69d")
const TEAL := Color("10384a")
const TILTED := Basis(Vector3.RIGHT, -.23)
var _st := SurfaceTool.new()


func setup(world: Node3D) -> void:
	position = CENTRE
	rotation.y = FACING
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_counter()
	_sign()
	_scales()
	_ledger()
	_lamp()
	var stall := MeshInstance3D.new()
	_st.index()
	stall.mesh = _st.commit()
	_st.clear()
	var material := ShaderMaterial.new()
	material.shader = preload("res://forest/trading_desk.gdshader")
	material.set_shader_parameter("ink", preload("res://forest/ink.png"))
	stall.material_override = material
	add_child(stall)
	world.box_at(CENTRE - Vector3.UP * SIZE.y * .5, SIZE, basis)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, part := 0):
	_st.set_normal((b - a).cross(d - a).normalized())
	_st.set_color(tint)
	_st.set_uv2(Vector2(part, 0.))
	for i in [0, 2, 1, 0, 3, 2]:
		_st.set_uv([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN][i])
		_st.add_vertex([a, b, c, d][i])


func _box(at: Vector3, size: Vector3, tint: Color, part := 0, frame := Basis.IDENTITY):
	var ax := [frame.x * size.x * .5, frame.y * size.y * .5, frame.z * size.z * .5]
	for i in 3:
		var u: Vector3 = ax[(i + 1) % 3]
		var v: Vector3 = ax[(i + 2) % 3]
		var p: Vector3 = at + ax[i]
		var q: Vector3 = at - ax[i]
		_quad(p - u - v, p + u - v, p + u + v, p - u + v, tint, part)
		_quad(q - u - v, q - u + v, q + u + v, q + u - v, tint.darkened(.1), part)


func _tube(a: Vector3, b: Vector3, r0: float, r1: float, tint: Color, part := BRASS, n := 8):
	var frame := Quaternion(Vector3.UP, (b - a).normalized())
	var u := frame * Vector3.BACK
	for i in n:
		var v := frame * Vector3.BACK.rotated(Vector3.UP, TAU * (i + 1) / n)
		_quad(a + u * r0, a + v * r0, b + v * r1, b + u * r1, tint, part)
		u = v


func _disc(at: Vector3, radius: float, height: float, tint: Color, part := BRASS):
	var top := at + Vector3.UP * height
	_tube(at, top, radius, radius, tint, part, 12)
	_tube(top, top + Vector3.UP * .0005, radius, .0001, tint, part, 12)


func _counter():
	# Recessed heartwood panels framed in brass-bound columns.
	_box(Vector3(0, -.53, 0), Vector3(1.37, .63, .58), Color("42263a"), WOOD)
	for side: int in [-1, 1]:
		_box(Vector3(0, -.48, .298 * side), Vector3(1.25, .47, .03), OAK, WOOD)
		_box(Vector3(.692 * side, -.48, 0), Vector3(.04, .47, .49), OAK, WOOD)
		for end: int in [-1, 1]:
			var foot := Vector3(.684 * side, 0, .275 * end)
			_box(foot + Vector3.DOWN * .51, Vector3(.127, .86, .127), Color("683133"), WOOD)
			for y in [-.86, -.27]:
				_box(foot + Vector3.UP * y, Vector3(.142, .086, .142), IRON)
				_box(foot + Vector3.UP * y, Vector3(.149, .023, .149), GOLD, BRASS)
	for y in [-.785, -.21]:
		_box(Vector3(0, y, 0), Vector3(1.49, .097, .65), OAK, WOOD)
		_box(Vector3(0, y, 0), Vector3(1.50, .012, .66), RIM)
	_box(Vector3(0, -.135, 0), Vector3(1.52, .089, .69), IRON)
	_box(Vector3(0, -.09, 0), Vector3(1.59, .032, .75), GOLD, BRASS)
	for i in 4:
		_box(Vector3(0, -.037, .19 * (i - 1.5)), Vector3(SIZE.x, .074, .188), OAK, WOOD)
	_box(Vector3(0, -.011, .381), Vector3(SIZE.x, .012, .007), RIM)
	for side: int in [-1, 1]:
		var x := .74 * side
		_box(Vector3(x, -.033, 0), Vector3(.042, .084, .773), GOLD, BRASS)
		for z in [-.335, .335]:
			_disc(Vector3(x, .009, z), .008, .004, IRON, 0)
	# A woven strip runs across the top, folds over the edge and ends in tassels.
	_box(Vector3(0, .003, 0), Vector3(.68, .008, .782), TEAL, WEAVE)
	_box(Vector3(0, -.323, .388), Vector3(.68, .644, .009), TEAL, WEAVE)
	for i in 35:
		var tip := Vector3((i - 17) * .019, -.644, .388)
		_tube(tip, tip + Vector3.DOWN * (.04 + .013 * cos(i)), .008, .004, GOLD, 0, 4)


func _sign():
	var centre := Vector3(0, .292, -.267)
	for side: int in [-1, 1]:
		var base := Vector3(side * .35, 0, -.264)
		_box(base + Vector3.UP * .128, Vector3(.042, .256, .042), OAK, WOOD)
		_disc(base + Vector3.UP * .002, .042, .016, IRON, 0)
		_disc(base + Vector3.UP * .018, .038, .008, GOLD)
	_box(centre, Vector3(.868, .217, .054), IRON, 0, TILTED)
	_box(centre, Vector3(.858, .207, .06), GOLD, BRASS, TILTED)
	_box(centre, Vector3(.838, .186, .066), TEAL, 0, TILTED)
	for side: int in [-1, 1]:
		var pin := centre + TILTED * Vector3(side * .392, 0, .035)
		_box(pin, Vector3(.024, .024, .008), GOLD, BRASS, TILTED.rotated(TILTED.z, PI / 4.))
	var label := Label3D.new()
	var typeface := FontVariation.new()
	typeface.base_font = preload("res://ui/Cinzel.ttf")
	typeface.variation_opentype = {
		TextServerManager.get_primary_interface().name_to_tag("weight"): 640
	}
	label.font = typeface
	label.font_size = 90
	label.pixel_size = .00086
	label.text = "Shop & Market"
	label.modulate = EDGE
	label.outline_size = 0
	label.double_sided = false
	label.basis = TILTED
	label.position = centre + TILTED.z * .034
	add_child(label)


func _scales():
	var base := Vector3(-.531, 0, .037)
	_disc(base, .097, .018, IRON, 0)
	_disc(base + Vector3.UP * .018, .085, .013, GOLD)
	_tube(base + Vector3.UP * .031, base + Vector3.UP * .078, .057, .025, GOLD)
	_tube(base + Vector3.UP * .078, base + Vector3.UP * .462, .018, .011, GOLD)
	_disc(base + Vector3.UP * .365, .026, .019, GOLD)
	var axis := base + Vector3.UP * .428
	_tube(axis - Vector3.BACK * .03, axis + Vector3.BACK * .03, .033, .033, IRON, 0)
	_tube(axis + Vector3.BACK * .03, axis + Vector3.BACK * .045, .032, .0001, GOLD)
	_tube(axis + Vector3.UP * .027, axis + Vector3.UP * .095, .021, .0001, GOLD)
	for side: int in [-1, 1]:
		var tip := axis + Vector3(.127, -.017, 0) * side
		_tube(axis, tip, .018, .009, GOLD)
		var pan := tip + Vector3.DOWN * .241
		for j in 3:
			var wire := Vector3.BACK.rotated(Vector3.UP, TAU * j / 3.)
			_tube(tip, pan + wire * .083, .0022, .0022, EDGE, BRASS, 4)
		_tube(pan - Vector3.UP * .031, pan, .02, .084, GOLD, BRASS, 12)
		_disc(pan, .085, .006, GOLD)
		_disc(pan + Vector3.UP * .006, .078, .001, Color("ad5729"))
		if side > 0:
			_disc(pan + Vector3.UP * .007, .03, .042, IRON, 0)
			_disc(pan + Vector3.UP * .049, .022, .008, GOLD)


func _ledger():
	# Leather cover, two angled leaves meeting in a gutter, ink and ribbon.
	var book := Vector3(0, .016, .116)
	_box(book, Vector3(.464, .017, .31), Color("602138"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 533
	for side: int in [-1, 1]:
		var frame := Basis(Vector3.BACK, side * .067)
		var page := book + Vector3(.111 * side, .025, 0)
		_box(page, Vector3(.218, .026, .288), Color("c28453"), 0, frame)
		_box(page + Vector3.UP * .014, Vector3(.221, .004, .288), Color("fff0bd"), 0, frame)
		for i in 9:
			var line := page + frame * Vector3(-.084, .0165, -.107 + i * .025)
			var hue := Color("96322c") if i == 0 else Color("5e4a49")
			for col in [0., .06, .126]:
				var w := rng.randf_range(.017, .041)
				_box(line + frame.x * (col + w * .5), Vector3(w, .001, .003), hue, 0, frame)
	_box(book + Vector3(.005, .036, .057), Vector3(.017, .003, .239), Color("be372a"))
	# Inkwell and a split turquoise feather.
	var well := Vector3(.412, 0, .09)
	_disc(well, .056, .012, IRON, 0)
	_tube(well + Vector3.UP * .012, well + Vector3.UP * .072, .057, .046, Color("126569"), 0)
	_disc(well + Vector3.UP * .072, .042, .022, GOLD)
	_disc(well + Vector3.UP * .094, .033, .004, IRON, 0)
	var pen := well + Vector3.UP * .365 + Vector3(.042, 0, .065)
	_tube(well, pen, .005, .002, EDGE)
	for i in 12:
		var stem := well.lerp(pen, .36 + i * .049)
		var width := .039 * sin(PI * (i + 1) / 13.)
		for side: int in [-1, 1]:
			var tip := stem + Vector3(side * width, .04, 0)
			_quad(
				stem,
				tip,
				tip + Vector3.UP * .015,
				stem + Vector3.UP * .022,
				Color("0d9e94") if side == 1 else Color("62c991")
			)
	for k in 3:
		var stack := Vector3(.534 + .079 * k, 0., .164 - .057 * (k % 2))
		for j in [4, 7, 2][k]:
			_disc(stack, .037, .008, GOLD.darkened(.14 if j % 2 else 0.))
			stack += Vector3.UP * .009
		_disc(stack, .025, .001, EDGE)
		_box(
			stack + Vector3.UP * .002,
			Vector3(.017, .001, .017),
			GOLD,
			BRASS,
			Basis(Vector3.UP, .785)
		)


func _lamp():
	var base := Vector3(.595, 0, -.197)
	_disc(base, .104, .024, IRON, 0)
	_disc(base + Vector3.UP * .024, .096, .018, GOLD)
	_tube(base + Vector3.UP * .042, base + Vector3.UP * .088, .086, .073, IRON, 0)
	_tube(base + Vector3.UP * .088, base + Vector3.UP * .25, .073, .085, Color.WHITE, GLASS)
	for i in 8:
		var edge := Vector3.BACK.rotated(Vector3.UP, i * TAU / 8.)
		_tube(
			base + edge * .074 + Vector3.UP * .088,
			base + edge * .086 + Vector3.UP * .25,
			.006,
			.006,
			IRON,
			0,
			5
		)
	_disc(base + Vector3.UP * .25, .11, .014, GOLD)
	_tube(base + Vector3.UP * .264, base + Vector3.UP * .326, .107, .037, IRON, 0)
	_disc(base + Vector3.UP * .325, .039, .041, IRON, 0)
	_disc(base + Vector3.UP * .364, .045, .012, GOLD)

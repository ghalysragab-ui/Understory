extends RefCounted
## Small enamel leaves folded across a raised vein. All the painted faces of
## a piece share one surface. Positive Z faces the camera in these local units.

const BRASS := Color("df963c")
const GOLD := Color("ffda79")
const INK := Color("191835")
const IVORY := Color("fff5c4")
const TURQUOISE := Color("69fff1")
const LEAF := Color("078486")
const COPPER := Color("973f1d")

var _mesh := SurfaceTool.new()


func build(sun: bool, centre: bool) -> ArrayMesh:
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	if centre:
		_jewel(Vector3.ZERO, .32, sun)
	elif sun:
		_sunvine()
	else:
		_bloom()
	return _mesh.commit()


func _face(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	_mesh.set_color(tint)
	_mesh.add_vertex(a)
	_mesh.add_vertex(b)
	_mesh.add_vertex(c)


func _radial(angle: float, radius: float, z := 0.) -> Vector3:
	return Vector3(cos(angle) * radius, sin(angle) * radius, z)


func _ring(radius: float, width: float, z: float, colour: Color, twist := 0.) -> void:
	const SIDES := 48
	for i in SIDES:
		var a := i * TAU / SIDES
		var b := (i + 1) * TAU / SIDES
		var x := radius + twist * sin(a * 6.)
		var y := radius + twist * sin(b * 6.)
		var left := _radial(a, x - width, z)
		var right := _radial(b, y + width, z)
		_face(left, _radial(a, x + width, z), right, colour)
		_face(left, right, _radial(b, y - width, z), colour)


func _leaf(start: Vector3, angle: float, length: float, half_width: float, colour: Color) -> void:
	var along := _radial(angle, length)
	var across := _radial(angle + PI * .5, half_width)
	var fold := Vector3.BACK * half_width
	var tip := start + along + fold * .14
	var ridge := start + along * .48 + fold * .65
	for side: float in [-1., 1.]:
		var left := start + along * .31 + across * side
		var right := start + along * .7 + across * side * .74 + fold * .14
		var tint := colour.darkened(.32 if side < 0. else 0.)
		_face(start, left, ridge, tint.darkened(.32))
		_face(left, right, ridge, tint)
		_face(right, tip, ridge, tint.lightened(.14))
		# A hairline of gold follows the central fold.
		var edge := ridge + (left - ridge) * .086 + fold * .04
		_face(start, edge, ridge, BRASS)
		_face(ridge, edge, tip, GOLD)


func _jewel(at: Vector3, radius: float, sun: bool) -> void:
	var colours := (
		[Color("ffb423"), IVORY, Color("fff886"), GOLD, Color("ff7c1d"), COPPER]
		if sun else [TURQUOISE, IVORY, Color("c4ffff"), Color("46dcdf"), LEAF, Color("2784bf")]
	)
	var centre := at + Vector3(-.13, .21, .75) * radius
	for i in 6:
		var a := _radial(i * TAU / 6., radius)
		var b := _radial((i + 1) * TAU / 6., radius)
		a.y *= 1.29
		b.y *= 1.29
		_face(at + a, at + b, centre, colours[i])
		_face(at + a, at + b, at + b * 1.10, GOLD)
		_face(at + a, at + a * 1.10, at + b * 1.10, BRASS)


func _bloom() -> void:
	_ring(.76, .04, -.18, INK)
	_ring(.76, .018, -.16, GOLD)
	for i in 8:
		var a := TAU * i / 8.
		_leaf(_radial(a, .29, -.15), a + .13, .88, .21, LEAF)
		var b := a + TAU / 16.
		_leaf(_radial(b, .24), b - .13, .63, .19, Color("19d7c7"))
		_jewel(_radial(b, 1.01), .052, true)
	_ring(.39, .059, .13, INK)
	_ring(.41, .022, .14, GOLD)


func _sunvine() -> void:
	_ring(.86, .086, -.2, INK, .05)
	_ring(.86, .06, -.17, BRASS, .05)
	_ring(.88, .019, -.15, IVORY, .05)
	_ring(.86, .023, -.12, LEAF, -.05)
	for i in 12:
		var a := i * TAU / 12.
		_leaf(_radial(a, .33, -.1), a, .48 if i % 2 else .73, .115, BRASS)
		if i % 2:
			_leaf(_radial(a, .83), a + .7, .46, .126, LEAF)
		if i % 4 == 3:
			_jewel(_radial(a, .82, .1), .14, false)
	_ring(.36, .08, .07, COPPER)
	_ring(.42, .022, .09, IVORY)

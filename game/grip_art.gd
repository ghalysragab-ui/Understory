extends RefCounted
## The same folded cuff and leather wrist band as the walker, with a
## sculpted, curled hand in the coordinate system of the foreground art.
const Clothes := preload("res://player_mesh.gd")
const WRIST := Vector3(359., 280., 23.)
const SKIN := Clothes.SKIN
const PALM := Clothes.PALM
const TOP := Clothes.TOP
const NAIL := Color("e2996b")
const OUT := Vector3.BACK
# Generated in the disposable Web export only. A fresh walk can use the
# same hand without reading back the sleeve mesh on the first play frame.
const UPRIGHT := "res://hand_upright.res"
const CUPPED := "res://hand_cupped.res"
const RAISED := "res://hand_raised.res"
var _surface := SurfaceTool.new()


func build(cradle := false, sleeve_extension := 0.) -> ArrayMesh:
	var path := ""
	if sleeve_extension == 0.:
		path = CUPPED if cradle else UPRIGHT
	elif not cradle and sleeve_extension == 192.:
		path = RAISED
	if not path.is_empty() and ResourceLoader.exists(path):
		return load(path)
	return build_mesh(cradle, sleeve_extension)


func build_mesh(cradle: bool, sleeve_extension: float) -> ArrayMesh:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wrist := WRIST + Vector3(17, 48, 0) if cradle else WRIST
	_sleeve(wrist, "forearm", sleeve_extension)
	if cradle:
		_cradle(wrist)
	else:
		_upright()
	_surface.index()
	return _surface.commit()


func _upright() -> void:
	# Join the heel of the hand to the wrist, then add the soft pad below
	# the thumb. The palm continues around the far side of the prop.
	_tube([
		[WRIST + Vector3(15, 10, 0), 32., 31., SKIN],
		[WRIST, 35., 32., SKIN],
		[Vector3(339, 270, 19), 42., 34., PALM],
		[Vector3(324, 265, 15), 47., 27., SKIN],
		[Vector3(312, 265, 4), 45., 17., PALM],
		[Vector3(297, 264, -12), 42., 10., SKIN],
		[Vector3(283, 264, -14), 33., 0., SKIN]
	], Vector3.DOWN)
	for i in 4:
		_finger(i)
	_tube([
		[Vector3(360, 284, 31), 14., 11., SKIN],
		[Vector3(343, 265, 39), 22., 17., SKIN],
		[Vector3(338, 247, 46), 19., 16., PALM],
		[Vector3(325, 230, 51), 14., 14., SKIN],
		[Vector3(313, 226, 55), 14., 13., PALM],
		[Vector3(299, 230, 57), 12., 12., PALM],
		[Vector3(288, 236, 57), 11., 10., TOP],
		[Vector3(283, 239, 57), 5., 6., PALM],
		[Vector3(282, 240, 57), 0., 0., SKIN]
	], Vector3(-.45, .9, 0.))
	_tube([
		[Vector3(304, 228, 68), 2., 1., TOP],
		[Vector3(301, 229, 69), 6.7, 1.6, NAIL],
		[Vector3(291, 234, 68), 7., 2., NAIL],
		[Vector3(288, 236, 67), 4., 1., Clothes.FLAX],
		[Vector3(287, 236, 66), 0., 0., TOP]
	], Vector3.DOWN, 8)


# The longer illustrations rest in a cupped hand. The wrist sits below the
# timber, the fingertips curl away from the eye and the thumb overlaps it.
func _cradle(wrist: Vector3) -> void:
	_tube([
		[wrist + Vector3(11, 9, 0), 31., 28., SKIN],
		[wrist, 34., 34., SKIN],
		[Vector3(356, 308, 19), 37., 33., PALM],
		[Vector3(333, 289, 12), 39., 30., SKIN],
		[Vector3(310, 275, 8), 34., 23., PALM],
		[Vector3(283, 259, 5), 29., 19., SKIN],
		[Vector3(262, 246, 3), 21., 11., SKIN],
		[Vector3(251, 236, 0), 5., 0., SKIN]
	], Vector3.DOWN)
	for i in 4:
		var p := Vector3(248 + 21*i, 236 + 12*i, 0.)
		var r: float = [11., 12., 12., 10.][i]
		_tube([
			[p + Vector3(15, 14, 11), r, r, SKIN],
			[p + Vector3(4, 9, 4), r+1., r+1., PALM],
			[p + Vector3(-2, 5, -13), r, r, SKIN],
			[p + Vector3(-1, -9, -33), r, r, SKIN],
			[p + Vector3(8, -29, -44), r, r, SKIN],
			[p + Vector3(22, -50, -44), r-1., r-2., PALM],
			[p + Vector3(28, -55, -41), 0., 0., TOP]
		], Vector3(.9, .45, 0.))
	_tube([
		[Vector3(351, 304, 27), 16., 15., SKIN],
		[Vector3(335, 286, 31), 25., 21., SKIN],
		[Vector3(327, 262, 36), 21., 18., PALM],
		[Vector3(321, 243, 40), 16., 14., SKIN],
		[Vector3(311, 230, 41), 14., 13., PALM],
		[Vector3(290, 218, 39), 13., 11., TOP],
		[Vector3(277, 213, 38), 11., 9., PALM],
		[Vector3(270, 213, 38), 0., 0., SKIN]
	], Vector3(-.45, .9, 0.))
	_tube([
		[Vector3(303, 225, 50), 0., 0., SKIN],
		[Vector3(300, 223, 50), 6.6, 1., TOP],
		[Vector3(287, 216, 49), 7.3, 2., NAIL],
		[Vector3(282, 214, 48), 5., 1., Clothes.FLAX],
		[Vector3(281, 214, 48), 0., 0., TOP]
	], Vector3.DOWN, 8)


func _finger(i: int) -> void:
	var x := 299. - 3. * i
	var y := 234. + 21. * i
	var r: float = [12., 12.5, 11.7, 10.8][i]
	var end: float = x + [8., 12., 7., 3.][i]
	_tube([
		[Vector3(x + 23, y, -8), r, r, SKIN],
		[Vector3(x - 15, y - 3, -16), r, r, SKIN],
		[Vector3(x - 29, y - 4, -8), r, r, PALM],
		[Vector3(x - 34, y - 4, 7), r, r, PALM],
		[Vector3(x - 32, y - 2, 22), r, r, TOP],
		[Vector3(x - 22, y, 34), r, r, PALM],
		[Vector3(x - 10, y + 1, 38), r - 1., r, SKIN],
		[Vector3(end - 4, y + 2, 37), r - 1., r - 2., PALM],
		[Vector3(end, y + 3, 36), r - 3., r - 3., TOP],
		[Vector3(end + 4, y + 3, 35), 0., 0., SKIN]
	], Vector3.DOWN)
	_tube([
		[Vector3(end - 14, y, 48), 0., 0., PALM],
		[Vector3(end - 12, y, 48), r * .48, 1.7, TOP],
		[Vector3(end - 4, y + 1, 47), r * .5, 2., NAIL],
		[Vector3(end - 1, y + 2, 46), r * .4, 1., NAIL],
		[Vector3(end, y + 2, 45), 0., 0., PALM]
	], Vector3.DOWN, 8)


# Separate surface allows supplies to add or remove a wrist guard without
# rebuilding the arm, or losing the hand position of an equipped item.
func build_bracer(cradle := false) -> ArrayMesh:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sleeve(WRIST + Vector3(17, 48, 0) if cradle else WRIST, "bracer")
	_surface.index()
	return _surface.commit()


func _sleeve(wrist: Vector3, layer := "forearm", extension := 0.) -> void:
	var holder := Node3D.new()
	var arm := Clothes.new().attach(holder, layer, 1.)
	var arrays := arm.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var along := Vector3(.757, .653, 0.)
	var frame := Basis(Vector3(-along.y, along.x, 0.), along, -OUT)
	for i in indices:
		var p := points[i]
		var distance := p.y * Clothes.ARM_LENGTH
		# Slight perspective widening toward the elbow.
		var scale := 1040. + 980. * distance
		# Raised supply poses need more cloth below the cuff to reach
		# the bottom of the frame, including on extra-wide displays.
		var cloth := extension * smoothstep(.21, .313, distance)
		p = Vector3(p.x * scale, distance * 1100. + cloth, p.z * scale)
		_vertex(wrist + frame * p, frame * normals[i], colours[i], maxf(0., distance))
	holder.free()


# Sections follow the changing direction of the finger, with a narrower
# crown toward each nail. The normals stay in the uncompressed hand space.
func _tube(path: Array, across: Vector3, sides := 12) -> void:
	var previous := []
	for i in path.size():
		var row: Array = path[i]
		var a: Vector3 = path[maxi(0, i - 1)][0]
		var b: Vector3 = path[mini(path.size() - 1, i + 1)][0]
		var tangent := a.direction_to(b)
		var side := across.slide(tangent).normalized()
		var other := tangent.cross(side)
		var ring := []
		for j in sides:
			var angle := TAU * j / sides
			var s := side * cos(angle)
			var t := other * sin(angle)
			var p: Vector3 = row[0] + s * row[1] + t * row[2]
			ring.append([p, s + t, row[3]])
		if i:
			for j in sides:
				var k := (j + 1) % sides
				for v in [previous[j], previous[k], ring[k], previous[j], ring[k], ring[j]]:
					_vertex(v[0], v[1], v[2], 0.)
		previous = ring


func _vertex(point: Vector3, normal: Vector3, colour: Color, along: float) -> void:
	_surface.set_color(colour)
	_surface.set_normal(normal)
	_surface.set_uv(Vector2(1., along))
	# The small depth range prevents intersections with nearby terrain.
	point.z = 9. + point.z * .31
	_surface.add_vertex(point)

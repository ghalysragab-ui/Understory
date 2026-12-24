extends Node3D
## The eastern tributary is cut directly into the main terrain mesh.
## Coordinates below are relative to the river's east bank at FALL_Z.
const FALL_Z := -86.0
const Brush = preload("res://forest/brush.gd")
const SLATE := Color(0.30, 0.263, 0.44, 0.48)
const BASALT := Color(0.12, 0.163, 0.29, 0.48)


static func shape_bank(dx: float, dz: float, original: float) -> float:
	var flank := absf(dz)
	if dx <= -4.0 or dx >= 17.0 or flank >= 11.0:
		return original
	var influence := smoothstep(-4.0, -1.9, dx) * (1.0 - smoothstep(8.0, 17.0, dx))
	influence *= 1.0 - smoothstep(4.3, 11.0, flank)
	var bed := -0.59 + 2.0 * smoothstep(-0.51, 0.6, dx)
	bed += 2.61 * smoothstep(2.08, 3.63, dx)
	bed += 0.82 * smoothstep(4.1, 8.0, dx)
	bed += smoothstep(1.23, 4.36, flank) * (1.06 + 0.24 * sin(dz + dx * 1.32))
	return lerpf(original, bed, influence)


func setup(world: Node3D) -> void:
	position = Vector3(world.river_x(FALL_Z) + world.half_width(FALL_Z), 0.0, FALL_Z)
	var bank := Brush.new(265)
	var flow := Brush.new(786)
	var spray := Brush.new(680)
	_shelves(world, bank)
	world.fixed(bank, position)

	# Two channels and their lips. No separate simulation or water plane.
	_run(flow, Vector3(6.8, 4.54, 0.21), Vector3(2.85, 4.25, 0), 1.34)
	_run(flow, Vector3(2.56, 1.71, 0), Vector3(-0.05, 1.65, 0), 1.75)
	_drop(
		flow,
		spray,
		Vector3(2.85, 4.25, 0),
		1.65,
		[
			[-1.16, 0.14, 0.89],
			[-0.84, 0.43, 1.27],
			[-0.29, 0.57, 1.19],
			[0.18, 0.32, 1.31],
			[0.67, 0.18, 0.97],
			[1.02, 0.46, 1.08]
		]
	)
	_drop(
		flow,
		spray,
		Vector3(-0.05, 1.65, 0),
		0.0,
		[
			[-1.54, 0.12, 0.72],
			[-1.05, 0.72, 1.19],
			[-0.49, 0.33, 1.12],
			[0.12, 0.18, 0.96],
			[0.64, 0.62, 1.32],
			[1.17, 0.49, 1.13],
			[1.56, 0.17, 0.88]
		]
	)
	_display(flow, world.material(preload("res://forest/cascade.gdshader")))
	var mist: ShaderMaterial = world.material(preload("res://forest/cascade_spray.gdshader"))
	mist.render_priority = 1
	_display(spray, mist)


func _display(brush, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = brush.mesh()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 55
	node.extra_cull_margin = 1.8
	add_child(node)


func _shelves(world, rock) -> void:
	# Each shelf is slightly undercut. Its matching convex hull keeps the
	# player out of the hollow behind the falling water.
	_slab(world, rock, Vector3(3.75, 2.69, 0.0), Vector3(1.02, 1.43, 2.26))
	_slab(world, rock, Vector3(1.24, 0.57, 0.0), Vector3(1.44, 0.96, 2.57))
	for side in [-1.0, 1.0]:
		var skew: float = 0.34 * side
		_slab(world, rock, Vector3(2.33 + skew, 2.79, side * 2.55), Vector3(1.16, 1.97 + skew * 1.65, 1.35))
		_slab(world, rock, Vector3(0.69, 1.31, side * 2.78), Vector3(1.39, 1.42 - skew, 1.34))
		_slab(world, rock, Vector3(-0.61, 0.21, side * 2.71), Vector3(1.08, 0.92 + skew, 1.03))
		_slab(world, rock, Vector3(1.43 + skew, 2.91, side * 3.27), Vector3(1.15, 0.46, 1.13))
		_slab(world, rock, Vector3(-0.11, 1.77 - skew, side * 3.04), Vector3(1.08, 0.43, 1.18))
		for i in 3:
			var p := Vector3(4.22 + i * 1.16, 4.22 + i * 0.18, side * rock.rand(1.9, 2.4))
			_slab(world, rock, p, Vector3(1.26, rock.rand(0.59, 1.32), 1.09))
		for i in 7:
			var scatter := Vector3(rock.rand(-2.7, -1.31), -0.23, side * rock.rand(1.86, 3.22))
			_slab(world, rock, scatter, Vector3(0.79, 0.65, 0.72) * rock.rand(0.52, 1.15))
		_rosette(rock, Vector3(1.86 + skew, 4.66 + skew * 1.65, side * 2.42), 0.82)
		_rosette(rock, Vector3(0.78 + skew, 3.30, side * 3.27), 0.76)
		_rosette(rock, Vector3(-0.51, 2.14 - skew, side * 3.17), 0.55)
		_rosette(rock, Vector3(-1.12, 1.06 + skew, side * 2.39), 0.45)
	# Irregular outriders prevent the small undercuts forming pockets that
	# could pin the player against the cliff.
	_slab(world, rock, Vector3(-0.88, 0.66, -3.68), Vector3(0.98, 1.29, 1.14))
	_slab(world, rock, Vector3(-0.42, 0.53, 3.91), Vector3(1.05, 0.92, 0.96))
	_slab(world, rock, Vector3(0.34, 1.57, 3.63), Vector3(0.84, 1.17, 0.78))
	_slab(world, rock, Vector3(1.51, 3.76, 2.87), Vector3(0.81, 0.64, 0.62))
	_rosette(rock, Vector3(-1.18, 1.89, -3.61), 0.86)
	_rosette(rock, Vector3(1.11, 4.31, 2.79), 0.91)
	# These two stones divide the creek into ribbons at the crests.
	_slab(world, rock, Vector3(3.11, 4.07, 0.51), Vector3(0.44, 0.38, 0.23))
	_slab(world, rock, Vector3(0.2, 1.44, -0.13), Vector3(0.47, 0.43, 0.33))


func _rosette(rock, p: Vector3, radius: float) -> void:
	# Tufts in the narrow seams of the wet stone.
	for i in 11:
		var angle := TAU * i / 11
		var leaf := Color(0.12, 0.55, 0.29, 0.22)
		var extent: float = radius * rock.rand(0.51, 1.23)
		if i % 3 == 0:
			leaf = Color(0.45, 0.68, 0.12, 0.22)
			extent *= 0.65
		rock.leaf(p, angle, extent, extent * 0.20, extent * rock.rand(-0.6, 0.48), leaf, 5)


func _slab(world, rock, center: Vector3, size: Vector3) -> void:
	var base: int = rock.v.size()
	var pigment := BASALT.lerp(SLATE, rock.rand(0, 1))
	var phase: float = rock.rand(-0.29, 0.29)
	var lean: float = rock.rand(-0.26, 0.26)
	var tilt: float = rock.rand(-0.12, 0.12)
	var ribs := PackedFloat32Array()
	for i in 8:
		ribs.append(rock.rand(0.91, 1.08))
	for j in 5:
		var y: float = [-1.0, -0.49, 0.74, 1.0, 1.0][j]
		var r: float = [0.89, 1., 0.83, 0.66, 0.0][j]
		for i in 9:
			var d: Vector3 = rock.radial(TAU * (i + 0.5) / 8.0 + phase)
			var offset := d * r * ribs[i % 8] / 0.91
			offset.z += offset.x * lean
			offset.x += (y - 0.1) * tilt
			if absf(center.z) > 1.8 and j < 4:
				offset.z += 0.09 * cos(phase * 13. + i * PI / 2.0 + j)
				offset.x += 0.13 * sin(phase * 12. + i * PI / 2.0 + j * 0.84)
			offset.y = y + 0.063 * offset.z + 0.026 * offset.x
			var n := (d + Vector3.UP * (1.0 if j >= 3 else 0.14)).normalized()
			var pigment_here := pigment * (1.0 + 0.32 * sin(2.0 * i + 0.71 * j))
			pigment_here.a = pigment.a
			var v := (y + (0.85 if j == 4 else 0.0)) * size.y
			rock.add(center + offset * size, n, size.z * i * 0.85, v, pigment_here)
			if i and j:
				rock.bridge(rock.v.size() - 1, 9)
	var hull := ConvexPolygonShape3D.new()
	hull.points = rock.v.slice(base)
	world.shape_at(hull, position)


func _run(flow, source: Vector3, lip: Vector3, radius: float) -> void:
	for j in 10:
		var t := float(j) / 9
		for i in 13:
			var u := float(i) / 12
			var p := source.lerp(lip, t)
			p.z += (2.0 * u - 1.0) * radius
			p.y += 0.021 * sin(p.z * 9.0 + p.x * 2.0)
			flow.add(p, Vector3.UP, u, t, Color(0, 0, 0, 1))
			if j and i:
				flow.bridge(flow.v.size() - 1, 13)


func _drop(flow, spray, lip: Vector3, pool: float, streams: Array) -> void:
	for stream in streams:
		var center: float = stream[0]
		var width: float = stream[1]
		var throw_x: float = stream[2]
		var phase: float = flow.rand(0.0, 1.0)
		# x = speed * t, y = -g * t² / 2. Short ends bury into the
		# receiving water so the dark channel never shows through the join.
		for j in 15:
			var t := float(j) / 14
			for i in 7:
				var u := float(i) / 6
				var p := lip
				p.x -= t * (throw_x + 0.059 * sin(center * 8 + 6 * u))
				p.x += (u - 0.5) ** 2 * 0.47 + 0.025
				p.y -= (lip.y - pool + 0.075) * t * t + 0.023 * sin(PI * u)
				p.z += center * (1.0 + 0.12 * t) + (u - 0.5) * width * (1.0 + 0.2 * t)
				flow.add(p, Vector3.LEFT, u, t, Color(0, 1, phase, 1))
				if j and i:
					flow.bridge(flow.v.size() - 1, 7)
		var impact := Vector3(lip.x - throw_x, pool + (0.069 if pool > 0 else 0.033), center * 1.12)
		_foam(spray, impact, 0.57 + width)
	_veil(spray, Vector3(lip.x - 1.39, pool, 0))


func _foam(spray, p: Vector3, radius: float) -> void:
	for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var q := p + Vector3(corner.x - 0.5, 0, corner.y - 0.5) * (2.0 * radius)
		spray.add(q, Vector3.UP, corner.x, corner.y, Color.BLACK)
	spray.bridge(spray.v.size() - 1, 2)
	for i in 9:
		var offset := Vector3(spray.rand(-0.18, 0.18), 0, spray.rand(-0.24, 0.24))
		var a := p + offset
		var scale: float = spray.rand(0.018, 0.048)
		var color := Color(spray.rand(0, 1), 1, spray.rand(0, 1), spray.rand(0, 1))
		for axis in [Vector3.UP, Vector3(0.47, 0, 0.52), Vector3(-0.47, 0, -0.52), Vector3.DOWN]:
			spray.add(a + axis * scale, Vector3.UP, 0, 0, color)
		spray.bridge(spray.v.size() - 1, 2)


func _veil(spray, p: Vector3) -> void:
	for j in 4:
		var t := float(j) / 3
		for i in 19:
			var u := float(i) / 18
			var q := p + Vector3(-0.27 * t + sin(u * 12.0) * 0.08, t * 0.82, (u - 0.5) * 5.2)
			spray.add(q, Vector3.LEFT, u, t, Color(0, 0.5, 0, 1))
			if j and i:
				spray.bridge(spray.v.size() - 1, 19)

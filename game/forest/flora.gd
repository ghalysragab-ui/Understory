extends Node3D
## One bent, ribbed mesh per growth habit. Variation is deterministic and local.
## The plants deliberately have no physics bodies.
enum {
	ROSETTE,
	PADDLE,
	PURPLE,
	FERN,
	SEEDLING,
	SEDGE,
	PALM,
	GINGER,
	TUSSOCK,
	PLUME,
	COFFEE,
	ASPLENIUM,
	LILY,
	POLLIA,
	ENSETE,
	ORCHID
}
const CELL := 12.0
const HEIGHT := [0.55, 1.9, 1.35, 1.1, 0.26, 1.35, 2.45, 1.1, 0.59, 1.41, 1.65, 0.74, 0.18, 0.88, 3.2, 1.23]
const REACH := [29.0, 42.0, 33.0, 31.0, 23.0, 29.0, 43.0, 28.0, 28.0, 42., 32., 24., 36., 22., 48., 32.]
const INK := preload("res://forest/flora.gdshader")
const UP := Vector3.UP

# Touch samples share the leaf generators' local space. Only a handful of
# nearby instances are tested, and only bent plants send data to the GPU.
const PROXIMITY_CELL := 5.0
const WIDTH := [
	0.92, 1.48, 1.12, 1.32, 0.19, 0.78, 2.15, 0.73, 0.55, 0.74, 1.26, 0.67, 0.48, 0.52, 2.28, .48
]
const FLEX := [
	0.36, 0.19, 0.22, 0.27, 0.48, 0.23, 0.13, 0.24, 0.41, 0.54, 0.20, 0.42, 0.12, 0.35, 0.11, .39
]
# Segments from feet to knees, knees to hips, hands to chest and torso.
const JOINT_END := [2, 3, 6, 6, 7, 7, 7]
const THICKNESS := [0.107, 0.107, 0.125, 0.125, 0.086, 0.086, 0.218]

var materials: Array[ShaderMaterial] = []
var _cells := {}
var _kind: int
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _uv := PackedVector2Array()
var _pigment := PackedColorArray()
var _indices := PackedInt32Array()
var _medium := PackedInt32Array()
var _coarse := PackedInt32Array()
var _distant := PackedInt32Array()
var _samples: Array[PackedVector4Array] = []
# UV2 stores each rooted frond's pivot relative to its plant. Co-located
# petioles have a millimeter offset to distinguish their facing directions.
var _fan := PackedVector2Array()
var _root := Vector2.ZERO
var _bins := {}
var _batches: Array[MultiMesh] = []
var _instances: Array[Vector3i] = []
var _poses: Array[Transform3D] = []
# Static roots used by habitat, food and shelter probes. Keep the original
# 64-bit reach for comparisons right on a plant's boundary.
var _roots := PackedVector3Array()
var _width := PackedFloat64Array()
var _bends: Dictionary[int, Vector4] = {}
var _velocities: Dictionary[int, Vector2] = {}
var _previous := Vector3.INF
var _travel := Vector2.ZERO
var _last_brush := PackedVector3Array()
var _cooldown := 0.0


func _bin(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / PROXIMITY_CELL), floori(p.z / PROXIMITY_CELL))


# Ground shoots, raised broad leaves, grass/sedges and fleshy root clumps.
# Use the strongest accessible plant in each layer so densely planted
# scenery does not automatically offer the best food to every species.
func _near(p: Vector3) -> Array:
	var result := []
	if not patches.is_empty():
		var offset := Vector2(p.x, p.z)
		var a := Vector2i(((offset - Vector2.ONE * 4.) / 24.).floor())
		var b := Vector2i(((offset + Vector2.ONE * 4.) / 24.).floor())
		for z in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				var key := Vector2i(x, z)
				if patches.has(key):
					result.append(patches[key])
	return result


func forage_at(p: Vector3) -> Vector4:
	var amount := _local_forage(p)
	for plants in _near(p):
		amount = amount.max(plants._local_forage(p))
	return amount


func _local_forage(p: Vector3) -> Vector4:
	var food := Vector4.ZERO
	var low := _bin(p - Vector3(2.4, 0, 2.4))
	var high := _bin(p + Vector3(2.4, 0, 2.4))
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var cell := Vector2i(x, z)
			if not _bins.has(cell):
				continue
			for id in _bins[cell]:
				var pose := _poses[id]
				var d2 := pose.origin.distance_squared_to(p)
				if d2 > 2.4 * 2.4:
					continue
				var form := _instances[id].z
				var radius := minf(2.4, 0.47 + 0.85 * WIDTH[form] * pose.basis.x.length())
				var strength := 1. - smoothstep(0.04, radius * radius, d2)
				if strength <= 0.:
					continue
				match form:
					TUSSOCK, SEDGE, PLUME:
						food.z = maxf(food.z, strength * (1. if form == TUSSOCK else 0.75))
					SEEDLING, ROSETTE, FERN, ASPLENIUM, POLLIA, LILY:
						food.x = maxf(food.x, strength * (0.66 if form == FERN else 1.))
					_:
						var top: float = pose.origin.y - p.y + HEIGHT[form] * pose.basis.y.length()
						var high_leaf := smoothstep(0.55, 1.16, top)
						food.y = maxf(food.y, strength * high_leaf * (0.45 if form == PALM else 1.))
						food.x = maxf(food.x, strength * (1. - 0.74 * high_leaf))
				var root := strength * (1. - smoothstep(0.05, 0.92, d2))
				if form != GINGER and form != PADDLE and form != PURPLE:
					root *= 0.44
				food.w = maxf(food.w, root)
	return food


# A low rosette can conceal a rodent but leaves a taller animal exposed.
func cover_at(p: Vector3, head_height: float) -> float:
	var amount := _local_cover(p, head_height)
	for plants in _near(p):
		amount += plants._local_cover(p, head_height)
	return minf(0.88, amount)


func _local_cover(p: Vector3, head_height: float) -> float:
	var cell := _bin(p)
	var density := 0.
	for z in range(-1, 2):
		for x in range(-1, 2):
			var bin_id := cell + Vector2i(x, z)
			if not _bins.has(bin_id):
				continue
			for index: int in _bins[bin_id]:
				var reach := _width[index]
				if _roots[index].distance_squared_to(p) > reach * reach:
					continue
				var pose: Transform3D = _poses[index]
				var form: int = _instances[index].z
				var crown: float = pose.origin.y + HEIGHT[form] * pose.basis.y.length()
				if crown > head_height:
					density += 0.56 if form != SEDGE else 0.24
					if density >= 0.8:
						return 0.88
	return density


# Test the interior of one full-sized bush at the walker's feet. The outer
# leaf tips can still bend on contact without putting the walker inside.
func in_large_bush(p: Vector3) -> bool:
	if _inside_bush(p):
		return true
	for plants in _near(p):
		if plants._inside_bush(p):
			return true
	return false


func _inside_bush(p: Vector3) -> bool:
	const MARGIN := Vector3(1.6, 0., 1.6)
	var low := _bin(p - MARGIN)
	var high := _bin(p + MARGIN)
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var cell := Vector2i(x, z)
			if not _bins.has(cell):
				continue
			for id in _bins[cell]:
				var form := _instances[id].z
				if form not in [COFFEE, PADDLE, PURPLE]:
					continue
				var pose := _poses[id]
				var height: float = HEIGHT[form] * pose.basis.y.length()
				var delta := p - pose.origin
				if height < 1.5 or delta.y < -.35 or delta.y + 1.25 > height:
					continue
				var radius := minf(MARGIN.x, _width[id] * .55)
				if delta.x * delta.x + delta.z * delta.z <= radius * radius:
					return true
	return false


# Only the plants screening the walker from this observer count. Query the
# rooted instances, including the far side of a streamed patch boundary.
func concealment(at: Vector3, eye_height: float, toward: Vector3) -> float:
	var eye := at + UP * eye_height
	var ray := toward - eye
	var distance := Vector2(ray.x, ray.z).length()
	if distance < .01 or eye_height <= .01:
		return 0.
	ray /= distance # Height change per horizontal metre of sightline.
	var span := minf(distance, 2.4)
	var cover := _screen(eye, eye_height, ray, span)
	for plants in _near(at):
		cover = maxf(cover, plants._screen(eye, eye_height, ray, span))
	return cover


func _screen(eye: Vector3, height: float, ray: Vector3, span: float) -> float:
	var end := eye + ray * span
	var margin := Vector3(1.6, 0., 1.6)
	var low := _bin(eye.min(end) - margin)
	var high := _bin(eye.max(end) + margin)
	var cover := 0.
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var cell := Vector2i(x, z)
			if not _bins.has(cell):
				continue
			for id in _bins[cell]:
				var delta := _roots[id] - eye
				var along := delta.x * ray.x + delta.z * ray.z
				if along < -.64 or along >= span:
					continue
				var form := _instances[id].z
				var rise: float = HEIGHT[form] * _poses[id].basis.y.length()
				if rise < .58 or form == ORCHID:
					continue
				var radius := minf(1.6, _width[id] * .81)
				var depth := maxf(0., along)
				var across := Vector2(delta.x - ray.x * depth, delta.z - ray.z * depth)
				var edge := across.length_squared() / (radius * radius)
				if edge >= 1.:
					continue
				# Open stems beneath high crowns provide less cover than a
				# shrub. A grass seed head reaches above the denser blades.
				var opacity := .94
				match form:
					PLUME:
						rise *= .86
					PALM, ENSETE, SEDGE:
						opacity = .55
				var sight := ray.y * depth - delta.y
				var screen := smoothstep(-.53, .09, (rise - sight) / height)
				screen *= smoothstep(.58, 1.0, rise) * smoothstep(0., .28, sight)
				screen *= smoothstep(-.4 * radius, 0., along) * (1. - smoothstep(.12, 1., edge))
				screen *= 1. - smoothstep(.72 * span, span, depth)
				# Avoid summing a carpet of ankle-high leaves into a wall.
				cover = maxf(cover, opacity * screen)
				if cover >= .94:
					return cover
	return cover


func _probe(p: Vector3, radius: float) -> void:
	_samples[_kind].append(Vector4(p.x, p.y, p.z, radius))


func _contact(pose: Transform3D, kind: int, body: PackedVector3Array, bounds: AABB) -> Vector4:
	var scale_x := pose.basis.x.length()
	# The reach allowance here includes outstretched hands and a long step.
	var reach: float = WIDTH[kind] * scale_x + 1.07
	var offset := pose.origin - body[6]
	if offset.x * offset.x + offset.z * offset.z > reach * reach:
		return Vector4.ZERO

	var pressure := 0.0
	var hit := Vector3.ZERO
	var normal := Vector3.ZERO
	var foot := false
	for sample in _samples[kind]:
		var p := pose * Vector3(sample.x, sample.y, sample.z)
		if not bounds.has_point(p):
			continue
		for j in JOINT_END.size():
			var nearest := Geometry3D.get_closest_point_to_segment(p, body[j], body[JOINT_END[j]])
			var radius: float = THICKNESS[j] + sample.w * scale_x
			var delta := p - nearest
			var depth := 1.0 - delta.length_squared() / (radius * radius)
			if depth > pressure:
				pressure = depth
				hit = p
				normal = delta
				foot = j < 2 and nearest.distance_squared_to(body[j]) < 0.029
	if pressure <= 0.0:
		return Vector4.ZERO

	# A planted foot folds the contacted blade down. Higher contacts push
	# it sideways, away from the limb. Do not pull it towards the camera.
	var side := Vector2(hit.x - pose.origin.x, hit.z - pose.origin.z).normalized()
	var push := Vector2(normal.x, normal.z)
	if foot and not side.is_zero_approx():
		push = side
	elif push.length_squared() < 0.0001:
		push = Vector2(hit.x - body[6].x, hit.z - body[6].z)
	if push.is_zero_approx():
		push = Vector2.RIGHT
	push = push.normalized()
	# A moving limb carries the leaf along briefly. A planted boot keeps
	# pressing down, even as the walker passes over it.
	if not foot:
		push = (push + .54 * _travel).normalized()
	push *= FLEX[kind] * pressure * (1. + .28 * _travel.length())
	return Vector4(push.x, push.y, side.x, side.y)


# joints = left/right foot, left/right knee, left/right hand, pelvis, chest.
# Return a rustle on impact or after substantial movement through a clump.
func interact(delta: float, joints: PackedVector3Array) -> bool:
	var sound := _touch(delta, joints)
	for key: Vector2i in patches:
		var plants = patches[key]
		if (
			plants._bends.is_empty()
			and (
				joints.is_empty()
				or (
					(
						(Vector2(joints[6].x, joints[6].z) - (Vector2(key) + Vector2.ONE * 0.5) * 24.)
						. length_squared()
					)
					> 484.
				)
			)
		):
			continue
		sound = plants._touch(delta, joints) or sound
	return sound


func _touch(delta: float, joints: PackedVector3Array) -> bool:
	var targets: Dictionary[int, Vector4] = {}
	_travel = Vector2.ZERO
	if joints.size() == 8:
		if _previous.distance_squared_to(joints[6]) < 1. and delta > 0.:
			var d := joints[6] - _previous
			_travel = (Vector2(d.x, d.z) / (6.3 * delta)).limit_length()
		_previous = joints[6]
		# Cull samples outside the entire pose before testing the seven capsules.
		var bounds := AABB(joints[6], Vector3.ZERO)
		for joint in joints:
			bounds = bounds.expand(joint)
		bounds = bounds.grow(0.49)
		var center := _bin(joints[6])
		for z in range(-1, 2):
			for x in range(-1, 2):
				var cell := center + Vector2i(x, z)
				if not _bins.has(cell):
					continue
				for id in _bins[cell]:
					var target := _contact(_poses[id], _instances[id].z, joints, bounds)
					if target != Vector4.ZERO:
						targets[id] = target
						if not _bends.has(id):
							_bends[id] = Vector4.ZERO

	else:
		_previous = Vector3.INF

	# Keep the root anchored and carry angular velocity through release.
	# The exact spring response is stable even on long browser frames.
	for id in _bends.keys():
		var touching := targets.has(id)
		var target: Vector4 = targets.get(id, Vector4.ZERO)
		var bend := _bends[id]
		var velocity: Vector2 = _velocities.get(id, Vector2.ZERO)
		var goal := Vector2(target.x, target.y)
		var offset := Vector2(bend.x, bend.y) - goal
		var drag := 42. if touching else 11.
		var omega := 0. if touching else 8. + 13. * float(FLEX[_instances[id].z])
		var fade := exp(-drag * delta)
		var c := cos(omega * delta)
		var s := delta if touching else sin(omega * delta) / omega
		var next := goal + fade * ((c + drag * s) * offset + s * velocity)
		velocity = fade * ((c - drag * s) * velocity - (drag * drag + omega * omega) * s * offset)
		if not touching and next.length_squared() < .000001 and velocity.length_squared() < .0001:
			bend = Vector4.ZERO
			_bends.erase(id)
			_velocities.erase(id)
		else:
			if touching:
				bend = bend.lerp(target, 1. - exp(-22. * delta))
			bend.x = next.x
			bend.y = next.y
			_bends[id] = bend
			_velocities[id] = velocity
		var ref := _instances[id]
		_batches[ref.x].set_instance_custom_data(ref.y, Color(bend.x, bend.y, bend.z, bend.w))

	_cooldown -= delta
	if targets.is_empty():
		_last_brush.clear()
	elif _cooldown <= 0.0:
		for j in joints.size():
			if _last_brush.is_empty() or _last_brush[j].distance_squared_to(joints[j]) > 0.055:
				_last_brush = joints.duplicate()
				_cooldown = 0.19
				return true
	return false


func plant(kind: int, pos: Vector3, scale_factor: float, yaw: float) -> void:
	var key := Vector3i(floori(pos.x / CELL), kind, floori(pos.z / CELL))
	if not _cells.has(key):
		_cells[key] = []
	var lift := 1.0 + sin(yaw * 7.0) * 0.14
	var basis := Basis(UP, yaw).scaled(Vector3(1.0, lift, 1.0) * scale_factor)
	_cells[key].append(Transform3D(basis, pos))


var meshes := []
var patches := {}


func finish(library = null) -> void:
	if library:
		meshes = library.meshes
		_samples = library._samples
	else:
		for kind in HEIGHT.size():
			meshes.append(_make_plant(kind))
	for cell in _cells:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		# Keep the interaction vector separate from vertex pigments in
		# Compatibility, including when the bend is zero.
		batch.use_colors = true
		batch.use_custom_data = true
		batch.mesh = meshes[cell.y]
		batch.instance_count = _cells[cell].size()
		var width: float = WIDTH[cell.y]
		for i in batch.instance_count:
			var pose: Transform3D = _cells[cell][i]
			batch.set_instance_transform(i, pose)
			batch.set_instance_color(i, Color.WHITE)
			batch.set_instance_custom_data(i, Color(0, 0, 0, 0))
			var bin_id := _bin(pose.origin)
			if not _bins.has(bin_id):
				_bins[bin_id] = []
			_bins[bin_id].append(_poses.size())
			_poses.append(pose)
			_roots.append(pose.origin)
			_width.append(width * pose.basis.x.length())
			_instances.append(Vector3i(_batches.size(), i, cell.y))
		_batches.append(batch)
		var stand := MultiMeshInstance3D.new()
		stand.multimesh = batch
		stand.visibility_range_end = REACH[cell.y]
		stand.extra_cull_margin = 0.4
		if cell.y != PADDLE and cell.y != PURPLE:
			stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stand)
	_cells.clear()


func _make_plant(kind: int) -> ArrayMesh:
	_kind = kind
	_samples.resize(HEIGHT.size())
	_samples[kind] = PackedVector4Array()
	_fan.clear()
	_root = Vector2.ZERO
	_points.clear()
	_normals.clear()
	_uv.clear()
	_pigment.clear()
	_indices.clear()
	_medium.clear()
	_coarse.clear()
	_distant.clear()
	match kind:
		ROSETTE:
			for i in 9:
				var f := Vector3.RIGHT.rotated(UP, i * 2.4)
				_root = Vector2(f.x, f.z) * 0.001
				var a := i / 8.0
				var spread := lerpf(0.83, 0.4, a) + 0.06 * sin(i * 4.0)
				var tip := lerpf(0.08, 0.44, a)
				_blade(Vector3(0, -0.04, 0), f, spread, tip, 0.38, 0.224 - 0.07 * a, i)
		PADDLE:
			for i in 7:
				var f := Vector3.RIGHT.rotated(UP, i * 2.4)
				_root = Vector2(f.x, f.z) * 0.11
				var a := i / 6.0
				var base := f * (0.53 - 0.38 * a) + UP * (0.52 + 0.54 * a)
				_stalk(f * 0.11 - UP * 0.1, base, 0.019)
				_blade(base, f, 0.89 - 0.38 * a, 0.07 + 0.76 * a, 0.22, 0.284, i)
		PURPLE, SEEDLING:
			for j in 3 if kind == PURPLE else 1:
				var f := Vector3.RIGHT.rotated(UP, j * 2.25)
				_root = Vector2(f.x, f.z) * 0.001
				var top := f * (0.36 + 0.1 * j) + UP * (1.14 - 0.24 * j)
				if kind == SEEDLING:
					top = Vector3(0.04, 0.2, 0)
				var previous := -UP * 0.08
				for i in 4:
					var side := f.rotated(UP, (1.2 if i % 2 else -1.2) + i * 0.21)
					var start := (-UP * 0.08).lerp(top, 0.50 + i / 6.0)
					_stalk(previous, start, 0.011 if kind == PURPLE else 0.004)
					previous = start
					if kind == SEEDLING:
						_blade(start, side, 0.12, 0.02, 0.044, 0.05, i)
					else:
						_blade(start, side, 0.52, -0.15 + 0.095 * i, 0.15, 0.158, i + j)
		FERN:
			_fern()
		SEDGE:
			_papyrus()
		PALM:
			_raphia()
		GINGER:
			_costus()
		TUSSOCK:
			_tussock()
		PLUME:
			_grass()
		COFFEE, POLLIA:
			_fruit_shrub(kind == POLLIA)
		ASPLENIUM:
			_nest()
		LILY:
			_lily()
		ENSETE:
			_banana()
		ORCHID:
			_orchid()
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _points
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_TEX_UV] = _uv
	data[Mesh.ARRAY_COLOR] = _pigment
	data[Mesh.ARRAY_TEX_UV2] = _fan
	data[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	# Halve the section count, then keep only the blade silhouettes in the haze.
	var lods := {0.007: _coarse, 0.021: _distant}
	if not _medium.is_empty():
		lods[.0036] = _medium
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], lods)
	var ink := ShaderMaterial.new()
	ink.shader = INK
	ink.set_shader_parameter("species", kind)
	mesh.surface_set_material(0, ink)
	materials.append(ink)
	return mesh


func _vertex(p: Vector3, normal: Vector3, u: float, v: float, hue: float, pigment := 0.0) -> void:
	_points.append(p)
	_fan.append(_root)
	_normals.append(normal)
	_uv.append(Vector2(u, v))
	_pigment.append(Color(hue, clampf(p.y / HEIGHT[_kind], 0.0, 1.0), pigment))


# Shared three-point strip, reused on either side of a five-point blade.
func _strip(a: int, b: int, list: PackedInt32Array, step := 1) -> void:
	list.append_array([a, b, a + step, b, b + step, a + step,
		a + step, b + step, a + 2 * step, b + step, b + 2 * step, a + 2 * step])


func _stalk(base: Vector3, end: Vector3, radius: float, keep := true) -> void:
	var segments := ceili(base.distance_to(end) / 0.17)
	for i in segments:
		_probe(base.lerp(end, (1.0 + i) / segments), radius)
	var axis := (end - base).normalized()
	var side := axis.cross(Vector3.FORWARD).normalized()
	var a := _points.size()
	for j in 3:
		var n := side.rotated(axis, TAU * j / 3.0)
		_vertex(base + n * radius, n, 0.0, -1.0, 0.0)
		_vertex(end + n * radius * 0.8, n, 0.0, -1.0, 0.1)
		var b := a + 2 * ((j + 1) % 3)
		var c := a + 2 * j
		var face := PackedInt32Array([c, c + 1, b, b, c + 1, b + 1])
		_indices.append_array(face)
		if _kind in [PADDLE, PURPLE]:
			_medium.append_array(face)
		_coarse.append_array(face)
		if keep and j < 2:
			_distant.append_array(face)


func _blade(
	base: Vector3, f: Vector3, length: float, rise: float, arch: float, width: float, index: int
) -> void:
	var side := f.cross(UP)
	var hue := 0.5 + 0.49 * sin(index * 4.6 + _kind)
	var roll := (hue - 0.5) * (2.5 if _kind == PURPLE else 1.0)
	# The big paddle leaves have a raised shoulder between the midrib
	# and draping edge. Retain the three original samples in the next LOD.
	var large := _kind in [PADDLE, PURPLE, ROSETTE]
	var stride := 5 if large else 3
	var spacing := 2 if large else 1
	var steps := (8 if _kind == PADDLE else 6) * spacing
	var start := _points.size() + spacing
	for j in steps + 1:
		var t := float(j) / steps
		var center := base + f * length * t + UP * (rise * t + 4.0 * arch * t * (1.0 - t))
		var tangent := (f * length + UP * (rise + 4.0 * arch * (1.0 - 2.0 * t))).normalized()
		var axis := side.rotated(tangent, roll * t)
		var n := axis.cross(tangent)
		var w := width * pow(maxf(0.0001, sin(PI * t)), 0.52 if _kind == PADDLE else 0.8)
		if j > 0 and j % spacing == 0:
			_probe(center, minf(w, 0.084))
			if w > 0.15:
				_probe(center + axis * w * 0.78, 0.05)
				_probe(center - axis * w * 0.78, 0.05)
		var a := _points.size()
		var fold := 0.51 if _kind == PURPLE else 0.26
		for column in stride:
			var k := float(column) / spacing - 1.0
			var slope := fold * k
			var drop := absf(k) * fold
			if large:
				# The rims ripple independently and turn back at the point.
				var curl := .056 * sin(24. * t + k * 2.3 + index) + .12 * t * t
				drop = k * k * (fold + curl) - .057 * absf(k)
				slope = 2. * k * (fold + curl)
			var wing := axis * k - n * drop
			_vertex(center + wing * w, (n + axis * slope).normalized(), k, t, hue)
		if j > 0:
			_strip(a - stride, a, _indices)
			if large:
				_strip(a - stride + 2, a + 2, _indices)
				if j % 2 == 0:
					_strip(a - 2 * stride, a, _medium, spacing)
			if j % (spacing * 2) == 0:
				_strip(a - 2 * spacing * stride, a, _coarse, spacing)
	var mid := start + stride * (steps >> 1)
	var tip := start + stride * steps
	_distant.append_array([start, mid - spacing, mid, start, mid, mid + spacing,
		tip, mid + spacing, mid, tip, mid, mid - spacing])


# A segmented rachis with swept pinnae, each individually curved and tapered.
func _fern() -> void:
	for i in 7:
		var f := Vector3.RIGHT.rotated(UP, i * 2.4)
		_root = Vector2(f.x, f.z) * 0.001
		var side := f.cross(UP)
		var length := 1.13 - 0.085 * i
		var rise := 0.18 + 0.13 * i
		var start := -UP * 0.08
		var previous := 0
		for j in range(3, 13):
			var t := j / 12.0
			var p := f * length * t + UP * (rise * t + 1.87 * t * (1.0 - t))
			if j == 3 or j % 2 == 0:
				_stalk(start, p, 0.013 - 0.007 * t, j == 3)
				start = p
			else:
				# Attach between two sampled points on the parabolic arc.
				p -= UP * (1.87 / 144.0)
			var dir := (f * length + UP * (rise + 1.87 * (1.0 - 2.0 * t))).normalized()
			var n := side.cross(dir)
			var size := 0.26 - 0.225 * t * t
			var section := _points.size()
			for k in [-1.0, 1.0]:
				var edge: Vector3 = side * k + 0.53 * dir
				var mid := p + edge * size * 0.40
				var end := p + (edge * 0.81 - n * 0.13) * size
				var tip := p + (edge - n * 0.33) * size
				if j % 2 == 0:
					_probe(end, 0.073)
				var hue := 0.53 + 0.44 * sin(i * 3.8)
				var a := _points.size()
				_vertex(p, n, 0.0, 0.0, hue)
				_vertex(mid + k * dir * 0.069, n, -1.0, 0.40, hue)
				_vertex(mid - k * dir * 0.069, n, 1.0, 0.40, hue)
				_vertex(end + k * dir * 0.042, n, -1.0, 0.81, hue)
				_vertex(end - k * dir * 0.042, n, 1.0, 0.81, hue)
				_vertex(tip, n, 0.0, 1.0, hue)
				_indices.append_array(
					[a, a + 1, a + 2, a + 1, a + 3, a + 2, a + 2, a + 3, a + 4, a + 3, a + 5, a + 4]
				)
				_coarse.append_array([a, a + 1, a + 2, a + 1, a + 5, a + 2])
			# At distance join pairs of pinna tips into one drooping frond.
			if j % 3 == 0:
				if previous:
					_distant.append_array(
						[
							previous + 5,
							section + 5,
							previous,
							section + 5,
							section,
							previous,
							previous,
							section,
							previous + 11,
							section,
							section + 11,
							previous + 11
						]
					)
				previous = section


# Four triangles per tapering, curved strap. Preserve the bent silhouette on
# the middle LOD, and only the long rays and pinnae in the outermost cells.
func _strap(
	base: Vector3, elbow: Vector3, tip: Vector3, width: Vector3, hue: float, pigment := 0.0, keep := true
) -> void:
	var n := width.cross(tip - base).normalized()
	var a := _points.size()
	var shoulder := base.lerp(elbow, 0.48)
	_vertex(base, n, 0.0, 0.0, hue, pigment)
	_vertex(shoulder - width * 0.67, n, -1.0, 0.24, hue, pigment)
	_vertex(shoulder + width * 0.67, n, 1.0, 0.24, hue, pigment)
	_vertex(elbow - width, n, -1.0, 0.55, hue, pigment)
	_vertex(elbow + width, n, 1.0, 0.55, hue, pigment)
	_vertex(tip, n, 0.0, 1.0, hue, pigment)
	_indices.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2, a + 2, a + 3, a + 4, a + 3, a + 5, a + 4])
	var silhouette := PackedInt32Array([a, a + 3, a + 4, a + 3, a + 5, a + 4])
	_coarse.append_array(silhouette)
	if keep:
		_distant.append_array(silhouette)


# Cyperus papyrus. Triangular bare culms topped by sprays of golden spikelets
# with longer, broad involucral bracts falling away beneath each spray.
func _papyrus() -> void:
	for i in 4:
		var side := Vector3.RIGHT.rotated(UP, i * 2.4)
		_root = Vector2(side.x, side.z) * 0.135
		var foot := side * 0.135 - UP * 0.12
		var apex := side * (0.16 + i * 0.082) + UP * (1.27 - 0.16 * i)
		_stalk(foot, apex, 0.024)
		_probe(apex, 0.18)
		for j in 19:
			var ray := Vector3.RIGHT.rotated(UP, j * 2.4 + i)
			var tier := j / 18.0
			var s := 0.32 + 0.049 * cos(11.0 * j)
			var cross_axis := ray.cross(UP).rotated(ray, 0.53 * cos(j * 1.6))
			var elbow := apex + (ray * (0.54 - 0.22 * tier) + UP * (0.14 + tier * 0.47)) * s
			var end := apex + (ray * (1.0 - tier * 0.51) + UP * (tier - 0.26)) * s
			_strap(apex, elbow, end, cross_axis * 0.022, tier, 0.23, j % 3 == 0)
		for j in 4:
			var d := Vector3.RIGHT.rotated(UP, i + 1.61 * j)
			_strap(apex, apex + d * 0.19, apex + d * 0.33 - UP * 0.22, d.cross(UP) * 0.038, 0.34)


# Raphia laurentii, a juvenile clump. Each feather has a long open petiole,
# bowed rachis, and pairs of narrow hanging blades. The new spear is upright.
func _raphia() -> void:
	for i in 6:
		var out := Vector3.RIGHT.rotated(UP, i * 2.4)
		_root = Vector2(out.x, out.z) * 0.09
		var side := out.cross(UP)
		var radius := 1.78 - i * 0.169
		var rise := 0.74 + i * 0.307
		var start := out * 0.09 - UP * 0.145
		for j in range(3, 13):
			var t := j / 12.0
			var p := out * (t * radius) + UP * (t * rise + 3.22 * t * (1.0 - t))
			if j % 3 == 0:
				_stalk(start, p, 0.053 - t * 0.037)
				start = p
			else:
				# Linear chord between adjacent rachis nodes.
				p.y -= 3.22 * 2.0 / 144.0
			var dir := (out * radius + UP * (rise + 3.22 * (1.0 - 2.0 * t))).normalized()
			for k in [-1.0, 1.0]:
				var angle := t * 0.81 + 0.09 * sin(j * 4.1 + i + k)
				var span := (0.46 + 0.14 * sin(t * PI) - 0.21 * t) * (1.0 - 0.045 * i)
				var blade: Vector3 = (side * k + angle * dir).normalized()
				var shoulder := p + blade * span * 0.59 + UP * (0.084 - 0.13 * t)
				var tip := p + blade * span - UP * (0.31 + 0.09 * sin(j * 2.3 + k))
				if j % 2 == 0:
					_probe(shoulder, 0.085)
					_probe(tip, 0.04)
				var width: Vector3 = dir * k * (0.12 - t * 0.048)
				_strap(p, shoulder, tip, width, 0.52 + 0.36 * sin(j + i), 0.0, j % 2 == 0)
	_root = Vector2.ZERO
	_stalk(-UP * 0.11, UP * 1.07, 0.046)
	for k in [-1.0, 1.0]:
		_strap(
			UP * 1.07,
			Vector3(0.02 * k, 1.82, 0.04),
			Vector3(0.11 * k, 2.45, 0.21),
			Vector3(0.06, 0, k * 0.035),
			0.84
		)


# Costus afer. Spiral leaf sheaths, terminal bracts and curled flowers.
func _costus() -> void:
	var p := -UP * 0.09
	for i in 8:
		var dir := Vector3.RIGHT.rotated(UP, i * 1.89)
		var joint := UP * (0.22 + 0.1 * i) + dir * 0.031 + Vector3.RIGHT * (i * 0.022)
		_stalk(p, joint, 0.033 - 0.0018 * i)
		p = joint
		_blade(p, dir, 0.49 - 0.012 * i, -0.12 + 0.031 * i, 0.125, 0.132, i)
	_stalk(p, p + UP * 0.15, 0.039)
	for i in 14:
		var d := Vector3.RIGHT.rotated(UP, i * 2.4)
		var base := p + UP * (0.009 * i)
		var end := base + UP * 0.09 + d * 0.069
		_strap(base, base + d * 0.095 + UP * 0.033, end, d.cross(UP) * 0.057, i / 14.0, 0.54, i % 2 == 0)
	for i in 3:
		var d := Vector3.RIGHT.rotated(UP, i * 2.32)
		var bud := p + UP * (0.09 + i * 0.037)
		var mouth := bud + d * 0.143 + UP * 0.063
		for j in 6:
			var angle := j * TAU / 6.0
			var fold := UP.rotated(d, angle)
			var edge := d.cross(fold) * 0.072
			var lip := 0.107 - 0.018 * cos(angle)
			_strap(
				bud,
				mouth + fold * 0.065,
				mouth + d * 0.025 + fold * lip,
				edge,
				float(j % 2),
				1.0,
				j % 2 == 0
			)


# Sedges of the mineral clearings and thin soils on exposed granite.
func _tussock() -> void:
	for i in 17:
		var d := Vector3.RIGHT.rotated(UP, i * 2.4)
		_root = Vector2(d.x, d.z) * 0.08
		var foot := d * 0.08 - UP * 0.08
		var elbow := d * 0.19 + UP * (0.21 + 0.09 * sin(i * 2.0))
		var end := d * (0.38 + 0.09 * sin(i * 2.0)) + UP * (0.21 + 0.28 * i / 16.)
		_strap(foot, elbow, end, d.cross(UP) * 0.044, 0.86, 0.23 if i % 3 else 0.0, i % 2 == 0)
		if i % 2 == 0:
			_probe(elbow, 0.059)
			_probe(end, 0.037)
	for i in 3:
		var d := Vector3.RIGHT.rotated(UP, i * 2.4)
		_root = Vector2.ZERO
		var tip := UP * (0.47 + 0.08 * i) + d * 0.15
		_stalk(-UP * 0.08, tip, 0.008, false)
		_strap(tip, tip + UP * 0.05, tip + UP * 0.12 + d * 0.03, d.cross(UP) * 0.026, 0.95, 0.23, false)


# Arching grass with airy seed panicles above two heights of folded blade.
func _grass():
	for i in 22:
		var d := Vector3.RIGHT.rotated(UP, i * 2.4)
		var a := 0.5 + 0.5 * sin(7.3 * i)
		_root = Vector2(d.x, d.z) * 0.17
		var base := d * 0.17 - UP * 0.085
		var joint := base + d * (0.08 + 0.11 * a) + UP * (0.84 - 0.34 * a)
		var end := joint + d * (0.12 + 0.34 * a) + UP * (0.42 - 0.59 * a)
		_strap(base, joint, end, d.cross(UP) * 0.037, a, 0., i % 2 == 0)
		_probe(base.lerp(joint, 0.5), 0.044)
		_probe(joint, 0.057)
		if i % 6 != 0:
			continue
		var tip := base + d * 0.27 + UP * (1.43 - 0.32 * a)
		_stalk(base, tip, 0.008)
		for j in 7:
			var q := tip - UP * j * 0.038
			var ray := d.rotated(UP, j * 2.4)
			_strap(
				q,
				q + ray * 0.035 + UP * 0.05,
				q + ray * 0.061 + UP * 0.14,
				ray.cross(UP) * 0.018,
				0.93,
				0.22,
				j % 2 == 0
			)


# A faceted drupe with a highlight on its shoulder. Keep a simpler silhouette
# for the middle LOD and drop individual fruit in distant stands.
func _fruit(p: Vector3, r: float, hue: float):
	var start := _points.size()
	for dir in [UP, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]:
		_vertex(p + dir * r, dir, 0., 0.56 + 0.43 * dir.y, hue, 0.64)
	for j in 4:
		var a := start + 1 + j
		var b := start + 1 + (j + 1) % 4
		_indices.append_array([start, b, a, a, b, start + 5])
		_coarse.append_array([start, b, a])


# Opposite pairs of corrugated coffee leaves and red fruit at the nodes.
# Pollia has clasping leaves and a single upright spray of cobalt berries.
func _fruit_shrub(blue: bool):
	var n := 3 if blue else 5
	for j in n:
		var d := Vector3.RIGHT.rotated(UP, j * 2.4)
		var foot := d * 0.1 - UP * 0.075
		_root = Vector2(foot.x, foot.z)
		var crown := d * (0.08 + j * 0.085) + UP * ((0.71 if blue else 1.42) - 0.127 * j)
		var elbow := foot.lerp(crown, 0.4) + d * 0.13
		_stalk(foot, elbow, 0.021)
		_stalk(elbow, crown, 0.015)
		for i in 4:
			var node := elbow.lerp(crown, i / 3.)
			var out := d.rotated(UP, (i % 2) * 1.55)
			if blue:
				_blade(node, out.rotated(UP, i * 1.35), 0.43, -0.14 + 0.052 * i, 0.131, 0.076, i + j)
			else:
				for k in [-1., 1.]:
					var side: Vector3 = out * k
					var branch := node + side * (0.39 - i * 0.077) + UP * 0.078
					_stalk(node, branch, 0.008, false)
					for leaf in 3:
						var f := side.rotated(UP, (leaf - 1) * 0.97)
						_blade(branch, f, 0.247, 0.035 - 0.07 * leaf, 0.077, 0.073, leaf + i + j)
					for f in 3:
						_fruit(
							(
								node
								+ side * (0.043 + 0.059 * f)
								+ out.cross(UP) * 0.022
								+ UP * (f - 1) * 0.017
							),
							0.038,
							0.6
						)
		if blue:
			_stalk(crown, crown + UP * 0.19, 0.009, false)
			for i in 18:
				var ray := d.rotated(UP, i * 2.4)
				_fruit(crown + UP * i * 0.011 + ray * (0.06 - 0.002 * i), 0.033, 0.45 + 0.39 * sin(i * 3.9))


# Wavy strap fern, with the youngest upright leaves tucked into the rosette.
func _nest():
	for i in 15:
		var dir := Vector3.RIGHT.rotated(UP, i * 2.4)
		_root = Vector2(dir.x, dir.z) * 0.052
		var age := i / 15.
		var roll := dir.cross(UP)
		var a := _points.size()
		for j in 9:
			var u := j / 8.
			var center := (
				dir * (0.052 + u * u * (0.65 - 0.56 * age))
				+ UP * (u * (0.47 + 0.43 * age) + 0.14 * sin(u * PI) - 0.08)
			)
			var width := 0.113 * pow(sin(PI * u) * 0.97 + 0.01, 0.52)
			var axis := roll.rotated(dir, 0.36 * sin(i * 2.17 + u * 12.0))
			var normal := (UP * (u + 0.1) - dir).normalized()
			for k in [-1., 0., 1.]:
				_vertex(center + width * (axis * k + normal * absf(k) * 0.32), normal, k, u, age)
			if j > 0:
				_strip(a + j * 3 - 3, a + j * 3, _indices)
			if j > 0 and j % 2 == 0:
				_strip(a + j * 3 - 6, a + j * 3, _coarse)
				_probe(center, 0.082)
		_strip(a, a + 12, _distant)
		_strip(a + 12, a + 24, _distant)


# Floating pads with a radial notch, a whorl of pointed petals and stamens.
func _lily():
	_probe(Vector3.ZERO, 0.14)
	for j in 3:
		var d := Vector3.RIGHT.rotated(UP, j * 2.4)
		var base := d * 0.24 + UP * (0.006 * j)
		_probe(base, 0.095)
		var a := _points.size()
		_vertex(base, UP, 0., 0., 0.4)
		for i in 15:
			var t := 0.28 + i * 0.407
			var v := d.rotated(UP, t)
			var point := base + v * (0.187 + 0.012 * cos(t * 5.)) + UP * (0.012 + 0.006 * sin(i * 4.1))
			_vertex(point, UP, sin(t) * 0.94, 0.49 - 0.47 * cos(t), 0.28 + 0.22 * j)
			if i:
				_indices.append_array([a, a + i, a + i + 1])
				if i % 2 == 0:
					_coarse.append_array([a, a + i - 1, a + i + 1])
					_distant.append_array([a, a + i - 1, a + i + 1])
	for i in 22:
		var v := Vector3.RIGHT.rotated(UP, i * 2.4)
		var t := i / 22.
		var tip := v * (0.177 - 0.118 * t) + UP * (0.065 + t * 0.091)
		_strap(Vector3.ZERO, tip * 0.54 - UP * 0.018, tip, v.cross(UP) * 0.04, t, 0.96, i % 2 == 0)
	for i in 9:
		var v := Vector3.RIGHT.rotated(UP, i * 2.4)
		_strap(
			UP * 0.04,
			UP * 0.084 + v * 0.024,
			UP * 0.145 + v * 0.032,
			v.cross(UP) * 0.017,
			0.94,
			0.24,
			false
		)


# Ensete with a sheathed pseudostem and torn blades. Serrations split
# vertically off each side of the midrib instead of mirroring a whole leaf.
func _banana():
	for i in 8:
		var d := Vector3.RIGHT.rotated(UP, i * 2.4)
		var side := d.cross(UP)
		var base := d * 0.09 - UP * 0.13
		_root = Vector2(base.x, base.z)
		var top := d * 0.31 + UP * (1.25 + 0.083 * i)
		_stalk(base, top, 0.088)
		var raised := i / 7.
		var last := top
		for j in 11:
			var t := (j + 1) / 11.
			var mid := (
				top
				+ d * (1.76 - 0.86 * raised) * t
				+ UP * (0.74 * sin(PI * t) + t * (-0.57 + 1.83 * raised))
			)
			_stalk(last, mid, 0.019, true)
			for k in [-1., 1.]:
				var span: float = 0.42 * pow(sin((t - 0.05) * PI), 0.51) * (0.91 + 0.09 * sin(i + j * k))
				var wing: Vector3 = (
					k * side * span - UP * span * (0.42 + 0.31 * sin(j * 3. + k)) + d * span * 0.47
				)
				var end: Vector3 = mid + wing
				_strap(
					last,
					last.lerp(mid, 0.5) + wing * 0.63,
					end,
					(mid - last) * 0.64,
					0.36 + 0.52 * raised,
					0.,
					true
				)
				if j % 2 == 0:
					_probe(mid + wing * 0.6, 0.105)
			last = mid


# A terrestrial orchid with alternating, widely spaced flowers on two
# scapes. The frilled lower lip and the upper hood are separate folds.
func _orchid():
	for i in 7:
		var dir := Vector3.RIGHT.rotated(UP, i * 2.4)
		_blade(-UP * .032, dir, .46 - i * .033, .04 + i * .067, .16, .089, i)
	for stem in 2:
		var out := Vector3.RIGHT.rotated(UP, stem * 2.18)
		var last := -UP * .058
		for j in 6:
			var axis := out.rotated(UP, 1.28 if j % 2 else -.94)
			var joint := UP * (.57 - .17 * stem + .112 * j) + out * (.043 + .009 * j * j)
			_stalk(last, joint, .011 - .0011 * j)
			last = joint
			_probe(joint, .068)
			var throat := joint + .093 * axis + UP * .032
			_stalk(joint, throat, .006, false)
			for k in 5:
				var ray := UP.rotated(axis, (k - 2) * 1.14)
				var span := axis.cross(ray) * (.047 if k % 2 else .031)
				_strap(
					throat,
					throat + ray * .059 + axis * .035,
					throat + ray * .125 + axis * .051,
					span,
					.82,
					.5
				)
			_strap(
				throat,
				throat + axis * .043 - UP * .038,
				throat + axis * .13 - UP * .062,
				axis.cross(UP) * .046,
				.8,
				.95
			)

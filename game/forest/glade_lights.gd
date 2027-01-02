extends Node3D
## Small damp-ground clusters. Group by the forest grid, not the camera,
## so a bend in the trail or a saved walk brings back the same cluster.
const Caps := preload("res://forest/caps.gd")
const CELL := 8.
const SIZE := 5
const RADIUS := 750 # 6,000 metres in cells
# These IDs are part of the save format. New sites append to the end.
const BANKS := [
	Vector2(-1.04, 26.8), Vector2(23.6, -9.), Vector2(-31.6, -14.),
	Vector2(-.45, 16.35), Vector2(-23.1, 12.), Vector2(-74.3, 31.4),
	Vector2(-11.55, 9.92), Vector2(20.4, 21.), Vector2(-8.4, -33.)
]
const BANK_KINDS := [Caps.NIGHT, Caps.HEAT, Caps.FOCUS, Caps.QUIET, Caps.ENERGY, Caps.HEAL, Caps.SPEED, Caps.NIGHT, Caps.QUIET]
const SHAPES := [
	Vector3(.92, 1.08, .92), Vector3(1.12, .9, 1.12), Vector3(.86, 1.18, .86),
	Vector3(1.24, .82, 1.24), Vector3(1.06, 1., 1.06), Vector3(1., .94, 1.),
	Vector3(.85, 1.21, .85)
]
const CROWN := Vector3(.021, .245, 0.)
var clusters: Array[Dictionary] = []
var _picked := {}
var _halos: MultiMesh
var _caps: MultiMesh
var _lights: MultiMesh
var _cell := Vector2i.MAX
var _seeded := RandomNumberGenerator.new()
var _forest


func setup(world) -> void:
	_forest = world
	var capacity := SIZE * SIZE + BANKS.size()
	_caps = _batch(_mushroom(), preload("res://forest/cap.gdshader"), capacity * 6)
	_halos = _batch(QuadMesh.new(), preload("res://forest/cap_halo.gdshader"), capacity)
	_lights = _batch(QuadMesh.new(), preload("res://forest/firelight.gdshader"), capacity * 5)
	update_patches(world.player.position)


func _batch(shape: Mesh, shader: Shader, count: int) -> MultiMesh:
	var field := MultiMeshInstance3D.new()
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_custom_data = true
	data.mesh = shape
	data.instance_count = count
	data.visible_instance_count = 0
	field.multimesh = data
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = shader
	field.material_override = paint
	field.extra_cull_margin = 1.8
	add_child(field)
	return data


# Fluted bell, thin turned lip, recessed gills and a curving stalk.
func _mushroom() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 20
	const SHAPE := [
		Vector2(.023,-.046), Vector2(.021, .011), Vector2(.012,.099),
		Vector2(.009,.144), Vector2(.016,.169), Vector2(.045,.165),
		Vector2(.089,.148), Vector2(.095,.144), Vector2(.093,.158),
		Vector2(.081,.192), Vector2(.056,.225), Vector2(.027,.241),
		Vector2(0.,CROWN.y)
	]
	for j in SHAPE.size():
		var row: Vector2 = SHAPE[j]
		var bend := CROWN.x * smoothstep(-.012, .143, row.y)
		for i in SIDES + 1:
			var a := i * TAU / SIDES
			var r := row.x
			tool.set_uv(Vector2(float(i) / SIDES, float(j)))
			tool.set_uv2(Vector2(bend, r / .095))
			tool.add_vertex(Vector3(cos(a) * r + bend, row.y, sin(a) * r))
			if j and i:
				var k := i + j * (SIDES + 1)
				for n in [k-1, k-SIDES-2, k, k, k-SIDES-2, k-SIDES-1]:
					tool.add_index(n)
	return tool.commit()


func sync_harvest(picked: Dictionary) -> void:
	_picked = picked
	_cell = Vector2i.MAX
	update_patches(_forest.player.position)


func _colony(id: int, kind: int, ground: Vector3, first: int) -> int:
	var tint: Color = Caps.COLORS[kind]
	var spin := _seeded.randf() * TAU
	var index := first
	for j in 6:
		var angle := spin + j * 2.4
		var foot := ground
		if j:
			foot = _forest.surface_point(ground + Vector3(cos(angle), 0., sin(angle)) * sqrt(j) * .21)
			if foot.y < .025 or absf(foot.y - ground.y) > .24:
				continue
		var scale := (1.54 - .168 * j) * _seeded.randf_range(.93, 1.06)
		var lean := _seeded.randf_range(-.13, .13) * (1. if not j else 2.)
		var base := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, lean)
		var pose := Transform3D(base * Basis.from_scale(SHAPES[kind] * scale), foot)
		tint.a = kind + _seeded.randf_range(.01, .99)
		_caps.set_instance_transform(index, pose)
		_caps.set_instance_custom_data(index, tint)
		if not j:
			# Keep the interaction target on the actual tallest cap.
			_halos.set_instance_transform(clusters.size(), Transform3D(Basis.IDENTITY, pose * (CROWN * .75)))
			_halos.set_instance_custom_data(clusters.size(), tint)
			clusters.append({"id": id, "at": pose * CROWN, "kind": kind})
		index += 1
	return index


func _near_bank(p: Vector2) -> bool:
	for bank: Vector2 in BANKS:
		if p.distance_squared_to(bank) < 3. * 3.:
			return true
	return false


func update_patches(eye: Vector3) -> void:
	var cell := Vector2i(floori(eye.x / CELL), floori(eye.z / CELL))
	if _cell == cell:
		return
	_cell = cell
	clusters.clear()
	var counts := Vector2i.ZERO
	for i in SIZE * SIZE + BANKS.size():
		var p: Vector2
		var id: int
		var bank := i >= SIZE * SIZE
		if bank:
			p = BANKS[i - SIZE * SIZE]
			if p.distance_squared_to(Vector2(cell) * CELL + Vector2.ONE * 4.) > 22. * 22.:
				continue
			id = i - SIZE * SIZE + 1
			_seeded.seed = i * 29209
		else:
			var key := cell + Vector2i(i % SIZE - 2, i / SIZE - 2)
			if key.x < -RADIUS or key.x >= RADIUS or key.y < -RADIUS or key.y >= RADIUS:
				continue
			id = 101 + (key.y + RADIUS) * RADIUS * 2 + key.x + RADIUS
			_seeded.seed = 2741 + id * 57503
			p = (Vector2(key) + Vector2(_seeded.randf_range(.1, .9), _seeded.randf_range(.1, .9))) * CELL
			if absf(p.x) < 4. and absf(p.y - 30.) < 5.:
				continue
		var ground: Vector3 = _forest.surface_point(Vector3(p.x, 0., p.y))
		var hue := _seeded.randf()
		# Scarcer on dry uplands, still present beyond the central basin.
		var chance := .32 if ground.y < 2.6 else .165
		if ground.y > .075 and not _picked.has(id) and (bank or (_seeded.randf() < chance and not _near_bank(p))):
			var kind: int = BANK_KINDS[id - 1] if bank else Caps.wild_kind(_seeded.randi_range(0, 99))
			counts.x = _colony(id, kind, ground, counts.x)
		if bank or ground.y < 1.4:
			# Picking mushrooms must not move the fireflies around the site.
			_seeded.seed = 12239 + id * 317
			for j in 5:
				var origin := ground + Vector3(_seeded.randf_range(-1.9,1.9), 0., _seeded.randf_range(-1.9,1.9))
				origin.y = maxf(0.,ground.y) + _seeded.randf_range(.52,2.42)
				_lights.set_instance_transform(counts.y, Transform3D(Basis.IDENTITY, origin))
				_lights.set_instance_custom_data(counts.y, Color(_seeded.randf(),_seeded.randf(),hue,1.))
				counts.y += 1
	_caps.visible_instance_count = counts.x
	_lights.visible_instance_count = counts.y
	_halos.visible_instance_count = clusters.size()

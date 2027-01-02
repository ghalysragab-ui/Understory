extends Node3D
## A stilt cabin and L-shaped jetty, level with the original landing. From
## the door each row reads left to right, with a clear central aisle.
signal tier_changed(value: int)
const Art := preload("res://forest/lodge_art.gd")
const CENTRE := Vector3(7.25, .55, 34.5)
const FURNITURE_NAMES := ["Cane chair", "Travel trunk", "Potted palm", "Lantern table"]
const SPOT_NAMES := ["Near left", "Far left", "Near right", "Far right"]
const SPOTS := [
	Vector3(-2.50, 0, 1.51), Vector3(-2.50, 0, -.45),
	Vector3(2.50, 0, 1.51), Vector3(2.50, 0, -.45),
]
const SIZES := [
	Vector3.ZERO, Vector3(.78, 1.02, .70), Vector3(1.02, .53, .55),
	Vector3(.45, 1.14, .45), Vector3(.72, .78, .57),
]

var tier := 0
var _cabin: MeshInstance3D
var _material := ShaderMaterial.new()
var _mounts: Array[Node3D] = []
var _props: Array[StaticBody3D] = []
var _meshes := {}


static func on_boards(pos: Vector3) -> bool:
	if pos.y < CENTRE.y - .07:
		return false
	return (
		(absf(pos.x - CENTRE.x) <= 2.8 and absf(pos.z - CENTRE.z) <= 3.42)
		or (pos.x >= 2.25 and pos.x <= 4.6 and pos.z >= 32.35 and pos.z <= 36.1)
		or (pos.x >= .65 and pos.x <= 2.25 and pos.z >= 34.5 and pos.z <= 36.1)
	)


func inside(player_position: Vector3) -> bool:
	var p := to_local(player_position)
	return absf(p.x) < 3.3 and absf(p.z) < 2.65 and p.y > -.08 and p.y < 2.8


func can_place(spot: int, player_position: Vector3) -> bool:
	if spot < 0 or spot >= SPOTS.size():
		return false
	var p: Vector3 = to_local(player_position) - SPOTS[spot]
	# Largest item's half-diagonal + the walker's radius, including corners.
	return Vector2(p.x, p.z).length_squared() > .9 * .9


func trophy_slots() -> Array[Node3D]:
	return _mounts


# Rebuild only on purchase or slot change. Older exhibits keep their mount
# and follow it to the new shelf. The original cabinet footprint, photo
# panels, furniture anchors and route behind the house remain clear.
func set_tier(value: int) -> void:
	if value == tier or value < 1 or value > Art.SHELVES.size():
		return
	tier = value
	var art := Art.new()
	art.cabin(tier)
	_cabin.mesh = art.finish()
	var rows: Array = Art.SHELVES[tier - 1]
	var count := rows.size() * 6
	while _mounts.size() > count:
		_mounts.pop_back().free()
	while _mounts.size() < count:
		var mount := Node3D.new()
		mount.rotation.y = PI
		add_child(mount)
		_mounts.append(mount)
	for i in count:
		_mounts[i].position = Vector3(i % 6 - 2.5, rows[i / 6], -2.05)
		_mounts[i].scale = Vector3.ONE * Art.SCALES[tier - 1]
	tier_changed.emit(tier)


func setup(world: Node3D) -> void:
	position = CENTRE
	rotation.y = -PI * .5
	_material.shader = preload("res://forest/lodge.gdshader")
	_material.set_shader_parameter("ink", preload("res://forest/ink.png"))
	_material.set_shader_parameter("centre", CENTRE)
	_cabin = _mesh(self, null, 90.)
	set_tier(1)
	var sign := Label3D.new()
	sign.position = Vector3(0, 2.655, 2.864)
	var face := FontVariation.new()
	face.base_font = preload("res://ui/Cinzel.ttf")
	face.variation_opentype = {
		TextServerManager.get_primary_interface().name_to_tag("weight"): 670
	}
	sign.font = face
	sign.font_size = 96
	sign.pixel_size = .00257
	sign.text = "Trophy Cabin"
	sign.modulate = Color("ffe69d")
	sign.outline_size = 0
	sign.double_sided = false
	sign.visibility_range_end = 32.
	add_child(sign)
	for pos in SPOTS:
		var prop := StaticBody3D.new()
		prop.position = pos
		prop.rotation.y = -signf(pos.x) * (PI / 2. + .30 * pos.z)
		prop.add_child(CollisionShape3D.new())
		_mesh(prop, null, 27.)
		add_child(prop)
		_props.append(prop)
	_collisions(world)


func _mesh(parent: Node3D, mesh: Mesh, distance: float) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.material_override = _material
	model.visibility_range_end = distance
	parent.add_child(model)
	return model


func furnish(layout: Array) -> void:
	var occupied := Vector4.ZERO
	for i in _props.size():
		var id := int(layout[i]) if i < layout.size() else 0
		var prop := _props[i]
		var collider: CollisionShape3D = prop.get_child(0)
		var model: MeshInstance3D = prop.get_child(1)
		if id <= 0 or id >= SIZES.size():
			collider.shape = null
			model.mesh = null
			continue
		occupied[i] = id
		if not _meshes.has(id):
			var art := Art.new()
			art.furniture(id)
			_meshes[id] = art.finish()
		if model.mesh == _meshes[id]:
			continue
		model.mesh = _meshes[id]
		var box := BoxShape3D.new()
		box.size = SIZES[id]
		collider.position.y = box.size.y * .5
		collider.shape = box
	_material.set_shader_parameter("furnishings", occupied)


func _collisions(world: Node3D) -> void:
	# The platform skirt stops swimmers getting wedged below the floor.
	world.box_at(Vector3(3.425, -.25, 34.225), Vector3(2.35, 1.60, 3.75))
	world.box_at(Vector3(1.45, -.25, 35.3), Vector3(1.6, 1.60, 1.6))
	world.box_at(Vector3(3.425, .96, 32.43), Vector3(2.35, .82, .12))
	world.box_at(Vector3(2.625, .96, 36.02), Vector3(3.95, .82, .12))
	world.box_at(to_global(Vector3(0, -.8, 0)), Vector3(6.84, 1.6, 5.56), basis)
	world.box_at(to_global(Vector3(0, .5, -2.05)), Vector3(6.15, 1, .89), basis)
	world.box_at(to_global(Vector3(0, 1.60, -2.65)), Vector3(6.6, 3.20, .17), basis)
	world.box_at(to_global(Vector3(0, 2.77, 2.65)), Vector3(2.15, .96, .26), basis)
	for side in [-1., 1.]:
		world.box_at(to_global(Vector3(3.3 * side, 1.53, 0)), Vector3(.18, 3.06, 5.4), basis)
		world.box_at(to_global(Vector3(2.16 * side, 1.6, 2.65)), Vector3(2.34, 3.2, .22), basis)
		# Pitch the collision planes with the roof so the rain rays land on the shingles.
		var slope := Basis(Vector3.BACK, -side * atan(.45))
		world.box_at(to_global(Vector3(1.90 * side, 3.575, 0)), Vector3(4.19, .16, 6.55), basis * slope)

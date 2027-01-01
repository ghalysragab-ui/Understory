extends RefCounted
## Pigments use a joint's own rest coordinates. The four colors belong to
## the generated print, independently of species, pose and equipment.
const BONUS := [16, 12, 8, 4]
const NAMES := ["Pink", "Blue", "Coral", "Mint"]
const COLORS := [Color("ff90df"), Color("74caff"), Color("ff9071"), Color("82ffbf")]


static func layout(individual: int, span: float) -> Vector4:
	var bits := hash(individual ^ 0x2D51B)
	var u := ((bits & 255) + .5) / 256.
	var v := (((bits >> 8) & 255) + .5) / 256.
	return Vector4(4.1 / maxf(span, .00001), u, v, floorf(u * 4.))


static func dress(rig, individual: int) -> void:
	# Source rigs include both millimetre and metre meshes. Choose a print
	# size once, before growth and presentation scale are applied.
	var span := 0.
	for mesh in rig._meshes:
		if mesh:
			span = maxf(span, mesh.get_aabb().get_longest_axis_size())
	rig._material.set_shader_parameter("patch_layout", layout(individual, span))


# Keep this tile and its irregular edge in sync with patches.gdshaderinc.
# Called only for an existing paint sample. Unprinted coat has no bonus.
static func at(point: Vector3, pattern: Vector4) -> int:
	if pattern.x <= 0. or not point.is_finite():
		return -1
	var p := point * pattern.x
	var uv := Vector2(.74 * p.x + p.z + .26 * p.y, p.y - .28 * p.z - .53 * p.x)
	uv += Vector2(pattern.y, pattern.z)
	uv += .095 * Vector2(sin(uv.y * 4.3 + p.x), sin(uv.x * 3.6 - p.z))
	uv.x += .5 * posmod(floori(uv.y), 2)
	var cell := uv.floor()
	var d := uv - cell - Vector2(.5, .5)
	var radius := d.length() + .032 * sin(14. * d.x + p.y) * cos(13. * d.y - p.x)
	if radius > .292:
		return -1
	return posmod(int(cell.x) + 2 * int(cell.y) + int(pattern.w), 4)

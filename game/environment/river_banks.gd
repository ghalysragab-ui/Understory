extends MeshInstance3D
## A single depth-tested belt closes the gap between the streamed trees and
## the sky beyond broad reaches of the river. No extra trees or colliders.
const BANKS := preload("res://environment/river_banks.gdshader")
var _world: Node3D
var _banks := ShaderMaterial.new()


func setup(world: Node3D):
	_world = world
	var band := CylinderMesh.new()
	band.top_radius = 48.
	band.bottom_radius = 48.
	band.height = 46.
	band.rings = 0
	band.radial_segments = 96
	band.cap_top = false
	band.cap_bottom = false
	mesh = band
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_banks.shader = BANKS
	_banks.set_shader_parameter("ink", preload("res://forest/ink.png"))
	_banks.render_priority = 2
	material_override = _banks
	_process(0.)


func _process(_delta: float):
	var eye: Vector3 = _world.player.camera.global_position
	if absf(eye.z) <= 192. or absf(eye.x) >= 148. or eye.y >= 39.:
		visible = false
		return
	var offset: float = eye.x - _world.river_x(eye.z)
	var width: float = _world.half_width(eye.z)
	var bank := absf(offset) - width
	var amount := smoothstep(192., 269., absf(eye.z)) * (1. - smoothstep(9., 42., bank))
	amount *= 1. - smoothstep(21., 39., eye.y)
	visible = amount > .001
	if visible:
		global_position = Vector3(eye.x, 5., eye.z)
		_banks.set_shader_parameter("amount", amount)
		_banks.set_shader_parameter("crossing", Vector2(offset, width))

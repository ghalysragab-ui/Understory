extends RefCounted
## A separate visual layer. Only a figure is created, with no controller,
## collision shape, wildlife ID, journal record or interaction.
const Animal := preload("res://fauna/animal.gd")
const H := Animal.H
const GHOST := preload("res://ui/apparition.gdshader")
const VISITORS := [H.HORNBILL, H.OKAPI, H.LEOPARD, H.TURACO, H.ELEPHANT]
const SIZES := [4.5, 1.16, 1.85, 5.5, .84]
const PERIOD := 6.
# Scale displacement only. Colours, fade times and the six-second visits stay in sync.
const MOTION := .9
var _materials := {}
var _pass := -1
var _guest
var _dye := ShaderMaterial.new()
var _direction: Vector3
var _cross: Vector3


func _init() -> void:
	_dye.shader = GHOST


func _retire() -> void:
	if is_instance_valid(_guest):
		_guest.hide()
		_guest.queue_free()
	_guest = null


func clear(world) -> void:
	_retire()
	_pass = -1
	for ink in _materials:
		ink.set_shader_parameter("mirage", Vector4.ZERO)
	_materials.clear()
	if is_instance_valid(world) and is_instance_valid(world.shoals):
		world.shoals.magnify(0.)


# Keep the real rigs, positions and interaction distances intact. Only
# the vertices displayed by the living animals' private materials grow.
func _magnify(world, amount: float) -> void:
	var eye: Vector3 = world.player.camera.global_position
	var nearby := {}
	for group in [world.wildlife.active, world.river_life.active]:
		for a in group:
			if not a.rig or not a.visible:
				continue
			var pivot: Vector3 = a.global_position
			var d := pivot.distance_squared_to(eye)
			if d > 40. * 40.:
				continue
			var scale := amount * (1. - smoothstep(27. * 27., 40. * 40., d))
			var ink: ShaderMaterial = a.rig._material
			ink.set_shader_parameter("mirage", Vector4(pivot.x, pivot.y, pivot.z, scale))
			nearby[ink] = true
	for ink in _materials:
		if not nearby.has(ink):
			ink.set_shader_parameter("mirage", Vector4.ZERO)
	_materials = nearby
	world.shoals.magnify(amount)


func _arrive(world, slot: int, i: int) -> void:
	_retire()
	_pass = slot
	var camera: Camera3D = world.player.camera
	_cross = camera.global_basis.x * (1. if slot % 2 == 0 else -1.)
	_direction = -camera.global_basis.z * (6.2 + .58 * sin(3.73 * slot))
	_guest = Animal.model(VISITORS[i])
	_guest.name = "Apparition"
	_guest.scale *= SIZES[i]
	for mesh in _guest.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _dye
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(_guest)
	_guest.global_rotation.y = atan2(-_cross.x, -_cross.z) + .34


func show_at(world, t: float, strength: float) -> void:
	var pulse := .84 + .29 * MOTION * sin(2.36*t)
	_magnify(world, strength * pulse)
	# The path follows the walk but holds its original compass direction.
	# A sprint cannot outrun the vision, though you can turn away.
	var slot := floori(t / PERIOD)
	var i := slot % VISITORS.size()
	if slot != _pass:
		_arrive(world, slot, i)
	var progress := fposmod(t, PERIOD) / PERIOD
	var bird: bool = VISITORS[i] in H.BIRDS
	var rise := .35 if bird else -1.2
	var amplitude := .53 * MOTION
	var turn := (progress - .5) * 15. * MOTION
	var anchor: Vector3 = world.player.camera.global_position + _direction
	_guest.global_position = anchor + _cross * turn + Vector3.UP * (rise + amplitude * sin(t*1.86))
	_guest.animate(t, 6.8*t, .76, .22, 1. if bird else 0.)
	_dye.set_shader_parameter("centre", _guest.global_position)
	_dye.set_shader_parameter("phase", t*1.42)
	var opacity := smoothstep(.06, .33, progress) * smoothstep(0., .3, 1. - progress)
	_dye.set_shader_parameter("strength", opacity * strength)
	_guest.visible = opacity * strength > .005

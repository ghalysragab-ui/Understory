extends MeshInstance3D
## A charge that breaks off kicks up a fan of river leaves. Keep the fan
## in the clearing, so it stays behind when the player turns or steps back.
const COLOURS := [Color("79f8d7"), Color("ffb854"), Color("23ad9e"), Color("eb787f")]
const LIFE := .94
var _sheet := ImmediateMesh.new()
var _time := 0.
var _size := 1.


func _ready() -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = paint
	mesh = _sheet
	hide()
	set_process(false)


func scatter(resident, player) -> void:
	global_position = resident.global_position.lerp(player.global_position, .34)
	rotation.y = resident.rotation.y
	_size = clampf(resident.global_position.distance_to(player.global_position) * .64, .52, 1.25)
	_time = 0.
	show()
	set_process(true)
	_process(0.)


func _process(delta: float) -> void:
	_time += delta
	_sheet.clear_surfaces()
	if _time >= LIFE:
		hide()
		set_process(false)
		return
	_sheet.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 26:
		var t := clampf((_time - .018 * (i % 5)) / .85, 0., 1.)
		var side := -1. if i % 2 else 1.
		var a := i * 2.4
		var rise := (.8 + .25 * cos(a)) * _size * 4. * t * (1. - t)
		var spread := .16 + (1.12 + .41 * sin(a)) * (1. - (1. - t) ** 3)
		var centre := Vector3(side * spread * _size, .045 + rise, (.08 + .66 * t) * cos(1.8 * a))
		var axis := Vector3(side, .8 - 2. * t, sin(a)).normalized()
		var roll := a + 9. * t
		var tint: Color = COLOURS[i % COLOURS.size()]
		var length := (.043 + .012 * (i % 4)) * _size * smoothstep(0., .10, t) * (1. - smoothstep(.48, 1., t))
		var fold := centre + Vector3.UP * length * .18
		for wing in [-1., 1.]:
			var edge: Vector3 = centre + axis.cross(Vector3(0., sin(roll), cos(roll))) * (length * .46 * wing)
			_sheet.surface_set_color(tint if wing > 0. else tint.darkened(.42))
			_sheet.surface_add_vertex(centre - axis * length)
			_sheet.surface_add_vertex(fold)
			_sheet.surface_add_vertex(edge)
			_sheet.surface_add_vertex(fold)
			_sheet.surface_add_vertex(edge)
			_sheet.surface_add_vertex(centre + axis * length)
	_sheet.surface_end()

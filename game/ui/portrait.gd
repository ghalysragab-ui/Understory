extends SubViewport
## Isolated field-journal portrait. Draw once per pose, including after
## dragging to turn. No AI, idle animation or per-frame redraw.
const Animal := preload("res://fauna/animal.gd")
const H := Animal.H
const SIZE := Vector2i(1040, 440)
var _lens := Camera3D.new()
var _pivot := Node3D.new()
var _angle := 0.
var ground := .9
var span := .5


func _ready() -> void:
	own_world_3d = true
	transparent_bg = true
	size = SIZE
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	gui_disable_input = true
	_lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	_lens.near = .001
	_lens.far = 100.
	add_child(_lens)
	add_child(_pivot)


func show_record(kind: int, record: Dictionary) -> void:
	for model in _pivot.get_children():
		model.free()
	var id := String(record.id).get_slice("/", 1).to_int()
	var model := Animal.model(kind, Animal.traits_for(id), record.young)
	model._material.set_shader_parameter("morph", Animal.Appearance.TINT[Animal.Appearance.morph(id)])
	model._material.set_shader_parameter("journal_portrait", true)
	model.appetite = 0.
	model.animate(.86, 1.37, .31 if kind in H.FISH else 0., .38, 1. if kind in H.BATS else 0.)
	_pivot.add_child(model)
	_angle = -2.7 if kind in H.BATS else (-1.65 if kind in H.FISH else -2.03)
	turn(0.)


func turn(delta: float) -> void:
	_angle += delta
	_pivot.basis = Basis(Vector3.RIGHT, .12) * Basis(Vector3.UP, _angle)
	var box := _bounds(_pivot, Transform3D.IDENTITY)
	var aspect := float(SIZE.x) / SIZE.y
	_lens.size = maxf(.01, maxf(box.size.y * 1.14, box.size.x * 1.19 / aspect))
	var center := box.get_center()
	_lens.position = Vector3(center.x, center.y, box.end.z + 1.)
	ground = .5 + .5 * box.size.y / _lens.size
	span = box.size.x / (_lens.size * aspect)
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _bounds(node: Node3D, frame: Transform3D) -> AABB:
	frame *= node.transform
	var result := AABB()
	if node is MeshInstance3D and node.mesh:
		result = frame * node.mesh.get_aabb()
	for child in node.get_children():
		if child is Node3D and child.visible:
			var box := _bounds(child, frame)
			if box.has_surface():
				result = box if not result.has_surface() else result.merge(box)
	return result

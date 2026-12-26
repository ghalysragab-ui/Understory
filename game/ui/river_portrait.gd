extends "res://ui/portrait.gd"
## The journal borrows the live geometry, with no animal AI or swimming
## simulation. The existing portrait viewport handles framing and rotation.
const Notes := preload("res://fauna/river_notes.gd")
const Giant := preload("res://fauna/river_giants.gd")


func show_record(kind: int, record: Dictionary) -> void:
	for model in _pivot.get_children():
		model.free()
	if kind < Notes.HIPPO:
		var specimen := MeshInstance3D.new()
		specimen.mesh = Notes.Schools.SCALES.new().build(kind)
		_pivot.add_child(specimen)
		_angle = -1.7
	else:
		var giant := Giant.new()
		giant.setup(kind == Notes.HIPPO, record.young, 642 + kind)
		giant._material.set_shader_parameter("journal_portrait", true)
		giant.pose(.42, .18, .13, 0.)
		_pivot.add_child(giant)
		_angle = -1.99 if kind == Notes.HIPPO else -1.86
	turn(0.)

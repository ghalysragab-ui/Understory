extends RefCounted
## Enamel medallions shared by the landing and the pack.
const S := preload("res://supplies.gd")
const INK := Color("081e2a")
const BRASS := Color("c89a5a")
const GOLD := Color("ffdd86")
const PAPER := Color("fff0ce")
const LEATHER := Color("924a35")
const GREEN := Color("167269")
const JADE := Color("5cdac1")
const PEARL := Color("d2eff3")
const RED := Color("ed705d")


static func _shape(ui: Control, at: Vector2, coords: Array, fill: Color, line := Color.TRANSPARENT) -> void:
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(at + Vector2(coords[i], coords[i + 1]))
	ui.draw_colored_polygon(points, fill)
	if line.a > 0.:
		points.append(points[0])
		ui.draw_polyline(points, line, 1.2, true)


static func paint(ui: Control, id: int, at: Vector2) -> void:
	ui.draw_circle(at, 24., INK, true, -1., true)
	ui.draw_arc(at, 24., 0, TAU, 40, BRASS, 1.1, true)
	match id:
		S.BANDAGE:
			_shape(ui, at, [-18, 1, 6, -10, 15, 2, -12, 14], PAPER, GOLD)
			_shape(ui, at, [-12, -1, -7, -3, -1, 9, -6, 11], Color("d5996f"))
			for y in [7, 3, -1]:
				_shape(ui, at + Vector2(8, y), [-10, -3, 9, -3, 9, 1, 6, 5, -6, 5, -10, 1], Color("c88161"), PAPER)
			ui.draw_circle(at + Vector2(8, -4), 9.6, PAPER, true, -1., true)
			ui.draw_arc(at + Vector2(8, -4), 6.8, -.2, TAU - .5, 20, BRASS, 1.5, true)
			ui.draw_circle(at + Vector2(8, -4), 3., LEATHER, true, -1., true)
		S.AID:
			ui.draw_rect(Rect2(at + Vector2(-6, -14), Vector2(12, 7)), GOLD, false, 2.)
			_shape(ui, at, [-16, -6, -13, -9, 13, -9, 16, -6, 16, 10, 13, 13, -13, 13, -16, 10], LEATHER, GOLD)
			_shape(ui, at, [-15, -6, -12, -8, 12, -8, 15, -6, 15, 2, -15, 2], RED)
			ui.draw_rect(Rect2(at + Vector2(-2, -5), Vector2(4, 14)), PAPER)
			ui.draw_rect(Rect2(at + Vector2(-7, 0), Vector2(14, 4)), PAPER)
		S.BRACERS:
			for side in [-1, 1]:
				var base := at + Vector2(8 * side, side * 2)
				_shape(ui, base, [-6, -11, 0, -14, 6, -11, 5, 10, 0, 13, -5, 10], LEATHER, GOLD)
				for y in [-7, 6]:
					ui.draw_rect(Rect2(base + Vector2(-6, y), Vector2(12, 3)), BRASS)
				_shape(ui, base, [-3, 0, 0, -4, 3, 0, 0, 4], JADE)
		S.VEST:
			_shape(ui, at, [-14, -12, -6, -16, 0, -9, 6, -16, 14, -12, 11, -2, 14, 12, 0, 16, -14, 12, -11, -2], GREEN, GOLD)
			for side in [-1, 1]:
				for y in [-4, 3, 10]:
					ui.draw_line(at + Vector2(2 * side, y), at + Vector2(10 * side, y - 4), JADE, 1.6, true)
			ui.draw_line(at + Vector2(0, -9), at + Vector2(0, 14), GOLD, 2.)
		S.BRIAR:
			_shape(ui, at, [-3, 1, 4, -12, 17, -16, 2, 5], PEARL, JADE)
			_shape(ui, at, [-2, 1, 4, -12, 17, -16], Color("7491b9"))
			_shape(ui, at, [-6, 3, -2, 7, -11, 17, -16, 13], LEATHER, GOLD)
			ui.draw_line(at + Vector2(-8, -2), at + Vector2(5, 9), GOLD, 3., true)
			ui.draw_circle(at + Vector2(-10, 11), 1.8, JADE, true, -1., true)

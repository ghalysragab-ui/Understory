extends Control
const Trade := preload("res://trade.gd")
const INK := Color("07192a")
const BRASS := Color("d3b785")
const GOLD := Color("ffe8a5")
const PAPER := Color("fff3d1")
const AQUA := Color("80dfc7")
const MUTED := Color("abcdca")


func _panel(rect: Rect2, fill: Color, line: Color, cut := 7.0, weight := 1.0) -> void:
	var a := rect.position
	var b := rect.end
	var corners := PackedVector2Array(
		[
			a + Vector2(cut, 0),
			Vector2(b.x - cut, a.y),
			Vector2(b.x, a.y + cut),
			b - Vector2(0, cut),
			b - Vector2(cut, 0),
			Vector2(a.x + cut, b.y),
			Vector2(a.x, b.y - cut),
			a + Vector2(0, cut)
		]
	)
	draw_colored_polygon(corners, fill)
	if line.a > 0:
		corners.append(corners[0])
		draw_polyline(corners, line, weight, true)


func _text(at: Vector2, content: String, px: int, color: Color, width := -1.0) -> void:
	draw_string(
		ThemeDB.fallback_font,
		at,
		content,
		HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT,
		width,
		px,
		color
	)


func _key(at: Vector2, width: float, label: String) -> void:
	_panel(Rect2(at, Vector2(width, 26)), Color("153546"), Color("49717a"), 4)
	_text(at + Vector2(0, 18), label, 14, PAPER, width)


func _badge(item: int, at: Vector2, factor := 1.) -> void:
	var color := AQUA if item == 1 else GOLD
	var radius := 27. * factor
	draw_circle(at, radius, Color("092031"), true, -1, true)
	draw_arc(at, radius, 0., TAU, 40, BRASS, 1.2, true)
	if item == 3:
		_panel(Rect2(at - Vector2(16, 19) * factor, Vector2(32, 38) * factor),
				Color("a95637"), GOLD, 3)
		draw_line(at + Vector2(-9, -18) * factor, at + Vector2(-9, 18) * factor, GOLD, 2)
		for i in [-7, 0, 7]:
			draw_line(at + Vector2(-4, i) * factor, at + Vector2(10, i) * factor, GOLD, 1.5)
		return
	var count := 6 if item == 1 else 9
	for i in count:
		var axis := Vector2.UP.rotated(i * TAU / count)
		var side := axis.orthogonal() * factor * (5. if item == 1 else 3.)
		var point := at + axis * radius * .48
		draw_colored_polygon([at, point + side, at + radius * axis * .91, point - side],
				color if i % 2 == 0 else color.darkened(.23))
	draw_circle(at, 7. * factor, INK, true, -1., true)
	draw_circle(at, 4. * factor, PAPER, true, -1., true)

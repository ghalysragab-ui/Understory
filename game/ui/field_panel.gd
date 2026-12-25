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
	if item in [1, 2]:
		draw_arc(at + Vector2(5, 0) * factor, 20 * factor, PI * .57, PI * 1.43, 16, color, 3. * factor, true)
		draw_line(at + Vector2(1, -20) * factor, at + Vector2(1, 20) * factor, PAPER, factor, true)
		draw_line(at - Vector2(20, 0) * factor, at + Vector2(14, 0) * factor, PAPER, 2 * factor, true)
		if item == 2:
			draw_arc(at + Vector2(5, 0) * factor, 15 * factor, PI * .65, PI * 1.35, 16, AQUA, 2. * factor, true)
	elif item == 6:
		var rim := PackedVector2Array()
		for d in [Vector2(-20, -9), Vector2(13, -9), Vector2(5, 4), Vector2(-15, 4)]:
			rim.append(at + d * factor)
		draw_colored_polygon(rim, Color("b3753f"))
		draw_polyline(rim, GOLD, 1.6 * factor, true)
		draw_line(at + Vector2(-12, 8) * factor, at + Vector2(20, -5) * factor, AQUA, 2. * factor, true)
		draw_circle(at + Vector2(-10, 10) * factor, 6. * factor, INK)
		draw_arc(at + Vector2(-10, 10) * factor, 6. * factor, 0., TAU, 20, GOLD, 2. * factor, true)
	elif item in [8, 9]:
		for side in [-1., 1.]:
			var along := Vector2(side, 1.) * factor
			if item == 8:
				draw_arc(at + along * 10., 6. * factor, 0., TAU, 24, AQUA, 2.2 * factor, true)
				draw_line(at + along * 5., at + Vector2(-9 * side, -18) * factor, PAPER, 2. * factor, true)
			else:
				draw_line(at + Vector2(10 * side, 16) * factor, at, AQUA, 4. * factor, true)
				draw_arc(at + Vector2(2 * side, -10) * factor, 8. * factor,
					(-1.4 if side > 0 else 1.74), (1.4 if side > 0 else 4.54), 9, GOLD, 3 * factor, true)
		draw_circle(at, 3. * factor, GOLD)
	elif item in [5, 7]:
		_panel(Rect2(at - Vector2(10, 19) * factor, Vector2(20, 12) * factor), INK, GOLD, 3)
		_panel(Rect2(at - Vector2(18, 13) * factor, Vector2(36, 30) * factor), Color("885336"), GOLD, 3)
		if item == 7:
			draw_rect(Rect2(at + Vector2(-10, -6) * factor, Vector2(20, 17) * factor), INK)
			for j in [-1, 0, 1]:
				draw_line(at + Vector2(j * 6, -4) * factor, at + Vector2(j * 6, 8) * factor, AQUA, 2. * factor)
		else:
			draw_line(at + Vector2(-17, -2) * factor, at + Vector2(17, -2) * factor, GOLD, 2. * factor)
			for j in [-1, 1]:
				draw_rect(Rect2(at + Vector2(j * 8 - 2, -6) * factor, Vector2(5, 11) * factor), GOLD)
	else:
		var n := 4 if item == 3 else 6
		for i in n:
			var axis := Vector2.UP.rotated(i * TAU / n)
			var side := axis.orthogonal() * factor * 6.
			var point := at + axis * radius * .45
			draw_colored_polygon([at, point + side, at + radius * axis * .85, point - side],
					color if i % 2 == 0 else color.darkened(.23))
		draw_circle(at, 6. * factor, INK, true, -1., true)
		draw_circle(at, 3. * factor, AQUA, true, -1., true)

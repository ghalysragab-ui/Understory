extends Control
const Trade := preload("res://trade.gd")
const Supplies := Trade.Supplies
const SupplyIcons := preload("res://ui/supply_icons.gd")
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


func _zoom_label(id: int) -> String:
	var choices := PackedStringArray()
	for factor in Trade.zoom_options(id):
		choices.append("%d×" % factor)
	return "Zoom   " + "   ".join(choices) if choices else ""


func _badge(item: int, at: Vector2, factor := 1., shortwing := false) -> void:
	var source := item
	item = Trade.archetype(source)
	var special := source != item
	var palette: Array[Color] = []
	if special:
		palette = Trade.Finishes.signature(source)
	var color: Color = palette[1] if special else (AQUA if item == 1 else GOLD)
	var radius := 27. * factor
	draw_circle(at, radius, INK.lerp(palette[0], .42) if special else Color("092031"), true, -1, true)
	draw_arc(at, radius, 0., TAU, 40, color if special else BRASS, 1.2, true)
	if special:
		for angle in [PI * .28, PI * 1.28]:
			draw_arc(at, radius, angle - .38, angle + .38, 14, palette[2], 4. * factor, true)
	if shortwing:
		_shortwing_badge(at, factor)
	elif item in Trade.KIT:
		_kit_icon(item, at, factor)
	elif item in [1, 2, 10]:
		draw_arc(at + Vector2(5, 0) * factor, 20 * factor, PI * .57, PI * 1.43, 16, color, 3. * factor, true)
		draw_line(at + Vector2(1, -20) * factor, at + Vector2(1, 20) * factor, PAPER, factor, true)
		draw_line(at - Vector2(20, 0) * factor, at + Vector2(14, 0) * factor, PAPER, 2 * factor, true)
		if item == 10:
			draw_line(at + Vector2(-13, -6) * factor, at + Vector2(-13, 6) * factor, Color("c68552"), 6. * factor, true)
		elif item == 2:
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
	elif item in [3, 4, 11]:
		_sport_badge(item, at, factor, palette)


func _shortwing_badge(at: Vector2, f: float) -> void:
	var right := Vector2(.96, -.28) * f
	var down := right.orthogonal()
	var edge := PackedVector2Array()
	for p in [Vector2(-17,-9), Vector2(16,-9), Vector2(18,-6), Vector2(18,-1),
			Vector2(2,-1), Vector2(-2,1), Vector2(-9,15), Vector2(-18,15),
			Vector2(-18,12), Vector2(-12,0), Vector2(-17,-2), Vector2(-17,-9)]:
		edge.append(at + right * p.x + down * p.y)
	draw_colored_polygon(edge, Color("246b71"))
	draw_polyline(edge, GOLD, 1.4 * f, true)
	draw_line(at - 11. * right - 5. * down, at + 15. * right - 5. * down, AQUA, 2.5 * f, true)
	draw_line(at - 8. * right + 1. * down, at - 13. * right + 12. * down, Color("e87938"), 4.5 * f, true)
	draw_circle(at - 10. * right - 4. * down, 4. * f, GOLD)
	draw_circle(at - 10. * right - 4. * down, 2.3 * f, INK)


# A small enamel silhouette for the desk and bag, in the same colours as the art.
func _sport_badge(id: int, at: Vector2, f: float, palette: Array[Color]) -> void:
	var angle := -.64
	var wood := Color("c58454") if id == 3 else (Color("b66b3f") if id == 4 else Color("eaac6d"))
	var metal := Color("a6c1c8") if id != 11 else PAPER
	if palette:
		wood = palette[2]
		metal = palette[1]
	var outline := PackedVector2Array()
	for point in [Vector2(-22, 0), Vector2(-11, 0), Vector2(-6, -3), Vector2(11, -3),
			Vector2(9, 1), Vector2(-5, 1), Vector2(-9, 4), Vector2(-11, 3), Vector2(-14, 4), Vector2(-22, 9)]:
		outline.append(at + point.rotated(angle) * f)
	draw_colored_polygon(outline, wood)
	draw_polyline(outline, GOLD, .85 * f, true)
	var axis := Vector2.RIGHT.rotated(angle) * f
	var up := Vector2.UP.rotated(angle) * f
	draw_line(at - 6 * axis + 3 * up, at + 22 * axis + 3 * up, metal, (4.6 if id == 4 else 2.6) * f, true)
	draw_line(at - 21 * axis - 7 * up, at - 21 * axis - up, GOLD, 1.8 * f, true)
	if id == 3:
		draw_line(at - 7 * axis + 7 * up, at + 4 * axis + 7 * up, AQUA, 3.2 * f, true)
	elif id == 11:
		draw_line(at - 3 * axis, at + 8 * axis, AQUA, 1.3 * f, true)


func _kit_icon(id: int, at: Vector2, f: float) -> void:
	var coral := Color("ff8565")
	match id:
		Trade.NIGHT, Trade.HEAT:
			var glass := AQUA if id == Trade.NIGHT else coral
			draw_line(at - Vector2(15, 7) * f, at + Vector2(15, -7) * f, GOLD, 6. * f)
			for sign_x in [-1, 1]:
				var lens := at + Vector2(sign_x * 11, 1) * f
				draw_circle(lens, 11. * f, BRASS)
				draw_circle(lens, 9.5 * f, INK)
				draw_circle(lens, 7. * f, glass.darkened(.4))
				draw_arc(lens, 6. * f, .16, 2.87, 16, glass, 2. * f, true)
				draw_circle(lens - Vector2(3, 3) * f, 2. * f, PAPER)
		Trade.COMPASS:
			draw_circle(at, 18. * f, AQUA, false, 1.7 * f, true)
			for j in 8:
				var ray := Vector2.UP.rotated(j * TAU / 8.) * f
				draw_line(at + ray * 13., at + ray * 17., GOLD, 1.6 * f, true)
			for j in [-1, 1]:
				draw_colored_polygon([at + Vector2(7, -15) * f * j, at + Vector2(-5, -2) * f, at + Vector2(5, 2) * f], coral if j == 1 else PAPER)
		Trade.WEATHER:
			draw_circle(at + Vector2(7,-8) * f, 8 * f, GOLD)
			for i in [-1, 0, 1]:
				draw_circle(at + Vector2(9 * i, 2 - 4 * (1 - abs(i))) * f, 8 * f, PAPER)
				draw_line(at + Vector2(i * 8, 13) * f, at + Vector2(i * 8 - 2, 17) * f, AQUA, 2. * f)
		Trade.FLAG:
			draw_line(at + Vector2(-9, -17) * f, at + Vector2(-9, 18) * f, GOLD, 3. * f)
			draw_colored_polygon([at + Vector2(-8,-16)*f, at + Vector2(18,-6)*f, at + Vector2(-8,3)*f], coral)
			draw_circle(at + Vector2(-9, -18) * f, 2.5 * f, PAPER)
		Trade.LOUPE:
			var centre := at - Vector2(5,5) * f
			draw_line(at + Vector2(4,4)*f, at + Vector2(15,15)*f, BRASS, 6.*f, true)
			draw_circle(centre, 11. * f, AQUA.darkened(.65))
			draw_circle(centre, 12. * f, GOLD, false, 2.*f, true)
			draw_arc(centre, 8. * f, 3.4, 4.6, 12, AQUA, 2.*f, true)
		Trade.FRAME:
			for side in [-1,1]:
				draw_line(at + Vector2(13*side,-17)*f, at + Vector2(13*side,17)*f, GOLD, 3.*f)
			for j in [-1,0,1]:
				draw_line(at + Vector2(-14,j*12)*f, at + Vector2(14,j*12)*f, AQUA, 4.*f)
		Trade.GUIDE:
			for side in [-1,1]:
				draw_colored_polygon([at+Vector2(0,-11)*f, at+Vector2(17*side,-15)*f, at+Vector2(17*side,11)*f, at+Vector2(0,16)*f], PAPER if side == 1 else BRASS)
				for j in 3:
					draw_line(at+Vector2(4*side,-6+j*6)*f, at+Vector2(13*side,-8+j*6)*f, INK, 1.5*f)

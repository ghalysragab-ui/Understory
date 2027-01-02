extends RefCounted
## A small botanical plate, shared by the guide and active-effect readout.
const Caps := preload("res://forest/caps.gd")
const WIDTH := [.78, .98, .71, 1., .92, .82, .78]
const HEIGHT := [.9, .67, 1.07, .49, .84, .77, 1.12]


static func draw(c: CanvasItem, kind: int, at: Vector2, r: float) -> void:
	var dye: Color = Caps.COLORS[kind]
	var bright := dye.lightened(.62)
	var w: float = WIDTH[kind] * r
	var h: float = HEIGHT[kind] * r
	var brim := at + Vector2.DOWN * r * .06
	var pen := maxf(1., r * .045)
	if r > 16.:
		for j in 5:
			c.draw_circle(at, r * (1.34 - j * .12), Color(dye, .044), true, -1., true)
		c.draw_arc(at, 1.25 * r, -.35, 3.85, 46, Color(dye, .35), 1., true)
	var stem := PackedVector2Array()
	for q in [Vector2(-.18,0), Vector2(-.04,.38), Vector2(-.18,.87),
			Vector2(.2,.87), Vector2(.13,.41), Vector2(.18,0)]:
		stem.append(brim + r * q)
	c.draw_colored_polygon(stem, dye.lerp(Color("ffeabd"), .64))
	c.draw_polyline(stem.slice(2), dye.darkened(.26), pen, true)
	var rim := PackedVector2Array()
	var dome := PackedVector2Array()
	for i in 25:
		var t := i / 24.
		var x := 2. * t - 1.
		var y := -.83 * sin(PI * t) - .17 * (1. - pow(absf(x), 6.))
		if kind in [Caps.FOCUS, Caps.NIGHT]:
			y = -pow(1. - absf(x), .72)
		if kind == Caps.QUIET:
			y *= .84 + .16 * sin(t * 5. * PI)
		dome.append(brim + Vector2(w * x, h * y))
		rim.append(brim + Vector2(w * x, r * .16 * (1. - x * x)))
	c.draw_colored_polygon(rim, dye.darkened(.36))
	c.draw_colored_polygon(dome, dye.darkened(.25))
	c.draw_polyline(dome, dye, pen * 1.2, true)
	c.draw_polyline(rim, bright, pen, true)
	if kind == Caps.SPEED:
		for i in [3, 10, 17]:
			c.draw_polyline([dome[11], dome[i + 4].lerp(rim[i], .43), rim[i]], Color("ff9a58"), pen, true)
	elif kind == Caps.HEAT and r > 16.:
		for s in [.34, .65]:
			var bands := PackedVector2Array()
			for point in dome:
				bands.append(brim.lerp(point, s))
			c.draw_polyline(bands, bright, pen, true)
	elif kind in [Caps.FOCUS, Caps.ENERGY]:
		for i in [5, 12, 19]:
			c.draw_line(dome[12], rim[i], bright, pen, true)
	elif kind == Caps.HEAL and r > 16.:
		var wave := PackedVector2Array()
		for i in range(3, 22, 3):
			wave.append(dome[i].lerp(rim[i], .2 if i % 6 else .74))
		c.draw_polyline(wave, bright, pen, true)
	else:
		for i in range(4, 22, 4):
			c.draw_circle(dome[i].lerp(rim[i], .45), r * (.075 if i % 8 else .047), bright, true, -1., true)
	if r > 16.:
		c.draw_line(rim[0], rim[-1], dye, pen, true)
		for i in range(2, 24, 2):
			c.draw_line(brim.lerp(rim[i], .62), rim[i], dye, 1., true)
		for u in [Vector2(.83,-.81), Vector2(-.96,.52), Vector2(-.53,-.97)]:
			var p: Vector2 = at + r * u
			c.draw_line(p - Vector2.DOWN * 4, p + Vector2.DOWN * 4, dye, 1.2, true)
			c.draw_line(p - Vector2.RIGHT * 3, p + Vector2.RIGHT * 3, bright, 1.2, true)

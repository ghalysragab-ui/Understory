extends RefCounted
## Painted arcade emblems. The small core identifies the equipped piece.
## The rings outside it report coverage and the current timed interaction.

const INK := Color("07192a")
const JADE := Color("80efd0")
const GOLD := Color("ffde83")
const PAPER := Color("fff5d5")
const TOP := -PI * .5
static var _shade: GradientTexture2D


static func paint(
	canvas: Control, center: Vector2, item: int, zoom: float, charge: float,
	cooldown: float, focus: float
) -> void:
	if item not in [1, 2, 3, 4, 10, 11]:
		return
	var blend := smoothstep(0., 1., zoom)
	if blend > .001:
		_vignette(canvas, blend)
	var energy := clampf(charge, 0., 1.)
	var ready := 1. - clampf(cooldown, 0., 1.)
	var r := 10. + 9. * blend + 1.5 * energy
	var colour := JADE if focus < 0. else GOLD
	if ready < 1.:
		colour = colour.lerp(Color("75979a"), .75)
	var weight := 1.65 + .55 * blend
	match item:
		1:
			# Two unequal leaves tucked into the same curl.
			_arc(canvas, center, r, -.39, 4.94, colour, weight)
			_leaf(canvas, center, r, -.81, colour)
			_leaf(canvas, center, r, -1.50, colour, .63)
		2:
			# Layered crests with opposing folded tips.
			for i in 2:
				var a := -.64 + i * PI
				_arc(canvas, center, r, a, 2.30, colour, weight)
				_arc(canvas, center, r - 4., a + .4, 1.45, colour, 1.2)
				_leaf(canvas, center, r, a - .44, colour)
		3:
			# Three seed beads orbit a hollow pearl.
			for i in 3:
				var a := TOP + i * TAU / 3.
				_arc(canvas, center, r, a + .30, TAU / 3. - .60, colour, weight)
				_bead(canvas, center + Vector2.from_angle(a) * r, 1.8 + blend, colour)
		10:
			for i in 5:
				var a := TOP + i * TAU / 5.
				_arc(canvas, center, r, a - .47, .94, GOLD, weight)
				_leaf(canvas, center, r, a + .5, colour, .83)
		11:
			for i in 2:
				var a := i * PI
				_arc(canvas, center, r, a - .91, 1.82, colour, weight)
				_arc(canvas, center, r * .63, a - .57, 1.14, PAPER, 1.4)
				_bead(canvas, center + Vector2.from_angle(a + PI * .5) * r, 2., GOLD)
		4:
			# Alternating scallops echo the stepped enamel motif.
			for i in 4:
				var a := -.36 + i * PI * .5
				_arc(canvas, center, r if i % 2 else r - 2., a, 1.12, colour, weight + .8)
			_leaf(canvas, center, r, .98, GOLD, .86)
			_leaf(canvas, center, r, .98 + PI, GOLD, .86)
	if item == 4:
		_leaf(canvas, center, 0., .22, GOLD, 1.25 + energy * .18)
	else:
		_bead(canvas, center, 1.95 + energy * .55, PAPER)
	if item == 3:
		canvas.draw_circle(center, 1., INK, true, -1., true)
	if focus >= 0.:
		_meter(canvas, center, r + 5.6, clampf(focus, 0., 1.), GOLD, 2.)
	if charge >= 0.:
		var accent := JADE.lerp(Color("cdffed"), smoothstep(.8, 1., energy))
		_meter(canvas, center, r + 11., energy, accent, 2.8)
		_bead(canvas, center + Vector2.from_angle(TOP + TAU * energy) * (r + 11.), 3., PAPER)
	elif ready < 1.:
		_meter(canvas, center, r + 11., ready, JADE, 2.4)


static func _arc(
	c: Control, at: Vector2, radius: float, angle: float, sweep: float, colour: Color, width: float
) -> void:
	if sweep < .004:
		return
	var points := maxi(6, ceili(sweep * radius * .42) + 1)
	c.draw_arc(at, radius, angle, angle + sweep, points, Color(INK, .88), width + 2.6, true)
	c.draw_arc(at, radius, angle, angle + sweep, points, colour, width, true)


static func _meter(c: Control, at: Vector2, r: float, amount: float, colour: Color, width: float) -> void:
	c.draw_arc(at, r, TOP, TOP + TAU, 72, Color(INK, .66), width + 2., true)
	_arc(c, at, r, TOP, TAU * amount, colour, width)


static func _bead(c: Control, at: Vector2, r: float, colour: Color) -> void:
	c.draw_circle(at, r + 1.4, INK, true, -1., true)
	c.draw_circle(at, r, colour, true, -1., true)


static func _leaf(c: Control, at: Vector2, r: float, angle: float, colour: Color, size := 1.) -> void:
	var outward := Vector2.from_angle(angle)
	var along := outward.orthogonal()
	var p := at + outward * r
	var length := along * (3. + r * .16) * size
	var fold := outward * (1.45 + r * .08) * size
	var corners := PackedVector2Array([p - length, p + fold, p + length, p - fold])
	c.draw_colored_polygon(corners, INK)
	corners.append(corners[0])
	c.draw_polyline(corners, INK, 2., true)
	c.draw_colored_polygon(PackedVector2Array([p - length, p + fold, p + length]), PAPER)
	c.draw_colored_polygon(PackedVector2Array([p - length, p - fold, p + length]), colour)


static func _vignette(c: Control, amount: float) -> void:
	# One reusable soft edge. Leave the middle of the forest unchanged.
	if not _shade:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0., .34, .62, .86, 1.])
		ramp.colors = PackedColorArray([
			Color(INK, 0.), Color(INK, 0.), Color(INK, .09), Color(INK, .28), Color(INK, .44)
		])
		_shade = GradientTexture2D.new()
		_shade.width = 256
		_shade.height = 256
		_shade.fill = GradientTexture2D.FILL_RADIAL
		_shade.fill_from = Vector2(.5, .5)
		_shade.fill_to = Vector2.ONE
		_shade.gradient = ramp
	c.draw_texture_rect(_shade, Rect2(Vector2.ZERO, c.size), false, Color(1., 1., 1., amount))

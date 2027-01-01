extends RefCounted
## Painted arcade emblems. The small core identifies the equipped piece.
## The rings outside it report coverage and the current timed interaction.

const Trade := preload("res://trade.gd")
const INK := Color("07192a")
const JADE := Color("80efd0")
const GOLD := Color("ffde83")
const PAPER := Color("fff5d5")
const TOP := -PI * .5
static var _shade: GradientTexture2D
static var _glass: GradientTexture2D
const LENSES := [3,4,11]


static func paint(
	canvas: Control, center: Vector2, item: int, zoom: float, charge: float,
	cooldown: float, focus: float
) -> void:
	if item not in Trade.GEAR:
		return
	var design := item
	item = Trade.archetype(design)
	var blend := smoothstep(0., 1., zoom)
	if item in LENSES and blend > .001:
		_lens(canvas, center, item, blend, cooldown, focus)
		if blend > .54:
			return
	elif blend > .001:
		_vignette(canvas, blend)
	var energy := clampf(charge, 0., 1.)
	var ready := 1. - clampf(cooldown, 0., 1.)
	var r := 10. + 9. * blend + 1.5 * energy
	var colour := JADE if focus < 0. else GOLD
	if focus < 0. and design in Trade.Finishes.SIGNATURES:
		colour = Trade.Finishes.SIGNATURES[design][1].lightened(.24)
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


# A painted, uncalibrated glass overlay. Work in screen pixels and draw
# the dark surround separately so the aperture stays round at any aspect.
static func _lens(c: Control, p: Vector2, item: int, blend: float, cooldown: float, focus: float) -> void:
	if not _glass:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0., .56, .72, .81, .886, .899, .9, 1.])
		ramp.colors = PackedColorArray([
			Color("0a1a2700"), Color("0a1a2700"), Color("0964640b"), Color("0f373e26"),
			Color("050d1880"), Color("040a10be"), Color("030811"), Color("030811")
		])
		_glass = GradientTexture2D.new()
		_glass.width = 768
		_glass.height = 768
		_glass.fill = GradientTexture2D.FILL_RADIAL
		_glass.fill_from = Vector2(.5,.5)
		_glass.fill_to = Vector2(1.,.5)
		_glass.gradient = ramp
	var alpha := smoothstep(.02,.93,blend)
	var extent := minf(p.x,p.y)
	var radius := extent * lerpf(1.26,.895,blend)
	var half := radius/.9
	var shade := Color("030811",alpha)
	var rect := Rect2(p-Vector2.ONE*half,Vector2.ONE*half*2.)
	c.draw_texture_rect(_glass,rect,false,Color(1.,1.,1.,alpha))
	if p.x > half:
		c.draw_rect(Rect2(0,0,p.x-half,c.size.y),shade)
		c.draw_rect(Rect2(p.x+half,0,p.x-half,c.size.y),shade)
	if p.y > half:
		c.draw_rect(Rect2(rect.position.x,0,rect.size.x,p.y-half),shade)
		c.draw_rect(Rect2(rect.position.x,p.y+half,rect.size.x,p.y-half),shade)
	if blend <= .36:
		return
	var a := smoothstep(.36,.96,blend)
	var u := maxf(.72,extent/360.)
	var enamel := Color(JADE if item == 3 else (GOLD if item == 4 else Color("b7b6ff")),a)
	var rim := Color("426275",a)
	var dark := Color("020914",a)
	var gold := Color("d6a568",a)
	# A thick bevel, fine coloured glass and two reflected slivers of sky.
	for band in [[9.,16.,Color("101d2a",a)],[17.,2.,rim],[13.,3.,dark],[6.,1.4,gold],[1.,4.,dark]]:
		c.draw_arc(p,radius+u*band[0],0.,TAU,192,band[2],u*band[1],true)
	c.draw_arc(p,radius-2.*u,0.,TAU,192,Color(enamel,.53*a),1.7*u,true)
	c.draw_arc(p,radius+10.*u,3.54,5.13,72,Color(PAPER,.32*a),2.7*u,true)
	c.draw_arc(p,radius-7.*u,3.73,4.53,48,Color("b5fff8",.24*a),3.*u,true)
	c.draw_arc(p,radius-6.*u,.26,.84,38,Color("fec484",.22*a),2.*u,true)
	for i in 4:
		var axis := Vector2.RIGHT.rotated(i * PI*.5)
		var side := axis.orthogonal()
		var inner := p + axis*radius*.59
		var edge := p + axis*radius
		var stroke := [inner,inner + axis*radius*.085 + side*3.5*u,edge+side*4.*u,
			edge-side*4.*u,inner + axis*radius*.085 - side*3.5*u]
		c.draw_colored_polygon(stroke,dark)
		c.draw_line(p+axis*9.*u,inner+axis*3.*u,dark,1.75*u,true)
		c.draw_line(edge-axis*radius*.18,edge-axis*10.*u,enamel,1.*u,true)
		var tip := edge-axis*radius*.235
		c.draw_colored_polygon([tip-axis*6.*u,tip+side*2.*u,tip+axis*6.*u,tip-side*2.*u],gold)
	# Keep information from the ordinary game emblem on the outer glass.
	if focus >= 0.:
		c.draw_arc(p,radius+10.*u,TOP-.8,TOP-.8+1.6*clampf(focus,0.,1.),56,gold,3.*u,true)
	if cooldown > 0.:
		c.draw_arc(p,radius+10.*u,PI*.5-.8*cooldown,PI*.5+.8*cooldown,56,enamel,3.*u,true)
	c.draw_circle(p,3.7*u,dark,true,-1.,true)
	c.draw_circle(p,2.2*u,Color(GOLD,a) if focus >= 0. else enamel,true,-1.,true)

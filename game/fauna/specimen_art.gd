extends RefCounted
## Cut paper studies, in local units with Y up. The desk prints these in
## ink, the cabinet laminates the same cuts into a shallow carved relief.
const Y := preload("res://fauna/yields.gd")
const H := Y.H
const BONE := Color("ffe9bd")
const AMBER := Color("dea05b")
var cuts: Array[PackedVector2Array] = []
var pigments: PackedColorArray
var base: Color
var accent: Color
var motif: String
var kind: int


func _init(species: int, part: int):
	kind = species
	var pair := Y.colours(kind)
	base = pair[0]
	accent = pair[1]
	motif = Y.motif(kind)
	match part:
		Y.FEATHER, Y.PLUME, Y.QUILL, Y.BRISTLE, Y.FUR:
			_spray(part)
		Y.SCALES, Y.SHELL:
			_scutes(part)
		Y.HORN, Y.CLAW, Y.TOOTH:
			_points(part)
		Y.TUSK:
			_tusks()
		Y.BONE:
			_bone()
		Y.CASQUE:
			_bill()
		Y.FIN:
			_fin()
		Y.MEAT:
			_parcel()
		_:
			_swatch(part)


func paint(canvas: CanvasItem, center: Vector2, radius: float):
	var transform := Transform2D(Vector2(radius, 0), Vector2(0, -radius), center)
	for i in cuts.size():
		canvas.draw_colored_polygon(transform * cuts[i], pigments[i])


func mount(display, tool: SurfaceTool, center: Vector3, radius: float):
	var face: Basis = display.FACE
	# Inclined cuts cast narrow shadows without creating nodes per facet.
	for i in cuts.size():
		var p := PackedVector3Array()
		var depth := .016 * i / cuts.size()
		for v in cuts[i]:
			p.append(center + face * Vector3(v.x * radius, v.y * radius, depth))
		if Geometry2D.is_polygon_clockwise(cuts[i]):
			p.reverse()
		display._quad(tool, p[0], p[1], p[2], p[-1], pigments[i].lightened(.09))


func _cut(points: PackedVector2Array, tint: Color):
	cuts.append(points)
	pigments.append(tint)


func _stroke(a: Vector2, b: Vector2, start: float, end: float, tint: Color):
	var edge := (b - a).orthogonal().normalized()
	_cut([a - edge * start, b - edge * end, b + edge * end, a + edge * start], tint)


func _mark(p: Vector2) -> float:
	match motif:
		"Band": return float(sin(p.y * 13.) > .38)
		"Stripe": return float(sin(p.x * 18. + 2. * p.y) > .36)
		"Chevron": return float(sin((p.y - absf(p.x) * .6) * 14.) > .3)
		"Bib": return smoothstep(-.1, -.3, p.y - .6 * absf(p.x))
		"Tip": return smoothstep(.49, .57, p.y)
		"Saddle": return float(p.length() < .51)
		"Dash": return float(sin(p.y * 15.) * cos(p.x * 7.) > .47)
		"Mask": return float(absf(p.y - absf(p.x) * .25) < .18)
		"Vein": return float(sin(p.x * 17. + 3. * sin(p.y * 5.)) > .63)
		"Fleck": return float(sin(p.x * 42. + p.y * 31.) * cos(p.y * 57.) > .48)
		"Spot", "Rosette":
			var d := (p * 2.3 - (p * 2.3).round()).length()
			return float(d < .36 and (motif == "Spot" or d > .125))
	return smoothstep(-.7, .5, p.y + p.x * .4)


func _swatch(part: int):
	# Short fringe, tapered sides and interrupted borders on the skin study.
	var steps := 24
	for j in steps:
		var y := (j - 12.) / 14.
		var r := .72 - .18 * cos(y * 4.) if part != Y.PATTERN else .77
		for i in steps:
			var x := (i - 12.) / 12.
			var p := Vector2(x, y)
			var shade := 0. if motif == "Rosette" else _mark(p)
			var ink := base.lerp(accent, shade).lightened(.07 * (1. + cos(x * 12.)))
			var a := Vector2(x * r, y)
			var b := a + Vector2(r / 12., 0)
			var c := Vector2(0, .073)
			if j == 0:
				a.y -= .11 * absf(sin(i * .74))
			_cut([a, b, b + c, Vector2(a.x, y) + c], ink)
	if motif == "Rosette":
		for j in range(-2, 3):
			var span := 2 if absi(j) == 2 else 1
			for i in range(-span, span + 1):
				var center := Vector2(i * .333 + .029 * cos(j * 4.), j * .33 + .045 * sin(i * 42.))
				for k in 8:
					if (k + i + j) % 3 == 0:
						continue
					var a := Vector2.from_angle(k * PI / 4. + sin(i + j * 3.)) * .096
					_stroke(center + a, center + a.rotated(.88), .041, .034, accent)


func _spray(part: int):
	if kind == H.PEAFOWL and part == Y.PLUME:
		base = Color("847457")
		accent = BONE
	var fan := part == Y.PLUME or kind == H.PORCUPINE
	var locks := part in [Y.BRISTLE, Y.FUR]
	var count := 13 if locks else (5 if fan else 1)
	for i in count:
		var s := i / float(maxi(1, count - 1)) - .5 if count > 1 else -.1
		var angle := -s * (1. if fan or locks else 3.7)
		var u := Vector2.RIGHT.rotated(angle)
		var v := Vector2.DOWN.rotated(angle)
		var start := Vector2(s * .33, -.87)
		var height := 1.78 - absf(s) * .58 - (.15 * sin(i * 3.1) if locks else 0.)
		var width := .36 if count == 1 else (.19 if fan else .078)
		if part in [Y.QUILL, Y.BRISTLE]:
			width *= .33
		var n := 9 if locks else 24
		for j in n:
			var t := float(j) / n
			var a := start + v * t * height + u * .23 * t * t
			var b := start + v * (t + 1. / n) * height + u * .23 * pow(t + 1. / n, 2)
			var w := width * pow(sin(t * PI), .56) * (1. - .14 * absf(sin(j * 43.)))
			var pigment := base.lerp(accent, _mark(a)).lightened(i % 3 * .07)
			for side in [-1., 1.]:
				var edge: Vector2 = u * side * w + v * w * (.61 if not locks else -.4)
				if j > 0:
					_cut([a, a + edge, b + edge * (.28 if j == n - 1 else 1.), b], pigment.lightened(.09 * side))
			if not locks:
				_stroke(a, b, .017, .017, BONE.lerp(accent, t))
	_stroke(Vector2(-.18 if count > 1 else -.08, -.73), Vector2(.18 if count > 1 else .04, -.71), .037, .036, AMBER)


func _tusks():
	for side in [-1., 1.]:
		var prev := Vector2(.19 * side, .79)
		for j in range(1, 26):
			var t := j / 25.
			var p := Vector2((.19 + .74 * t * t) * side, .79 - 1.6 * sin(1.79 * t))
			var w := .175 * (1. - t) + .012
			var edge := (p - prev).normalized() * .012
			_stroke(prev - edge, p + edge, w + .008, w, AMBER.lerp(BONE, .3 + .67 * t))
			_stroke(prev, p, .42 * w, .37 * w, BONE.lightened(.25))
			prev = p


func _bone():
	var axis := Vector2(.64, .77)
	var side := axis.orthogonal()
	for sign in [-1., 1.]:
		var tip: Vector2 = axis * .75 * sign
		_stroke(Vector2.ZERO, tip, .108, .18, AMBER)
		_stroke(Vector2.ZERO, tip, .07, .13, BONE)
		for j in [-1., 1.]:
			var p: Vector2 = tip + side * .144 * j
			_stroke(p - axis * .14, p + axis * .14, .116, .14, BONE)
			_stroke(p - axis * .09, p + axis * .09, .047, .08, BONE.lightened(.5))
	_stroke(-.1 * axis, .1 * axis, .13, .13, accent)


func _points(part: int):
	var tooth := part == Y.TOOTH
	var single := part == Y.CLAW or (tooth and kind not in H.SMALL)
	var length := .68 if kind in [H.DUIKER, H.BLUE_DUIKER, H.BAY, H.BLACK_FRONT, H.WHITE_BELLY] else .86
	for side in ([1.] if single else [-1., 1.]):
		var prev := Vector2.ZERO
		for j in 23:
			var t := j / 22.
			var x := .3 + .16 * t
			var y := length * (2. * t - 1.)
			if kind == H.BUFFALO:
				x = .05 + .84 * sin(t * 1.89)
				y = -.29 + .94 * t ** 4
			elif kind in [H.BONGO, H.SITATUNGA]:
				x += .139 * sin(t * 7.)
			elif single:
				x = -.62 + 1.27 * t * t
				y = .65 - 1.27 * t
			var p := Vector2(side * x, y)
			var w := (.31 if single else .194) * (1. - t * (.5 if tooth and not single else .98))
			var tint := base.lerp(BONE, (.63 if tooth else .08) + t * .27)
			if j:
				if part == Y.HORN and j % 3 == 0 and t < .7:
					tint = tint.lightened(.3)
				var overlap := (p - prev).normalized() * .015
				_stroke(prev - overlap, p + overlap, w + .016, w, tint)
				_stroke(prev + Vector2(w * .43, 0), p + Vector2(w * .43, 0), w * .19, w * .16, tint.lightened(.36))
			prev = p


func _scutes(part: int):
	var scale := .32 if part == Y.SHELL else (.24 if kind in [H.PANGOLIN, H.TREE_PANGOLIN] else .18)
	var n := ceili(.83 / scale)
	for row in range(-n, n + 1):
		for i in range(-n, n + 1):
			var a := Vector2(i * 1.65 + posmod(row, 2) * .825, row * 1.4) * scale
			if a.length() > .81:
				continue
			var tint := base.lerp(accent, _mark(a))
			for j in 6:
				var b := Vector2.from_angle((j + .5) * PI / 3.) * scale
				var c := b.rotated(PI / 3.)
				_cut([a, a + b, a + c], tint.lightened(.1 + .11 * sin(j)))
				if j in [0, 1, 2]:
					_stroke(a + b, a + c, .009, .009, accent.lightened(.25))


func _bill():
	# AVONET bill depth relative to culmen, including the casque profile.
	var ratio: float = {H.BLACK_CASQUE: .276, H.THIGH: .592, H.TRUMPETER: .570, H.HORNBILL: .562}[kind]
	var depth := ratio * 1.67
	for i in 32:
		var t := i / 32.
		var p := Vector2(t * 1.8 - .9, .05 - .55 * t * t)
		var w := depth * (.3 - t * .29)
		_stroke(p, p + Vector2(0, w), .033, .033, base.lightened(.19))
		_stroke(p, p - Vector2(0, w), .033, .033, base)
		if i < 22:
			var h := depth * (.31 + .29 * sin(i * .144)) + (.18 * sin(i * .147) if kind == H.BLACK_CASQUE else 0.)
			_stroke(p + Vector2(0, w), p + Vector2(0, h), .033, .032, base.lightened(.36 if i % 4 == 0 else .24))
		_stroke(p, p + Vector2(0, .026), .033, .033, accent)


func _fin():
	var start := Vector2(0, -.8)
	for i in 23:
		var t := (i - 11.) / 11.
		var end := Vector2(t * .91, .31 + .55 * absf(t) + .1 * cos(t * 9.))
		_stroke(start, end, .004, .051, base.lerp(accent, .4 + t * .34))
		_stroke(start, end, .016, .008, accent.lightened(.18))


func _parcel():
	var paper := Color("cf9361")
	var a := Vector2(-.81, 0)
	var b := Vector2(.81, 0)
	_stroke(a, b, .59, .59, paper)
	for s in [-1., 1.]:
		var v := Vector2(0, .59 * s)
		_cut([a + v, b + v, -v * .36], paper.lightened(.17))
		_stroke(v, Vector2.ZERO, .032, .032, BONE)
	_stroke(a, b, .039, .039, BONE)
	for i in 12:
		var v := Vector2.from_angle(i * PI / 6.)
		_cut([Vector2.ZERO, v * .24, v.rotated(PI / 6.) * .24], base.lightened(i % 3 * .05))
	_cut([Vector2(-.1, 0), Vector2(0, .15), Vector2(.1, 0), Vector2(0, -.15)], accent)

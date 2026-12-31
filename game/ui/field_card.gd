extends RefCounted
## Small screen prints inside the album. A commission's own photograph
## replaces its illustration once the player has exposed a frame.
const Album := preload("res://fieldwork.gd")
const DEPTH := Color("0b2035")
const LEAF := Color("134252")
const SKY := ["ef8464", "63c3bb", "7e91c1", "fcaa65", "39488c", "ee8886", "599faf", "225365",
	"ff9865", "4df7bc", "fab660", "7281c1", "fbb475", "294082", "ff8b69", "55cfc5", "e85c61", "313975"]
const MIST := ["824964", "34788a", "3d6483", "b25261", "193c69", "76527b", "2b6e80", "1c455f",
	"8e5376", "0d6189", "497168", "26688c", "416871", "19345e", "975977", "2c8895", "783863", "182846"]
const SHINE := ["ffd483", "c2f6c9", "c7d0ff", "ffeab0", "84edfa", "fec584", "89e1d1", "9ac8b4",
	"ffeeaf", "eeffb1", "ffda7d", "d2f4ff", "fdf59d", "b189f1", "ffe3ae", "fdffb4", "ffb963", "7fb1fb"]


static func _leaf(c: Control, base: Vector2, tip: Vector2, w: float, ink: Color) -> void:
	var d := tip - base
	var edge := d.orthogonal().normalized() * w
	var mid := base + d * .48
	c.draw_colored_polygon([base, mid + edge, tip, mid - edge * .55], ink)
	c.draw_line(base, tip, ink.lightened(.12), .9, true)


static func paint(c: Control, id: int, at: Vector2) -> void:
	# Keep every silhouette within the 480 x 270 print.
	var sky := Color(SKY[id])
	var mist := Color(MIST[id])
	var light := Color(SHINE[id])
	var water := id in [4, 5, 6, Album.SHOAL, Album.SHOWER] or id >= Album.DAWN
	var rng := RandomNumberGenerator.new()
	rng.seed = 2771 + id
	for i in 12:
		c.draw_rect(Rect2(at + Vector2(0, i * 23), Vector2(480, 23 if i < 11 else 17)),
			mist.lerp(sky, minf(1., .28 + i * .11)))
	var sun := at + Vector2(288 + (id * 63) % 127, 73 if id == 4 else 91)
	if id >= Album.DAWN:
		sun = at + Vector2([295., 242., 317., 220.][id - Album.DAWN], [116., 65., 126., 69.][id - Album.DAWN])
	for r in [54., 45., 36.]:
		c.draw_circle(sun, r, light if r == 36. else Color(light, .19), true, -1, true)
	if id in [Album.NIGHT, Album.STARS]:
		c.draw_circle(sun + Vector2(9, -5), 30., mist.lerp(sky, .71), true, -1, true)
		for i in 42:
			var star := at + Vector2(rng.randf_range(120., 411.), rng.randf_range(14., 105.))
			if star.distance_to(sun) > 42.:
				c.draw_circle(star, rng.randf_range(.7, 2.1), light)
	for layer in 3:
		var points := PackedVector2Array([at + Vector2(0, 200)])
		var tint := mist.lerp(LEAF, .34 * layer)
		for i in 49:
			var y := 101. + 32 * layer + sin(i * .175 + layer) * 13. + rng.randf_range(-7, 7)
			points.append(at + Vector2(10 * i, y))
		points.append(at + Vector2(480, 200))
		c.draw_colored_polygon(points, tint)
		for i in range(14):
			var base := points[rng.randi_range(4, 44)]
			var height := rng.randf_range(6., 27.)
			var crown := base - Vector2(0, height)
			c.draw_line(base + Vector2(0, 7), crown, tint, 3., true)
			for j in 5:
				c.draw_circle(crown + Vector2(8 * (j - 2), absf(j - 2) * 1.9), 7., tint)
	c.draw_rect(Rect2(at + Vector2(0, 194), Vector2(480, 76)), mist if water else LEAF)
	if water:
		for i in 28:
			var p := Vector2(sun.x + rng.randf_range(-30., 30.), at.y + 198. + i * 2.5)
			c.draw_line(p, p + Vector2(rng.randf_range(7., 37.), 0), Color(light, .6), 1.4)
	else:
		c.draw_colored_polygon([at + Vector2(327, 194), at + Vector2(247, 229), at + Vector2(317, 270),
			at + Vector2(139, 270), at + Vector2(203, 226)], sky.darkened(.22))
	for side in [0, 1]:
		var s: int = 1 - side * 2
		var base := at + Vector2(side * 480, 0)
		for n in (5 if not side else 2):
			var x := 13. + n * 29
			var turn := rng.randf_range(-4., 4.)
			var trunk := base + Vector2(x * s, 0)
			var w := 15. - 1.8 * n
			var foot := trunk + Vector2(turn, 234 - n * 10)
			var ink := DEPTH.lerp(LEAF, .18 * n)
			c.draw_line(trunk, foot, ink, w)
			c.draw_line(foot - Vector2(turn * .28, 62), foot + Vector2(s * 28, 9), ink, w * .48)
			c.draw_line(trunk + Vector2(0, 70 + n * 4), trunk + Vector2(s * 62., 6.), ink, w * .68)
		c.draw_colored_polygon([base, base + Vector2(s * 190., 0), base + Vector2(s * 122., 22.),
			base + Vector2(s * 78., 26.), base + Vector2(0, 81)], DEPTH)
		c.draw_colored_polygon([base + Vector2(0, 201), base + Vector2(s * 139, 244),
			base + Vector2(s * 248, 270), base + Vector2(0, 270)], DEPTH)
		for i in range(14):
			var anchor := base + Vector2((i * 9. + 15) * s, 264)
			var tip := anchor + Vector2(rng.randf_range(1., 70.) * s, rng.randf_range(-96., -22.))
			_leaf(c, anchor, tip, rng.randf_range(7., 14.), DEPTH if i % 3 else LEAF)
	if id == Album.TINY:
		var base := at + Vector2(250, 234)
		c.draw_arc(base + Vector2(-18, -8), 16., -.5, 3., 22, DEPTH, 2.5, true)
		c.draw_circle(base + Vector2(3, -6), 13., DEPTH, true, -1., true)
		c.draw_circle(base + Vector2(16, -7), 8., DEPTH, true, -1., true)
		c.draw_circle(base + Vector2(14, -15), 5.5, DEPTH, true, -1., true)
		c.draw_circle(base + Vector2(14, -15), 3., mist, true, -1., true)
		c.draw_circle(base + Vector2(19, -9), 1.7, light)
		c.draw_colored_polygon([base + Vector2(17, -11), base + Vector2(29, -4), base + Vector2(17, -1)], DEPTH)
		c.draw_line(base + Vector2(-14, 5), base + Vector2(23, 5), DEPTH, 3.)
		for i in 21:
			var p := base + Vector2(rng.randf_range(-42., 49.), rng.randf_range(-56., -25.))
			c.draw_circle(p, rng.randf_range(.8, 2.3), light)
	elif id == Album.SHOAL:
		for i in 5:
			var centre := at + Vector2(161 + 42 * i, 219 + sin(i * 1.7) * 13.)
			var silver := light if i % 3 else sky
			c.draw_colored_polygon([centre + Vector2(-13, 0), centre + Vector2(-2, -5),
				centre + Vector2(13, 0), centre + Vector2(-2, 5)], silver)
			c.draw_colored_polygon([centre + Vector2(10, 0), centre + Vector2(19, -5),
				centre + Vector2(18, 5)], silver)
			c.draw_circle(centre + Vector2(-7, -1), 1.2, DEPTH)
	elif id == Album.FAMILY:
		var limb := at + Vector2(56, 148)
		c.draw_polyline([limb, limb + Vector2(77, -13), limb + Vector2(168, 0),
			limb + Vector2(211, -26)], DEPTH, 9., true)
		for i in 2:
			var seat := limb + Vector2(93 + i * 37, -10 + i * 5)
			var r := 14. - 3. * i
			c.draw_circle(seat - Vector2(0, r), r, DEPTH)
			c.draw_circle(seat - Vector2(5., 2.3 * r), r * .77, DEPTH)
			c.draw_circle(seat - Vector2(10., 2.3 * r), r * .42, mist)
			c.draw_circle(seat - Vector2(12., 2.4 * r), 1.4, light)
			c.draw_arc(seat + Vector2(14., 11.), 14., -1.3, 3.6, 22, DEPTH, 4., true)
	elif id in [2, Album.SHOWER]:
		for i in 74:
			var p := at + Vector2(rng.randf_range(13., 475.), rng.randf_range(0., 241.))
			c.draw_line(p, p + Vector2(-10, 24), Color(light, .42), 1.3, true)
	elif id in [1, 3, 5, Album.DAWN, Album.DUSK]:
		for i in (5 if id == 3 else 2):
			var p := at + Vector2(196 + i * 22, 65 - sin(i * .85) * 14.)
			c.draw_polyline([p + Vector2(-12, -5), p + Vector2(-6, -5), p, p + Vector2(7,-8),
				p + Vector2(14, -10)], DEPTH, i * .42 + 2.1, true)
	else:
		for i in 23:
			var p := at + Vector2(rng.randf_range(6., 474.), rng.randf_range(137., 260.))
			c.draw_circle(p, 3.2, Color(light, .16))
			c.draw_circle(p, 1.25, light)


# A brass ring marks a print on the roll. Filed impressions fill with
# the colour of their hour, quarter by quarter, across the light set.
static func stamp(c: Control, at: Vector2, i: int, filed: bool, ready: bool) -> void:
	var base := Color(SKY[Album.DAWN + i])
	var edge := Color("ffe4a5") if ready else (base if filed else Color("416873"))
	var ink := DEPTH if filed else (edge if ready else Color("8caeac"))
	c.draw_circle(at, 26., edge, true, -1., true)
	c.draw_circle(at, 24., DEPTH, true, -1., true)
	c.draw_circle(at, 22., base if filed else Color("123641"), true, -1., true)
	if i == 3:
		c.draw_circle(at, 12., ink, true, -1., true)
		c.draw_circle(at + Vector2(5, -3), 10., base if filed else Color("123641"), true, -1., true)
		c.draw_circle(at + Vector2(8, -7), 1.9, ink)
		c.draw_circle(at + Vector2(2, 0), 1.2, ink)
		return
	var sun := at + Vector2(0, 0 if i == 1 else 4)
	if i == 1:
		c.draw_circle(sun, 8., ink, true, -1., true)
	else:
		c.draw_arc(sun, 8., PI, TAU, 18, ink, 2., true)
		c.draw_line(sun - Vector2(15, 0), sun + Vector2(15, 0), ink, 2., true)
		for n in (1 if i == 0 else 2):
			var width := 10. - 4. * n
			c.draw_line(sun + Vector2(-width, n * 4 + 4), sun + Vector2(width, n * 4 + 4), ink, 1.5, true)
	for j in range(0 if i == 1 else 1, 12 if i == 1 else 6):
		var ray := Vector2.LEFT.rotated(j * TAU / 12.)
		c.draw_line(sun + ray * 11., sun + ray * 15., ink, 1.8, true)

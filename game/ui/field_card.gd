extends RefCounted
## Small screen prints inside the album. A commission's own photograph
## replaces its illustration once the player has exposed a frame.
const DEPTH := Color("0b2035")
const LEAF := Color("134252")
const SKY := ["ef8464", "63c3bb", "7e91c1", "fcaa65", "39488c", "ee8886", "599faf", "225365"]
const MIST := ["824964", "34788a", "3d6483", "b25261", "193c69", "76527b", "2b6e80", "1c455f"]
const SHINE := ["ffd483", "c2f6c9", "c7d0ff", "ffeab0", "84edfa", "fec584", "89e1d1", "9ac8b4"]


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
	var water := id in [4, 5, 6]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2771 + id
	for i in 12:
		c.draw_rect(Rect2(at + Vector2(0, i * 23), Vector2(480, 23 if i < 11 else 17)),
			mist.lerp(sky, minf(1., .28 + i * .11)))
	var sun := at + Vector2(288 + (id * 63) % 127, 73 if id == 4 else 91)
	for r in [54., 45., 36.]:
		c.draw_circle(sun, r, light if r == 36. else Color(light, .19), true, -1, true)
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
	if id == 2:
		for i in 74:
			var p := at + Vector2(rng.randf_range(13., 475.), rng.randf_range(0., 241.))
			c.draw_line(p, p + Vector2(-10, 24), Color(light, .42), 1.3, true)
	elif id in [1, 3, 5]:
		for i in (5 if id == 3 else 2):
			var p := at + Vector2(196 + i * 22, 65 - sin(i * .85) * 14.)
			c.draw_polyline([p + Vector2(-12, -5), p + Vector2(-6, -5), p, p + Vector2(7,-8),
				p + Vector2(14, -10)], DEPTH, i * .42 + 2.1, true)
	else:
		for i in 23:
			var p := at + Vector2(rng.randf_range(6., 474.), rng.randf_range(137., 260.))
			c.draw_circle(p, 3.2, Color(light, .16))
			c.draw_circle(p, 1.25, light)

extends RefCounted
## Four enamel charms. The key, silhouette and score stay legible without color.
const TINT := [Color("ff87de"), Color("ff8164"), Color("61cbff"), Color("80f3a8")]
const DIRECTIONS := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
const NIGHT := Color("051a29f2")


static func paint(c, center: Vector2, bloom, subject: String) -> void:
	center = center.round()
	var cooling: bool = bloom.remaining > 0. and bloom.last >= 0
	var accent: Color = TINT[bloom.last] if cooling else c.GOLD
	var charge := 1. - clampf(bloom.remaining / maxf(bloom.duration, .001), 0., 1.)
	c.draw_circle(center, 71., Color("04192364"), true, -1., true)
	c.draw_arc(center, 71., 0., TAU, 64, Color("061722ba"), 4., true)
	c.draw_arc(center, 71., 0., TAU, 64, Color(c.BRASS, .83), 1.4, true)
	# Move the symbols from their previous places while the ring is locked.
	var phase := smoothstep(0., bloom.TURN_TIME, bloom.duration - bloom.remaining) if cooling else 1.
	var rotate_by := (phase - 1.) * PI * .5
	for slot in 4:
		var dir: Vector2 = DIRECTIONS[slot].rotated(rotate_by)
		var join := center + dir.rotated(PI * .25) * 71.
		c.draw_circle(join, 4., NIGHT, true, -1., true)
		c.draw_circle(join, 2., c.GOLD, true, -1., true)
		var mark: int = bloom.mark(subject, slot)
		var at := center + dir * (71. + 10. * sin(phase * PI))
		if cooling and mark == bloom.last and phase < 1.:
			c.draw_circle(at, 36. + 18. * phase, Color(accent, .33 * (1. - phase)), true, -1., true)
		_charm(c, at, dir, mark, bloom.POINTS[mark], cooling)

	c.draw_circle(center, 36., NIGHT, true, -1., true)
	c.draw_arc(center, 32., 0., TAU, 48, Color("314d56"), 2.5, true)
	if charge > .001:
		c.draw_arc(center, 32., -PI * .5, TAU * charge - PI * .5, 48, accent, 2., true)
	var title: String = bloom.NAMES[bloom.last] if cooling else "Bloom"
	var status := "%.1f s" % (ceilf(bloom.remaining * 10.) * .1) if cooling else "Arrows"
	c._text(center - Vector2(30, 2), title, 15, accent, 60.)
	c._text(center + Vector2(-30, 15), status, 13, c.PAPER, 60.)


static func _charm(c, at: Vector2, dir: Vector2, mark: int, score: int, cooling: bool) -> void:
	var tint: Color = TINT[mark]
	var frame := Rect2(at - Vector2(30, 28), Vector2(60, 56))
	c._panel(frame.grow(3.), Color("02101e80"), Color.TRANSPARENT, 13.)
	c._panel(frame, NIGHT, Color(tint, .44 if cooling else .92), 11., 1.4)
	var icon := at - Vector2(0, 11)
	c.draw_circle(icon, 15., Color(tint, .09), true, -1., true)
	_glyph(c, icon, mark, tint)
	# Draw the keyboard symbol directly so it works with the Web fallback font.
	var key := at + Vector2(-14, 13)
	var tip := key + dir * 6.
	var tail := tip - dir * 6.
	var wing := dir.orthogonal() * 6.
	c.draw_line(key - dir * 7., tip, c.PAPER, 2., true)
	c.draw_polyline([tail - wing, tip, tail + wing], c.PAPER, 2., true)
	c._text(at + Vector2(-3, 19), str(score), 17, tint, 26.)


static func _glyph(c, at: Vector2, mark: int, tint: Color) -> void:
	match mark:
		0: # Orchid
			for i in 5:
				var ray := Vector2.UP.rotated(i * TAU / 5.)
				var petal := at + ray * 8.
				c.draw_circle(petal, 4.6, tint, true, -1., true)
				c.draw_line(at, petal, Color("ffcee6"), 2.5, true)
			c.draw_circle(at, 3.4, c.GOLD, true, -1., true)
		1: # Ember
			for i in 8:
				var ray := Vector2.UP.rotated(i * TAU / 8.)
				c.draw_line(at + ray * 8., at + ray * (11. if i % 2 else 13.), tint, 2., true)
			c.draw_circle(at, 6., tint, true, -1., true)
			c.draw_circle(at, 3., c.GOLD, true, -1., true)
		2: # Tide
			for i in 2:
				var p := at + Vector2(0, i * 8 - 2)
				c.draw_arc(p - Vector2(6, 0), 6., PI, TAU, 10, tint, 2.6, true)
				c.draw_arc(p + Vector2(6, 0), 6., 0., PI, 10, tint, 2.6, true)
			c.draw_circle(at + Vector2(7, -7), 2.4, c.PAPER, true, -1., true)
		3: # Fern
			var stem := Vector2(1, -1).normalized()
			c.draw_line(at - stem * 15., at + stem * 12., c.PAPER, 1.8, true)
			for i in 3:
				var base := at + stem * (i * 6 - 9)
				for side: int in [-1, 1]:
					var end := base + stem * 9. + stem.orthogonal() * side * (8. - i)
					c.draw_line(base, end, tint, 3.6, true)

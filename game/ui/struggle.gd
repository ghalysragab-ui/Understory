extends RefCounted
## The ring shows time left. Each lit segment marks a distinct press.
const ALERT := Color("ff987c")
const PANEL := Color("051a29f3")
const WIDTH := 438.


static func paint(c, pull, hp) -> void:
	var center := Vector2(roundf(c.size.x * .5), c.size.y - 100.)
	if pull.outcome != 0:
		if pull.outcome > 0:
			c._pill(center, "Broke free    ·    %d HP" % hp.points, c.AQUA, 21)
		elif pull.finish_blend < .65:
			c._pill(center, "Nile crocodile    ·    Pulled under", ALERT, 19)
		return

	var left: float = clampf(pull.remaining / pull.WINDOW, 0., 1.)
	var urgent := 1. - smoothstep(.2, .55, left)
	var accent: Color = c.GOLD.lerp(ALERT, urgent)
	var at := center - Vector2(WIDTH * .5, 54.)
	var frame := Rect2(at, Vector2(WIDTH, 108.))
	c._panel(frame.grow(4.), Color("03101d87"), Color.TRANSPARENT, 15)
	c._panel(frame, PANEL, accent, 11, 1.5)

	# The key pulses even before the first tap. The timer uses the same
	# simulation clock as the struggle, including pauses on loss of focus.
	var key := at + Vector2(54., 54.)
	var phase: float = TAU * (pull.WINDOW - pull.remaining) * 2.
	var cut := PI * -.5
	c.draw_arc(key, 34., 0., TAU, 64, Color("244553"), 5., true)
	c.draw_arc(key, 34., cut, cut + TAU * left, 64, accent, 5., true)
	var side := 42. + 2. * cos(phase)
	c._panel(Rect2(key - Vector2.ONE * side * .5, Vector2.ONE * side), accent, c.PAPER, 6)
	c._text(key + Vector2(-20., 10.), "X", 29, c.INK, 40.)

	at.x += 107.
	c._text(at + Vector2(0., 28.), "Nile crocodile    ·    %d HP" % hp.points, 16, c.MUTED)
	c._text(at + Vector2(235., 28.), "%.1f s" % (ceilf(pull.remaining * 10.) * .1), 17, accent, 73.)
	c._text(at + Vector2(0., 59.), "Tap X to break free", 23, c.PAPER)
	c._text(at + Vector2(235., 59.), "%d / %d" % [pull.presses, pull.REQUIRED], 19, c.AQUA, 73.)
	var step: float = 312. / pull.REQUIRED
	for i in pull.REQUIRED:
		var pos := at + Vector2(step * i, 75.)
		var lit: bool = i < pull.presses
		c._panel(Rect2(pos, Vector2(step - 5., 13.)), c.AQUA if lit else Color("183744"),
			c.PAPER if lit else Color("50737a"), 3.)

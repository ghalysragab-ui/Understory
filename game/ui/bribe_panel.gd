extends "res://ui/field_panel.gd"
## This prompt only presents the offer. The expedition owns the decision,
## checks the balance and restores the correct input owner and mouse mode.
signal decided(pay: bool)

const TITLE := preload("res://ui/Cinzel.ttf")
const WIDE := Vector2(642, 390)
const TALL := Vector2(418, 496)
const LINE := Color("335863")
const AMBER := Color("ffcb6a")
const CORAL := Color("ffa487")
var _cost := 0
var _credits := 0
var _next := 0
var _frame := WIDE
var _origin := Vector2.ZERO
var _zoom := 1.
var _selected := 0
var _hover := -1
var _pressed := -1


func _ready() -> void:
	hide()
	set_process_input(false)
	z_index = 110
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)


func _fit() -> void:
	_frame = TALL if size.x < size.y * 1.12 else WIDE
	var density := maxf(.1, get_viewport().get_screen_transform().get_scale().x)
	_zoom = maxf(.01, minf(clampf(1. / density, 1., 3.),
		minf((size.x - 32.) / _frame.x, (size.y - 32.) / _frame.y)))
	_origin = ((size - _frame * _zoom) * .5).round()
	_pressed = -1
	_hover = -1
	mouse_default_cursor_shape = CURSOR_ARROW
	queue_redraw()


func offer(cost: int, credits: int, next_cost: int) -> void:
	_cost = cost
	_credits = credits
	_next = next_cost
	_selected = 0
	show()
	set_process_input(true)
	_fit()


func _choose(pay: bool) -> void:
	if not visible or (pay and _credits < _cost):
		return
	set_process_input(false)
	hide()
	decided.emit(pay)


func _button(i: int) -> Rect2:
	if _frame == TALL:
		return Rect2(22, 221 + i * 110, 374, 100)
	return Rect2(24 + i * 304, 221, 290, 108)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		var k: Key = event.physical_keycode if event.physical_keycode else event.keycode
		_hover = -1
		_pressed = -1
		match k:
			KEY_ESCAPE:
				_choose(false)
			KEY_LEFT, KEY_UP:
				_selected = 0
			KEY_TAB, KEY_RIGHT, KEY_DOWN:
				_selected = (1 - _selected if k == KEY_TAB else 1) if _credits >= _cost else 0
			KEY_ENTER, KEY_KP_ENTER:
				_choose(_selected == 1)
		queue_redraw()
	elif event is InputEventMouse:
		var p: Vector2 = (event.position - _origin) / _zoom
		var hit := -1
		for i in 2:
			if _button(i).has_point(p) and (i == 0 or _credits >= _cost):
				hit = i
		if hit != _hover:
			_hover = hit
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if hit >= 0 else CURSOR_ARROW
			queue_redraw()
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			# A release from the preceding walk must never accept an offer.
			if event.pressed:
				_pressed = hit
			else:
				if _pressed >= 0 and _pressed == hit:
					_choose(hit == 1)
				_pressed = -1
			queue_redraw()


func _money(value: int) -> String:
	var s := str(value)
	for i in range(s.length() - 3, 0, -3):
		s = s.insert(i, ",")
	return s


func _fit_line(p: Vector2, label: String, px: int, colour: Color, width: float) -> void:
	while px > 10 and ThemeDB.fallback_font.get_string_size(label, 0, -1, px).x > width - 6:
		px -= 1
	_text(p, label, px, colour, width)


func _emblem(p: Vector2) -> void:
	# An enamel badge with an asymmetric leaf, beside two stamped tokens.
	var shield := PackedVector2Array()
	for d: Vector2 in [Vector2(-27,-23), Vector2(0,-30), Vector2(27,-23), Vector2(26,4),
			Vector2(20,17), Vector2(0,31), Vector2(-20,17), Vector2(-26,4), Vector2(-27,-23)]:
		shield.append(p + d)
	draw_colored_polygon(shield.slice(0, -1), Color("18554c"))
	draw_polyline(shield, AMBER, 2.1, true)
	draw_colored_polygon([p + Vector2(-13,13), p + Vector2(-14,-1), p + Vector2(-6,-11),
		p + Vector2(14,-18), p + Vector2(11,0), p + Vector2(4,10)], AQUA)
	draw_colored_polygon([p + Vector2(-13,13), p + Vector2(14,-18), p + Vector2(11,0),
		p + Vector2(4,10)], Color("368d70"))
	draw_line(p + Vector2(-16,17), p + Vector2(10,-13), INK, 2., true)
	for d: Vector2 in [Vector2(19,8), Vector2(33,20)]:
		draw_circle(p + d, 13., INK, true, -1., true)
		draw_circle(p + d, 11., AMBER, true, -1., true)
		draw_arc(p + d, 8.5, 0., TAU, 32, Color("b16c34"), 1.5, true)
		draw_colored_polygon([p+d+Vector2.UP*6., p+d+Vector2.RIGHT*4.,
			p+d+Vector2.DOWN*6., p+d+Vector2.LEFT*4.], Color("a15c2b"))


func _choice(i: int) -> void:
	var box := _button(i)
	var locked := i == 1 and _credits < _cost
	var focus := _selected == i
	var tint := AQUA if i == 0 else AMBER
	var fill := Color("112f3c")
	if focus or _hover == i:
		fill = fill.lerp(tint, .22 if _pressed == i else .11)
	_panel(box, fill, tint if focus or _hover == i else LINE, 9., 2. if focus else 1.)
	var dot := box.position + Vector2(24., 26.)
	draw_arc(dot, 7., 0., TAU, 24, LINE if locked else tint, 1.6, true)
	if focus:
		draw_circle(dot, 4., tint, true, -1., true)
	var title := "Decline" if i == 0 else "Pay bribe"
	_text(box.position + Vector2(42., 33.), title, 21, MUTED if locked else tint)
	var detail := ["Lose credits, gear and cargo.", "Recover at camp."] if i == 0 else [
		"Stay here with your cargo", "and current health."]
	for j in 2:
		_text(box.position + Vector2(18., 61. + j * 24.), detail[j], 17, MUTED if locked else PAPER)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("041324a8"))
	draw_set_transform(_origin, 0., Vector2.ONE * _zoom)
	var panel := Rect2(Vector2.ZERO, _frame)
	_panel(panel.grow(6.), Color("03111b94"), Color.TRANSPARENT, 18.)
	_panel(panel, INK, BRASS, 14., 1.6)
	_emblem(Vector2(58, 52))
	_text(Vector2(117, 36), "ITURI   /   PARK PATROL", 14, AQUA)
	draw_string(TITLE, Vector2(115, 75), "Ranger stop", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, GOLD)
	var strip := Rect2(23., 104., _frame.x - 46., 70.)
	_panel(strip, Color("102f3c"), LINE)
	var step := strip.size.x / 3.
	for i in 3:
		var x := strip.position.x + i * step
		if i:
			draw_line(Vector2(x, 115), Vector2(x, 163), LINE, 1.)
		_text(Vector2(x, 128), ["Your credits", "Bribe now", "Next bribe"][i], 15, MUTED, step)
		_fit_line(Vector2(x, 160), _money([_credits, _cost, _next][i]), 24, AMBER if i == 1 else PAPER, step)
	var balance := _credits - _cost
	var line := "After payment    ·    %s credits left" % _money(balance) if balance >= 0 else (
		"You need %s more credits to pay." % _money(-balance))
	_fit_line(Vector2(20, 203), line, 17, AQUA if balance >= 0 else CORAL, _frame.x - 40.)
	_choice(0)
	_choice(1)
	_fit_line(Vector2(12., _frame.y - 23.), "Tab   Choose       Enter   Confirm       Esc   Decline", 15, MUTED, _frame.x - 24.)

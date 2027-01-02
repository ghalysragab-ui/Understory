extends "res://ui/field_panel.gd"
## North is -Z. Store pins in world metres, independently of the zoom, the
## window size and which parts of the forest are currently streamed in.

signal changed
signal closed

const Map := preload("res://minimap.gd")
const Country := Map.Country
const Atlas := preload("res://atlas.gd")
const FONT := preload("res://ui/Cinzel.ttf")
const PAGE := Vector2(1064, 668)
const CHART := Rect2(18, 18, 632, 632)
const MID := CHART.size * .5
const WHOLE := Country.LIMIT * 2.1
const NEAR := 322.
const ROWS := 5
const ROSE := Color("ff94ad")
const RULE := Color("36616a")
const SEA := Color("103341")
const RIVER := Color("61e0d7")
const PATH := Color("efbc7b")
enum { EXIT, FOREST, NEARBY, OUT, IN, AREAS, PINS, PREV, NEXT, HERE, ADD,
	RENAME, REMOVE, CANCEL, COMMIT, ROW }

var center := Vector2.ZERO
var span := WHOLE
var selected := -1
var editor := LineEdit.new()
var _world
var _map: Map
var _notes: Array
var _places := {}
var _names: Array = []
var _sheet := Node2D.new()
var _origin := Vector2.ZERO
var _zoom := 1.
var _buttons := {}
var _hover := -1
var _page := 0
var _personal := false
var _area := ""
var _pending := Vector2.INF
var _deleting := false
var _start := Vector2.INF
var _anchor := Vector2.ZERO
var _dragged := false
var _occupied: Array[Rect2] = []


func _ready() -> void:
	hide()
	set_process_input(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 100
	var window := Control.new()
	window.clip_contents = true
	window.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(window)
	window.add_child(_sheet)
	_sheet.draw.connect(_draw_chart)
	add_child(editor)
	editor.hide()
	editor.max_length = Map.MAX_LABEL
	editor.placeholder_text = "Give this point a name"
	editor.add_theme_font_size_override("font_size", 19)
	editor.add_theme_color_override("font_color", PAPER)
	editor.add_theme_color_override("caret_color", AQUA)
	editor.add_theme_color_override("selection_color", Color("387689"))
	for state in ["normal", "focus"]:
		editor.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	editor.text_submitted.connect(func(_s: String): _commit())
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()


func setup(world) -> void:
	_world = world
	_map = world.minimap
	_places = {"Camp": Vector2(Map.CAMP.x, Map.CAMP.z)}
	_places.merge(Country.REGIONS)
	_places.merge(Country.LANDMARKS)
	for route in Atlas.STOPS:
		for stop in route:
			if not _places.values().has(stop[1]):
				_places[stop[0]] = stop[1]


func _fit() -> void:
	var density := maxf(.1, get_viewport().get_screen_transform().get_scale().x)
	_zoom = maxf(.01, minf(clampf(1. / density, 1., 2.),
		minf((size.x - 24.) / PAGE.x, (size.y - 24.) / PAGE.y)))
	_origin = ((size - PAGE * _zoom) * .5).round()
	var window: Control = _sheet.get_parent()
	window.position = _origin + CHART.position * _zoom
	window.scale = Vector2.ONE * _zoom
	window.size = CHART.size
	editor.position = _origin + Vector2(687, 472) * _zoom
	editor.scale = Vector2.ONE * _zoom
	editor.size = Vector2(340, 34)
	queue_redraw()


func _here() -> Vector2:
	var p: Vector3 = _world.player.position
	return Vector2(p.x, p.z)


func open_map() -> void:
	_notes = _map.notes
	_names = _places.keys()
	var here := _here()
	_names.sort_custom(func(a, b): return here.distance_squared_to(_places[a]) < here.distance_squared_to(_places[b]))
	_personal = not _notes.is_empty()
	_page = 0
	selected = -1
	_area = ""
	_hover = -1
	show()
	set_process_input(true)
	_fit()
	_view(Vector2.ZERO, WHOLE)


func close_map() -> void:
	if not visible:
		return
	_cancel()
	set_process_input(false)
	hide()
	closed.emit()


func is_editing() -> bool:
	return _deleting or editor.visible


func _refresh() -> void:
	queue_redraw()
	_sheet.queue_redraw()


func _view(at: Vector2, width: float) -> void:
	span = clampf(width, 80., WHOLE)
	# Allow the entire frame to pan to the boundary at close range, so
	# keyboard users can place a pin anywhere, even at the last metre.
	var limit := minf(Country.LIMIT, WHOLE - span)
	center = at.clampf(-limit, limit)
	_refresh()


func _project(p: Vector2) -> Vector2:
	return MID + (p - center) * (CHART.size.x / span)


func _unproject(p: Vector2) -> Vector2:
	return center + (p - MID) * (span / CHART.size.x)


func _magnify(factor: float, at := MID) -> void:
	var width := clampf(span * factor, 80., WHOLE)
	_view(center + (at - MID) * ((span - width) / CHART.size.x), width)


func _point(i: int) -> Vector2:
	return Vector2(_notes[i].x, _notes[i].z)


func _choose(i: int, personal: bool) -> void:
	_personal = personal
	_page = floori(float(i) / ROWS)
	selected = i if personal else -1
	_area = "" if personal else _names[i]
	_view(_point(i) if personal else _places[_area], minf(span, NEAR))


func _edit(p: Vector2, rename := false) -> void:
	if not rename and _notes.size() >= Map.MAX_NOTES:
		_personal = true
		_refresh()
		return
	_pending = p.clampf(-Country.LIMIT, Country.LIMIT)
	if not rename:
		selected = -1
	_area = ""
	editor.text = _notes[selected].label if rename else ""
	editor.show()
	editor.grab_focus()
	editor.select_all()
	_refresh()


func _cancel() -> void:
	_deleting = false
	_pending = Vector2.INF
	_start = Vector2.INF
	editor.hide()
	_refresh()


func _commit() -> void:
	if _deleting:
		_notes.remove_at(selected)
		selected = -1
		_page = mini(_page, maxi(0, _pages() - 1))
	elif editor.visible:
		var label := Map.clean_label(editor.text)
		if label.is_empty():
			editor.clear()
			editor.grab_focus()
			return
		if selected == -1:
			selected = _notes.size()
			_notes.append({"x": _pending.x, "z": _pending.y, "label": label})
		else:
			_notes[selected].label = label
		_personal = true
		_page = floori(float(selected) / ROWS)
	else:
		return
	_cancel()
	changed.emit()


func _pages() -> int:
	return ceili(float(_notes.size() if _personal else _names.size()) / ROWS)


func _activate(id: int) -> void:
	match id:
		EXIT: close_map()
		CANCEL: _cancel()
		COMMIT: _commit()
		FOREST: _view(Vector2.ZERO, WHOLE)
		NEARBY: _view(_here(), NEAR)
		IN: _magnify(.5)
		OUT: _magnify(2.)
		HERE:
			_view(_here(), minf(span, NEAR))
			_edit(_here())
		ADD: _edit(center)
		AREAS, PINS:
			_personal = id == PINS
			_page = 0
			_area = ""
			selected = -1
		PREV, NEXT:
			_page = posmod(_page + (1 if id == NEXT else -1), maxi(1, _pages()))
		RENAME:
			if selected >= 0:
				_edit(_point(selected), true)
		REMOVE:
			if selected >= 0:
				_deleting = true
		_:
			if id >= ROW:
				_choose(id - ROW, _personal)
	_refresh()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: Key = event.physical_keycode if event.physical_keycode else event.keycode
		# The native editor handles composition, selection, paste and shortcuts.
		# Keep all letter keys, including M, out of the map shortcuts.
		if editor.visible and k not in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_TAB]:
			return
		get_viewport().set_input_as_handled()
		if not event.pressed:
			return
		if is_editing():
			if not event.echo:
				if k == KEY_ESCAPE:
					_cancel()
				elif k in [KEY_ENTER, KEY_KP_ENTER]:
					_commit()
			return
		var pan := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT,
			KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}
		if k in pan:
			_view(center + pan[k] * span * (.01 if event.shift_pressed else .12), span)
		elif not event.echo:
			match k:
				KEY_M, KEY_ESCAPE: close_map()
				KEY_1: _activate(FOREST)
				KEY_2: _activate(NEARBY)
				KEY_PLUS, KEY_EQUAL, KEY_KP_ADD: _activate(IN)
				KEY_MINUS, KEY_KP_SUBTRACT: _activate(OUT)
				KEY_H: _activate(HERE)
				KEY_ENTER, KEY_KP_ENTER: _activate(ADD)
				KEY_R: _activate(RENAME)
				KEY_BACKSPACE, KEY_DELETE: _activate(REMOVE)
				KEY_TAB:
					if _notes:
						var index := maxi(0, selected) - 1 if event.shift_pressed else selected + 1
						_choose(posmod(index, _notes.size()), true)
	elif event is InputEventMouse:
		if editor.visible and editor.get_global_rect().has_point(event.position):
			return
		get_viewport().set_input_as_handled()
		_mouse(event, (event.position - _origin) / _zoom)


func _mouse(event: InputEventMouse, p: Vector2) -> void:
	var id := -1
	for key: int in _buttons:
		if _buttons[key].has_point(p):
			id = key
			break
	if id != _hover:
		_hover = id
		queue_redraw()
	var on_map := CHART.has_point(p) and not is_editing()
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if id >= 0 else (CURSOR_CROSS if on_map else CURSOR_ARROW)
	if event is InputEventMouseMotion and _start != Vector2.INF:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_start = Vector2.INF
		elif _dragged or p.distance_squared_to(_start) > 16.:
			_dragged = true
			mouse_default_cursor_shape = CURSOR_DRAG
			_view(_anchor - (p - _start) * (span / CHART.size.x), span)
	elif event is InputEventMouseButton:
		var q := p - CHART.position
		if event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if is_editing() and id not in [CANCEL, COMMIT]:
					return
				if on_map:
					_start = p
					_anchor = center
					_dragged = false
				elif id >= 0:
					_activate(id)
			elif on_map and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				_magnify(.72 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1. / .72, q)
		elif event.button_index == MOUSE_BUTTON_LEFT and _start != Vector2.INF:
			_start = Vector2.INF
			if not on_map or _dragged:
				return
			for i in range(_notes.size() - 1, -1, -1):
				if q.distance_to(_pin_at(_point(i)) + Vector2.UP * 8.) <= 13.:
					_choose(i, true)
					return
			var point := _unproject(q)
			if point == point.clampf(-Country.LIMIT, Country.LIMIT):
				_edit(point)


func _button(id: int, box: Rect2, label: String, active := false, tint := PAPER) -> void:
	_buttons[id] = box
	_panel(box, Color("215559") if active or _hover == id else SEA,
		GOLD if _hover == id else (AQUA if active else RULE), 5.)
	_text(box.position + Vector2(0, box.size.y * .5 + 6.), label, 17, tint, box.size.x)


func _distance(p: Vector2) -> String:
	var d := _here().distance_to(p)
	return "%.1f km" % (d / 1000.) if d >= 1000. else "%d m" % roundi(d)


func _fit_text(label: String, width: float, px: int) -> String:
	var font := ThemeDB.fallback_font
	if font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= width:
		return label
	while label and font.get_string_size(label + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		label = label.left(-1)
	return label + "…"


func _draw() -> void:
	if not visible:
		return
	_buttons.clear()
	draw_rect(Rect2(Vector2.ZERO, size), Color("03101edf"))
	draw_set_transform(_origin, 0., Vector2.ONE * _zoom)
	_panel(Rect2(Vector2.ZERO, PAGE), INK, BRASS, 14., 1.5)
	draw_rect(CHART.grow(3), BRASS, false, 1.2)
	draw_string(FONT, Vector2(673, 55), "Ituri Forest", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, GOLD)
	_text(Vector2(676, 79), "DR CONGO     /     12 × 12 KM", 14, AQUA)
	if not is_editing():
		_button(EXIT, Rect2(998, 24, 42, 42), "×")
		_button(FOREST, Rect2(676, 98, 126, 42), "1   Forest", span == WHOLE)
		_button(NEARBY, Rect2(810, 98, 126, 42), "2   Nearby", span == NEAR)
		_button(OUT, Rect2(944, 98, 44, 42), "−")
		_button(IN, Rect2(996, 98, 44, 42), "+")
		_draw_list()
	else:
		_text(Vector2(676, 135), "MY POINTS", 16, ROSE)
		var point := _point(selected) if _deleting else _pending
		var nearest := ""
		for n: String in _places:
			if not nearest or point.distance_squared_to(_places[n]) < point.distance_squared_to(_places[nearest]):
				nearest = n
		_text(Vector2(676, 194), "Nearest area", 17, MUTED)
		_text(Vector2(676, 232), nearest, 25, GOLD)
		_text(Vector2(676, 278), _distance(point) + " from you", 19, PAPER)
		_text(Vector2(676, 445), "Delete this point?" if _deleting else (
			"Rename point" if selected >= 0 else "New point"), 22, PAPER)
		_panel(Rect2(676, 464, 364, 50), SEA, RULE if _deleting else AQUA)
		if _deleting:
			_text(Vector2(687, 495), _fit_text(_notes[selected].label, 340., 19), 19, ROSE)
		_button(CANCEL, Rect2(676, 532, 166, 46), "Esc   Cancel")
		_button(COMMIT, Rect2(850, 532, 190, 46), "Enter   Delete" if _deleting else "Enter   Save",
			true, ROSE if _deleting else AQUA)
		if editor.visible:
			_text(Vector2(676, 619), "Up to %d characters" % Map.MAX_LABEL, 16, MUTED)


func _draw_list() -> void:
	_button(AREAS, Rect2(676, 167, 150, 42), "Areas", not _personal)
	_button(PINS, Rect2(834, 167, 206, 42), "My points    %d / %d" % [_notes.size(), Map.MAX_NOTES], _personal, ROSE)
	var total := _notes.size() if _personal else _names.size()
	for i in range(_page * ROWS, mini(total, (_page + 1) * ROWS)):
		var box := Rect2(676, 221 + (i % ROWS) * 41, 364, 39)
		var active: bool = selected == i if _personal else _names[i] == _area
		var label: String = _notes[i].label if _personal else _names[i]
		var point: Vector2 = _point(i) if _personal else _places[label]
		var at := box.position + Vector2(0, 26)
		_buttons[ROW + i] = box
		if active or _hover == ROW + i:
			_panel(box, SEA, AQUA if active else RULE)
		draw_circle(at + Vector2(12, -6), 4., ROSE if _personal else GOLD, true, -1., true)
		_text(at + Vector2(28, 0), _fit_text(label, 242., 18), 18, PAPER)
		_text(at + Vector2(276, 0), _distance(point), 16, AQUA, 84)
	if total == 0:
		_text(Vector2(676, 302), "Click the map to name a point", 19, PAPER, 364)
		_text(Vector2(676, 334), "or mark where you’re standing.", 18, MUTED, 364)
	if _pages() > 1:
		_button(PREV, Rect2(676, 437, 60, 34), "‹")
		_button(NEXT, Rect2(980, 437, 60, 34), "›")
		_text(Vector2(746, 460), "%d  /  %d" % [_page + 1, _pages()], 17, MUTED, 224)
	if selected >= 0:
		_button(RENAME, Rect2(676, 488, 176, 44), "R   Rename")
		_button(REMOVE, Rect2(860, 488, 180, 44), "Del   Delete", false, ROSE)
	elif _notes.size() >= Map.MAX_NOTES:
		_text(Vector2(676, 515), "Delete a point to make room.", 18, ROSE)
	else:
		_button(HERE, Rect2(676, 488, 176, 44), "H   Mark here", false, ROSE)
		_button(ADD, Rect2(860, 488, 180, 44), "Enter   Pin centre")
	draw_line(Vector2(676, 551), Vector2(1040, 551), RULE, 1.)
	_text(Vector2(676, 580), "Drag or arrows to pan   ·   Scroll to zoom", 16, MUTED)
	_text(Vector2(676, 607), "Click to pin   ·   Tab to find your points", 16, MUTED)
	_text(Vector2(676, 634), "M or Esc to return", 16, GOLD)


func _draw_chart() -> void:
	# Read the minimap's cached geography. The chart never loads a terrain
	# chunk or needs to sample wildlife, even on the whole-forest view.
	var ratio := CHART.size.x / span
	var atlas := Transform2D(0., _project(-Vector2.ONE * Map.METRES * .5))
	atlas = atlas.scaled_local(Vector2.ONE * (Map.METRES * ratio / Map.SIDE))
	var border := Rect2(_project(-Vector2.ONE * Country.LIMIT), Vector2.ONE * Country.LIMIT * 2. * ratio)
	_sheet.draw_rect(Rect2(Vector2.ZERO, CHART.size), Color("0b2634"))
	_sheet.draw_texture_rect(_map._map, Rect2(atlas.origin, Vector2.ONE * Map.METRES * ratio), false)
	if (center - _map._tile).length() + span * .5 <= 216.:
		_sheet.draw_texture_rect(_map._detail_map, Rect2(_project(_map._tile - Vector2.ONE * 216.), Vector2.ONE * 432. * ratio), false)
	_clearings(ratio)
	_water(atlas, ratio)
	var roads: Array[PackedVector2Array] = []
	var view := Rect2(Vector2.ZERO, CHART.size).grow(4.)
	for line in _map._trails:
		var path := atlas * line
		for i in range(1, path.size()):
			if view.intersects(Rect2(path[i - 1], path[i] - path[i - 1]).abs(), true):
				roads.append(path)
				break
	var weight := clampf(1.2 + ratio, 1.3, 4.)
	for ink in [true, false]:
		for road in roads:
			_sheet.draw_polyline(road, INK if ink else PATH, weight + 2. if ink else weight, true)
	_sheet.draw_rect(border, BRASS, false, 1.2)
	_key_and_scale(ratio)
	_markers()


# Follow the edge where the country plan gives way to grass. Only
# nearby openings are large enough to fill on the detailed chart.
func _clearings(ratio: float) -> void:
	if span > 3500.:
		return
	for gap: Vector2 in Country.GAPS:
		var pos := _project(gap)
		if not Rect2(Vector2.ZERO, CHART.size).grow(60. * ratio).has_point(pos):
			continue
		var outline := PackedVector2Array()
		for j in 36:
			var ray := Vector2.from_angle(j * TAU / 36.)
			var low := 0.
			var high := 60.
			for k in 6:
				var r := .5 * (low + high)
				if _world.country.clearing(gap + ray * r) < 22.:
					low = r
				else:
					high = r
			outline.append(pos + ray * low * ratio)
		_sheet.draw_colored_polygon(outline, Color("a1bd534a"))
		outline.append(outline[0])
		_sheet.draw_polyline(outline, Color("bed47885"), 1.5, true)


func _water(atlas: Transform2D, ratio: float) -> void:
	var lo := maxi(0, floori((center.y - span * .5 + Map.START_Z) / 3.))
	var hi := mini(_map._river.size(), ceili((center.y + span * .5 + Map.START_Z) / 3.) + 1)
	var river := atlas * _map._river.slice(lo, hi)
	if span > 2200.:
		_sheet.draw_polyline(river, INK, 5., true)
		_sheet.draw_polyline(river, RIVER, 3., true)
	elif absf(center.x) <= span * .5 + 200.:
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for i in river.size():
			var radius: Vector2 = Vector2.RIGHT * _world.half_width((i + lo) * 3 - Map.START_Z) * ratio
			left.append(river[i] - radius)
			right.append(river[i] + radius)
		_sheet.draw_polyline(left, RIVER, 2., true)
		_sheet.draw_polyline(right, RIVER, 2., true)
		right.reverse()
		_sheet.draw_colored_polygon(left + right, Color("198ea1"))
	for i in _map._shores.size():
		var p := _project(Country.POOLS[i])
		if not Rect2(Vector2.ZERO, CHART.size).grow(58. * ratio).has_point(p):
			continue
		if span > 3600.:
			_sheet.draw_circle(p, 1.8, RIVER, true, -1., true)
		else:
			var shore := atlas * _map._shores[i]
			_sheet.draw_colored_polygon(shore.slice(0, -1), Color("198ea1"))
			_sheet.draw_polyline(shore, RIVER, 1.4, true)
			if Country.POOLS[i] == Country.ISLANDS:
				for d in [Vector2(-10, 4), Vector2(13, -3), Vector2(-24, -9)]:
					_sheet.draw_circle(p + d * ratio, 3.6 * ratio, Color("638663"), true, -1., true)


func _key_and_scale(ratio: float) -> void:
	_occupied = [Rect2(9, 9, 47, 59), Rect2(8, 572, 164, 52)]
	_sheet.draw_circle(Vector2(33, 38), 24., INK, true, -1., true)
	_sheet.draw_arc(Vector2(33, 38), 24., 0., TAU, 32, BRASS, 1.4, true)
	_sheet.draw_string(FONT, Vector2(25, 36), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, PAPER)
	_sheet.draw_colored_polygon([Vector2(33, 38), Vector2(41, 55), Vector2(33, 50), Vector2(25, 55)], GOLD)
	var metres := 10
	for step in [20, 50, 100, 200, 500, 1000, 2000]:
		if step * ratio <= 143.:
			metres = step
	var a := Vector2(21, 609)
	var b := a + Vector2.RIGHT * metres * ratio
	var label := "%d m" % metres if metres < 1000 else "%d km" % (metres * .001)
	_sheet.draw_rect(Rect2(12, 576, b.x - 2, 44), Color("07192ae8"))
	_sheet.draw_string(ThemeDB.fallback_font, a + Vector2.UP * 11., label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, PAPER)
	_sheet.draw_polyline([a + Vector2.UP * 5, a, b, b + Vector2.UP * 5], PAPER, 2., true)
	for i in 4:
		var d := Vector2.RIGHT.rotated(i * PI * .5)
		_sheet.draw_line(MID + d * 5., MID + d * 13., INK, 4.)
		_sheet.draw_line(MID + d * 5., MID + d * 13., PAPER, 1.5)


func _label(p: Vector2, label: String, tint: Color, priority := false, patrol := false) -> void:
	if not Rect2(Vector2.ZERO, CHART.size).has_point(p):
		return
	var font := ThemeDB.fallback_font
	var px := 18 if priority else 16
	var text := _fit_text(label, 290., px)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * .5 + 7.
	var pad := 19. if priority else 10.
	var options := [Vector2(w + pad, 0), Vector2(-w - pad, 0), Vector2(0, -pad - 13.), Vector2(0, pad + 13.)]
	# Patrols have no sidebar entry. A crowded chart can still fit the name
	# by sliding it along the top or bottom of the shield.
	if patrol:
		for height in [pad + 13., pad + 43., pad + 73.]:
			for off in [.55, -.55, .95, -.95, 0.]:
				options.append(Vector2(off * w, height))
				options.append(Vector2(off * w, -height))
	for d: Vector2 in options:
		var box := Rect2((p + d - Vector2(w, 13)).round(), Vector2(2*w, 26))
		if not Rect2(Vector2.ZERO, CHART.size).grow(-3.).encloses(box):
			continue
		if _occupied.any(func(other): return box.intersects(other)):
			continue
		_occupied.append(box.grow(2.))
		if patrol and absf(d.y) > pad + 13.:
			var end := p.clamp(box.position, box.end)
			var start := p + p.direction_to(end) * 15.
			_sheet.draw_line(start, end, INK, 3., true)
			_sheet.draw_line(start, end, Map.GOLD, 1., true)
		if priority:
			_sheet.draw_rect(box, INK)
		var at := box.position + Vector2(7, 19)
		_sheet.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, INK)
		_sheet.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
		return


func _pin_at(point: Vector2) -> Vector2:
	# Keep the walker's heading visible underneath a point marked here.
	var p := _project(point)
	return p + Vector2.UP * 24. if p.distance_to(_project(_here())) <= 20. else p


func _pin(point: Vector2, active: bool) -> void:
	var origin := _project(point)
	var p := _pin_at(point)
	_occupied.append(Rect2(p - Vector2(10, 24), Vector2(20, 24)))
	if p != origin:
		_sheet.draw_line(p, origin, ROSE, 1.5, true)
	var top := p + Vector2.UP * 14.
	if active:
		_sheet.draw_circle(top, 14., GOLD, false, 2., true)
	_sheet.draw_colored_polygon([p + Vector2.DOWN * 2., top + Vector2(-10, 1), top + Vector2(10, 1)], INK)
	_sheet.draw_circle(top, 10., INK, true, -1., true)
	_sheet.draw_colored_polygon([p, top + Vector2(-8, 1), top + Vector2(8, 1)], ROSE)
	_sheet.draw_circle(top, 8., ROSE, true, -1., true)
	_sheet.draw_circle(top, 3.3, INK, true, -1., true)


# In the forest overview the player and patrol can be only a pixel apart.
# Reserve room for a shield without obscuring the player, labels or pin editor.
func _car_slot(p: Vector2) -> Vector2:
	var safe := Rect2(Vector2.ZERO, CHART.size).grow(-23.)
	var base := p.clamp(safe.position, safe.end)
	for i in 33:
		var at := base
		if i:
			var direction := Vector2.from_angle((i - 1) * TAU / 8.)
			at = (base + direction * (36. + 24. * floorf((i - 1) / 8.))).clamp(safe.position, safe.end)
		var box := Rect2(at - Vector2.ONE * 16., Vector2.ONE * 32.)
		if not _occupied.any(func(other): return box.intersects(other)):
			_occupied.append(box)
			return at
	return base


func _patrol_cars(you: Vector2) -> void:
	var view := Rect2(Vector2.ZERO, CHART.size)
	for car in _map.patrol_cars:
		var location := Vector2(car.position.x, car.position.z)
		var p := _project(location)
		var distant := not view.has_point(p)
		if distant and not view.has_point(you):
			continue
		var at := _car_slot(p)
		if distant:
			var out := you.direction_to(p)
			var side := out.orthogonal() * 8.
			_sheet.draw_colored_polygon([at + out * 22., at + side, at - side], INK)
			_sheet.draw_colored_polygon([at + out * 20., at + side * .8, at - side * .8], Map.GOLD)
		elif p.distance_to(at) > 16.:
			_sheet.draw_line(at, p, INK, 3., true)
			_sheet.draw_line(at, p, Map.GOLD, 1., true)
		Map.draw_patrol_car(_sheet, at, 1.45)
		_label(at, "Ranger car  ·  " + _distance(location), Map.GOLD, true, true)


func _markers() -> void:
	var you := _project(_here())
	_occupied.append(Rect2(you - Vector2.ONE * 15., Vector2.ONE * 30.))
	var areas := {}
	for n: String in _places:
		if span > 1400. and n != _area and n != "Camp" and n not in Country.REGIONS and n not in Country.LANDMARKS:
			continue
		var p := _project(_places[n])
		if not Rect2(Vector2.ZERO, CHART.size).has_point(p):
			continue
		areas[n] = p
		_sheet.draw_circle(p, 5.5, INK, true, -1., true)
		_sheet.draw_circle(p, 3.5, GOLD, true, -1., true)
		_occupied.append(Rect2(p - Vector2.ONE * 6., Vector2.ONE * 12.))
	for i in _notes.size():
		_pin(_point(i), i == selected)
	if editor.visible and selected < 0:
		_pin(_pending, true)
	if selected >= 0:
		_label(_pin_at(_point(selected)) + Vector2.UP * 13., _notes[selected].label, ROSE, true)
	if _area in areas:
		_label(areas[_area], _area, GOLD, true)
	_label(you, "You", AQUA, true)
	_patrol_cars(you)
	for i in _notes.size():
		if i != selected:
			_label(_pin_at(_point(i)) + Vector2.UP * 13., _notes[i].label, ROSE)
	for n: String in areas:
		if n != _area and (n != "Camp" or you.distance_to(areas[n]) > 14.):
			_label(areas[n], n, GOLD if n in Country.REGIONS or n == "Camp" else PAPER)
	var facing := Transform2D(-_world.player.rotation.y, you)
	var arrow := facing * PackedVector2Array([Vector2(0, -14), Vector2(10, 10), Vector2(0, 6), Vector2(-10, 10), Vector2(0, -14)])
	_sheet.draw_polyline(arrow, INK, 6., true)
	_sheet.draw_colored_polygon(arrow.slice(0, 4), Color("ff714e"))
	_sheet.draw_polyline(arrow, PAPER, 2., true)

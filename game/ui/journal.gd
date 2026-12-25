extends "res://ui/field_panel.gd"
## The portrait records a first sighting, then the first completed hunt.
signal dismissed

const Notes := preload("res://ui/journal_notes.gd")
const Portrait := preload("res://ui/portrait.gd")
const H := Notes.H
const TITLE := preload("res://ui/Cinzel.ttf")
const FERN := preload("res://ui/fern.svg")
const FRAME := Vector2(1016, 630)
const ROWS := 10
const CLOSE := Rect2(949, 15, 44, 44)
const FIND := Rect2(26, 91, 389, 37)
const LEFT := Rect2(26, 566, 94, 38)
const RIGHT := Rect2(321, 566, 94, 38)
const ART := Rect2(452, 151, 532, 225)
enum { ALL, SEEN, HUNTED, LOCKED, PREVIEW }
const FILTERS := ["All", "Seen", "Hunted", "Locked", "Preview"]
const GLOW := [AQUA, Color("ffaf77"), Color("d2b5ff"), Color("c1eeff")]
const LINE := Color("305764")
var _book: Trade
var _portrait: Portrait
var _matches: Array[int] = []
var _index := 0
var _filter := 0
var _query := ""
var _typing := false
var _rotate := false
var _zoom := 1.
var _origin := Vector2.ZERO
var _pointer := -Vector2.ONE


func _ready() -> void:
	hide()
	set_process_input(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 100
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)


func _fit() -> void:
	var density := maxf(.1, get_viewport().get_screen_transform().get_scale().x)
	_zoom = maxf(.01, minf(clampf(1. / density, 1., 1.4),
		minf((size.x - 26.) / FRAME.x, (size.y - 26.) / FRAME.y)))
	_origin = ((size - FRAME * _zoom) * .5).round()
	queue_redraw()


func open(book: Trade) -> void:
	_book = book
	_query = ""
	_typing = false
	_filter = 0
	_pointer = -Vector2.ONE
	mouse_default_cursor_shape = CURSOR_ARROW
	show()
	set_process_input(true)
	_fit()
	_filter_list(-1 if book.journal.is_empty() else book.journal.back())


func refresh() -> void:
	if visible:
		_filter_list(_matches[_index] if _matches else -1)


func _clear_portrait() -> void:
	_rotate = false
	if _portrait:
		_portrait.free()
		_portrait = null


func _dismiss() -> void:
	hide()
	set_process_input(false)
	_clear_portrait()
	_book = null
	dismissed.emit()


func _filter_list(prefer := -1) -> void:
	_matches.clear()
	var needle := _query.to_lower().replace("'", "’")
	for kind in H.NAMES.size():
		var status := LOCKED
		if kind in _book.journal:
			status = HUNTED if _book.sightings[kind].count > 0 else SEEN
		if _filter == PREVIEW and kind not in H.SITE_CHECK:
			continue
		if _filter not in [ALL, PREVIEW] and _filter != status:
			continue
		if needle.is_empty() or needle in H.NAMES[kind].to_lower() or needle in Notes.scientific(kind).to_lower():
			_matches.append(kind)
	_matches.sort_custom(func(a, b): return H.NAMES[a] < H.NAMES[b])
	_select(maxi(0, _matches.find(prefer)))


func _select(index: int) -> void:
	_rotate = false
	_index = clampi(index, 0, maxi(0, _matches.size() - 1))
	var kind := _matches[_index] if not _matches.is_empty() else -1
	if kind in _book.journal and _book.sightings.has(kind):
		if not _portrait:
			_portrait = Portrait.new()
			add_child(_portrait)
		_portrait.show_record(kind, _book.sightings[kind])
	else:
		_clear_portrait()
	queue_redraw()


func _first() -> int:
	return _index - _index % ROWS


func _page(delta: int) -> void:
	var first := _first() + ROWS * delta
	if first >= 0 and first < _matches.size():
		_select(first)


func _tab(i: int) -> Rect2:
	return Rect2(26 + i * 79, 138, 73, 33)


func _row(i: int) -> Rect2:
	return Rect2(26, 183 + i % ROWS * 37, 389, 35)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if event.echo and key not in [KEY_UP, KEY_DOWN, KEY_BACKSPACE]:
			return
		if key == KEY_ESCAPE or (key == KEY_O and not _typing):
			_dismiss()
			return
		if _typing:
			if key in [KEY_ENTER, KEY_KP_ENTER]:
				_typing = false
			elif key == KEY_BACKSPACE:
				_query = _query.left(-1)
				_filter_list()
			elif event.unicode >= 32:
				var next := _query + String.chr(event.unicode)
				if ThemeDB.fallback_font.get_string_size(next, 0, -1, 16).x < 290:
					_query = next
					_filter_list()
			queue_redraw()
			return
		match key:
			KEY_TAB:
				_filter = posmod(_filter + (-1 if event.shift_pressed else 1), FILTERS.size())
				_filter_list()
			KEY_SLASH:
				_typing = true
			KEY_DOWN, KEY_UP:
				_select(_index + (1 if key == KEY_DOWN else -1))
			KEY_LEFT, KEY_PAGEUP:
				_page(-1)
			KEY_RIGHT, KEY_PAGEDOWN:
				_page(1)
			KEY_HOME, KEY_END:
				_select(0 if key == KEY_HOME else _matches.size() - 1)
		queue_redraw()
	elif event is InputEventMouse:
		_pointer = (event.position - _origin) / _zoom
		if event is InputEventMouseMotion and _rotate and _portrait:
			_portrait.turn(.009 * event.relative.x / _zoom)
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_rotate = false
				if event.pressed:
					_click()
			elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
				_page(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		queue_redraw()


func _click() -> void:
	_typing = FIND.has_point(_pointer)
	if _typing:
		if _pointer.x > FIND.end.x - 37:
			_query = ""
			_filter_list()
	elif CLOSE.has_point(_pointer):
		_dismiss()
	elif ART.has_point(_pointer) and _portrait:
		_rotate = true
	elif LEFT.has_point(_pointer) or RIGHT.has_point(_pointer):
		_page(-1 if LEFT.has_point(_pointer) else 1)
	else:
		for i in FILTERS.size():
			if _tab(i).has_point(_pointer):
				_filter = i
				_filter_list()
				return
		for i in range(_first(), mini(_first() + ROWS, _matches.size())):
			if _row(i).has_point(_pointer):
				_select(i)
				return


func _draw() -> void:
	if not _book:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("020b19b8"))
	draw_set_transform(_origin, 0, Vector2.ONE * _zoom)
	var frame := Rect2(Vector2.ZERO, FRAME)
	_panel(frame.grow(7), Color("03101dbd"), Color.TRANSPARENT, 21)
	_panel(frame, Color("0a2333"), BRASS, 17, 1.4)
	_panel(Rect2(2, 2, FRAME.x - 4, 71), Color("103742"), Color.TRANSPARENT, 16)
	draw_texture_rect(FERN, Rect2(23, 19, 62, 35), false)
	draw_string(TITLE, Vector2(99, 48), "Animal journal", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, PAPER)
	var count := _book.journal.size()
	_text(Vector2(578, 33), "%d of %d species recorded" % [count, H.NAMES.size()], 16, AQUA, 345.)
	draw_rect(Rect2(606, 47, 289, 5), INK)
	draw_rect(Rect2(606, 47, 289. * count / H.NAMES.size(), 5), AQUA)
	_cross(CLOSE)
	draw_line(Vector2(433, 93), Vector2(433, 604), LINE)
	var cursor := CURSOR_ARROW
	if FIND.has_point(_pointer):
		cursor = CURSOR_IBEAM
	if CLOSE.has_point(_pointer) or LEFT.has_point(_pointer) or RIGHT.has_point(_pointer):
		cursor = CURSOR_POINTING_HAND
	_draw_list()
	for i in FILTERS.size():
		if _tab(i).has_point(_pointer):
			cursor = CURSOR_POINTING_HAND
	if _matches.is_empty():
		_text(Vector2(449, 319), "No matching species", 23, PAPER, 535)
		_text(Vector2(449, 352), "Try another name or filter.", 17, MUTED, 535)
	else:
		if Rect2(26, 183, 389, 37 * mini(ROWS, _matches.size() - _first())).has_point(_pointer):
			cursor = CURSOR_POINTING_HAND
		if _portrait and (ART.has_point(_pointer) or _rotate):
			cursor = CURSOR_DRAG
		_detail(_matches[_index])
	mouse_default_cursor_shape = cursor


func _cross(box: Rect2) -> void:
	var p := box.get_center()
	for side in [-1., 1.]:
		var d := Vector2(8., 8. * side)
		draw_line(p - d, p + d, GOLD if box.has_point(_pointer) else MUTED, 2.2, true)


func _lock(at: Vector2, s: float, ink: Color) -> void:
	draw_arc(at - Vector2(0, 2) * s, 5. * s, PI, TAU, 14, ink, 2. * s, true)
	_panel(Rect2(at - Vector2(7, 2) * s, Vector2(14, 11) * s), ink, Color.TRANSPARENT, 1.5 * s)
	draw_circle(at + Vector2(0, 3) * s, 1.6 * s, INK)


func _button(box: Rect2, label: String, active := false, enabled := true) -> void:
	var hover := enabled and box.has_point(_pointer)
	_panel(box, Color("1c544e") if active else INK, AQUA if active or hover else LINE, 6)
	var ink := PAPER if hover or active else (MUTED if enabled else LINE)
	_text(box.position + Vector2(0, box.size.y * .5 + 5), label, 15, ink, box.size.x)


func _draw_list() -> void:
	_panel(FIND, INK, AQUA if _typing else LINE)
	draw_arc(Vector2(47, 108), 7, 0, TAU, 24, MUTED, 1.8, true)
	draw_line(Vector2(52, 113), Vector2(58, 119), MUTED, 1.8, true)
	var text := _query + ("|" if _typing else "")
	_text(Vector2(72, 115), "Search species" if text.is_empty() else text, 16, MUTED if text.is_empty() else PAPER)
	if _query.is_empty():
		_text(Vector2(386, 115), "/", 16, MUTED)
	else:
		_cross(Rect2(378, 91, 37, 37))
	for i in FILTERS.size():
		_button(_tab(i), FILTERS[i], i == _filter)
	for i in range(_first(), mini(_first() + ROWS, _matches.size())):
		var k := _matches[i]
		var row := _row(i)
		var known: bool = k in _book.journal
		if i == _index or row.has_point(_pointer):
			_panel(row, Color("194c4b") if i == _index else Color("153445"), AQUA if i == _index else LINE, 5)
		var p := row.position + Vector2(20, 17)
		if known and _book.sightings[k].count:
			draw_colored_polygon([p + Vector2(0, -8), p + Vector2(6, 0),
				p + Vector2(0, 8), p - Vector2(6, 0)], GOLD)
			draw_circle(p, 2.5, INK)
		elif known:
			draw_polyline([p + Vector2(-7, 0), p + Vector2(-2, 5), p + Vector2(7, -5)], AQUA, 2.3, true)
		else:
			_lock(p, .79, Color("7ba0a5"))
		var px := 15 if k in H.SITE_CHECK else 16
		_text(row.position + Vector2(41, 23), H.NAMES[k], px, PAPER if known or i == _index else MUTED)
		if k in H.SITE_CHECK:
			_text(row.position + Vector2(305, 22), "PREVIEW", 12, GOLD, 77)
	var pages := ceili(float(_matches.size()) / ROWS)
	_button(LEFT, "Previous", false, _first() > 0)
	_button(RIGHT, "Next", false, _first() + ROWS < _matches.size())
	var counter := "%d / %d" % [1 + floori(float(_index) / ROWS), pages] if pages else "0 matches"
	_text(Vector2(120, 591), counter, 17, MUTED, 201)


func _detail(kind: int) -> void:
	var preview := kind in H.SITE_CHECK
	_text(Vector2(452, 114), H.NAMES[kind], 24 if H.NAMES[kind].length() > 24 else 27, PAPER)
	_text(Vector2(452, 138), Notes.scientific(kind), 16, MUTED)
	if preview:
		_text(Vector2(887, 138), "PREVIEW", 14, GOLD, 95)
	_panel(ART.grow(3), INK, LINE, 4)
	_landscape(kind)
	if not _portrait:
		draw_rect(ART, Color("02142d66"))
		draw_circle(ART.get_center(), 45., Color("07192acc"))
		draw_arc(ART.get_center(), 45., 0, TAU, 48, BRASS, 1.5, true)
		_lock(ART.get_center(), 2.2, GOLD)
		_text(Vector2(450, 426), "Undiscovered", 23, PAPER, 535)
		_text(Vector2(450, 466), "Keep the animal in view for a moment to record it.", 17, MUTED, 535)
		if preview:
			_text(Vector2(450, 500), "Preview species can only be placed in developer mode.", 16, GOLD, 535)
		_text(Vector2(450, 590), "O or Esc to close", 16, MUTED, 535)
		return
	if kind not in H.FISH and kind not in H.BATS:
		var p := Vector2(ART.get_center().x, ART.position.y + ART.size.y * _portrait.ground - 5.)
		draw_set_transform(_origin + p * _zoom, 0., Vector2(_portrait.span * 202., 12.) * _zoom)
		draw_circle(Vector2.ZERO, 1., Color("021a2a88"), true, -1., true)
		draw_set_transform(_origin, 0, Vector2.ONE * _zoom)
	draw_texture_rect(_portrait.get_texture(), ART, false)
	_text(Vector2(467, 365), "Drag to turn", 13, PAPER)
	var r: Dictionary = _book.sightings[kind]
	var tier: int = Trade.Value.VARIANT.find(r.variant)
	var details := "%s · %s     /     %s · %s" % [r.variant, r.rarity, "Young" if r.young else "Adult", Trade.weight(r.grams)]
	_text(Vector2(452, 404), details, 17, GLOW[tier])
	_text(Vector2(840, 404), ("Hunted · %d" % r.count) if r.count else "Seen", 16, GOLD, 144)
	_field(440, "Habitat", Notes.habitat(kind))
	_field(469, "Activity", Notes.PERIOD[H.PERIOD[kind]] + "   ·   " + Notes.group(kind))
	_field(498, "Food", Notes.diet(kind))
	_text(Vector2(452, 531), Notes.note(kind), 15, MUTED)
	draw_line(Vector2(452, 552), Vector2(984, 552), LINE)
	var xp := "%d XP first hunt    ·    %d XP repeat" % [Trade.discovery_xp(kind, tier), Trade.repeat_xp(kind, tier)]
	_text(Vector2(452, 591), xp, 16, GOLD)
	_text(Vector2(843, 591), "O or Esc to close", 15, MUTED, 141)


func _field(y: int, label: String, value: String) -> void:
	_text(Vector2(452, y), label.to_upper(), 14, AQUA)
	_text(Vector2(551, y), value, 17, PAPER)


func _landscape(kind: int) -> void:
	# Layered strips frame the 3D model. Each portrait keeps the same
	# horizon while the silhouette and pool of light change with its habitat.
	var sky := Color("4a9e98") if kind in H.BANK else Color("57977f")
	var dark: bool = H.PERIOD[kind] == H.NIGHT
	if dark:
		sky = Color("345573")
	draw_rect(ART, sky)
	var center := ART.position + Vector2(103., 55.)
	if kind in H.AQUATIC:
		for i in 6:
			var x := ART.position.x + 83 * i + 10
			var y := ART.position.y + 6 + i % 3 * 4
			draw_line(Vector2(x, y), Vector2(x + 89, y), Color("b1fff578"), 3.)
			draw_line(Vector2(x + 50, y + 8), Vector2(x + 104, y + 8), Color("9beedd66"), 1.)
	else:
		draw_circle(center, 43, Color("87cdcd") if dark else Color("ffcb80"))
		if dark:
			draw_circle(center + Vector2(16, -7), 36, sky)
	for j in 3:
		var path := PackedVector2Array([ART.position + Vector2(0., ART.size.y)])
		for i in 29:
			var x := i / 28.0
			var y := .32 + .157 * j + sin(4. * x + j * 2.3) * .099 + sin(i * 2.73) * .036
			path.append(ART.position + ART.size * Vector2(x, y))
		path.append(ART.end)
		draw_colored_polygon(path, sky.lerp(Color("092539"), .3 + j * .22))
	var floor_y := ART.position.y + ART.size.y * .78
	draw_rect(Rect2(ART.position.x, floor_y, ART.size.x, ART.end.y - floor_y), Color("133444"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 215 + kind
	for side in [-1., 1.]:
		var root_x: float = ART.get_center().x + side * 241.
		for i in 18:
			var base := Vector2(root_x - side * rng.randf_range(-19., 37.), ART.end.y - 3)
			var blade := Vector2(-side * rng.randf_range(5., 72.), -rng.randf_range(24., 97.))
			var mid := base + blade * .5 - Vector2.UP * 3.
			var tint := [Color("092635"), Color("1b5254"), Color("236560")][i % 3] as Color
			draw_colored_polygon([base, mid + Vector2(8., 0), base + blade, mid - Vector2(8., 0)], tint)

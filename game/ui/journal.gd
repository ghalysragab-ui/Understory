extends "res://ui/field_panel.gd"
## The portrait records a first sighting, then the first completed hunt.
signal dismissed

const Notes := preload("res://ui/journal_notes.gd")
const Portrait := preload("res://ui/portrait.gd")
const River := Trade.River
const RiverPortrait := preload("res://ui/river_portrait.gd")
const H := Notes.H
const SPECIES := Trade.Value.NAMES
const TITLE := preload("res://ui/Cinzel.ttf")
const FERN := preload("res://ui/fern.svg")
const FRAME := Vector2(1016, 630)
const ROWS := 10
const CLOSE := Rect2(949, 15, 44, 44)
const FIND := Rect2(26, 91, 389, 37)
const LEFT := Rect2(26, 566, 94, 38)
const RIGHT := Rect2(321, 566, 94, 38)
const ART := Rect2(452, 151, 532, 225)
enum { ALL, SEEN, HUNTED, LOCKED, PREVIEW, RIVER }
const FILTERS := ["All", "Seen", "Hunted", "Unseen", "Preview", "River log"]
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
	var latest := book.last_kind
	if latest < 0:
		# Walks saved before the shared journal have two separate histories.
		if not book.journal.is_empty():
			latest = book.journal.back()
		elif not book.river_seen.is_empty():
			latest = River.BASE + River.IDS.find(book.river_seen.keys().back())
	_filter_list(latest)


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


# Only the dedicated river log uses local indices. Every other tab uses
# the complete species list, keeping existing forest numbers intact.
func _kind(index: int) -> int:
	return _matches[index] + (River.BASE if _filter == RIVER else 0)


func _record(kind: int) -> Dictionary:
	if kind >= River.BASE:
		return _book.river_seen.get(River.IDS[kind - River.BASE], {})
	return _book.sightings.get(kind, {})


func _set_filter(next: int) -> void:
	var recent := _kind(_index) if _matches else -1
	if next == RIVER or _filter == RIVER:
		_query = ""
	if next == RIVER:
		if recent >= River.BASE:
			recent -= River.BASE
		else:
			recent = -1 if _book.river_seen.is_empty() else River.IDS.find(_book.river_seen.keys().back())
	_filter = next
	_filter_list(recent)


func _filter_list(prefer := -1) -> void:
	_matches.clear()
	var needle := _query.to_lower().replace("'", "’")
	var start := River.BASE if _filter == RIVER else 0
	for kind in range(start, SPECIES.size()):
		var page := _record(kind)
		# A completed hunt still counts as having seen the animal.
		if _filter == SEEN and page.is_empty():
			continue
		if _filter == HUNTED and not page.get("count", 0):
			continue
		if _filter == LOCKED and not page.is_empty():
			continue
		if _filter == PREVIEW and kind not in H.SITE_CHECK:
			continue
		if not needle.is_empty() and needle not in SPECIES[kind].to_lower():
			var latin := River.scientific(kind - River.BASE) if kind >= River.BASE else Notes.scientific(kind)
			if needle not in latin.to_lower():
				continue
		_matches.append(kind - start)
	if _filter != RIVER:
		_matches.sort_custom(func(a, b): return SPECIES[a] < SPECIES[b])
	_select(maxi(0, _matches.find(prefer)))


func _select(index: int) -> void:
	_rotate = false
	_index = clampi(index, 0, maxi(0, _matches.size() - 1))
	var kind := _kind(_index) if _matches else -1
	var page := _record(kind)
	if page.is_empty():
		_clear_portrait()
	else:
		var river := kind >= River.BASE
		if not _portrait or (_portrait is RiverPortrait) != river:
			_clear_portrait()
			_portrait = RiverPortrait.new() if river else Portrait.new()
			add_child(_portrait)
		_portrait.show_record(kind - River.BASE if river else kind, page)
	queue_redraw()


func _first() -> int:
	return _index - _index % ROWS


func _page(delta: int) -> void:
	var first := _first() + ROWS * delta
	if first >= 0 and first < _matches.size():
		_select(first)


func _tab(i: int) -> Rect2:
	if i == RIVER:
		return Rect2(396, 18, 172, 38)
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
				_set_filter(posmod(_filter + (-1 if event.shift_pressed else 1), FILTERS.size()))
			KEY_R:
				_set_filter(ALL if _filter == RIVER else RIVER)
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
				_set_filter(ALL if i == RIVER and _filter == RIVER else i)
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
	var count := _book.river_seen.size() + (0 if _filter == RIVER else _book.journal.size())
	var total := River.NAMES.size() if _filter == RIVER else SPECIES.size()
	_text(Vector2(578, 33), "%d of %d species recorded" % [count, total], 16, AQUA, 345.)
	draw_rect(Rect2(606, 47, 289, 5), INK)
	draw_rect(Rect2(606, 47, 289. * count / total, 5), AQUA)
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
		var kind := _kind(_index)
		if kind >= River.BASE:
			_river_page(kind - River.BASE)
		else:
			_detail(kind)
		_text(Vector2(818, 138), "Observe & hunt", 15, AQUA, 166.)
		if _portrait:
			var hunts: int = _record(kind).get("count", 0)
			var progress := "Seen  ·  1 hunt" if hunts == 1 else "Seen  ·  %d hunts" % hunts
			_text(Vector2(824, 404), progress, 15, GOLD, 160.)
	mouse_default_cursor_shape = cursor


func _cross(box: Rect2) -> void:
	var p := box.get_center()
	for side in [-1., 1.]:
		var d := Vector2(8., 8. * side)
		draw_line(p - d, p + d, GOLD if box.has_point(_pointer) else MUTED, 2.2, true)


func _unknown_portrait() -> void:
	draw_rect(ART, Color("02142d66"))
	draw_circle(ART.get_center(), 45., Color("07192acc"))
	draw_arc(ART.get_center(), 45., 0, TAU, 48, BRASS, 1.5, true)
	_text(ART.get_center() + Vector2(-30, 17), "?", 48, GOLD, 60)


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
		if i == RIVER:
			_river_tab()
		else:
			_button(_tab(i), FILTERS[i], i == _filter)
	for i in range(_first(), mini(_first() + ROWS, _matches.size())):
		var k := _kind(i)
		var row := _row(i)
		var record := _record(k)
		var known := not record.is_empty()
		if i == _index or row.has_point(_pointer):
			_panel(row, Color("194c4b") if i == _index else Color("153445"), AQUA if i == _index else LINE, 5)
		var p := row.position + Vector2(20, 17)
		if record.get("count", 0):
			draw_colored_polygon([p + Vector2(0, -8), p + Vector2(6, 0),
				p + Vector2(0, 8), p - Vector2(6, 0)], GOLD)
			draw_circle(p, 2.5, INK)
		elif known:
			draw_polyline([p + Vector2(-7, 0), p + Vector2(-2, 5), p + Vector2(7, -5)], AQUA, 2.3, true)
		else:
			draw_arc(p, 5.5, 0., TAU, 20, Color("7ba0a5"), 1.6, true)
		var px := 15 if k in H.SITE_CHECK else 16
		_text(row.position + Vector2(41, 23), SPECIES[k], px, PAPER if known or i == _index else MUTED)
		if k in H.SITE_CHECK:
			_text(row.position + Vector2(305, 22), "PREVIEW", 12, GOLD, 77)
		elif k >= River.BASE and _filter != RIVER:
			_text(row.position + Vector2(305, 22), "RIVER", 12, AQUA, 77)
	if _filter == RIVER:
		_river_chart()
		return
	var pages := ceili(float(_matches.size()) / ROWS)
	_button(LEFT, "Previous", false, _first() > 0)
	_button(RIGHT, "Next", false, _first() + ROWS < _matches.size())
	var counter := "%d / %d" % [1 + floori(float(_index) / ROWS), pages] if pages else "0 matches"
	_text(Vector2(120, 591), counter, 17, MUTED, 201)


func _river_tab() -> void:
	var rect := _tab(RIVER)
	_button(rect, "", _filter == RIVER)
	var corner := rect.position
	for j in 2:
		var wave := PackedVector2Array()
		for i in 23:
			wave.append(corner + Vector2(15. + i, 16. + j * 7. + 1.9 * sin(i * .41)))
		draw_polyline(wave, AQUA, 1.8, true)
	_text(corner + Vector2(48, 24), FILTERS[RIVER], 16, PAPER)
	_panel(Rect2(corner + Vector2(134, 7), Vector2(25, 24)), INK, BRASS, 4.)
	_text(corner + Vector2(134, 24), "R", 14, GOLD, 25.)


# Show the pools in geographic order, with distances reckoned from
# the timber landing. This is a guide to habitat, not a live animal radar.
func _river_chart() -> void:
	_panel(Rect2(26, 384, 389, 219), INK, LINE)
	_text(Vector2(47, 411), "ITURI    /    HIPPO POOLS", 14, AQUA)
	var path := PackedVector2Array()
	for i in 70:
		path.append(Vector2(68. + 9. * sin(i * .17) + 4. * cos(i * .35), 425. + i * 2.36))
	draw_polyline(path, Color("18626d"), 9., true)
	draw_polyline(path, AQUA, 1.4, true)
	var names := ["Mist Pool", "Fig Pool", "Landing", "Reed Pool", "Sunbird Pool"]
	var distance := ["5.35 km north", "1.67 km north", "Start", "325 m south", "3.64 km south"]
	for i in names.size():
		var p := path[5 + 15 * i]
		var color := GOLD if i == 2 else PAPER
		draw_circle(p, 6., INK, true, -1., true)
		draw_circle(p, 3.6, color, true, -1., true)
		_text(Vector2(100., p.y + 5.), names[i], 16, color)
		_text(Vector2(253., p.y + 5.), distance[i], 15, GOLD if i == 2 else MUTED)


func _river_page(kind: int) -> void:
	_text(Vector2(452, 114), River.NAMES[kind], 27, PAPER)
	_text(Vector2(452, 138), River.scientific(kind), 16, MUTED)
	_panel(ART.grow(3), INK, LINE, 4)
	_landscape(kind, true)
	if not _portrait:
		_unknown_portrait()
		_text(Vector2(452, 426), "Where to look", 22, PAPER, ART.size.x)
		draw_multiline_string(ThemeDB.fallback_font, Vector2(464, 464), River.CLUE[kind],
			HORIZONTAL_ALIGNMENT_CENTER, ART.size.x - 24., 17, 3, MUTED)
		_text(Vector2(452, 534), "Keep the animal in view for a moment to record it.", 16, AQUA, ART.size.x)
	else:
		draw_texture_rect(_portrait.get_texture(), ART, false)
		_text(Vector2(467, 365), "Drag to turn", 13, PAPER)
		var page: Dictionary = _book.river_seen[River.IDS[kind]]
		var first := "First seen    ·    Day %d" % page.day
		first += "    ·    " + ("Young" if page.young else "Adult")
		_text(Vector2(452, 404), first, 17, GOLD)
		var metres: float = page.z - 31.
		var station := "Near the landing" if absf(metres) < 35. else "%d m %s" % [
			roundi(absf(metres)), "north" if metres < 0. else "south"]
		_text(Vector2(606, 591), station, 15, MUTED, 205.)
		_field(435, "Habitat", River.HABITAT[kind])
		_field(464, "Activity", River.ACTIVITY[kind])
		_field(493, "Food", River.FOOD[kind])
		draw_multiline_string(ThemeDB.fallback_font, Vector2(452, 522), River.NOTES[kind],
			HORIZONTAL_ALIGNMENT_LEFT, ART.size.x, 15, 2, MUTED)
	draw_line(Vector2(452, 558), Vector2(984, 558), LINE)
	_text(Vector2(452, 591), "R   All species" if _filter == RIVER else "R   River log", 16, AQUA)
	_text(Vector2(843, 591), "O or Esc to close", 15, MUTED, 141)


func _detail(kind: int) -> void:
	var preview := kind in H.SITE_CHECK
	_text(Vector2(452, 114), H.NAMES[kind], 24 if H.NAMES[kind].length() > 24 else 27, PAPER)
	_text(Vector2(452, 138), Notes.scientific(kind), 16, MUTED)
	_panel(ART.grow(3), INK, LINE, 4)
	_landscape(kind)
	if not _portrait:
		_unknown_portrait()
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
	_field(440, "Habitat", Notes.habitat(kind))
	_field(469, "Activity", Notes.PERIOD[H.PERIOD[kind]] + "   ·   " + Notes.group(kind))
	_field(498, "Food", Notes.diet(kind))
	_text(Vector2(452, 531), Notes.note(kind), 15, MUTED)
	draw_line(Vector2(452, 552), Vector2(984, 552), LINE)
	var xp := "%d XP first hunt    ·    %d XP repeat" % [Trade.discovery_xp(kind, tier, r.grams), Trade.repeat_xp(kind, tier, r.grams)]
	_text(Vector2(452, 591), xp, 16, GOLD)
	_text(Vector2(843, 591), "O or Esc to close", 15, MUTED, 141)


func _field(y: int, label: String, value: String) -> void:
	_text(Vector2(452, y), label.to_upper(), 14, AQUA)
	_text(Vector2(551, y), value, 17, PAPER)


func _landscape(kind: int, river := false) -> void:
	# Layered strips frame the 3D model. Each portrait keeps the same
	# horizon while the silhouette and pool of light change with its habitat.
	var sky := Color("4a9e98") if river or kind in H.BANK else Color("57977f")
	var dark: bool = (kind == River.HIPPO) if river else H.PERIOD[kind] == H.NIGHT
	if dark:
		sky = Color("345573")
	draw_rect(ART, sky)
	var center := ART.position + Vector2(103., 55.)
	var underwater := kind < River.HIPPO if river else kind in H.AQUATIC
	if underwater:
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
	if river:
		_river_light(underwater, dark)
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


# Ripples pick up the moon or the setting sun. Match the sand and contact
# shadow to the framing of the current pose as the portrait turns.
func _river_light(underwater: bool, dark: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 524
	if underwater:
		for i in 7:
			var x := ART.position.x + 83. + 61. * i
			var top := Vector2(x, ART.position.y)
			var bottom := top + Vector2(-76., ART.size.y)
			var w := rng.randf_range(4., 28.)
			draw_polygon([top, top + Vector2(w, 0), bottom + Vector2(1.7 * w, 0), bottom],
				[Color("c1fff638"), Color("c1fff632"), Color.TRANSPARENT, Color.TRANSPARENT])
		return
	var y := ART.position.y + ART.size.y * .53
	draw_rect(Rect2(ART.position.x, y, ART.size.x, ART.end.y - y),
		Color("16364d") if dark else Color("1e5664"))
	for i in 67:
		var x := rng.randf_range(ART.position.x + 4., ART.end.x - 46.)
		var at := Vector2(x, rng.randf_range(y + 4., ART.end.y - 3.))
		var tint := Color("99eaea8f") if dark else Color("ffda95ba")
		if absf(x - ART.position.x - 81.) > 56.:
			tint = Color("60cdcd66")
		draw_line(at, at + Vector2(rng.randf_range(4., 41.), 0), tint, 1.6, true)
	if not _portrait:
		return
	var foot := Vector2(ART.get_center().x, ART.position.y + ART.size.y * _portrait.ground - 9.)
	var radius := minf(248., ART.size.x * _portrait.span * .57)
	for j in 2:
		var axes := Vector2(radius, 18.) if j == 0 else Vector2(radius * .82, 10.)
		var ink := Color("574357") if dark else Color("a8664b")
		var spit := PackedVector2Array()
		for i in 52:
			var point := Vector2.from_angle(i * TAU / 52.) * axes
			point.y += 1.1 * sin(i * 1.36)
			spit.append(foot + point)
		draw_colored_polygon(spit, ink if j == 0 else Color("0a172aad"))

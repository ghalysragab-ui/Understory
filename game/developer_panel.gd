extends RefCounted
## The inventory owns focus, pointer capture and the canvas transform.
## All world state comes from the developer controller, including live values.

const Party := preload("res://fauna/party.gd")
enum {
	FLIGHT,
	TIME,
	CLOCK,
	TEMPERATURE,
	AUTO,
	MONTH,
	SPECIES,
	PAGE,
	SPAWN,
	GROUP,
	CLEAR,
	BACK,
	PLAY,
	DISABLE,
	GROW,
	PLACES,
	FAMILY_DAY
}
const BOX := [
	Rect2(253, 94, 107, 36),  # Flight switch
	Rect2(36, 204, 324, 32),
	Rect2(273, 168, 87, 31),
	Rect2(36, 283, 324, 32),
	Rect2(273, 247, 87, 31),
	Rect2(36, 361, 324, 39),
	Rect2(402, 141, 330, 180),
	Rect2(596, 94, 136, 34),
	Rect2(402, 333, 98, 39),
	Rect2(509, 333, 100, 39),
	Rect2(618, 333, 114, 39),
	Rect2(36, 429, 137, 36),
	Rect2(589, 429, 143, 36),
	Rect2(554, 12, 116, 36),
	Rect2(188, 429, 172, 36),
	Rect2(402, 429, 158, 36),
	Rect2(83, 46, 270, 27)
]
const MONTHS := [
	"January",
	"February",
	"March",
	"April",
	"May",
	"June",
	"July",
	"August",
	"September",
	"October",
	"November",
	"December"
]
const PAGE_SIZE := 5
const ROW := 36.0
const TRACK_INSET := 44.0

var shown := false
var kind := 0
var places := false
var landmark := 0
var destinations := preload("res://forest/country.gd").LANDMARKS.keys() + ["River landing"]
var status := ""
var _ui
var _dev
var _focus := -1
var _dragging := -1


func setup(inventory, developer) -> void:
	_ui = inventory
	_dev = developer


func show_tools(on: bool) -> void:
	_ui._cancel()
	if on and not _dev.enabled:
		_dev.set_enabled(true)
		status = ""
	shown = on
	_ui.set_process(shown)
	_ui.queue_redraw()


func cancel() -> void:
	_dragging = -1
	_focus = -1


func _hit() -> int:
	for i in BOX.size():
		if BOX[i].has_point(_ui._pointer):
			return i
	return -1


func _entries() -> Array:
	return destinations if places else _dev.names


func _current() -> int:
	return landmark if places else kind


func _select(index: int) -> void:
	if places:
		landmark = posmod(index, destinations.size())
	else:
		kind = posmod(index, _dev.names.size())
	status = ""


func _step(id: int, amount: int) -> void:
	match id:
		TIME:
			_dev.set_hour(fposmod(snappedf(_dev.hour, 0.25) + 0.25 * amount, 24.0))
		TEMPERATURE:
			_dev.set_temperature(clampf(snappedf(_dev.temperature, 0.5) + 0.5 * amount, 14., 38.))
		MONTH:
			_dev.set_month(1 + posmod(_dev.month - 1 + amount, 12))
		PAGE:
			var count := _entries().size()
			var pages := ceili(float(count) / PAGE_SIZE)
			var current := _current()
			var page := posmod(floori(float(current) / PAGE_SIZE) + amount, pages)
			_select(mini(count - 1, page * PAGE_SIZE + current % PAGE_SIZE))
		SPECIES:
			_select(_current() + amount)


func _activate(id: int) -> void:
	match id:
		FLIGHT:
			_dev.set_flight(not _dev.flying)
		CLOCK:
			_dev.set_cycling(not _dev.cycling)
		AUTO:
			if _dev.automatic_temp:
				_dev.set_temperature(_dev.temperature)
			else:
				_dev.auto_temperature()
		SPAWN, SPECIES:
			status = _dev.travel(landmark) if places else _dev.spawn(kind)
		PLACES:
			places = not places
			status = ""
		GROUP:
			if places:
				_select(destinations.size() - 1)
				status = _dev.travel(landmark)
				return
			status = _dev.spawn(kind, true)
		GROW:
			status = _dev.grow_young()
		FAMILY_DAY:
			status = _dev.preview_guest_day()
		CLEAR:
			if _dev.count:
				_dev.clear_spawned()
				status = "Spawned animals cleared"
		DISABLE:
			_dev.set_enabled(false)
			show_tools(false)
		BACK:
			show_tools(false)
		PLAY:
			_ui.close(true)
		_:
			_step(id, 1)


func key(code: Key, reverse: bool) -> void:
	match code:
		KEY_J:
			_activate(FAMILY_DAY)
		KEY_H:
			places = true
			_select(destinations.find("Reed Pool"))
			status = _dev.travel(landmark)
		KEY_F:
			_activate(FLIGHT)
		KEY_TAB:
			if _focus < 0 and reverse:
				_focus = DISABLE
			else:
				_focus = posmod(_focus + (-1 if reverse else 1), BOX.size())
		KEY_ENTER, KEY_KP_ENTER:
			_activate(_focus)
		KEY_UP, KEY_DOWN:
			var amount := 1 if code == KEY_DOWN else -1
			if _focus == SPECIES:
				_step(SPECIES, amount)
			else:
				_focus = posmod(_focus + amount, BOX.size())
		KEY_LEFT, KEY_RIGHT:
			var amount := 1 if code == KEY_RIGHT else -1
			if _focus == SPECIES:
				_step(PAGE, amount)
			elif _focus in [TIME, TEMPERATURE, MONTH, PAGE]:
				_step(_focus, amount)
			else:
				_focus = posmod(_focus + amount, BOX.size())
	_ui.queue_redraw()


func _slide(id: int) -> void:
	var box: Rect2 = BOX[id]
	var x: float = _ui._pointer.x - box.position.x
	var fraction := clampf((x - TRACK_INSET) / (box.size.x - TRACK_INSET * 2.), 0., 1.)
	if id == TIME:
		var target := minf(23.75, snappedf(fraction * 24., 0.25))
		if _dev.cycling or _dev.hour != target:
			_dev.set_hour(target)
	else:
		_dev.set_temperature(snappedf(14. + fraction * 24., 0.5))


func mouse(event: InputEventMouse) -> void:
	var id := _hit()
	_focus = -1
	if event is InputEventMouseMotion and _dragging >= 0:
		_slide(_dragging)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_dragging = -1
		elif event.pressed and id >= 0:
			var box: Rect2 = BOX[id]
			var x: float = _ui._pointer.x
			if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
				var down: bool = event.button_index == MOUSE_BUTTON_WHEEL_DOWN
				var amount := 1 if down else -1
				_step(id, -amount if id in [TIME, TEMPERATURE] else amount)
			elif event.button_index == MOUSE_BUTTON_LEFT:
				var direction := 1 if x > box.get_center().x else -1
				match id:
					TIME, TEMPERATURE:
						if absf(x - box.get_center().x) > box.size.x * 0.5 - 32.:
							_step(id, direction)
						else:
							_dragging = id
							_slide(id)
					SPECIES:
						var base := _current() - _current() % PAGE_SIZE
						var row := floori((_ui._pointer.y - box.position.y) / ROW)
						if base + row < _entries().size():
							_select(base + row)
					MONTH, PAGE:
						_step(id, direction)
					_:
						_activate(id)
	var hot: bool = id >= 0 or _ui.CLOSE.has_point(_ui._pointer)
	_ui.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hot else Control.CURSOR_ARROW
	_ui.queue_redraw()


func _button(id: int, title: String, primary := false) -> void:
	var box: Rect2 = BOX[id]
	var hot := box.has_point(_ui._pointer)
	var fill := Color("184640") if primary else Color("143546")
	var line := Color("599981") if primary else Color("406572")
	var disabled: bool = (id in [CLEAR, FAMILY_DAY] and _dev.count == 0) or (id == GROW and not _dev.can_grow())
	if hot and not disabled:
		fill = fill.lightened(0.08)
		line = _ui.AQUA
	_ui._panel(box, fill, line)
	if id == FLIGHT:
		var point := box.position + Vector2(61, 18)
		_ui._text(box.position + Vector2(2, 24), title, 16, _ui.PAPER, 51)
		_ui.draw_line(point, point + Vector2(23, 0), _ui.INK, 16., true)
		for x in [0, 23]:
			_ui.draw_circle(point + Vector2(x, 0), 8., _ui.INK, true, -1, true)
		if _dev.flying:
			point.x += 23
		_ui.draw_circle(point, 6., _ui.AQUA if _dev.flying else _ui.MUTED, true, -1, true)
		return
	_ui._text(
		box.position + Vector2(0, box.size.y * 0.5 + 6),
		title,
		16,
		Color("80a1a6") if disabled else _ui.PAPER,
		box.size.x
	)


func _arrows(id: int, label: String) -> void:
	var box: Rect2 = BOX[id]
	_ui._panel(box, _ui.INK, Color("375967"))
	var center := box.get_center()
	_ui._text(Vector2(box.position.x, center.y + 6), label, 16, _ui.PAPER, box.size.x)
	for side in [-1., 1.]:
		var point := center + Vector2((box.size.x * 0.5 - 17) * side, 0.)
		var hot: bool = box.has_point(_ui._pointer) and (_ui._pointer.x - center.x) * side > 0.
		var chevron := [
			point + Vector2(-side * 4, -6),
			point + Vector2(side * 2, 0),
			point + Vector2(-side * 4, 6)
		]
		_ui.draw_polyline(chevron, _ui.AQUA if hot else _ui.GOLD, 2., true)


func _slider(id: int, title: String, value: String, fraction: float) -> void:
	var box: Rect2 = BOX[id]
	var center := box.get_center()
	var top := box.position - Vector2(0, 15)
	_ui._text(top, title, 18, _ui.PAPER)
	_ui._text(top + Vector2(135, 0), value, 19, _ui.GOLD, 88)
	var start := Vector2(box.position.x + TRACK_INSET, center.y)
	var end := Vector2(box.end.x - TRACK_INSET, center.y)
	var knob := start.lerp(end, fraction)
	_ui.draw_line(start, end, Color("35555f"), 4., true)
	_ui.draw_line(start, knob, _ui.AQUA, 4., true)
	for i in 5:
		_ui.draw_circle(start.lerp(end, i * 0.25), 2., _ui.PAPER, true, -1, true)
	_ui.draw_circle(knob, 10., _ui.INK, true, -1, true)
	_ui.draw_circle(
		knob, 7.5, _ui.GOLD if box.has_point(_ui._pointer) else _ui.PAPER, true, -1, true
	)
	for side in [-1., 1.]:
		var point := center + Vector2((box.size.x * 0.5 - 15) * side, 0)
		var rect := Rect2(point - Vector2(15, 15), Vector2(30, 30))
		_ui._panel(
			rect,
			Color("204650") if rect.has_point(_ui._pointer) else Color("143546"),
			Color("406572"),
			5
		)
		_ui.draw_line(point - Vector2(6, 0), point + Vector2(6, 0), _ui.GOLD, 2., true)
		if side > 0:
			_ui.draw_line(point - Vector2(0, 6), point + Vector2(0, 6), _ui.GOLD, 2., true)


func _season() -> String:
	match _dev.month:
		12, 1, 2:
			return "Drier season"
		3, 4, 5:
			return "First rains"
		6, 7:
			return "Midyear lull"
	return "Second rains"


func _animals() -> void:
	_ui._text(Vector2(402, 120), "Fast travel" if places else "Wildlife", 22, _ui.PAPER)
	var pages := ceili(float(_entries().size()) / PAGE_SIZE)
	var page := floori(float(_current()) / PAGE_SIZE)
	_arrows(PAGE, "%d / %d" % [page + 1, pages])
	var box: Rect2 = BOX[SPECIES]
	_ui._panel(box, _ui.INK, Color("355565"))
	for row in PAGE_SIZE:
		var i := page * PAGE_SIZE + row
		if i >= _entries().size():
			break
		var cell := Rect2(box.position + Vector2(0, row * ROW), Vector2(box.size.x, ROW))
		if i == _current():
			_ui._panel(cell.grow(-1), Color("1d4949"), _ui.BRASS, 6)
		elif cell.has_point(_ui._pointer):
			_ui._panel(cell.grow(-1), Color("163748"), Color.TRANSPARENT, 6)
		var center := cell.position + Vector2(17, ROW * 0.5)
		_ui.draw_circle(
			center, 5.5, _ui.GOLD if i == _current() else Color("48727d"), false, 1.5, true
		)
		if i == _current():
			_ui.draw_circle(center, 2.75, _ui.GOLD, true, -1, true)
		var name: String = _entries()[i]
		if not places and i in Party.H.SITE_CHECK:
			name += "  ·  Preview"
		var px := 16
		while (
			px > 11
			and (
				ThemeDB.fallback_font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				> box.size.x - 42
			)
		):
			px -= 1
		_ui._text(center + Vector2(15, 6), name, px, _ui.GOLD if i == _current() else _ui.PAPER)
	var party := Party.label(kind)
	if places:
		_button(SPAWN, "Travel", true)
		_button(GROUP, "Landing")
	else:
		_button(SPAWN, "Adult" if party.is_empty() else "Adults", true)
		_button(GROUP, "Young" if party.is_empty() else "Family", true)
	_button(CLEAR, "Clear (%d)" % _dev.count)
	_ui.draw_multiline_string(
		ThemeDB.fallback_font,
		Vector2(402, 393),
		(
			(
				"Travel to a site   ·   H  Reed Pool"
				if places
				else (
					"Place one adult or youngster"
					if party.is_empty()
					else party + "  ·  Choose adults or include a youngster"
				)
			)
			if status.is_empty()
			else status
		),
		HORIZONTAL_ALIGNMENT_LEFT,
		330,
		14,
		2,
		_ui.MUTED if status.is_empty() else _ui.AQUA
	)


func draw() -> void:
	for i in 3:
		var point := Vector2(36, 31 + i * 11)
		_ui.draw_line(point, point + Vector2(34, 0), _ui.GOLD, 2., true)
		var knob := point + Vector2([11, 26, 16][i], 0)
		_ui.draw_circle(knob, 5., _ui.INK, true, -1, true)
		_ui.draw_circle(knob, 3.5, _ui.GOLD, true, -1, true)
	_ui._text(Vector2(84, 36), "Developer mode", 30, _ui.PAPER)
	_button(FAMILY_DAY, "J   ·   +1 day for placed families")
	_ui.draw_circle(Vector2(413, 30), 4., _ui.AQUA, true, -1, true)
	_ui._text(Vector2(427, 36), "Enabled", 17, _ui.AQUA)
	_button(DISABLE, "Disable")
	_ui._text(Vector2(407, 66), "Disabling clears spawned animals", 14, _ui.MUTED)
	_ui.draw_line(Vector2(381, 100), Vector2(381, 398), Color("2b515a"), 1, true)
	_ui._text(Vector2(36, 120), "Flight", 22, _ui.PAPER)
	_ui._key(Vector2(110, 99), 30, "F")
	_button(FLIGHT, "On" if _dev.flying else "Off", _dev.flying)
	_ui._text(Vector2(36, 150), "WASD move  ·  Space up  ·  C down  ·  Shift fast", 14, _ui.MUTED)
	var clock := "%02d:%02d" % [floori(_dev.hour) % 24, floori(_dev.hour * 60.) % 60]
	_slider(TIME, "Time of day", clock, _dev.hour / 24.)
	_button(CLOCK, "Pause" if _dev.cycling else "Resume", _dev.cycling)
	_slider(
		TEMPERATURE, "Temperature", "%.1f °C" % _dev.temperature, (_dev.temperature - 14.) / 24.
	)
	_button(AUTO, "Auto" if _dev.automatic_temp else "Use auto", _dev.automatic_temp)
	_ui._text(Vector2(36, 348), "Season", 18, _ui.PAPER)
	_arrows(MONTH, "%s   ·   %s" % [MONTHS[_dev.month - 1], _season()])
	_animals()
	_ui.draw_line(Vector2(26, 420), Vector2(742, 420), Color("345563"), 1, true)
	_button(BACK, "Inventory")
	_button(GROW, "Grow +25%", _dev.can_grow())
	_button(PLACES, "Wildlife" if places else "Places", places)
	_button(PLAY, "Resume play", true)
	if _focus >= 0:
		_ui._panel(BOX[_focus].grow(3), Color.TRANSPARENT, _ui.GOLD, 7., 1.5)

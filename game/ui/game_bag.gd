extends RefCounted
## Inventory tab. Selection is always an index in the ledger, never a second
## copy of a packed animal. Only the expedition can move items to the ground.
const Field := preload("res://ui/field_panel.gd")
const Trade := Field.Trade
const ROWS := 5
const PREV := Rect2(528, 377, 62, 33)
const NEXT := Rect2(668, 377, 62, 33)
const COLOURS := [Field.AQUA, Color("ffa76c"), Color("c7b4ff"), Color("c8eaff")]
var shown := false
var selected := 0
var _selected_id := ""
var _ui
var _notice := ""


func setup(inventory) -> void:
	_ui = inventory


func toggle() -> void:
	_ui._cancel()
	shown = not shown
	_notice = ""
	_select(0)


func _select(i: int) -> void:
	var pack: Array = _ui.expedition.ledger.pack
	selected = clampi(i, 0, maxi(0, pack.size() - 1))
	_selected_id = pack[selected].id if pack else ""
	_notice = ""


func bodies_aged(_market_expired: bool, pack_expired: bool) -> void:
	if not _ui.visible:
		return
	if shown and pack_expired:
		var pack: Array = _ui.expedition.ledger.pack
		var previous := _selected_id
		for i in pack.size():
			if pack[i].id == previous:
				selected = i
				break
		_select(selected)
		if previous != _selected_id:
			_notice = "The selected animal expired after five days."
	if shown or pack_expired:
		_ui.queue_redraw()


func _first() -> int:
	return selected - selected % ROWS


func _row(i: int) -> Rect2:
	return Rect2(35, 154 + i % ROWS * 43, 697, 39)


func _drop_area(i: int) -> Rect2:
	return Rect2(_row(i).position + Vector2(605, 4), Vector2(83, 31))


func _drop() -> void:
	var pack: Array = _ui.expedition.ledger.pack
	if selected >= pack.size():
		return
	var label: String = pack[selected].name
	if _ui.expedition.drop_item(selected):
		_select(selected)
		_notice = "Dropped " + label
	else:
		_notice = "Find open ground before dropping an animal."


func key(code: Key) -> void:
	match code:
		KEY_UP:
			_select(selected - 1)
		KEY_DOWN:
			_select(selected + 1)
		KEY_LEFT, KEY_PAGEUP:
			if selected >= ROWS:
				_select(selected - ROWS)
		KEY_RIGHT, KEY_PAGEDOWN:
			if _first() + ROWS < _ui.expedition.ledger.pack.size():
				_select(selected + ROWS)
		KEY_ENTER, KEY_KP_ENTER:
			_drop()


func mouse(press: bool) -> bool:
	var count: int = _ui.expedition.ledger.pack.size()
	if PREV.has_point(_ui._pointer) and selected >= ROWS:
		if press:
			key(KEY_LEFT)
		return true
	if NEXT.has_point(_ui._pointer) and _first() + ROWS < count:
		if press:
			key(KEY_RIGHT)
		return true
	for i in range(_first(), mini(_first() + ROWS, count)):
		if _row(i).has_point(_ui._pointer):
			if press:
				_select(i)
				if _drop_area(i).has_point(_ui._pointer):
					_drop()
			return true
	return false


func _button(area: Rect2, label: String, enabled := true) -> void:
	var hot: bool = enabled and area.has_point(_ui._pointer)
	_ui._panel(area, Color("22594f") if hot else Field.INK,
		Field.AQUA if hot else (Color("599981") if enabled else Color("234456")), 5)
	_ui._text(area.position + Vector2(0, 21), label, 15,
		Field.PAPER if enabled else Color("547477"), area.size.x)


func _entry(i: int, item: Dictionary) -> void:
	var rect := _row(i)
	var active := i == selected
	var hot := rect.has_point(_ui._pointer)
	_ui._panel(rect, Color("174448") if active or hot else Field.INK,
		Field.GOLD if active else Color("32515c"), 5, 1.5 if active else 1.)
	var y := rect.position.y + 25
	var px := 15
	while px > 12 and ThemeDB.fallback_font.get_string_size(item.name, 0, -1, px).x > 230.:
		px -= 1
	_ui._text(Vector2(47, y), item.name, px, Field.PAPER)
	var tint: Color = COLOURS[Trade.Value.VARIANT.find(item.variant)]
	_ui.draw_circle(Vector2(289, y - 5), 3, tint, true, -1, true)
	_ui._text(Vector2(300, y), item.variant, 15, tint)
	_ui._text(Vector2(385, y), Trade.weight(item.grams), 15, Field.PAPER)
	_ui._text(Vector2(476, y), str(Trade.space(item)), 15, Field.PAPER, 55)
	var decay := Trade.Decay.progress(item)
	var age_tint := Field.AQUA if decay == 0. else Field.GOLD.lerp(Color("ff946c"), decay)
	_ui._text(Vector2(536, y), Trade.Decay.remaining(item), 15, age_tint, 93)
	_button(_drop_area(i), "Drop")


func draw() -> void:
	var book: Trade = _ui.expedition.ledger
	var target := book.next_xp()
	var progress := "%d / %d XP" % [book.xp, target] if target else "%d XP  ·  Max" % book.xp
	_ui._text(Vector2(39, 111), "Level %d" % book.level(), 19, Field.GOLD)
	_ui._text(Vector2(145, 110), progress, 16, Field.PAPER)
	_ui._text(Vector2(367, 110), "Breath  %.2f s" % book.breath_max(), 16, Field.AQUA)
	_ui._text(Vector2(513, 110), "Carry %d kg  ·  Drag %d kg" % [book.limit() / 1000., book.drag_limit() / 1000.], 15, Field.AQUA)
	_ui.draw_line(Vector2(36, 123), Vector2(732, 123), Color("345563"), 1., true)
	var count := book.pack.size()
	if not count:
		_ui._badge(5, Vector2(384, 210), 1.45)
		_ui._text(Vector2(0, 292), "Your game bag is empty", 21, Field.PAPER, 768)
		var detail := _notice if _notice else "Packed animals will appear here."
		_ui._text(Vector2(0, 322), detail, 16, Field.MUTED, 768)
		return
	_ui._text(Vector2(47, 145), "Animal", 14, Field.MUTED)
	_ui._text(Vector2(285, 145), "Variant", 14, Field.MUTED)
	_ui._text(Vector2(385, 145), "Weight", 14, Field.MUTED)
	_ui._text(Vector2(476, 145), "Slots", 14, Field.MUTED, 55)
	_ui._text(Vector2(536, 145), "Expires in", 14, Field.MUTED, 93)
	for i in range(_first(), mini(_first() + ROWS, count)):
		_entry(i, book.pack[i])
	var item: Dictionary = book.pack[selected]
	var market := "Black market" if Trade.restricted(item) else "Market"
	var hint := _notice if _notice else "%s today   ·   %d cr   ·   %s" % [
		market, Trade.price(item, _ui._player.get_parent().clock.day), Trade.Decay.status(item)]
	_ui._text(Vector2(39, 399), hint, 15, Field.GOLD if _notice else Field.MUTED)
	if count > ROWS:
		_button(PREV, "Prev", selected >= ROWS)
		_button(NEXT, "Next", _first() + ROWS < count)
		var page := "%d / %d" % [floori(float(selected) / ROWS) + 1, ceili(float(count) / ROWS)]
		_ui._text(Vector2(590, 399), page, 15, Field.PAPER, 78)

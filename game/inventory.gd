extends "res://ui/field_panel.gd"
## The field pack is part of the saved expedition. An item stays in its source slot
## until a successful drop so cancellation can never lose or duplicate it.
const Caps := preload("res://forest/caps.gd")
const Glyph := preload("res://ui/cap_glyph.gd")
const COLUMNS := 4
const ROWS := 3
const PER_PAGE := COLUMNS * ROWS
const MAP := &"trail_map"
const FRAME := Vector2(768, 474)
const TILE := 94.0
const PITCH := 104.0
const GRID := Vector2(36, 98)
const CLOSE := Rect2(696, 22, 42, 42)
const SUPPLIES := Rect2(188, 21, 100, 42)
const KIT := Rect2(293, 21, 94, 42)
const POUCH := Rect2(392, 21, 83, 42)
const DEVELOPER := Rect2(480, 21, 99, 42)
const BAG := Rect2(584, 21, 104, 42)
const EAT := Rect2(465, 361, 250, 42)
var caps_open := false
var _cap_cursor := 0
var kit_open := false
var supplies_open := false
var _supply_cursor := 0
const ATLAS := Rect2(662, 429, 72, 36)
const CONTROLS := Rect2(462, 429, 91, 36)
const FIELDWORK := Rect2(559, 429, 97, 36)
const JOURNAL := Rect2(367, 429, 89, 36)
const OPEN_MAP := Rect2(494, 96, 232, 42)
const PREVIEW := Rect2(516, 151, 188, 188)
const ACTION := Rect2(494, 358, 232, 42)
const SAVE := Rect2(394, 488, 142, 42)
const TITLE := Rect2(552, 488, 180, 42)
var expedition:
	set(value):
		expedition = value
		if expedition:
			expedition.ledger.bodies_aged.connect(bag.bodies_aged)
var save_message := ""
var walk_number := 1
var slots: Array[StringName] = []
var selected := 0
var held := -1
var _player
var _map
var _recapture := false
var _zoom := 1.0
var _origin := Vector2.ZERO
var _pointer := Vector2(-1, -1)
var _pressed := -1
var _start := Vector2.ZERO
var _drag := false
var bag := preload("res://ui/game_bag.gd").new()
var tools := preload("res://developer_panel.gd").new()
var dev
var _last_display := Vector2i(-1, -1)


func setup(player, minimap) -> void:
	_player = player
	_map = minimap
	dev = _player.get_parent().developer
	tools.setup(self, dev)
	bag.setup(self)
	slots.resize(PER_PAGE)
	slots[0] = MAP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	set_process_input(false)
	set_process(false)
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var frame := FRAME
	if expedition:
		frame.y += 72.
	var screen := maxf(0.01, get_viewport().get_screen_transform().get_scale().x)
	_zoom = minf(
		clampf(0.65 + 0.35 / screen, 0.95, 1.4),
		minf(size.x / (FRAME.x + 40), size.y / (frame.y + 40))
	)
	_origin = ((size - frame * _zoom) * 0.5).round()
	queue_redraw()


func open() -> void:
	if visible:
		return
	_recapture = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_player.clear_keys()
	_player.set_process_input(false)
	save_message = ""
	caps_open = false
	supplies_open = false
	bag.shown = false
	kit_open = false
	selected = slots.find(MAP)
	_pointer = Vector2(-1, -1)
	show()
	set_process_input(true)
	set_process(tools.shown)
	_fit()


func close(resume: bool) -> void:
	_cancel()
	hide()
	set_process_input(false)
	set_process(false)
	_player.clear_keys()
	_player.set_process_input(true)
	if resume and _recapture:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	var shown := Vector2i(floori(dev.hour * 60.), roundi(dev.temperature * 10.))
	if shown != _last_display:
		_last_display = shown
		queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and visible:
		_recapture = false
		_cancel()


func _cancel() -> void:
	tools.cancel()
	_pressed = -1
	held = -1
	_drag = false
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	queue_redraw()


func _first_slot() -> int:
	return selected - selected % PER_PAGE


func _page_tab(page: int) -> Rect2:
	return Rect2(83 + 65 * page, 429, 60, 36)


# Selection tracks the visible page. The held item keeps its absolute
# slot so a swap can cross pages, even while dragging with the mouse.
func _change_page(step: int) -> void:
	if slots.size() <= PER_PAGE:
		return
	var next := selected + step * PER_PAGE
	selected = posmod(next, slots.size())
	queue_redraw()


func _slot(i: int) -> Rect2:
	i %= PER_PAGE
	return Rect2(
		GRID + Vector2(i % COLUMNS, floori(float(i) / COLUMNS)) * PITCH, Vector2.ONE * TILE
	)


func _hit(at: Vector2) -> int:
	if bag.shown or kit_open or supplies_open or caps_open:
		return -1
	for i in range(_first_slot(), _first_slot() + PER_PAGE):
		if _slot(i).has_point(at):
			return i
	return -1


func _activate(index: int) -> void:
	if held >= 0:
		var target := slots[index]
		slots[index] = slots[held]
		slots[held] = target
		_cancel()
	elif not slots[index].is_empty():
		held = index


func _input(event: InputEvent) -> void:
	# Handle events before they can reach walker._input or the GUI behind us.
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if event.echo and key not in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			return
		_pointer = Vector2(-1, -1)
		if key == KEY_F2:
			tools.show_tools(not tools.shown)
			return
		if tools.shown and key not in [KEY_I, KEY_ESCAPE]:
			tools.key(key, event.shift_pressed)
			return
		if expedition and key in [KEY_SLASH, KEY_QUESTION, KEY_O]:
			_open_guide(key == KEY_O)
			return
		if expedition and key == KEY_M:
			_open_map()
			return
		if expedition and key == KEY_A:
			_cancel()
			expedition.show_atlas()
			return
		if expedition and key == KEY_F:
			_cancel()
			expedition.show_fieldwork()
			return
		if expedition and key == KEY_V:
			_toggle_supplies()
		elif expedition and key == KEY_K:
			_toggle_kit()
		elif expedition and key == KEY_B:
			_toggle_bag()
		elif expedition and key == KEY_C:
			_toggle_caps()
		elif caps_open and key not in [KEY_I, KEY_ESCAPE, KEY_P]:
			if key in [KEY_UP, KEY_DOWN]:
				_cap_cursor = posmod(_cap_cursor + (1 if key == KEY_DOWN else -1), Caps.NAMES.size())
			elif key in [KEY_ENTER, KEY_KP_ENTER]:
				expedition.eat_cap(_cap_cursor)
		elif supplies_open and key not in [KEY_I, KEY_ESCAPE, KEY_P]:
			if key in [KEY_UP, KEY_DOWN]:
				_supply_cursor = posmod(_supply_cursor + (1 if key == KEY_DOWN else -1), Supplies.ALL.size())
			elif key in [KEY_ENTER, KEY_KP_ENTER]:
				_use_supply(_supply_cursor)
			queue_redraw()
		elif kit_open and key not in [KEY_I, KEY_ESCAPE, KEY_P]:
			return
		elif bag.shown and key not in [KEY_I, KEY_ESCAPE, KEY_P]:
			bag.key(key)
		else:
			_gear_key(key)
	elif event is InputEventMouse:
		_pointer = (event.position - _origin) / _zoom
		if tools.shown:
			if (
				event is InputEventMouseButton
				and event.button_index == MOUSE_BUTTON_LEFT
				and event.pressed
				and CLOSE.has_point(_pointer)
			):
				close(true)
			else:
				tools.mouse(event)
			return
		var index := _hit(_pointer)
		if event is InputEventMouseMotion:
			if _pressed >= 0 and _pointer.distance_to(_start) > 5.0:
				_drag = true
				held = _pressed
			if index >= 0:
				selected = index
		elif event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
				_cancel()
			elif bag.shown and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				if event.pressed:
					bag.key(KEY_LEFT if event.button_index == MOUSE_BUTTON_WHEEL_UP else KEY_RIGHT)
			elif not (kit_open or supplies_open or caps_open) and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				if event.pressed:
					_change_page(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			elif event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					_press(index)
				elif _pressed >= 0:
					if _drag:
						if index >= 0:
							selected = index
							_activate(index)
						else:
							_cancel()
					else:
						_activate(_pressed)
						_pressed = -1
	if visible:
		var button := CLOSE.has_point(_pointer) or DEVELOPER.has_point(_pointer)
		if expedition:
			for area in [SAVE, TITLE, BAG, KIT, SUPPLIES, POUCH, CONTROLS, JOURNAL, FIELDWORK, ATLAS]:
				if area.has_point(_pointer):
					button = true
		if caps_open:
			button = button or _cap_hit() >= 0 or (EAT.has_point(_pointer) and _player.caps.pouch[_cap_cursor] > 0)
		elif supplies_open:
			button = button or _supply_hit() != -1
		elif bag.shown:
			button = button or bag.mouse(false)
		elif not kit_open and (ACTION.has_point(_pointer) or _map_hovered() or _bar_hit() >= 0):
			button = true
		elif not kit_open and slots.size() > PER_PAGE:
			button = button or _page_tab(0).has_point(_pointer) or _page_tab(1).has_point(_pointer)
		var hover := _hit(_pointer)
		var item := not kit_open and hover >= 0 and (held >= 0 or not slots[hover].is_empty())
		mouse_default_cursor_shape = (
			Control.CURSOR_DRAG
			if _drag
			else (Control.CURSOR_POINTING_HAND if button or item else Control.CURSOR_ARROW)
		)
		queue_redraw()


func _map_hovered() -> bool:
	return expedition != null and Trade.ITEMS.find(slots[held if held >= 0 else selected]) <= 0 and (
		OPEN_MAP.has_point(_pointer) or PREVIEW.has_point(_pointer))


func _open_map() -> void:
	_cancel()
	expedition.show_map()


func _open_guide(journal: bool) -> void:
	_cancel()
	if journal:
		expedition.show_journal()
	else:
		expedition.show_controls()


func _gear_key(key: Key) -> void:
	match key:
		KEY_I, KEY_ESCAPE:
			close(key == KEY_I)
		KEY_P:
			if expedition:
				expedition.save(true)
		KEY_X:
			if expedition:
				_use_selected()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			_bind_key(key - KEY_1)
		KEY_N:
			_map.visible = not _map.visible
		KEY_TAB, KEY_PAGEDOWN, KEY_PAGEUP:
			_change_page(-1 if key == KEY_PAGEUP else 1)
		KEY_LEFT:
			if selected % COLUMNS > 0:
				selected -= 1
		KEY_RIGHT:
			if selected % COLUMNS < COLUMNS - 1:
				selected += 1
		KEY_UP:
			if selected >= COLUMNS:
				selected -= COLUMNS
		KEY_DOWN:
			if selected + COLUMNS < slots.size():
				selected += COLUMNS
		KEY_ENTER, KEY_KP_ENTER:
			if _pressed == -1:
				_activate(selected)


func _press(index: int) -> void:
	if CLOSE.has_point(_pointer):
		close(true)
	elif DEVELOPER.has_point(_pointer):
		tools.show_tools(true)
	elif expedition and SAVE.has_point(_pointer):
		expedition.save(true)
	elif expedition and TITLE.has_point(_pointer):
		expedition.return_to_title()
	elif expedition and SUPPLIES.has_point(_pointer):
		_toggle_supplies()
	elif expedition and KIT.has_point(_pointer):
		_toggle_kit()
	elif expedition and BAG.has_point(_pointer):
		_toggle_bag()
	elif expedition and POUCH.has_point(_pointer):
		_toggle_caps()
	elif expedition and ATLAS.has_point(_pointer):
		_cancel()
		expedition.show_atlas()
	elif expedition and FIELDWORK.has_point(_pointer):
		_cancel()
		expedition.show_fieldwork()
	elif expedition and (CONTROLS.has_point(_pointer) or JOURNAL.has_point(_pointer)):
		_open_guide(JOURNAL.has_point(_pointer))
	elif caps_open:
		var id := _cap_hit()
		if id >= 0:
			_cap_cursor = id
		elif EAT.has_point(_pointer):
			expedition.eat_cap(_cap_cursor)
	elif supplies_open:
		var id := _supply_hit()
		if id != -1:
			_use_supply(id)
	elif kit_open:
		return
	elif bag.shown:
		bag.mouse(true)
	elif _map_hovered():
		_open_map()
	elif _bar_hit() >= 0:
		_bind_key(_bar_hit())
	elif ACTION.has_point(_pointer):
		_use_selected()
	elif slots.size() > PER_PAGE and (_page_tab(0).has_point(_pointer) or _page_tab(1).has_point(_pointer)):
		var page := 1 if _page_tab(1).has_point(_pointer) else 0
		selected = selected % PER_PAGE + page * PER_PAGE
	elif index >= 0:
		selected = index
		if held >= 0:
			_activate(index)
		elif not slots[index].is_empty():
			_pressed = index
			_start = _pointer
	else:
		_cancel()


func _pack() -> void:
	_panel(Rect2(47, 23, 10, 8), INK, BRASS, 2, 2)
	_panel(Rect2(35, 39, 34, 16), INK, BRASS, 3, 1.5)
	_panel(Rect2(39, 28, 26, 31), Color("154a4b"), GOLD, 4, 1.8)
	_panel(Rect2(38, 28, 28, 13), Color("266562"), GOLD, 4, 1.8)
	draw_line(Vector2(44, 49), Vector2(60, 49), BRASS, 1.8, true)
	for x in [44, 56]:
		draw_rect(Rect2(x, 38, 4, 6), GOLD)


# A little paper map painted over three differently lit folds.
func _icon(at: Vector2) -> void:
	draw_set_transform(_origin + at * _zoom, -0.12, Vector2.ONE * _zoom)
	var edges := [Vector2(-32, -18), Vector2(-11, -26), Vector2(11, -18), Vector2(32, -26)]
	var bottom := Vector2(0, 45)
	for j in 3:
		var a: Vector2 = edges[j]
		var b: Vector2 = edges[j + 1]
		draw_colored_polygon(
			[a, b, b + bottom, a + bottom], [Color("f3d89f"), Color("cb9c64"), PAPER][j]
		)
		draw_line(a, a + bottom, BRASS, 1, true)
	draw_polyline([edges[0], edges[1], edges[2], edges[3]], GOLD, 2, true)
	draw_polyline(
		[
			Vector2(-24, -21),
			Vector2(-22, -10),
			Vector2(-12, -4),
			Vector2(-8, 8),
			Vector2(8, 16),
			Vector2(10, 25)
		],
		Color("288a91"),
		5,
		true
	)
	for pt in [
		Vector2(-24, 13),
		Vector2(-18, 8),
		Vector2(-10, 7),
		Vector2(-2, 10),
		Vector2(6, 9),
		Vector2(13, 4)
	]:
		draw_circle(pt, 1.55, Color("733927"), true, -1, true)
	var pin := Vector2(16, -8)
	draw_colored_polygon(
		[pin + Vector2(-6, 2), pin + Vector2(6, 2), pin + Vector2(0, 12)], Color("b54024")
	)
	draw_circle(pin, 6.8, Color("d04926"), true, -1, true)
	draw_circle(pin, 2.9, PAPER, true, -1, true)
	draw_set_transform(_origin, 0, Vector2.ONE * _zoom)


func _use_selected() -> void:
	# Crossing another slot on the way to Equip must keep the clicked item.
	var item := Trade.ITEMS.find(slots[held if held >= 0 else selected])
	if held >= 0:
		_cancel()
	if item in Trade.GEAR:
		expedition.equip(0 if expedition.ledger.equipped == item else item)
	elif item > 0 and item not in Trade.GEAR:
		return
	else:
		_map.visible = not _map.visible


func _item_icon(item: StringName, at: Vector2) -> void:
	if item == MAP:
		_icon(at)
	else:
		var id := Trade.ITEMS.find(item)
		_badge(id, at, 1., expedition and expedition.ledger.is_shortwing(id))


func _gear_name(item: int) -> String:
	if expedition and item == Trade.REINFORCEMENT:
		return expedition.ledger.cart_name()
	return expedition.ledger.item_name(item) if expedition else Trade.NAMES[item]


func _draw_slot(index: int) -> void:
	var rect := _slot(index)
	var center := rect.get_center()
	var has_item := not slots[index].is_empty()
	var active := selected == index
	var has_key := false
	var edge := GOLD if active else (BRASS if has_item else Color("32515c"))
	var bg := Color("174448") if has_item else (Color("133342") if active else Color("081c2c"))
	_panel(rect, bg, edge, 8, 2.0 if active else 1.0)
	if has_item and not (_drag and held == index):
		var item := Trade.ITEMS.find(slots[index])
		_item_icon(slots[index], center - Vector2(0, 8) if item > 0 else center)
		if item > 0:
			var equipped: bool = expedition and expedition.ledger.equipped == item
			var label := _gear_name(item)
			var px := 13 if ThemeDB.fallback_font.get_string_size(label, 0, -1, 13).x <= TILE - 6 else 11
			_text(rect.position + Vector2(0, 84), label, px, GOLD if equipped else PAPER, TILE)
			if expedition and item in Trade.GEAR:
				var key: int = expedition.ledger.hotbar.find(item)
				if key >= 0:
					has_key = true
					var box := Rect2(rect.position + Vector2(5, 5), Vector2(20, 20))
					_panel(box, INK, BRASS, 4.)
					_text(box.position + Vector2(0, 15), str(key + 1), 14, GOLD, 20.)
			if equipped:
				draw_circle(rect.position + Vector2(79, 15), 8., AQUA, true, -1., true)
				draw_polyline([rect.position + Vector2(75, 15), rect.position + Vector2(78, 18),
					rect.position + Vector2(83, 12)], INK, 2., true)
	else:
		draw_circle(center, 2, Color("446673"), true, -1, true)
	if active:
		for corner in [rect.position, rect.end]:
			if has_key and corner == rect.position:
				continue
			var sign_x := 1 if corner == rect.position else -1
			draw_line(
				corner + Vector2(3, 16) * sign_x, corner + Vector2(16, 3) * sign_x, GOLD, 2.6, true
			)
	if held == index:
		_panel(rect.grow(-5), Color("1089772c"), AQUA, 6, 1.4)


func _preview() -> void:
	# Reuse the terrain texture and projected paths. No new viewport or terrain bake.
	var at := PREVIEW.position
	draw_set_transform(_origin + at * _zoom, 0, Vector2.ONE * _zoom)
	_map.draw_atlas(self, false)
	draw_polyline(_map._frame(2.5), BRASS, 1.15, true)
	_text(Vector2(14, 21), "N", 12, PAPER)
	var p: Vector3 = _player.position
	var player: Vector2 = _map._overview(Vector2(p.x, p.z))
	draw_set_transform(
		_origin + (at + player) * _zoom, -_player.rotation.y, Vector2.ONE * _zoom * 0.62
	)
	draw_circle(Vector2.ZERO, 11, INK, true, -1, true)
	var point := PackedVector2Array(
		[Vector2(0, -10), Vector2(7, 7), Vector2(0, 4), Vector2(-7, 7), Vector2(0, -10)]
	)
	draw_colored_polygon(point, Color("ff7043"))
	draw_polyline(point, PAPER, 2.2, true)
	draw_set_transform(_origin, 0, Vector2.ONE * _zoom)


func _draw() -> void:
	if not _map:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("03122583"))
	draw_set_transform(_origin, 0, Vector2.ONE * _zoom)
	var frame := Rect2(Vector2.ZERO, FRAME)
	_panel(frame.grow(7), Color("03101dbd"), Color.TRANSPARENT, 21)
	_panel(frame, Color("0b2636"), BRASS, 17, 1.4)
	_panel(Rect2(2, 2, 764, 77), Color("103641"), Color.TRANSPARENT, 16)
	draw_line(Vector2(26, 79), Vector2(742, 79), Color("47706a"), 1, true)
	var close_color := GOLD if CLOSE.has_point(_pointer) else MUTED
	var center := CLOSE.get_center()
	draw_line(center - Vector2(8, 8), center + Vector2(8, 8), close_color, 2.5, true)
	draw_line(center - Vector2(-8, 8), center + Vector2(-8, 8), close_color, 2.5, true)
	if tools.shown:
		tools.draw()
		return
	_pack()
	var heading := "Game bag" if bag.shown else ("Field kit" if kit_open else "Inventory")
	if caps_open:
		heading = "Pouch"
	_text(Vector2(78, 50), "Supplies" if supplies_open else heading, 22 if expedition else 27, PAPER)
	if expedition:
		_pack_tab(SUPPLIES, "Supplies", "V", supplies_open)
		_pack_tab(KIT, "Field kit", "K", kit_open)
		_pack_tab(BAG, "Game bag", "B", bag.shown)
		_pack_tab(POUCH, "Caps", "C", caps_open)
	else:
		var count := slots.size() - slots.count(&"")
		_text(Vector2(569, 48), "%d of %d slots" % [count, slots.size()], 16, MUTED)
	_pack_tab(DEVELOPER, "Dev on" if dev.enabled else "Dev", "F2", false)
	if caps_open:
		_draw_caps()
	elif supplies_open:
		_draw_supplies()
	elif kit_open:
		_draw_kit()
	elif bag.shown:
		bag.draw()
	else:
		_draw_gear()
	draw_line(Vector2(26, 420), Vector2(742, 420), Color("345563"), 1, true)
	if kit_open:
		_text(Vector2(36, 452), "K  Goggles    ,  Flag    .  Instruments", 16, AQUA)
	elif not bag.shown and not supplies_open and not caps_open and slots.size() > PER_PAGE:
		_key(Vector2(36, 434), 41, "Tab")
		for page in 2:
			var area := _page_tab(page)
			var here := page * PER_PAGE == _first_slot()
			var hot := area.has_point(_pointer)
			_panel(area, AQUA if here else INK, GOLD if hot else AQUA, 5)
			_text(area.position + Vector2(0, 23), "Pack %d" % (page + 1), 14, INK if here else PAPER, area.size.x)
		_key(Vector2(221, 434), 56, "Enter")
		_text(Vector2(285, 452), "Place" if held >= 0 else "Pick up", 15, MUTED)
	else:
		_key(Vector2(36, 434), 88, "Up / Down" if supplies_open or caps_open else "Arrows")
		_text(Vector2(134, 452), "Select", 16, MUTED)
		_key(Vector2(200, 434), 64, "Enter")
		var action := "Place" if held >= 0 else "Pick up"
		if supplies_open:
			action = "Use / wear"
		elif caps_open:
			action = "Eat"
		_text(Vector2(274, 452), "Drop" if bag.shown else action, 16, MUTED)
	if expedition:
		for area in [JOURNAL, CONTROLS, FIELDWORK, ATLAS]:
			var hot: bool = area.has_point(_pointer)
			_panel(area, Color("22594f") if hot else INK, AQUA if hot else Color("49717a"), 5)
			var title := "Journal  O" if area == JOURNAL else ("Fieldwork  F" if area == FIELDWORK else "Controls  ?")
			if area == ATLAS:
				title = "Atlas  A"
			_text(area.position + Vector2(0, 23), title, 14, GOLD if area in [FIELDWORK, ATLAS] else PAPER, area.size.x)
	else:
		_text(Vector2(369, 452), "Drag to move", 16, MUTED)
		_key(Vector2(608, 434), 48, "Esc")
		_text(Vector2(667, 452), "Close", 16, MUTED)
	if expedition:
		_panel(Rect2(0, 476, FRAME.x, 66), Color("0b2636"), BRASS, 12)
		var book: Trade = expedition.ledger
		var summary := "Slot %d    ·    %d cr    ·    Bag  %d / %d" % [walk_number, book.credits, book.used(), book.capacity]
		_text(Vector2(36, 503), save_message if save_message else summary, 16, GOLD)
		var mass := book.mass()
		var weight := Trade.weight(mass) if mass > 0. else "0 kg"
		_text(Vector2(36, 527), "%s / %d kg" % [weight, book.limit() / 1000.], 16, PAPER)
		var fraction := clampf(mass / book.limit(), 0., 1.)
		draw_rect(Rect2(221, 516, 144, 7), Color("305461"))
		draw_rect(Rect2(221, 516, 144 * fraction, 7), AQUA if fraction < .9 else GOLD)
		for button in [SAVE, TITLE]:
			var hot: bool = button.has_point(_pointer)
			_panel(button, Color("22594f") if hot else Color("184640"), AQUA if hot else BRASS)
			_text(button.position + Vector2(0, 27), "Save   P" if button == SAVE else "Save & title", 17, PAPER, button.size.x)
	if _drag:
		_item_icon(slots[held], _pointer)


func _bar_box(index: int) -> Rect2:
	return Rect2(494 + index * 39, 309, 36, 35)


func _bar_hit() -> int:
	if not expedition or Trade.ITEMS.find(slots[held if held >= 0 else selected]) not in Trade.GEAR:
		return -1
	for i in Trade.HOTBAR_COUNT:
		if _bar_box(i).has_point(_pointer):
			return i
	return -1


func _bind_key(index: int) -> void:
	if not expedition:
		return
	var source := held if held >= 0 else selected
	var id := Trade.ITEMS.find(slots[source])
	if id not in Trade.GEAR:
		return
	var bar: Array = expedition.ledger.hotbar
	var old := bar.find(id)
	if old == index:
		bar[index] = 0
		save_message = "Hotbar %d    ·    Cleared" % (index + 1)
	else:
		if old >= 0:
			bar[old] = bar[index]
		bar[index] = id
		save_message = "Hotbar %d    ·    %s" % [index + 1, _gear_name(id)]
	selected = source
	_cancel()
	expedition.save()


func _bar_choices(id: int) -> void:
	var bar: Array = expedition.ledger.hotbar
	var hover := _bar_hit()
	var line := "Hotbar  1–6   ·   Repeat to clear"
	if hover >= 0:
		if bar[hover] == id:
			line = "Clear hotbar key %d" % (hover + 1)
		elif bar[hover]:
			var action := "Swap with" if id in bar else "Replace"
			line = "%s %s" % [action, _gear_name(bar[hover])]
		else:
			line = "Assign to hotbar key %d" % (hover + 1)
	_text(Vector2(483, 298), line, 15, PAPER, 254.)
	for i in Trade.HOTBAR_COUNT:
		var rect := _bar_box(i)
		var current: bool = id == bar[i]
		var edge := GOLD if i == hover or current else (AQUA if bar[i] else Color("43616b"))
		_panel(rect, GOLD if current else (Color("18524e") if i == hover else INK), edge, 5.)
		_text(rect.position + Vector2(0, 23), str(i + 1), 17, INK if current else PAPER, rect.size.x)
		if bar[i] and not current:
			draw_circle(rect.end - Vector2(6., 6.), 2., AQUA, true, -1., true)


func _draw_gear() -> void:
	draw_line(Vector2(465, 100), Vector2(465, 398), Color("2b515a"), 1, true)
	for i in range(_first_slot(), _first_slot() + PER_PAGE):
		_draw_slot(i)
	var item := Trade.ITEMS.find(slots[held if held >= 0 else selected])
	var gear := item > 0
	var action := "Hide minimap" if _map.visible else "Show minimap"
	if gear:
		_text(Vector2(494, 128), _gear_name(item), 23, PAPER, 232)
		var book: Trade = expedition.ledger
		if item in Trade.GEAR:
			_badge(item, Vector2(610, 173), 1.15, book.is_shortwing(item))
			var zoom := _zoom_label(item)
			if zoom:
				_text(Vector2(494, 222), zoom, 15, BRASS, 232)
			var summary := "Rank %d / 3   ·   Power %s" % [book.ranks[item], str(book.stats(item)[2])]
			_text(Vector2(472, 243), summary, 16, MUTED, 272)
			_text(Vector2(494, 265), "%s  ·  %s" % [Trade.MODE[book.modes[item]], Trade.AMMO[book.ammo[item]]], 16, AQUA, 232)
			_bar_choices(item)
			action = "Stow" if item == book.equipped else "Equip"
		else:
			_badge(item, Vector2(610, 213), 1.6)
			var description: String = Trade.DESCRIPTIONS[item]
			var status := "Always active"
			if item == Trade.REINFORCEMENT:
				description = "Tier %d / %d   ·   %s" % [book.cart_tier(), Trade.CART_KG[book.cart_tier() - 1],
					book.cart_load_label()]
				var fee := book.cart_upgrade_cost()
				status = "Upgrade at desk   ·   %d cr" % fee if fee else "Fully upgraded"
			_text(Vector2(472, 293), description, 16, MUTED, 272)
			_text(Vector2(494, 327), status, 16, GOLD, 232)
	else:
		if expedition:
			var over := _map_hovered()
			_panel(OPEN_MAP, Color("22594f") if over else Color("184640"), AQUA if over else BRASS)
			_text(OPEN_MAP.position + Vector2(20, 27), "Open full map", 17, GOLD)
			_key(OPEN_MAP.position + Vector2(183, 8), 33, "M")
		else:
			_text(Vector2(494, 128), "Trail map", 23, PAPER, 232)
		_preview()
	if item <= 0 or item in Trade.GEAR:
		var hot := ACTION.has_point(_pointer)
		_panel(ACTION, Color("22594f") if hot else Color("184640"), AQUA if hot else Color("599981"))
		_text(ACTION.position + Vector2(20, 27), action, 17, PAPER)
		_key(ACTION.position + Vector2(183, 8), 33, "X" if gear else "N")


func _toggle_bag() -> void:
	kit_open = false
	caps_open = false
	supplies_open = false
	bag.toggle()


func _toggle_kit() -> void:
	_cancel()
	caps_open = false
	supplies_open = false
	kit_open = not kit_open
	bag.shown = false
	queue_redraw()


func _draw_kit() -> void:
	var book: Trade = expedition.ledger
	for i in Trade.KIT.size():
		var id: int = Trade.KIT[i]
		var owned := book.owns(id)
		var at := Vector2(30 + 359 * (i % 2), 94 + 73 * floori(i / 2.))
		_panel(Rect2(at, Vector2(347, 65)), Color("143f46") if owned else INK, Color("305461"))
		_badge(id, at + Vector2(37, 32), .87)
		_text(at + Vector2(74, 28), Trade.NAMES[id], 18, PAPER if owned else MUTED)
		var active: bool = (book.vision == 1 and id == Trade.NIGHT) or (book.vision == 2 and id == Trade.HEAT)
		var tag := ("On" if active else "Owned") if owned else "%d cr" % Trade.COST[id]
		_text(at + Vector2(260, 27), tag, 14, AQUA if owned else GOLD, 77)
		_text(at + Vector2(74, 49), Trade.DESCRIPTIONS[id], 14, MUTED)
	_text(Vector2(36, 404), "Buy at the trading desk   ·   Field kit   ·   %d of 8 owned" % book.kit.size(), 15, GOLD)


func _pack_tab(box: Rect2, text: String, key: String, active: bool) -> void:
	_panel(box, Color("22594f") if box.has_point(_pointer) else Color("184640"), AQUA if active else BRASS)
	var width := 32 if key == "F2" else 26
	_text(box.position + Vector2(0, 26), "Gear" if active else text, 14, GOLD, box.size.x - width - 6)
	_key(Vector2(box.end.x - width - 7, box.position.y + 8), width, key)


func _toggle_supplies() -> void:
	_cancel()
	caps_open = false
	kit_open = false
	bag.shown = false
	supplies_open = not supplies_open
	_supply_cursor = 0
	save_message = ""


func _supply_hit() -> int:
	for i in Supplies.ALL:
		if Rect2(32, 121 + i * 58, 704, 55).has_point(_pointer):
			return i
	return -1


func _use_supply(id: int) -> void:
	_supply_cursor = id
	save_message = ""
	if not expedition.ledger.supplies.count[id]:
		save_message = "Trading desk   ·   Survival"
	elif id in [Supplies.VEST, Supplies.BRACERS]:
		expedition.toggle_protection(id)
	else:
		expedition.use_supply(id)
	queue_redraw()


func _draw_supplies() -> void:
	var belt: Supplies = expedition.ledger.supplies
	var hp = _player.health
	var header := "%d / 100 HP      ·      %d%% protection" % [hp.points, belt.protection()]
	_text(Vector2(38, 106), header, 16, GOLD)
	_text(Vector2(465, 106), "Restock at the desk   ·   Survival", 16, MUTED)
	var hover := _supply_hit()
	for id in Supplies.ALL:
		var y: int = 121 + 58 * id
		var owned: bool = belt.count[id] > 0
		var lit: bool = id == (hover if hover >= 0 else _supply_cursor)
		_panel(Rect2(32, y, 704, 55), Color("1c4548") if lit else Color("0f3240"), GOLD if lit else Color("305461"))
		SupplyIcons.paint(self, id, Vector2(66, y + 27))
		_text(Vector2(105, y + 34), Supplies.NAMES[id], 18, PAPER if owned else MUTED)
		_text(Vector2(268, y + 33), Supplies.DESCRIPTION[id], 16, MUTED)
		var tag := "Ready"
		var label := "Slice Back"
		if id in [Supplies.BANDAGE, Supplies.AID]:
			tag = "%d / %d" % [belt.count[id], Supplies.LIMIT[id]]
			label = "Use   [" if id == Supplies.BANDAGE else "Use   ]"
		elif id == Supplies.BRIAR:
			tag = "Tab" if belt.cooldown <= 0. else "%.1f s" % belt.cooldown
		else:
			tag = "Worn" if belt.equipped(id) else "In pack"
			label = "Remove" if belt.equipped(id) else "Wear"
		if owned:
			_text(Vector2(463, y + 33), tag, 15, AQUA, 95)
			_panel(Rect2(577, y + 9, 141, 37), GOLD if lit else Color("1c504f"), GOLD if lit else AQUA)
			_text(Vector2(577, y + 33), label, 16, INK if lit else PAPER, 141)
		else:
			_text(Vector2(580, y + 33), "%d cr at desk" % Supplies.COST[id], 15, MUTED, 141)


func _toggle_caps() -> void:
	_cancel()
	supplies_open = false
	kit_open = false
	bag.shown = false
	caps_open = not caps_open
	save_message = ""
	if caps_open:
		for i in Caps.NAMES.size():
			if _player.caps.pouch[i]:
				_cap_cursor = i
				break


func _cap_row(kind: int) -> Rect2:
	return Rect2(32, 122 + kind * 41, 383, 37)


func _cap_hit() -> int:
	for i in Caps.NAMES.size():
		if _cap_row(i).has_point(_pointer):
			return i
	return -1


func _draw_caps() -> void:
	var caps: Caps = _player.caps
	_text(Vector2(36, 107), "Mushrooms", 18, GOLD)
	_text(Vector2(201, 107), "Shift+F to pack a cluster", 15, MUTED)
	var hover := _cap_hit()
	for i in Caps.NAMES.size():
		var box := _cap_row(i)
		var at := box.position
		var picked := i == _cap_cursor
		var tint := Caps.ink(i)
		var edge := tint if picked else (BRASS if hover == i else Color("305461"))
		_panel(box, Color("1b454b") if picked else Color("0b2030"), edge, 6)
		Glyph.draw(self, i, at + Vector2(23, 18), 13.)
		_text(at + Vector2(47, 24), Caps.NAMES[i], 16, tint)
		_text(at + Vector2(175, 24), Caps.RARITY[i], 15, PAPER if caps.pouch[i] else MUTED)
		_text(at + Vector2(306, 24), "%d / %d" % [caps.pouch[i], Caps.STACK], 16, GOLD if caps.pouch[i] else MUTED, 69)
	draw_line(Vector2(432, 102), Vector2(432, 398), Color("2b515a"), 1, true)
	var kind := _cap_cursor
	var color := Caps.ink(kind)
	Glyph.draw(self, kind, Vector2(590, 162), 49.)
	_text(Vector2(440, 248), Caps.NAMES[kind], 23, color, 300)
	_text(Vector2(440, 275), "%s   ·   %d s" % [Caps.EFFECTS[kind], Caps.DURATIONS[kind]], 17, GOLD, 300)
	for j in 2:
		_text(Vector2(440, 300 + j * 20), Caps.DESCRIPTIONS[kind][j], 15, MUTED, 300)
	_text(Vector2(440, 345), "%d%% dud risk   ·   %d s of hallucinations" % [Caps.DUD_PERCENT, Caps.TRIP_DURATION], 15, GOLD, 300)
	var stocked: bool = caps.pouch[kind] > 0
	var hot := stocked and EAT.has_point(_pointer)
	var label := "Eat one" if stocked else "None in pouch"
	if caps.has(kind):
		label = ("Refresh" if stocked else "Active") + "   ·   %d s left" % ceili(caps.remaining[kind])
	_panel(EAT, Color("22594f") if hot else INK, color if stocked else Color("305461"))
	_text(EAT.position + Vector2(0, 27), label, 17, PAPER if stocked else MUTED, EAT.size.x)

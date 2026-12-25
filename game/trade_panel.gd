extends "res://ui/field_panel.gd"
## Shop and market share the physical counter. Away from it this control only
## displays the equipped charm, animal details and brief feedback.
const FRAME := Vector2(820, 548)
const SHOP := Rect2(34, 92, 174, 46)
const MARKET := Rect2(218, 92, 190, 46)
const CLOSE := Rect2(745, 19, 46, 46)
const PREV := Rect2(602, 480, 46, 40)
const NEXT := Rect2(740, 480, 46, 40)
const TINT := {"Common": MUTED, "Uncommon": AQUA, "Rare": Color("b6b0ff"), "Legendary": GOLD}
var session
var book: Trade
var trading := false
var market := false
var page := 0
var selected := 0
var _origin := Vector2.ZERO
var _zoom := 1.
var _pointer := -Vector2.ONE
var _recapture := false
var _note := ""
var _duration := 0.
var _refresh := 0.
var _target := {}
var _day := 0
var _near := false


func setup(expedition) -> void:
	session = expedition
	book = session.ledger
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process_input(false)
	hide()
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var scale_x := maxf(.1, get_viewport().get_screen_transform().get_scale().x)
	_zoom = minf(clampf(.65 + .35 / scale_x, .95, 1.35), (size.y - 40.) / FRAME.y)
	_origin = ((size - FRAME * _zoom) * .5).round()
	queue_redraw()


func open() -> void:
	if trading or not session.nearby():
		return
	trading = true
	_recapture = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	session.world.player.clear_keys()
	session.world.player.set_process_input(false)
	mouse_filter = MOUSE_FILTER_STOP
	set_process_input(true)
	_pointer = -Vector2.ONE
	_tab(not book.records.is_empty())


func close(resume: bool) -> void:
	trading = false
	_duration = 0.
	mouse_filter = MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = CURSOR_ARROW
	set_process_input(false)
	session.world.player.clear_keys()
	session.world.player.set_process_input(true)
	if resume and _recapture:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_redraw()


func notice(message: String) -> void:
	_note = message
	_duration = 3.4
	queue_redraw()


func _process(dt: float) -> void:
	if not visible:
		return
	if _duration > 0.:
		_duration -= dt
		if _duration <= 0.:
			queue_redraw()
	if trading and not session.nearby():
		close(false)
	if _day != session.world.clock.day:
		_day = session.world.clock.day
		queue_redraw()
	if trading:
		return
	_refresh -= dt
	if _refresh > 0.:
		return
	_refresh = .085
	_near = session.nearby()
	_target = {}
	if book.equipped and not session.world.inventory.visible:
		var animal = session.charms.target()
		if animal and animal.life:
			_target = Trade.Value.describe(animal)
	queue_redraw()


func _tab(selling: bool) -> void:
	market = selling
	page = 0
	selected = 0
	_duration = 0.
	queue_redraw()


func _count() -> int:
	return mini(4, book.records.size() - page * 4) if market else 3


func _pages() -> int:
	return maxi(1, ceili(book.records.size() / 4.))


func _row(i: int) -> Rect2:
	return Rect2(34, 188 + 70 * i, 752, 64) if market else Rect2(34, 162 + 103 * i, 752, 92)


func _action(i: int) -> Rect2:
	return Rect2(647, _row(i).get_center().y - 21, 123, 42)


func _turn(by: int) -> void:
	page = clampi(page + by, 0, _pages() - 1)
	selected = 0
	queue_redraw()


func _act() -> void:
	if selected < 0 or selected >= _count():
		return
	if market:
		var amount: int = session.sell(page * 4 + selected)
		if amount:
			notice("Imprint sold   ·   +%d cr" % amount)
			page = mini(page, _pages() - 1)
			selected = clampi(selected, 0, maxi(0, _count() - 1))
	else:
		var id := selected + 1
		if Trade.ITEMS[id] in session.world.inventory.slots:
			if id != 3:
				session.equip(0 if id == book.equipped else id)
				notice(Trade.NAMES[book.equipped])
		elif session.purchase(id):
			notice(Trade.NAMES[id] + (" equipped" if id < 3 else " added"))
		else:
			notice("You need %d more credits" % (Trade.COST[id] - book.credits))
	queue_redraw()


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode if event.physical_keycode else event.keycode:
			KEY_ESCAPE, KEY_E:
				close(event.keycode != KEY_ESCAPE and event.physical_keycode != KEY_ESCAPE)
			KEY_TAB:
				_tab(not market)
			KEY_UP, KEY_DOWN:
				var up: bool = event.keycode == KEY_UP or event.physical_keycode == KEY_UP
				selected = posmod(selected + (-1 if up else 1), maxi(_count(), 1))
			KEY_LEFT, KEY_RIGHT:
				if market and _pages() > 1:
					_turn(-1 if event.keycode == KEY_LEFT or event.physical_keycode == KEY_LEFT else 1)
				else:
					_tab(not market)
			KEY_ENTER, KEY_KP_ENTER:
				_act()
	elif event is InputEventMouse:
		_pointer = (event.position - _origin) / _zoom
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		var button := SHOP.has_point(_pointer) or MARKET.has_point(_pointer) or CLOSE.has_point(_pointer)
		if market and _pages() > 1:
			button = button or PREV.has_point(_pointer) or NEXT.has_point(_pointer)
		for i in _count():
			if _row(i).has_point(_pointer):
				selected = i
				button = _action(i).has_point(_pointer)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if button else CURSOR_ARROW
		if click:
			if CLOSE.has_point(_pointer):
				close(true)
			elif SHOP.has_point(_pointer) or MARKET.has_point(_pointer):
				_tab(MARKET.has_point(_pointer))
			elif market and (PREV.has_point(_pointer) or NEXT.has_point(_pointer)):
				_turn(-1 if PREV.has_point(_pointer) else 1)
			elif _action(selected).has_point(_pointer):
				_act()
	queue_redraw()


func _button(rect: Rect2, label: String, lit := false, dim := false) -> void:
	var hovered := rect.has_point(_pointer)
	var fill := Color("256460") if hovered else Color("16454b")
	if lit:
		fill = PAPER if hovered else Color("f4cf83")
	if dim:
		fill = Color("17303a")
	_panel(rect, fill, MUTED if dim else (GOLD if lit or hovered else Color("548a82")), 6)
	_text(rect.position + Vector2(0, rect.size.y * .5 + 6), label, 17,
			MUTED if dim else (INK if lit else PAPER), rect.size.x)


func _shop() -> void:
	for i in 3:
		var id := i + 1
		var owned: bool = Trade.ITEMS[id] in session.world.inventory.slots
		var can_buy: bool = book.credits >= Trade.COST[id]
		var row := _row(i)
		var y := row.position.y
		_panel(row, Color("123e45") if i == selected else INK, BRASS if i == selected else Color("32515c"))
		_badge(id, Vector2(88, y + 46))
		_text(Vector2(143, y + 39), Trade.NAMES[id], 24, PAPER)
		_text(Vector2(143, y + 68), Trade.DESCRIPTIONS[id], 17, MUTED)
		if owned:
			var status := "Stow" if book.equipped == id else "Equip"
			_button(_action(i), "Owned" if id == 3 else status, false, id == 3)
		else:
			_text(Vector2(531, y + 52), "%d cr" % Trade.COST[id], 19, GOLD, 103.)
			_button(_action(i), "Buy", can_buy, not can_buy)
	var hint := "Click to cast on wildlife. Sell the imprints here." if not book.equipped else "Click to cast    ·    X to change weapon    ·    R to return"
	_text(Vector2(36, 507), _note if _duration > 0. else hint, 17, AQUA)


func _market() -> void:
	if book.records.is_empty():
		_badge(1, Vector2(410, 242), 1.45)
		_text(Vector2(0, 325), "No imprints to sell yet", 27, PAPER, FRAME.x)
		_text(Vector2(0, 372), "Equip a spell weapon and click on an animal to record its imprint.", 18, MUTED, FRAME.x)
		_text(Vector2(0, 406), "Return here with R. Prices change each day.", 18, MUTED, FRAME.x)
	else:
		for col in [[50, "WILDLIFE"], [302, "VARIANT"], [449, "WEIGHT"], [557, "OFFER"]]:
			_text(Vector2(col[0], 175), col[1], 14, MUTED)
		for i in _count():
			var item: Dictionary = book.records[page * 4 + i]
			var row := _row(i)
			var y := row.position.y
			_panel(row, Color("123e45") if i == selected else INK, BRASS if i == selected else Color("32515c"))
			var px := 17
			while px > 12 and get_theme_default_font().get_string_size(item.name, 0, -1, px).x > 245.:
				px -= 1
			_text(Vector2(50, y + 39), item.name, px, PAPER)
			_text(Vector2(302, y + 27), item.variant, 17, TINT[item.rarity])
			_text(Vector2(302, y + 48), item.rarity, 14, MUTED)
			_text(Vector2(449, y + 39), Trade.weight(item.grams), 16, PAPER)
			_text(Vector2(547, y + 27), "%d cr" % Trade.price(item, _day), 17, GOLD, 93.)
			_text(Vector2(547, y + 48), "%d%%" % Trade.rate(item, _day), 14, MUTED, 93.)
			_button(_action(i), "Sell", i == selected)
		if _pages() > 1:
			_button(PREV, "<", false, page == 0)
			_button(NEXT, ">", false, page == _pages() - 1)
			_text(Vector2(649, 507), "%d / %d" % [page + 1, _pages()], 16, PAPER, 90)
		_text(Vector2(36, 507), _note if _duration > 0. else "Daily offers vary by species, variant and weight.", 16, AQUA)
	if _duration > 0. and book.records.is_empty():
		_text(Vector2(0, 473), _note, 19, GOLD, FRAME.x)


func _pill(at: Vector2, text: String, color: Color, px := 17) -> void:
	var width := ThemeDB.fallback_font.get_string_size(text, 0, -1., px).x + 38.
	var rect := Rect2(at.x - width * .5, at.y - 21, width, 42)
	_panel(rect, Color("051a29ef"), Color("bca676"), 8)
	_text(rect.position + Vector2(0, 27), text, px, color, width)


func _hud() -> void:
	var center := size * .5
	if _duration > 0.:
		_pill(Vector2(center.x, 63), _note, GOLD)
	if _near:
		_pill(Vector2(center.x, size.y - 83), "E    Trading desk    ·    Shop & market", PAPER, 18)
	if book.equipped:
		var tint := AQUA if book.equipped == 1 else GOLD
		draw_circle(center, 3., INK, true, -1., true)
		draw_circle(center, 1.9, PAPER, true, -1., true)
		draw_arc(center, 9., -PI * .5, TAU * session.charms.charge - PI * .5, 30, tint, 1.7, true)
		var line := "%s   ·   %d / %d    [X]" % [Trade.NAMES[book.equipped], book.records.size(), book.capacity]
		_pill(Vector2(167, size.y - 85), line, tint)
		if not _target.is_empty():
			var label := "%s    ·    %s %s    ·    %s" % [
				_target.name, _target.rarity, _target.variant, Trade.weight(_target.grams)
			]
			label += "    ·    Recorded" if book.known(_target, _day) else "    ·    %d cr" % Trade.price(_target, _day)
			_pill(center + Vector2(0, 105), label, TINT[_target.rarity])


func _draw() -> void:
	if not visible or not session or session.world.inventory.visible:
		return
	if not trading:
		_hud()
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("03122583"))
	draw_set_transform(_origin, 0., Vector2.ONE * _zoom)
	var rect := Rect2(Vector2.ZERO, FRAME)
	_panel(rect.grow(7), Color("03101dbd"), Color.TRANSPARENT, 21)
	_panel(rect, Color("0b2636"), BRASS, 17, 1.4)
	_panel(Rect2(2, 2, 816, 74), Color("103641"), Color.TRANSPARENT, 16)
	_text(Vector2(34, 52), "Trading desk", 32, PAPER)
	_text(Vector2(282, 51), "ITURI    /    LANDING", 14, BRASS)
	_text(Vector2(555, 50), "%d credits" % book.credits, 20, GOLD, 178)
	_button(CLOSE, "×")
	_button(SHOP, "Shop", not market)
	_button(MARKET, "Market", market)
	var info := "Imprints   %d / %d" % [book.records.size(), book.capacity]
	_text(Vector2(564, 122), info, 17, MUTED, 216)
	if market:
		_market()
	else:
		_shop()

extends "res://ui/field_panel.gd"
## A shortcut holds an item ID, independent of its location in the pack.
## Empty keys return to free hands. Selection follows X and the desk, too.
const COUNT := Trade.HOTBAR_COUNT
const PITCH := 68.
const SLOT := Vector2(62, 54)
const WIDTH := PITCH * (COUNT - 1) + SLOT.x
const PANEL := Color("061929de")
const TRIM := Color("51837d")
const SELECTED := Color("ffcf6c")
var _session
var _book: Trade
var _slots := []
var _equipped := -1
var _shortwing := false
var _empty := -1
var _compact := false
var _caption := 0.


func setup(session) -> void:
	_session = session
	_book = session.ledger
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	get_viewport().size_changed.connect(queue_redraw)
	# Inventory may be opened during input, before the next process tick.
	session.world.inventory.visibility_changed.connect(_process.bind(0.))
	hide()


func _available() -> bool:
	return _session.active and _session.panel.visible and not (
		_session._modal or _session.panel.trading or _session.world.inventory.visible
		or _session.camera.raised or _session.pull.active or _session.haul.busy()
		or _session._using_supply)


func select(index: int) -> void:
	if index < 0 or index >= COUNT or not _available() or not _session._focused:
		return
	var item: int = _book.hotbar[index]
	if item and (item not in Trade.GEAR or not _book.owns(item)):
		return
	_empty = index if not item else -1
	if item == _book.equipped:
		item = 0
	if _book.equipped != item:
		_session._cancel_focus()
		_session.equip(item)
	_caption = 1.15
	queue_redraw()


func _process(dt: float) -> void:
	if not _session:
		return
	var active := _available()
	if active != visible:
		visible = active
	if not active:
		_caption = 0.
		return
	var e = _session.encounter
	var compact: bool = e.zone_time > 0. and e.last_zone >= 0
	if _slots != _book.hotbar or _equipped != _book.equipped or _book.shortwing != _shortwing or _compact != compact:
		_slots = _book.hotbar.duplicate()
		_equipped = _book.equipped
		if _equipped or (_empty >= 0 and _slots[_empty]):
			_empty = -1
		_shortwing = _book.shortwing
		_compact = compact
		queue_redraw()
	if _caption > 0.:
		_caption -= dt / Engine.time_scale
		if _caption <= 0.:
			queue_redraw()


func _draw() -> void:
	if _slots.size() != COUNT or not _available():
		return
	# Leave room for the health panel, right-hand controls and pickup notice.
	var density := maxf(.1, get_viewport().get_screen_transform().get_scale().x)
	var scale_bar := minf(clampf(.75 + .25 / density, .95, 1.24), maxf(.5, (size.x - 740.) / WIDTH))
	if _compact:
		scale_bar = minf(.72, scale_bar)
	var origin := Vector2((size.x - WIDTH * scale_bar) * .5, size.y - SLOT.y * scale_bar - (7. if _compact else 18.))
	draw_set_transform(origin.round(), 0., Vector2.ONE * scale_bar)
	for i in COUNT:
		var id: int = _slots[i]
		var chosen: bool = _equipped == id and (id != 0 or i == _empty)
		var slot := Rect2(Vector2(i * PITCH, 0), SLOT)
		var edge := SELECTED if chosen else (TRIM if id else Color("426268"))
		_panel(slot, Color("165750f5") if chosen else PANEL, edge, 6., 2. if chosen else 1.)
		if id:
			_badge(id, slot.get_center() + Vector2(6, 1), .75, _book.is_shortwing(id))
		else:
			draw_circle(slot.get_center() + Vector2(5, 2), 2.2, TRIM, true, -1., true)
		var key := Rect2(slot.position + Vector2(2, 2), Vector2(19, 20))
		_panel(key, SELECTED if chosen else INK, Color.TRANSPARENT, 4.)
		_text(key.position + Vector2(0, 16), str(i + 1), 16, INK if chosen else PAPER, key.size.x)
		if chosen:
			var at := slot.get_center() - Vector2(0., SLOT.y * .5)
			draw_colored_polygon([at + Vector2(-6, 0), at + Vector2(6, 0), at + Vector2(0, -5)], SELECTED)
	if _caption > 0. and not _compact and _session.panel._pickup.is_empty():
		var rect := Rect2((WIDTH - 156.) * .5, -37, 156, 27)
		_panel(rect, PANEL, TRIM, 5.)
		_text(rect.position + Vector2(0, 19), _book.item_name(_equipped), 16, PAPER, rect.size.x)

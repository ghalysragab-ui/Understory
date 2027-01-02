extends "res://ui/field_panel.gd"
## Both interiors share the same focus, interaction and resizing rules.
const Caps := preload("res://forest/caps.gd")
const Zones := preload("res://fauna/inner_zones.gd")
const Struggle := preload("res://ui/struggle.gd")
const Focus := preload("res://ui/focus_art.gd")
const Lodge := preload("res://forest/lodge.gd")
const Loot := Trade.Loot
const FRAME := Vector2(820, 548)
const PER_SHELF := 3
enum { WEAPONS, TOOLS, MARKET, PRIVATE, TROPHIES, FURNITURE, KIT, SURVIVAL, RUNS, TRADING }
const SHOP := [WEAPONS, TOOLS, MARKET, PRIVATE, TRADING, SURVIVAL, KIT, RUNS]
const SHOP_WIDTHS := [103, 73, 86, 129, 94, 96, 98, 79]
const TABS := ["Weapons", "Tools", "Market", "Black market", "Trophies", "Furniture", "Field kit", "Survival", "Runs", "Trading"]
const TINT := {"Common": MUTED, "Uncommon": AQUA, "Rare": Color("b6b0ff"), "Legendary": GOLD}
var session
var book: Trade
var trading := false
var bulletin := preload("res://ui/collector_board.gd").new()
var decorating := false
var tab := WEAPONS
var page := 0
var detail := -1
var _detail_id := ""
var spot := 0
var _buttons := []
var _cursor := -1
var _hint := ""
var _origin := Vector2.ZERO
var _zoom := 1.
var _pointer := -Vector2.ONE
var _recapture := false
var _note := ""
var _duration := 0.
var _refresh := 0.
var _target := {}
var _ranger := {}
var _in_ring := false
var _day := 0
var _gain := ""
var _gain_time := 0.
var _cap_kind := -1
var _pickup := ""


func setup(expedition) -> void:
	session = expedition
	book = session.ledger
	book.bodies_aged.connect(_bodies_aged)
	session.world.inventory.visibility_changed.connect(queue_redraw)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process_input(false)
	hide()
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _bodies_aged(market_expired: bool, _pack_expired: bool) -> void:
	if not trading or decorating:
		return
	if market_expired and tab in [MARKET, PRIVATE]:
		# Existing buttons refer to the old stock indices. Keep a parts view
		# only if the very same individual is still available.
		_buttons.clear()
		_cursor = -1
		var list := _entries()
		page = mini(page, maxi(0, ceili(list.size() / 4.) - 1))
		if detail != -1:
			detail = -1
			for i in list.size():
				if book.records[list[i]].id == _detail_id:
					detail = list[i]
					page = floori(i / 4.)
					break
			if detail == -1:
				notice("This offer expired after five days.")
	if market_expired or tab in [MARKET, PRIVATE]:
		queue_redraw()


func _fit() -> void:
	var scale_x := maxf(.1, get_viewport().get_screen_transform().get_scale().x)
	_zoom = minf(clampf(.65 + .35 / scale_x, .95, 1.35), minf((size.x - 40.) / FRAME.x, (size.y - 40.) / FRAME.y))
	_origin = ((size - FRAME * _zoom) * .5).round()
	queue_redraw()


func open() -> void:
	if trading or not (session.nearby() or session.in_cabin()):
		return
	decorating = session.in_cabin()
	trading = true
	_recapture = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	session.world.player.clear_keys()
	session.world.player.set_process_input(false)
	mouse_filter = MOUSE_FILTER_STOP
	set_process_input(true)
	_pointer = -Vector2.ONE
	var start := WEAPONS
	if decorating:
		start = TROPHIES
	elif not book.records.is_empty():
		start = PRIVATE if Trade.restricted(book.records.front()) else MARKET
	_select(start)


func close(resume: bool) -> void:
	bulletin.clear()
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


func clear_sighting() -> void:
	_target.clear()
	_ranger.clear()
	session.river.reset()


func _process(dt: float) -> void:
	if not visible:
		return
	if _duration > 0.:
		_duration -= dt
		if _duration <= 0.:
			queue_redraw()
	if trading and not (session.in_cabin() if decorating else session.nearby()):
		close(false)
	if trading and tab == TRADING:
		bulletin.update(self)
	if _day != session.world.clock.day:
		_day = session.world.clock.day
		queue_redraw()
	if _gain_time > 0.:
		_gain_time -= dt
		if _gain_time <= 0.:
			queue_redraw()
	var encounter = session.encounter
	if trading or session.pull.active or session._modal or session.world.inventory.visible:
		clear_sighting()
		encounter.observe(null, 0.)
		return
	_refresh -= dt / Engine.time_scale
	if _refresh > 0.:
		if encounter.aiming or encounter.zoom > 0. or encounter.charge >= 0.:
			queue_redraw()
		return
	var elapsed := minf(.25, .085 - _refresh)
	_refresh = .085
	_pickup = session.haul.hint(session.nearby(), session.in_cabin())
	var post: String = session.post_hint()
	if post and (not _pickup or book.runs.current >= 0 or _pickup.begins_with("Z ")):
		_pickup = post
	if session.nearby() and session.saves.album.due() and not session.haul.busy() and not book.cart_count() and "desk" in _pickup.to_lower():
		_pickup = "F   File photos at desk     ·     +%d cr" % session.saves.album.due()
	_cap_kind = -1
	if not _pickup or _pickup.begins_with("Z "):
		var cluster: Dictionary = session.nearby_cap()
		if cluster:
			_cap_kind = cluster.kind
			_pickup = "%s · %s · %s %d s · %d%% dud    F Eat    Shift+F Pack" % [
				Caps.NAMES[_cap_kind], Caps.RARITY[_cap_kind], Caps.EFFECTS[_cap_kind], Caps.DURATIONS[_cap_kind], Caps.DUD_PERCENT]
	var ride_hint: String = session.park.ride_prompt()
	if ride_hint:
		_pickup = ride_hint
	_target = {}
	var animal = encounter.target(1., true)
	var strength: float = encounter.charge if encounter.charge >= 0. else 1.
	_ranger = session.park.subject(strength, animal)
	if _ranger:
		encounter.focus = _ranger.framing
		encounter.observe(null, 0.)
		session.river.reset()
		_in_ring = true
		queue_redraw()
		return
	encounter.observe(animal, elapsed)
	session.river.scan(session, elapsed, animal == null)
	_in_ring = false
	if animal:
		if book.equipped and not session.camera.raised:
			_in_ring = encounter.target(strength) == animal
		_target = Trade.Value.describe(animal)
	queue_redraw()


func progress(amount: int, increased: bool) -> void:
	_gain = "+%d XP" % amount
	if increased:
		_gain += "    ·    Level %d" % book.level()
		var new_gear := []
		for n in Trade.UNLOCK_LEVELS:
			var xp := Trade._threshold(n - 1)
			if book.xp - amount < xp and xp <= book.xp:
				new_gear.append(Trade.unlock_at(n))
		if new_gear.size() == 1:
			_gain += "    ·    %s at the desk" % Trade.NAMES[new_gear[0]]
		elif new_gear.size() > 1:
			_gain += "    ·    %d new weapons at the desk" % new_gear.size()
		_gain += "    ·    F1   Claim rewards"
	_gain_time = 3.3
	queue_redraw()


func _select(id: int) -> void:
	bulletin.clear()
	tab = id
	detail = -1
	page = 0
	spot = 0
	if tab == TRADING:
		bulletin.update(self)
	_cursor = -1
	_buttons.clear()
	_duration = 0.
	queue_redraw()


func _entries() -> Array:
	var list := []
	match tab:
		WEAPONS:
			list = Trade.GEAR
		KIT:
			list = Trade.KIT
		TOOLS:
			list = [5, 6, 7, 8, 9]
		MARKET, PRIVATE:
			for i in book.records.size():
				if Trade.restricted(book.records[i]) == (tab == PRIVATE):
					list.append(i)
		TROPHIES:
			list = range(book.trophies.size())
			list.reverse()
		FURNITURE:
			list = [1, 2, 3, 4]
	return list


func _activate(action: String, id := -1) -> void:
	match action:
		"close":
			close(true)
		"tab":
			_select(id)
		"page":
			page = id
			_duration = 0.
		"spot":
			spot = id
		"request":
			if tab == TRADING:
				bulletin.choose(self, id)
				_duration = 0.
		"choice":
			if tab == TRADING and detail >= 0:
				bulletin.choose(self, detail, id)
		"submit":
			if tab == TRADING and detail >= 0:
				bulletin.submit(self, id)
		"expand":
			if decorating and detail == book.house and id == book.house:
				var cost := book.expansion_cost()
				if session.upgrade_cabin():
					spot = book.mounts.size() - Trade.SHELVES if tab == TROPHIES else 0
					detail = -1
					notice("%s   ·   %d trophy shelves" % [Trade.HOUSE_NAMES[book.house - 1], book.mounts.size()])
				elif cost > book.credits:
					notice("You need %d more credits" % (cost - book.credits))
		"detail":
			if tab == TRADING:
				bulletin.clear()
			detail = id
			if tab in [MARKET, PRIVATE] and detail >= 0:
				_detail_id = book.records[detail].id
			_duration = 0.
		"dispatch":
			notice(session.dispatch(id))
		"supply":
			if id not in Supplies.ALL or tab != SURVIVAL:
				return
			if session.buy_supply(id):
				var confirmation := "Packed"
				if book.supplies.equipped(id):
					confirmation = "Wearing"
				elif id == Supplies.BRIAR:
					confirmation = "Slice Back ready"
				notice("%s   ·   %s   ·   I then V for supplies" % [confirmation, Supplies.NAMES[id]])
			elif book.credits < Supplies.COST[id]:
				notice("You need %d more credits" % (Supplies.COST[id] - book.credits))
		"buy":
			if id in Trade.GEAR and Trade.required_level(id) > book.level():
				var level := Trade.required_level(id)
				notice("%s unlocks at level %d   ·   %d XP to go" % [
					Trade.NAMES[id], level, Trade._threshold(level - 1) - book.xp])
			elif session.purchase(id):
				if id in Trade.KIT:
					notice(Trade.NAMES[id] + "   ·   " + _shortcut(id))
				elif id == Trade.REINFORCEMENT:
					notice("%s   ·   Tier %d   ·   %d kg total" % [
						book.cart_name(), book.cart_tier(), Trade.CART_KG[book.cart_tier() - 1]])
				else:
					notice(Trade.NAMES[id] + (" equipped" if id in Trade.GEAR else " added to your pack"))
			elif id == Trade.REINFORCEMENT:
				var cost := book.cart_upgrade_cost()
				if not cost:
					notice("Trail truck fully upgraded")
				elif cost > book.credits:
					notice("You need %d more credits" % (cost - book.credits))
				else:
					notice("Visit the trading desk to upgrade your transport")
			else:
				notice("You need %d more credits" % (Trade.COST[id] - book.credits))
		"equip":
			session.equip(0 if book.equipped == id else id)
			notice(book.item_name(book.equipped))
		"shortwing":
			if tab == WEAPONS and detail < 0 and session.customise(id, action):
				notice("%s   ·   Appearance changed   ·   Same stats and upgrades" % book.item_name(id))
		"apply_finish":
			if tab != WEAPONS or detail not in Trade.GEAR or id < 0 or id >= Trade.FINISH.size():
				return
			if id >= book.finish_count():
				notice("%s unlocks at level %d   ·   You’re level %d" % [
					Trade.FINISH[id], Trade.Finishes.LEVELS[id], book.level()])
			elif session.apply_finish(detail, id):
				notice("%s   ·   %s   ·   %s" % [
					book.item_name(detail), _finish_name(id), _finish_motif(id)])
		"upgrade", "mode", "ammo", "finish":
			if session.customise(detail, action):
				notice("Changes saved to " + book.item_name(detail))
			else:
				notice("Not enough credits for this upgrade")
		"sell", "keep", "part_sell", "part_keep":
			if action.begins_with("part_") != (detail >= 0):
				return
			var idx := detail if detail >= 0 else id
			if idx < 0 or idx >= book.records.size():
				return
			var part := id if detail >= 0 else -1
			var keep := action.ends_with("keep")
			var row: Dictionary = book.records[idx]
			var gain := Trade.price(row, _day, part)
			var size_before := book.records.size()
			var previous_xp := book.xp
			if session.trade(idx, part, keep):
				if book.records.size() < size_before:
					detail = -1
					page = mini(page, maxi(0, ceili(_entries().size() / 4.) - 1))
				var sale := "Preserved   ·   Display it in the trophy cabin" if keep else "Sold   ·   +%d credits" % gain
				if book.xp > previous_xp:
					sale += "    ·    +%d XP" % (book.xp - previous_xp)
				notice(sale)
			else:
				notice("Check your credits and tools")
		"place":
			if session.decorate(spot, id):
				notice("Cabin updated")
	_buttons.clear()
	_cursor = -1
	queue_redraw()


func _browse(step: int) -> void:
	if detail != -1 or tab not in [WEAPONS, KIT, MARKET, PRIVATE, TROPHIES]:
		return
	var count := ceili(_entries().size() / float(PER_SHELF if tab == WEAPONS else 4))
	if count > 1:
		_activate("page", posmod(page + step, count))


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.physical_keycode if event.physical_keycode else event.keycode
		match code:
			KEY_ESCAPE, KEY_E, KEY_F:
				if detail != -1 and code == KEY_ESCAPE:
					_activate("detail")
				else:
					close(code != KEY_ESCAPE)
			KEY_TAB:
				_select(TROPHIES + posmod(tab - TROPHIES + 1, 2) if decorating else SHOP[(SHOP.find(tab) + 1) % SHOP.size()])
			KEY_PAGEUP, KEY_PAGEDOWN:
				_browse(-1 if code == KEY_PAGEUP else 1)
			KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT:
				_pointer = -Vector2.ONE
				if _buttons:
					_cursor = posmod(_cursor + (-1 if code in [KEY_UP, KEY_LEFT] else 1), _buttons.size())
			KEY_ENTER, KEY_KP_ENTER:
				if _cursor >= 0 and _cursor < _buttons.size():
					_activate(_buttons[_cursor][1], _buttons[_cursor][2])
	elif event is InputEventMouse:
		_pointer = (event.position - _origin) / _zoom
		_cursor = -1
		mouse_default_cursor_shape = CURSOR_ARROW
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_browse(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			return
		for button in _buttons:
			if button[0].has_point(_pointer):
				mouse_default_cursor_shape = CURSOR_POINTING_HAND
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					_activate(button[1], button[2])
				break
	queue_redraw()


func _button(rect: Rect2, label: String, action: String, id := -1, lit := false, dim := false) -> void:
	var hot := (rect.has_point(_pointer) or _cursor == _buttons.size()) and action != ""
	if action:
		_buttons.append([rect, action, id])
	var fill := Color("256460") if hot else Color("16454b")
	if lit:
		fill = PAPER if hot else Color("f4cf83")
	if dim:
		fill = Color("17303a")
	_panel(rect, fill, GOLD if lit or hot else Color("548a82"), 6, 2. if hot else 1.)
	var px := 16
	while px > 12 and ThemeDB.fallback_font.get_string_size(label, 0, -1, px).x > rect.size.x - 8:
		px -= 1
	_text(rect.position + Vector2(0, rect.size.y * .5 + 6), label, px,
		MUTED if dim else (INK if lit else PAPER), rect.size.x)


func _fit_label(at: Vector2, label: String, width: float, px := 18, color := PAPER) -> void:
	while px > 12 and ThemeDB.fallback_font.get_string_size(label, 0, -1, px).x > width:
		px -= 1
	_text(at, label, px, color)


func _stripe(y: float, height: float, active := false) -> void:
	_panel(Rect2(34, y, 752, height), Color("123e45") if active else INK, BRASS if active else Color("32515c"))


func _shortcut(id: int) -> String:
	match id:
		Trade.NIGHT, Trade.HEAT:
			return "K   Cycle goggles"
		Trade.COMPASS, Trade.WEATHER, Trade.GUIDE:
			return "Period   Show or hide readings"
		Trade.FLAG:
			return "Comma   Place or remove nearby"
		Trade.FRAME:
			return "Stacks with the field bag"
	return "Active while observing"


func _field_kit(list: Array) -> void:
	for i in 4:
		var id: int = list[i + 4 * page]
		var owned := book.owns(id)
		var y := 156. + i * 80.
		_stripe(y, 73., owned)
		_badge(id, Vector2(77, y + 36), .97)
		_text(Vector2(119, y + 33), Trade.NAMES[id], 20, PAPER)
		_text(Vector2(119, y + 55), _shortcut(id), 14, AQUA)
		_fit_label(Vector2(360, y + 44), Trade.DESCRIPTIONS[id], 218, 16, MUTED)
		if owned:
			_text(Vector2(596, y + 43), "Owned", 17, GOLD, 166)
		else:
			var cost: int = Trade.COST[id]
			_text(Vector2(580, y + 43), "%d cr" % cost, 17, GOLD, 80)
			_button(Rect2(665, y + 16, 102, 41), "Buy", "buy", id, cost <= book.credits, cost > book.credits)
	_hint = "Your kit stays with this walk   ·   %d of %d owned" % [book.kit.size(), list.size()]


# The seals match the lacquer and brass of the strapped freight.
func _parcel(at: Vector2, id: int, stocked: bool) -> void:
	var brass := Color("f3c575")
	var dark := Color("824334")
	draw_circle(at, 25., Color("11373c"), true, -1., true)
	draw_circle(at, 25., AQUA if stocked else BRASS, false, 1.3, true)
	if stocked:
		draw_rect(Rect2(at - Vector2(4, 13), Vector2(8, 26)), AQUA)
		draw_rect(Rect2(at - Vector2(13, 4), Vector2(26, 8)), AQUA)
		return
	match id:
		0:
			# A folded linen bundle with a contrasting wrap.
			for i in 3:
				var origin := at + Vector2(-14 + i % 2 * 2, 5 - i * 7)
				_panel(Rect2(origin, Vector2(28, 8)), PAPER, dark, 2.)
			draw_rect(Rect2(at + Vector2(-4, -10), Vector2(9, 23)), Color("d87055"))
			draw_line(at + Vector2(-2, -10), at + Vector2(-2, 12), GOLD, 1.5)
		1:
			# Canvas roll with a coiled line.
			for i in 2:
				var p := at + Vector2(-13, -13 + i * 12)
				_panel(Rect2(p, Vector2(24, 12)), Color("42948c"), INK, 3.)
				draw_circle(p + Vector2(2, 6), 5., AQUA, true, -1., true)
			for i in 3:
				draw_circle(at + Vector2(7, 6), 10. - 3. * i, dark, false, 4., true)
				draw_circle(at + Vector2(7, 6), 10. - 3. * i, brass, false, 2., true)
		2:
			# A stack of slanted roofing boards tied together.
			for i in 4:
				var p := at + Vector2(-14, 8 - i * 5)
				draw_line(p, p + Vector2(27, -5), dark, 6., true)
				draw_line(p, p + Vector2(27, -5), Color("df8747"), 3., true)
			for x in [-8, 7]:
				draw_line(at + Vector2(x, -10 - x * .18), at + Vector2(x, 11 - x * .18), brass, 3., true)


func _runs() -> void:
	var runs := book.runs
	var active := runs.current
	var day: int = session.world.clock.day
	var full := book.cart_count() > 0
	for id in Trade.Deliveries.SITES.size():
		var y := 157 + id * 86
		var ready := runs.stocked(id)
		var pay := runs.quote(id, day)
		var can_ship := runs.available(id, day)
		_stripe(y, 79, active == id)
		_parcel(Vector2(74, y + 39), id, ready)
		_text(Vector2(116, y + 33), runs.NAMES[id], 20, PAPER)
		var goods: String = runs.RETURN_GOODS[id] if ready else runs.GOODS[id]
		_text(Vector2(298, y + 33), "%s   ·   %d kg" % [goods, runs.MASS[id]], 15, AQUA)
		if not can_ship and id != active:
			_text(Vector2(116, y + 58), "New order tomorrow", 15, MUTED)
			_text(Vector2(570, y + 34), "Stocked", 17, AQUA, 196)
			_text(Vector2(570, y + 58), "Bandage ready" if runs.last_visit[id] < day else "Refills tomorrow", 14, MUTED, 196)
		else:
			var idle := active < 0 and not full
			var bonus: bool = pay.x > runs.FEES[id]
			_text(Vector2(116, y + 58), "Priority delivery   ·   Bonus included" if bonus else runs.DETAILS[id], 15, GOLD if bonus else MUTED)
			_text(Vector2(540, y + 33), "+%d cr" % pay.x, 17, GOLD, 99)
			_text(Vector2(540, y + 56), "+%d XP" % pay.y, 15, AQUA, 99)
			var job := "Cancel" if active == id else ("Resupply" if ready else "Load")
			_button(Rect2(651, y + 18, 116, 43), job, "dispatch", id, idle, not idle and active != id)
	_text(Vector2(40, 444), "One delivery and one free bandage per post per day.", 16, PAPER)
	_text(Vector2(40, 468), "Priority pay rotates daily. Press F at the post to deliver.", 15, MUTED)
	_button(Rect2(570, 422, 213, 44), "Recall empty cart", "dispatch", -1, false, active >= 0 or full)
	_hint = "Supply crates take the whole bed   ·   Rewards use the delivery date"
	if active >= 0:
		_hint = "En route to %s    ·    Follow the turquoise trail    ·    Z to push or park" % runs.NAMES[active]


func _survival() -> void:
	var supplies: Supplies = book.supplies
	var uses := ["[   Bandage", "]   First aid", "Arms", "Torso", "Tab   Slice Back"]
	for id in Supplies.ALL:
		var count: int = supplies.count[id]
		var limit: int = Supplies.LIMIT[id]
		var cost: int = Supplies.COST[id]
		var y: int = 157 + id * 64
		_stripe(y, 58, supplies.equipped(id))
		SupplyIcons.paint(self, id, Vector2(75, y + 29))
		_text(Vector2(116, y + 36), Supplies.NAMES[id], 19, PAPER)
		_text(Vector2(289, y + 25), Supplies.DESCRIPTION[id], 16, AQUA)
		_text(Vector2(289, y + 46), uses[id], 14, MUTED)
		if limit > 1:
			_text(Vector2(463, y + 35), "%d / %d" % [count, limit], 16, PAPER, 72)
		if count == limit:
			var label := "Full" if limit > 1 else ("Worn" if supplies.equipped(id) else "Owned")
			_text(Vector2(595, y + 35), label, 17, GOLD, 166)
		else:
			_text(Vector2(542, y + 35), "%d cr" % cost, 17, GOLD, 82)
			_button(Rect2(642, y + 9, 125, 40), "Buy" if not count else "Buy more", "supply", id, cost <= book.credits, cost > book.credits)
	_hint = "I then V    Supplies        ·        %d%% protection worn        ·        %d HP" % [
		supplies.protection(), session.world.player.health.points]


func _cart_offer(mid: float) -> void:
	var tier := book.cart_tier()
	var cost := book.cart_upgrade_cost()
	_text(Vector2(118, mid - 2), book.cart_name(), 20, PAPER)
	for i in Trade.CART_KG.size():
		draw_rect(Rect2(119 + i * 21, mid + 10, 17, 4), GOLD if i < tier else Color("315361"))
	_text(Vector2(310, mid - 3), "Tier %d / %d   ·   %d kg" % [tier, Trade.CART_KG.size(),
		Trade.CART_KG[tier - 1]], 16, AQUA)
	if cost:
		var next := "Next capacity"
		if tier + 1 >= Trade.SAFARI:
			next = "Trail truck" if tier + 1 == Trade.TRUCK else "Safari cart"
		_text(Vector2(310, mid + 18), "%s   ·   %d kg" % [next, Trade.CART_KG[tier]], 15, MUTED)
		_text(Vector2(536, mid + 6), "%d cr" % cost, 18, GOLD, 108)
		_button(Rect2(655, mid - 20, 112, 40), "Upgrade", "buy", Trade.REINFORCEMENT,
			cost <= book.credits, cost > book.credits)
	else:
		_text(Vector2(310, mid + 18), "Maximum capacity", 15, MUTED)
		_text(Vector2(565, mid + 6), "Fully upgraded", 16, AQUA, 212)


func _stock(list: Array) -> void:
	var tools := tab == TOOLS
	var pitch := 64 if tools else 106
	var count := 5 if tools else PER_SHELF
	for i in mini(count, list.size() - page * count):
		var id: int = list[i + page * count]
		var owned := book.owns(id)
		var y := 157 + i * pitch
		var mid := y + (pitch - 6) * .5
		_stripe(y, pitch - 6, book.equipped == id)
		_badge(id, Vector2(75, mid), .80 if tools else .98, book.is_shortwing(id))
		if id == Trade.REINFORCEMENT:
			_cart_offer(mid)
			continue
		_text(Vector2(118, mid + (6 if tools else -4)), book.item_name(id), 20, PAPER)
		if tools:
			_text(Vector2(310, mid + 6), Trade.DESCRIPTIONS[id], 16, MUTED)
		else:
			var stats := book.stats(id)
			var zoom := _zoom_label(id)
			_text(Vector2(118, mid + 20), zoom if zoom else Trade.MOTIF[Trade.GEAR.find(id)], 15, BRASS)
			var description: String = "Handgun style" if book.is_shortwing(id) else Trade.DESCRIPTIONS[id]
			_fit_label(Vector2(308, mid - 16), description, 211, 16, AQUA)
			_text(Vector2(308, mid + 7), "Range %d   ·   Power %s" % [stats[0], str(stats[2])], 15, MUTED)
			_text(Vector2(308, mid + 28), "Stability %d   ·   Wear %d" % [stats[1], stats[3]], 15, MUTED)
		if owned:
			if not tools:
				var top := mid - (41. if id == Trade.LONGVIEW else 20.)
				_button(Rect2(527, top, 118, 40), "Customize", "detail", id)
				_button(Rect2(655, top, 112, 40), "Stow" if book.equipped == id else "Equip", "equip", id)
				if id == Trade.LONGVIEW:
					var skin := "Restore Longview style" if book.shortwing else "Shortwing · Handgun style"
					_button(Rect2(527, mid + 6, 240, 35), skin, "shortwing", id)
			else:
				_text(Vector2(635, mid + 6), "Owned", 16, AQUA, 130)
		elif not tools and book.level() < Trade.required_level(id):
			var level := Trade.required_level(id)
			var remaining := Trade._threshold(level - 1) - book.xp
			_text(Vector2(536, mid - 6), "%d cr" % Trade.COST[id], 18, BRASS, 108)
			_button(Rect2(655, mid - 32, 112, 40), "Level %d" % level, "buy", id, false, true)
			_text(Vector2(536, mid + 31), "Locked    ·    %d XP to go" % remaining, 14, MUTED, 231)
		else:
			var cost: int = Trade.COST[id]
			_text(Vector2(536, mid + 6), "%d cr" % cost, 18, GOLD, 108)
			_button(Rect2(655, mid - 20, 112, 40), "Reclaim" if cost == 0 else "Buy", "buy", id, cost <= book.credits, cost > book.credits)
			if id == Trade.LONGVIEW:
				_fit_label(Vector2(527, mid + 39), "Includes Shortwing handgun style", 240., 14, AQUA)
	_hint = "Level %d   ·   %d of %d owned   ·   Scroll to browse" % [
		book.level(), Trade.GEAR.filter(book.owns).size(), Trade.GEAR.size()]
	if tools:
		var places := "Supply crate" if book.runs.current >= 0 else "%d / %d places" % [
			book.cart_count(), Trade.CART_SLOTS]
		var action := "Z to push or park"
		if book.cart_tier() == Trade.SAFARI:
			action = "Z to drive or park   ·   Agile on trails"
		elif book.cart_tier() == Trade.TRUCK:
			action = "Z to drive or park   ·   Fast, needs room"
		_hint = "%s   ·   %s   ·   %s   ·   %s" % [book.cart_name(), places, book.cart_load_label(), action]


func _workshop() -> void:
	var id := detail
	_stripe(156, 90)
	_badge(id, Vector2(88, 201), 1.1, book.is_shortwing(id))
	_text(Vector2(143, 196), book.item_name(id), 23, PAPER)
	var rank := "Rank %d / 3" % book.ranks[id]
	var zoom := _zoom_label(id)
	_fit_label(Vector2(143, 220), rank + "   ·   " + zoom if zoom else rank, 240., 16, AQUA)
	if book.ranks[id] < 3:
		var cost := book.upgrade_cost(id)
		_button(Rect2(397, 180, 227, 42), "Upgrade    ·    %d cr" % cost, "upgrade", id, cost <= book.credits, cost > book.credits)
	else:
		_text(Vector2(397, 207), "Fully upgraded", 18, GOLD, 227)
	_button(Rect2(640, 180, 127, 42), "Back", "detail")
	var stats := book.stats(id)
	for i in 4:
		var x := 40 + i * 191
		var tint := AQUA if i < 3 else Color("f9a675")
		_text(Vector2(x, 281), ["RANGE", "STABILITY", "POWER", "WEAR"][i], 14, MUTED)
		_text(Vector2(x + 93, 282), str(stats[i]), 18, tint, 70)
		draw_rect(Rect2(x, 296, 160, 5), INK)
		draw_rect(Rect2(x, 296, 160. * stats[i] / [85., 100., 150., 70.][i], 5), tint)
	for i in 3:
		var x := 34 + 255 * i
		var value: String = [Trade.MODE[book.modes[id]], Trade.AMMO[book.ammo[id]], _finish_name(book.finishes[id])][i]
		_text(Vector2(x, 347), ["PROFILE", "AMMO", "FINISH"][i], 14, BRASS, 242)
		_button(Rect2(x, 359, 242, 48), value + "    ›", ["mode", "ammo", "finish"][i])
	_finish_swatches(book.finishes[id])


func _finish_name(i: int) -> String:
	return "Signature" if not i and detail >= Trade.FIRST_UNLOCK else Trade.FINISH[i]


func _finish_motif(i: int) -> String:
	return Trade.MOTIF[Trade.GEAR.find(detail)] if not i and detail >= Trade.FIRST_UNLOCK else Trade.Finishes.MOTIFS[i]


func _finish_swatches(selected: int) -> void:
	var unlocked := book.finish_count()
	var preview := selected
	for i in Trade.FINISH.size():
		var current := i == selected
		var locked := i >= unlocked
		var rect := Rect2(34. + 95. * i, 418., 87., 67.)
		if rect.has_point(_pointer) or _cursor == _buttons.size():
			preview = i
		_button(rect, "", "apply_finish", i, current, locked)
		# Use the same three pigments on each inlaid sample as on the painted art.
		var dye := Trade.Finishes.signature(detail) if i == 0 else Trade.Finishes.colors(i)
		var p := rect.position
		draw_rect(Rect2(p + Vector2(7., 7.), Vector2(73., 15.)), INK)
		for j in 3:
			var a := p + Vector2(13. + 22. * j, 8.)
			draw_colored_polygon(PackedVector2Array([a, a + Vector2(22., 0.),
				a + Vector2(17., 13.), a + Vector2(-5., 13.)]), dye[j])
		_text(p + Vector2(0, 40), _finish_name(i), 14, INK if current else PAPER, rect.size.x)
		var caption := "Applied" if current else "Available"
		if locked:
			caption = "Level %d" % Trade.Finishes.LEVELS[i]
		_text(p + Vector2(0, 58), caption, 13, INK if current else (BRASS if locked else AQUA), rect.size.x)
	var status := "%d of %d finishes" % [unlocked, Trade.FINISH.size()]
	if preview >= unlocked:
		status = "Unlocks at level %d" % Trade.Finishes.LEVELS[preview]
	_hint = "Level %d   ·   %s   ·   %s   ·   %s" % [
		book.level(), status, _finish_name(preview), _finish_motif(preview)]


func _study(kind: int, part: int, center: Vector2) -> void:
	var art := preload("res://fauna/specimen_art.gd").new(kind, part)
	draw_circle(center, 22., Color("173944"), true, -1., true)
	draw_circle(center, 22., Color("7a7360"), false, 1., true)
	art.paint(self, center, 19.)


func _summary(row: Dictionary, y: float, max_width: float) -> void:
	var label: String = row.name
	var desc := "%s %s   ·   %s   ·   %s" % [row.rarity, row.variant, Trade.weight(row.grams), Trade.QUALITY[row.quality]]
	var x := 51.
	if row.get("part", -1) >= 0:
		_study(row.kind, row.part, Vector2(69, y + 31))
		label = Loot.label(row.kind, row.part)
		desc = "%s   ·   %s   ·   %s" % [row.name, row.variant, Trade.QUALITY[row.quality]]
		x += 53
		max_width -= 53
	_fit_label(Vector2(x, y + 25), label, max_width, 18)
	_fit_label(Vector2(x, y + 49), desc, max_width, 15, TINT[row.rarity])


func _freshness(row: Dictionary, x: float, y: float) -> void:
	var decay := Trade.Decay.progress(row)
	var tint := AQUA if decay == 0. else GOLD.lerp(Color("ff946c"), decay)
	_text(Vector2(x, y + 25), Trade.Decay.status(row), 15, tint, 109)
	_text(Vector2(x, y + 49), Trade.Decay.remaining(row) + " left", 14, MUTED, 109)


func _market(list: Array) -> void:
	_hint = "Value falls after 1 day. Animals expire after 5 days. Choose Keep to preserve a trophy."
	if list.is_empty():
		_empty("No restricted game" if tab == PRIVATE else "No game to sell", "Only species under the landing’s fictional embargo appear here." if tab == PRIVATE else "Bring your game here to sell it or preserve it for the cabin.")
		return
	_text(Vector2(51, 169), "ANIMAL   /   CONDITION", 13, MUTED)
	_text(Vector2(307, 169), "FRESHNESS", 13, MUTED, 109)
	_text(Vector2(519, 169), "OFFER  ·  CR", 13, MUTED, 121)
	_text(Vector2(651, 169), "COST  ·  CR", 13, MUTED, 119)
	for i in mini(4, list.size() - 4 * page):
		var idx: int = list[page * 4 + i]
		var row: Dictionary = book.records[idx]
		var y := 182 + 74 * i
		_stripe(y, 66)
		_summary(row, y, 251)
		_freshness(row, 307, y)
		_button(Rect2(425, y + 13, 85, 40), "Parts", "detail", idx)
		if row.taken.is_empty():
			_button(Rect2(520, y + 13, 121, 40), "Sell  +%d" % Trade.price(row, _day), "sell", idx, true)
			_button(Rect2(651, y + 13, 119, 40), "Keep  −%d" % Trade.keep_cost(row), "keep", idx)
		else:
			var left: int = Loot.types(row.kind).size() - row.taken.size()
			_text(Vector2(525, y + 39), "%d parts remaining" % left, 17, AQUA, 240)


func _parts(row: Dictionary) -> void:
	_stripe(154, 66)
	_summary(row, 154, 433)
	_freshness(row, 511, 154)
	_button(Rect2(645, 166, 123, 42), "Back", "detail")
	_fit_label(Vector2(51, 241), Loot.note(row.kind), 720., 15, BRASS)
	var parts := Loot.types(row.kind)
	for i in parts.size():
		var part := parts[i]
		var tool := Trade.tool(part)
		var y := 250 + 56 * i
		_stripe(y, 53)
		_study(row.kind, part, Vector2(69, y + 26))
		_fit_label(Vector2(104, y + 23), Loot.label(row.kind, part), 230, 17)
		var signature := part == Loot.signature(row.kind)
		var category: String = Loot.NAMES[part]
		_text(Vector2(104, y + 43), category + ("    ·    Signature" if signature else ""), 14, GOLD if signature else MUTED)
		_fit_label(Vector2(347, y + 33), Trade.NAMES[tool] if tool else "No tool needed", 148, 16, AQUA if tool and book.owns(tool) else MUTED)
		if part in row.taken:
			_text(Vector2(516, y + 33), "Collected", 17, MUTED, 248)
		elif book.available(row, part):
			_button(Rect2(513, y + 8, 126, 39), "Sell  +%d" % Trade.price(row, _day, part), "part_sell", part, true)
			_button(Rect2(650, y + 8, 119, 39), "Keep  −%d" % Trade.keep_cost(row, part), "part_keep", part)
		else:
			_text(Vector2(508, y + 33), "%d cr   ·   Tool required" % Trade.price(row, _day, part), 16, BRASS, 260)
	var total := 0
	for part in parts:
		if part not in row.taken:
			total += Trade.price(row, _day, part)
	if row.taken.is_empty():
		_hint = "Whole   %d cr     ·     All parts   %d cr     ·     Taking a part closes the whole offer." % [Trade.price(row, _day), total]
	else:
		_hint = "Remaining parts   %d cr     ·     Each part can be sold or preserved once." % total


func _room(list: Array) -> void:
	var furniture := tab == FURNITURE
	var slots: Array = book.furniture if furniture else book.mounts
	if detail >= 0:
		_expansion()
		return
	var pitch := floori(606. / slots.size())
	for i in slots.size():
		var label: String = Lodge.SPOT_NAMES[i] if furniture else ("Shelf %d" if slots.size() == 6 else "%d") % (i + 1)
		var box := Rect2(34 + i * pitch, 154, pitch - (4 if pitch < 40 else 7), 37)
		_button(box, label, "spot", i, spot == i)
		if not furniture and slots[i] >= 0:
			draw_circle(box.get_center() + Vector2(0, 13), 2.2, INK if spot == i else AQUA)
	var empty := 0 if furniture else -1
	_button(Rect2(644, 154, 142, 37), "Clear spot", "place" if slots[spot] != empty else "", empty, false, slots[spot] == empty)
	if list.is_empty():
		_empty("Your trophy shelf is empty", "Choose Keep at the landing desk to preserve a specimen or part.")
	for i in mini(4, list.size() - page * 4):
		var id: int = list[i + page * 4]
		var y := 207 + i * 67
		var here: bool = slots[spot] == id
		_stripe(y, 61, here)
		var action := "Place"
		if furniture:
			_text(Vector2(52, y + 37), Lodge.FURNITURE_NAMES[id - 1], 20, PAPER)
			if not book.unlocked[id]:
				action = "Buy & place"
			_text(Vector2(355, y + 37), "Owned" if book.unlocked[id] else "%d cr" % Trade.FURNITURE_COST[id], 17, GOLD)
		else:
			_summary(book.trophies[id], y, 428)
			if id in slots:
				action = "Move"
				_text(Vector2(505, y + 37), "Shelf %d" % (slots.find(id) + 1), 16, AQUA)
		_button(Rect2(614, y + 11, 154, 39), "Placed" if here else action, "" if here else "place", id, false, here)
	_hint = "Select a spot, then a design. Buy once and reuse." if furniture else "Select a shelf, then a trophy. Replaced trophies go into storage."


func _expansion() -> void:
	var next := book.house + 1
	var cost := book.expansion_cost()
	var enough := book.credits >= cost
	_stripe(157, 306)
	_text(Vector2(60, 202), Trade.HOUSE_NAMES[next - 1], 26, GOLD)
	_text(Vector2(60, 244), "%d shelves   →   %d shelves" % [book.mounts.size(), next * Trade.SHELVES], 20, PAPER)
	_text(Vector2(60, 281), "Add a new row of six displays.", 17, MUTED)
	_text(Vector2(60, 308), "Keep your furniture and collection.", 17, MUTED)
	_text(Vector2(60, 352), "Balance after upgrade    %d cr" % (book.credits - cost) if enough else "%d cr still needed" % (cost - book.credits), 16, AQUA if enough else BRASS)
	_button(Rect2(60, 387, 108, 45), "Back", "detail")
	_button(Rect2(180, 387, 226, 45), "Upgrade   −%d cr" % cost, "expand" if enough else "", book.house, enough, not enough)
	var origin := Vector2(444, 363 - (next - 1) * 64)
	var ridge := origin + Vector2(150, -63)
	for side in [-1., 1.]:
		var edge := origin + Vector2(150 + side * 164, 0)
		draw_line(ridge, edge, BRASS, 5., true)
		draw_line(ridge + Vector2.DOWN * 10, edge + Vector2.DOWN * 10, BRASS, 1., true)
	for i in next:
		var y := origin.y + i * 64
		var tint := AQUA if i == next - 1 else BRASS
		for j in Trade.SHELVES:
			var pos := Vector2(origin.x + 50 * j, y + 16)
			_panel(Rect2(pos, Vector2(46, 49)), Color("153f4a"), tint, 4.)
			_text(pos + Vector2(1, 31), "%d" % (i * 6 + j + 1), 16, tint, 44.)
		draw_line(Vector2(origin.x - 5, y + 67), Vector2(origin.x + 301, y + 67), tint, 3.)
	_hint = "Cabin upgrades are permanent for this walk."


func _empty(label: String, sub: String) -> void:
	_badge(5, Vector2(410, 268), 1.35)
	_text(Vector2(0, 350), label, 26, PAPER, FRAME.x)
	_text(Vector2(0, 394), sub, 17, MUTED, FRAME.x)


func _pill(at: Vector2, label: String, color: Color, px := 17) -> void:
	var width := ThemeDB.fallback_font.get_string_size(label, 0, -1., px).x + 38.
	var rect := Rect2(at.x - width * .5, at.y - 21, width, 42)
	_panel(rect, Color("051a29ef"), Color("bca676"), 8)
	_text(rect.position + Vector2(0, 27), label, px, color, width)


func _health_bar(at: Vector2, w: float, hp) -> void:
	var color := AQUA if hp.points > 50 else (Color("fdb668") if hp.points > 25 else Color("ff7a65"))
	# Inlaid heart, a continuous fill and four notches, readable without colour.
	var heart := PackedVector2Array()
	for v in [Vector2(0, -4), Vector2(4, -7), Vector2(8, -5), Vector2(8, 0),
			Vector2(0, 8), Vector2(-8, 0), Vector2(-8, -5), Vector2(-4, -7)]:
		heart.append(at + Vector2(23, 21) + v)
	draw_colored_polygon(heart, Color("ff8879"))
	var bar := Rect2(at + Vector2(42, 16), Vector2(w - 114., 10.))
	_panel(bar.grow(2), Color("05121b"), Color("436066"), 3.)
	draw_rect(bar, Color("28414c"))
	var lost: float = hp.impact() * float(hp.last_hit)
	if lost > 0.:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * (hp.points + lost) * .01, 10)), PAPER)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp.points * .01, 10)), color)
	for i in range(1, 5):
		var tick := bar.position + Vector2(roundf(bar.size.x * i * .2), 0)
		draw_line(tick, tick + Vector2(0, 4), Color("061828c0"), 2.)
	_text(at + Vector2(w - 66, 26), "%d HP" % hp.points, 14, PAPER, 60.)


func _stamina_bar(at: Vector2, w: float, player) -> void:
	var stunned: bool = player.health.stun > 0.
	var fraction: float = player.health.stun / player.health.STUN if stunned else player.stamina
	var tint := Color("ff9177") if stunned or player.exhausted else GOLD
	var bolt := at + Vector2(23, 43)
	draw_colored_polygon([bolt + Vector2(0,-8), bolt + Vector2(6,-8),
		bolt + Vector2(1,-1), bolt + Vector2(6,-1), bolt + Vector2(-4,9),
		bolt + Vector2(-1,2), bolt + Vector2(-6,2)], tint)
	var action := "Stunned" if stunned else ("Rest" if player.exhausted else "Sprint")
	_text(at + Vector2(36,48), action, 14, tint)
	var start := 107. if stunned else 95.
	var bar := Rect2(at + Vector2(start,39), Vector2(w - start - 72.,8))
	_panel(bar.grow(2), Color("05121b"), Color("695641"), 3.)
	draw_rect(bar, Color("353f42"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction,8)), tint)
	if player.exhausted and not stunned:
		var mark := bar.position + Vector2(roundf(bar.size.x * player.RESUME_STAMINA),0)
		draw_line(mark - Vector2(0,2), mark + Vector2(0,10), PAPER, 2.)
	else:
		for i in range(1,5):
			var tick := bar.position + Vector2(roundf(bar.size.x * i * .2), 0)
			draw_line(tick, tick + Vector2(0,4), Color("061828c0"), 2.)
	var value := "%.1f s" % (ceili(player.health.stun * 10.) / 10.) if stunned else "%d%%" % ceili(fraction * 100.)
	_text(at + Vector2(w - 66,48), value, 14, tint, 60.)


func _supply_status(base: Vector2, w: float) -> void:
	var belt: Supplies = book.supplies
	if belt.count.count(0) == belt.count.size():
		return
	var p := base - Vector2(0, 34)
	_panel(Rect2(p, Vector2(w, 31)), Color("061c2deb"), Color("476b70"), 5)
	var gear := "I  ·  V"
	if belt.count[Supplies.BRIAR]:
		gear = "Slice Back"
		if belt.guarding:
			gear = "Guarding"
		elif belt.cooldown > 0.:
			gear = "%.1f s" % belt.cooldown
	_text(p + Vector2(4, 21), "Wrap %d   Kit %d" % [belt.count[Supplies.BANDAGE], belt.count[Supplies.AID]], 14, PAPER, 101)
	_text(p + Vector2(105, 21), "%d%% armor" % belt.protection(), 14, AQUA, 83)
	_text(p + Vector2(187, 21), gear, 14, GOLD, w - 190.)


func _hit_fade(hp) -> void:
	if hp.rescued and hp.remaining > 2.75:
		draw_rect(Rect2(Vector2.ZERO, size), Color("05111e", smoothstep(2.75, 4., hp.remaining)))
		return
	var impact: float = hp.impact()
	if impact <= 0.:
		return
	var edge := Color("a42521", .45 * impact)
	var clear := Color(edge, 0.)
	var corners := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		draw_polygon([a, b, b.lerp(size * .5, .45), a.lerp(size * .5, .45)], [edge, edge, clear, clear])


func _wildlife_bar(center: Vector2, health: float) -> void:
	var width := minf(size.x * .42, 211.)
	var bar := Rect2(center + Vector2(-width * .5, 114), Vector2(width, 6))
	draw_rect(bar.grow(2.), Color("041726e6"))
	draw_rect(bar, Color("4d4244"))
	bar.size.x *= health
	draw_rect(bar, Color("ffa078").lerp(AQUA, smoothstep(.14, .66, health)))


func _zoom_strip(options: Array, current: int) -> void:
	# Keep the whole selector in the free corner opposite the status panel.
	var width := 232.
	var base := Vector2(size.x - width - 24., size.y - 100.)
	_panel(Rect2(base, Vector2(width, 82)), Color("051a29ef"), Color("897c58"), 8)
	_text(base + Vector2(15, 25), "ZOOM", 15, BRASS)
	_text(base + Vector2(106, 25), "Scroll  or  ↑ / ↓", 14, AQUA, 112)
	var pitch := (width - 20.) / options.size()
	for i in options.size():
		var active: bool = options[i] == current
		var rect := Rect2(base + Vector2(13. + i*pitch, 36.), Vector2(pitch - 6., 34.))
		_panel(rect, GOLD if active else INK, GOLD if active else Color("49717a"), 5.)
		_text(rect.position + Vector2(0, 23), "%d×" % options[i], 17, INK if active else MUTED, rect.size.x)


func _hud() -> void:
	var center := size * .5
	var hp = session.world.player.health
	_hit_fade(hp)
	if session.pull.active:
		session.pull.paint(self)
		Struggle.paint(self, session.pull, hp)
		return
	if session.camera.raised:
		if hp.remaining > 0.:
			_pill(Vector2(center.x, 115), hp.message, Color("ffb085"))
		return
	var e = session.encounter
	if not session._using_supply and book.equipped:
		Focus.paint(self, center, book.equipped, e.zoom, e.charge, e.cooldown / e.DELAY,
			e.focus if (_target or _ranger) and _in_ring else -1.)
	elif not session._using_supply and not session.haul.busy():
		draw_circle(center, 2.4, INK)
		draw_circle(center, 1.5, PAPER)
	if hp.remaining > 0.:
		_pill(Vector2(center.x, 54), hp.message, AQUA if hp.rescued else Color("ffb085"))
	elif _duration > 0.:
		_pill(Vector2(center.x, 54), _note, GOLD)
	if _gain_time > 0.:
		_pill(Vector2(center.x, 104 if _duration > 0. or hp.remaining > 0. else 54), _gain, AQUA)
	if e.zone_time > 0. and e.last_zone >= 0:
		var color: int = e.last_zone
		var label := "%s   ·   ×%.2f damage" % [e.zone_title, Zones.FACTORS[color]]
		if Zones.rate_factor(color) > 1.:
			label += "   ·   ×%.0f over time" % Zones.rate_factor(color)
		_pill(Vector2(center.x, size.y - 70), label, Zones.COLORS[color], 18)
	if _pickup:
		var ink := Caps.ink(_cap_kind) if _cap_kind >= 0 else PAPER
		_pill(Vector2(center.x, size.y - 134), _pickup, ink, 15 if _cap_kind >= 0 else 17)
	var base := Vector2(24, size.y - 126)
	var line := "Lv %d   ·   %s   ·   %s / %d kg" % [
		book.level(), book.item_name(book.equipped), Trade.weight(book.mass()), int(book.limit()/1000.)]
	var w := maxf(284., ThemeDB.fallback_font.get_string_size(line, 0, -1., 16).x + 30.)
	_panel(Rect2(base, Vector2(w, 108)), Color("051a29df"), Color("897c58"), 8)
	_health_bar(base, w, hp)
	_stamina_bar(base, w, session.world.player)
	_supply_status(base, w)
	_text(base + Vector2(0, 72), line, 16, PAPER, w)
	var due := book.atlas.claimed < book.level()
	var footer := "M Map   O Log   / Help   I Pack   F1 " + ("Rewards" if due else "Atlas")
	_text(base + Vector2(0, 94), footer, 14, GOLD if due else AQUA, w)
	if book.atlas.active >= 0 and book.runs.current < 0 and not e.aiming:
		_trail()
	var river_label: String = session.river.prompt(session)
	if _ranger:
		var state = session.park.patrols.condition(_ranger.group, _ranger.member)
		var number: int = _ranger.group * session.park.patrols.CREW + _ranger.member + 1
		var label := "Ranger %d   ·   %s" % [number, Trade.health_label(state.hp, state.MAX_HP)]
		if state.left > 0.:
			label += "   ·   Bleeding"
		elif state.hp > 0. and state.hp < state.MAX_HP and not (state.counter_only and _ranger.pursuing):
			label += "   ·   Recovering"
		_pill(center + Vector2(0, 92), label, AQUA)
		_wildlife_bar(center, state.hp / state.MAX_HP)
	elif river_label:
		_pill(center + Vector2(0, 92), river_label, AQUA)
		_wildlife_bar(center, session.river.fraction())
	elif _target:
		var page: Dictionary = book.sightings.get(_target.kind, {})
		var state := "Recording…" if not page else ("Hunted × %d" % page.count if page.count else "Seen")
		var label := "%s    ·    %s %s    ·    %s    ·    %s" % [
			_target.name, _target.rarity, _target.variant, Trade.weight(_target.grams), state]
		if session._on_foot():
			var trail: Dictionary = e.track_for(_target.id)
			var fraction: float = trail.get("health", 1. - trail.get("progress", 0.))
			var maximum := Trade.max_health(_target.grams, _target.kind)
			label += "    ·    " + Trade.health_label(fraction * maximum, maximum)
			_pill(center + Vector2(0, 92), label, TINT[_target.rarity])
			_wildlife_bar(center, fraction)
		else:
			_pill(center + Vector2(0, 106), label, TINT[_target.rarity])
		if book.owns(Trade.GUIDE) and book.instruments:
			var estimate := _target.duplicate()
			estimate.quality = 2
			var market := "Black market" if Trade.restricted(estimate) else "Market"
			_pill(center - Vector2(0, 85), "%s   ·   Pristine   %d cr" % [market, Trade.price(estimate, _day)], GOLD, 15)
	if e.aiming or e.charge >= 0.:
		line = ""
		if e.aiming:
			var focus_name := "Deep focus" if e.deep_focus else "Steady"
			line = ("" if e.steady else "Shift   ") + focus_name + "  %.1f s" % e.breath
			var options := Trade.zoom_options(book.equipped)
			if options.size() > 1:
				_zoom_strip(options, e.zoom_power())
		if e.charge >= 0.:
			line += ("     ·     " if line else "") + "Draw   %d%%" % roundi(e.charge * 100.)
		_pill(center + Vector2(0, 162), line, AQUA, 16)


func _draw() -> void:
	if not visible or not session or session._modal or session.world.inventory.visible:
		return
	if not trading:
		_hud()
		return
	_buttons.clear()
	draw_rect(Rect2(Vector2.ZERO, size), Color("03122583"))
	draw_set_transform(_origin, 0., Vector2.ONE * _zoom)
	var rect := Rect2(Vector2.ZERO, FRAME)
	_panel(rect.grow(7), Color("03101dbd"), Color.TRANSPARENT, 21)
	_panel(rect, Color("0b2636"), BRASS, 17, 1.4)
	_panel(Rect2(2, 2, 816, 74), Color("103641"), Color.TRANSPARENT, 16)
	_text(Vector2(34, 52), "Trophy cabin" if decorating else "Trading desk", 32, PAPER)
	_text(Vector2(282, 51), "ITURI    /    LANDING", 14, BRASS)
	_text(Vector2(555, 50), "%d credits" % book.credits, 20, GOLD, 178)
	_button(Rect2(745, 19, 46, 46), "×", "close")
	var tab_x := 34
	for i in (2 if decorating else SHOP.size()):
		var id: int = i + TROPHIES if decorating else SHOP[i]
		var pitch: int = 152 if decorating else SHOP_WIDTHS[i]
		_button(Rect2(tab_x, 92, pitch - 6, 45), TABS[id], "tab", id, id == tab)
		tab_x += pitch
	var info := "%d trophies" % book.trophies.size() if decorating else "At camp   %d" % book.records.size()
	if decorating:
		var cost := book.expansion_cost()
		if cost:
			_button(Rect2(350, 92, 238, 45), "Expand cabin   ·   %d cr" % cost, "detail", book.house, detail != -1)
		else:
			_text(Vector2(350, 121), "Grand gallery   ·   18 shelves", 16, GOLD, 238)
		_text(Vector2(606, 121), info, 16, MUTED, 182)
	else:
		_text(Vector2(446, 50), info, 15, MUTED, 130)
	var list := _entries()
	if tab == WEAPONS and detail != -1:
		_workshop()
	elif tab == TRADING:
		bulletin.draw(self)
	elif tab == RUNS:
		_runs()
	elif tab == SURVIVAL:
		_survival()
	elif tab == KIT:
		_field_kit(list)
	elif tab in [WEAPONS, TOOLS]:
		_stock(list)
	elif tab in [TROPHIES, FURNITURE]:
		_room(list)
	elif detail != -1:
		_parts(book.records[detail])
	else:
		_market(list)
	var per_page := float(PER_SHELF) if tab == WEAPONS else 4.
	var pages := ceili(list.size() / per_page) if tab in [MARKET, PRIVATE, TROPHIES, WEAPONS, KIT] and detail == -1 else 1
	var available := 747.
	if pages > 1 and tab == WEAPONS:
		# The whole catalogue is one click away, including later level unlocks.
		available -= pages * 45.
		for i in pages:
			_button(Rect2(792 - (pages - i)*45, 486, 39, 38), str(i + 1), "page", i, page == i)
	elif pages > 1:
		available = 556.
		_button(Rect2(608, 486, 46, 38), "‹", "page" if page > 0 else "", page - 1, false, page == 0)
		_button(Rect2(740, 486, 46, 38), "›", "page" if page + 1 < pages else "", page + 1, false, page + 1 == pages)
		_text(Vector2(654, 511), "%d / %d" % [page + 1, pages], 16, PAPER, 86)
	_fit_label(Vector2(36, 511), _note if _duration > 0. else _hint, available, 16, AQUA)


func _trail() -> void:
	var world = session.world
	var m = world.minimap
	if not m.visible:
		return
	var trail := book.atlas
	var id := trail.active
	var stop := trail.current()
	var actor = world.player
	var here := Vector2(actor.position.x, actor.position.z)
	var dest: Vector2 = stop[1]
	var diff := dest - here
	var metres := diff.length()
	var tint := Color("ffa87f")
	if metres < 48. and metres > stop[3]:
		var camera: Camera3D = actor.camera
		var point: Vector3 = world.surface_point(Vector3(dest.x, 0., dest.y))
		point.y = maxf(point.y, .1) + 1.55
		if not camera.is_position_behind(point):
			var p := camera.unproject_position(point)
			if Rect2(Vector2(24, 100), size - Vector2(48, 240)).has_point(p):
				draw_circle(p, 11., Color("0a172bd1"), true, -1., true)
				draw_arc(p, 11., 0., TAU, 32, tint, 1.5, true)
				draw_colored_polygon([p + Vector2(-7,4), p + Vector2(0,-7), p + Vector2(7,4)], tint)
				draw_circle(p + Vector2(0, 1), 2., INK)
				draw_line(p + Vector2(0,12), p + Vector2(0,22), tint, 1.5, true)
	draw_set_transform(m.position + m.scale * Vector2(0,244), 0., m.scale)
	_panel(Rect2(-12,0,202,86), Color("06192be6"), tint, 8.)
	_text(Vector2(-7,21), "%s    %d/%d" % [trail.ROUTES[id], trail.step[id]+1, trail.STOPS[id].size()], 14, tint, 192)
	_text(Vector2(-7,43), stop[0], 16, PAPER, 192)
	var action: int = stop[2]
	if session.haul.busy() or actor.flying:
		_text(Vector2(-7,65), "Continue on foot", 14, GOLD, 192)
	elif metres > stop[3]:
		var f := Vector2.UP.rotated(atan2(diff.x, -diff.y) + actor.rotation.y)
		var b := f.orthogonal()
		var a := Vector2(48,61)
		draw_colored_polygon([a + f*9., a - f*6. + b*5., a - f*3., a - f*6. - b*5.], AQUA)
		_text(Vector2(68,66), "%d m" % ceili(metres), 15, AQUA)
	else:
		_text(Vector2(-7,65), trail.ACTION[action], 14, AQUA, 192)
	var progress: float = (trail.step[id] + trail.dwell / trail.DWELL[action]) / trail.STOPS[id].size()
	draw_rect(Rect2(4,74,170,4), Color("31515b"))
	draw_rect(Rect2(4,74,170*progress,4), AQUA)
	draw_set_transform(Vector2.ZERO, 0., Vector2.ONE)

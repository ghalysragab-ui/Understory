extends RefCounted
## The board is a page of the physical trading desk. Only a selected
## request uses a portrait viewport, and it draws a single frame per choice.
const Trade := preload("res://trade.gd")
const Offers := Trade.Collectors
const Value := Trade.Value
const Loot := Trade.Loot
const Portrait := preload("res://ui/portrait.gd")
const RiverPortrait := preload("res://ui/river_portrait.gd")
const Palette := preload("res://ui/field_panel.gd")
const GOLD := Palette.GOLD
const AQUA := Palette.AQUA
const MUTED := Palette.MUTED
const PAPER := Palette.PAPER
const BRASS := Palette.BRASS
const INK := Palette.INK
const SEALS := [Color("67383f"), Color("534274"), Color("26665b"), Color("8b5436")]

var window := -1
var _minutes := -1
var _choice := 0
var _eligible := []
var _portrait: Portrait
var _shown := ""


func clear() -> void:
	if _portrait:
		_portrait.free()
		_portrait = null
	_eligible.clear()
	_choice = 0
	_shown = ""


func update(ui) -> void:
	var days: float = ui.session.world.clock.elapsed_days
	var current := Offers.period(days)
	if window != current:
		var expired: bool = ui.detail >= 0
		clear()
		ui.detail = -1
		ui._buttons.clear()
		ui._cursor = -1
		window = current
		if expired:
			ui.notice("Request expired   ·   Your trophy is still yours")
	var minutes := ceili(((window + 1) * Offers.DAYS - days) * 1440.)
	if _minutes != minutes:
		_minutes = minutes
		ui.queue_redraw()


func _matches(book: Trade, offer: Dictionary) -> Array:
	var found := []
	for i in book.trophies.size():
		if Offers.matches(offer, book.trophies[i]):
			found.append(i)
	return found


func choose(ui, index: int, step := 0) -> void:
	var book: Trade = ui.book
	var days: float = ui.session.world.clock.elapsed_days
	if window != Offers.period(days) or index < 0 or index >= Offers.COUNT or book.collectors.filled(index, days):
		return
	var offer: Dictionary = book.collectors.offers(days)[index]
	if not step:
		clear()
		ui.detail = index
		_eligible = _matches(book, offer)
	elif not _eligible.is_empty():
		_choice = posmod(_choice + step, _eligible.size())
	var specimen := {"id": Value.IDS[offer.kind] + "/42", "young": false}
	if _eligible:
		specimen = book.trophies[_eligible[_choice]]
		_shown = specimen.id
	if offer.part != -1:
		return
	var river: bool = offer.kind >= Value.River.BASE
	if not _portrait:
		_portrait = RiverPortrait.new() if river else Portrait.new()
		ui.add_child(_portrait)
	_portrait.show_record(offer.kind - Value.River.BASE if river else offer.kind, specimen)


func submit(ui, index: int) -> void:
	if _eligible.is_empty() or index != _eligible[_choice] or index >= ui.book.trophies.size():
		return
	if ui.book.trophies[index].id != _shown:
		return
	var payout: int = ui.session.sell_trophy(ui.detail, index, window)
	clear()
	ui.detail = -1
	ui.notice("Trophy traded   ·   +%d credits" % payout if payout else "Request closed   ·   Trophy retained")


func _seal(ui, center: Vector2, offer: Dictionary) -> void:
	var name: String = offer.buyer
	var color: Color = SEALS[Offers.PATRONS.find(name) % SEALS.size()]
	ui.draw_circle(center, 23., color.darkened(.35), true, -1, true)
	ui.draw_circle(center, 20., color, true, -1, true)
	ui.draw_arc(center, 18., 0., TAU, 32, BRASS, 1., true)
	var initials := name.left(1) + name.get_slice(" ", 1).left(1)
	ui._text(center + Vector2(-21, 5), initials, 14, GOLD, 42.)


func draw(ui) -> void:
	var book: Trade = ui.book
	var days: float = ui.session.world.clock.elapsed_days
	var offers := book.collectors.offers(days)
	var left := "%dh %02dm" % [_minutes / 60, _minutes % 60]
	if ui.detail >= 0:
		_detail(ui, offers[ui.detail], left)
		return
	ui._text(Vector2(38, 168), "COLLECTOR REQUESTS", 15, BRASS)
	ui._text(Vector2(507, 168), "New requests in " + left, 15, AQUA, 270)
	ui.draw_rect(Rect2(37, 179, 746, 2), Color("244550"))
	ui.draw_rect(Rect2(37, 179, 746 * (1. - fposmod(days, Offers.DAYS) / Offers.DAYS), 2), GOLD)
	for i in offers.size():
		var offer := offers[i]
		var y := 191 + i * 72
		var filled := book.collectors.filled(i, days)
		var count := _matches(book, offer).size() if not filled else 0
		ui._stripe(y, 65, count > 0)
		_seal(ui, Vector2(73, y + 32), offer)
		ui._text(Vector2(112, y + 26), offer.buyer, 16, PAPER)
		var private_sale := Offers.restricted(offer.kind)
		ui._text(Vector2(112, y + 48), "Black market" if private_sale else "Market", 13, BRASS if private_sale else MUTED)
		ui._fit_label(Vector2(263, y + 26), Value.NAMES[offer.kind], 243, 17)
		var label := "Whole trophy" if offer.part < 0 else Loot.label(offer.kind, offer.part)
		ui._fit_label(Vector2(263, y + 48), label, 243, 15, MUTED)
		ui._text(Vector2(514, y + 29), "%.1f×" % (offer.percent / 100.), 20, GOLD, 78.)
		ui._text(Vector2(514, y + 49), "base offer", 13, MUTED, 78.)
		var action := "Filled" if filled else ("%d ready" % count if count else "View")
		ui._button(Rect2(611, y + 13, 155, 39), action, "" if filled else "request", i, count > 0, filled)
	ui._hint = "Choose Keep at the market. Each buyer accepts one preserved trophy every two forest days."


func _detail(ui, offer: Dictionary, left: String) -> void:
	var book: Trade = ui.book
	var kind: int = offer.kind
	var piece: int = offer.part
	var label := "Whole trophy" if piece == -1 else Loot.label(kind, piece)
	_seal(ui, Vector2(68, 186), offer)
	ui._text(Vector2(104, 182), offer.buyer, 19, GOLD)
	ui._text(Vector2(104, 204), "Closes in " + left, 15, MUTED)
	ui._button(Rect2(641, 162, 143, 42), "Back", "detail")
	ui._panel(Rect2(34, 227, 353, 238), INK, Color("44666a"))
	ui._fit_label(Vector2(52, 256), Value.NAMES[kind], 309, 20)
	if _portrait:
		ui.draw_texture_rect(_portrait.get_texture(), Rect2(43, 269, 335, 142), false)
	elif piece >= 0:
		LootArt.new(kind, piece).paint(ui, Vector2(209, 340), 67.)
	ui._text(Vector2(34, 444), label, 16, GOLD, 353.)
	ui._text(Vector2(415, 254), "%.1f× base offer   +   preservation fee" % (offer.percent / 100.), 17, BRASS)
	if not _eligible:
		ui._text(Vector2(415, 307), "No matching trophy yet", 21, PAPER)
		var buyer := "Black market" if Offers.restricted(kind) else "Market"
		ui._text(Vector2(415, 346), "At the desk, open " + buyer + ".", 16, MUTED)
		ui._text(Vector2(415, 374), "Choose Keep on the whole specimen." if piece < 0 else "Choose Parts, then Keep the named piece.", 16, MUTED)
		ui._text(Vector2(415, 419), "Any variant or condition qualifies.", 16, AQUA)
		ui._hint = "Only preserved trophies qualify. Check back before this request expires."
		return
	var index: int = _eligible[_choice]
	var item: Dictionary = book.trophies[index]
	var shelf := book.mounts.find(index)
	ui._text(Vector2(415, 298), item.rarity + "   ·   " + item.variant, 19, ui.TINT[item.rarity])
	ui._text(Vector2(415, 327), Trade.weight(item.grams) + "    ·    " + Trade.QUALITY[item.quality], 16, MUTED)
	var location := "On shelf %d" % (shelf + 1) if shelf >= 0 else "In storage"
	ui._text(Vector2(415, 376), location, 16, PAPER)
	if _eligible.size() > 1:
		ui._button(Rect2(605, 350, 41, 37), "‹", "choice", -1)
		ui._text(Vector2(646, 375), "%d / %d" % [_choice + 1, _eligible.size()], 15, AQUA, 90.)
		ui._button(Rect2(736, 350, 41, 37), "›", "choice", 1)
	ui._button(Rect2(414, 409, 364, 52), "Sell trophy    +%d cr" % Trade.collector_quote(item, offer), "submit", index, true)
	ui._hint = "Selling removes this trophy from shelf %d and completes the request." % (shelf + 1) if shelf >= 0 else "Selling removes this trophy from storage and completes the request."


const LootArt := preload("res://fauna/specimen_art.gd")

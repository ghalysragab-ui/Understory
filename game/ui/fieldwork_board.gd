extends "res://ui/field_panel.gd"
## Browse the original roll, the specialist folio and repeatable light studies.
signal dismissed
signal camera_requested
signal changed
const Album := preload("res://fieldwork.gd")
const Art := preload("res://ui/field_card.gd")
const FONT := preload("res://ui/Cinzel.ttf")
enum { DISMISS = Album.END, TOGGLE, RAISE, DOWNLOAD, TABS }
const PAGES := ["Walk", "Folio", "Light sets"]
const START := [Album.HALL, Album.RIDGE, Album.DAWN, Album.END]
const PAGE := Vector2(964, 624)
const CLOSE := Rect2(899, 19, 42, 42)
const TRACK := Rect2(432, 546, 220, 48)
const CAMERA := Rect2(664, 546, 248, 48)
const RULE := Color("3a646a")
const SEA := Color("123743")
var album: Album
var clock
var current := 0
var _tab := 0
var _origin := Vector2.ZERO
var _zoom := 1.
var _photo: ImageTexture
var _hover := -1
var _day := -1
var _status := ""


func _ready() -> void:
	hide()
	set_process_input(false)
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 100
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)


func _fit() -> void:
	var density := maxf(.1, get_viewport().get_screen_transform().get_scale().x)
	_zoom = maxf(.01, minf(clampf(1. / density, 1., 2.),
		minf((size.x - 32.) / PAGE.x, (size.y - 32.) / PAGE.y)))
	_origin = ((size - PAGE * _zoom) * .5).round()
	queue_redraw()


func open(book: Album, forest_clock, focus := -1) -> void:
	album = book
	clock = forest_clock
	_day = clock.day
	_hover = -1
	mouse_default_cursor_shape = CURSOR_ARROW
	show()
	set_process_input(true)
	set_process(true)
	_fit()
	select(focus if focus >= 0 else maxi(0, album.pinned))


func _process(_dt: float) -> void:
	if _day != clock.day:
		_day = clock.day
		select(current)


func select(id: int) -> void:
	current = posmod(id, Album.END)
	_tab = 2 if current >= Album.DAWN else (1 if current >= Album.RIDGE else 0)
	_photo = null if current == Album.ROUTE and album.available(current, _day) else album.texture(current)
	_status = ""
	queue_redraw()


func _dismiss() -> void:
	hide()
	set_process_input(false)
	set_process(false)
	_photo = null
	dismissed.emit()


func _tab_box(i: int) -> Rect2:
	return Rect2(30 + i * 118, 94, 112, 36)


func _row(i: int) -> Rect2:
	return Rect2(30, 142 + 50 * (i - START[_tab]), 348, 44)


func _turn(page: int) -> void:
	page = posmod(page, PAGES.size())
	if album.pinned >= START[page] and album.pinned < START[page + 1]:
		select(album.pinned)
		return
	for id in range(START[page], START[page + 1]):
		if album.available(id, _day):
			select(id)
			return
	select(START[page])


func _can_track() -> bool:
	return album.unlocked(current) and current != Album.FREE and (album.pinned == current or not album.complete(current, _day))


func _activate(id: int) -> void:
	if id == DISMISS:
		_dismiss()
	elif id == TOGGLE and _can_track():
		album.pinned = -1 if album.pinned == current else current
		changed.emit()
		queue_redraw()
	elif id == RAISE:
		_dismiss()
		camera_requested.emit()
	elif id == DOWNLOAD and _photo and OS.has_feature("web"):
		JavaScriptBridge.download_buffer(album.prints[current].jpeg,
			"Understory - %s - Day %d.jpg" % [Album.TITLES[current], album.prints[current].day + 1], "image/jpeg")
		_status = "Sent to browser downloads"
		queue_redraw()
	elif id >= TABS:
		_turn(id - TABS)
	elif id >= 0 and id < Album.END:
		select(id)


func _hit(p: Vector2) -> int:
	for i in PAGES.size():
		if _tab_box(i).has_point(p):
			return TABS + i
	for i in range(START[_tab], START[_tab + 1]):
		if _row(i).has_point(p):
			return i
	if CLOSE.has_point(p):
		return DISMISS
	if TRACK.has_point(p):
		if _can_track():
			return TOGGLE
		if _photo and OS.has_feature("web"):
			return DOWNLOAD
	if CAMERA.has_point(p):
		return RAISE
	if _photo and OS.has_feature("web") and Rect2(432, 107, 480, 270).has_point(p):
		return DOWNLOAD
	return -1


func _input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed:
		var k: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if k in [KEY_UP, KEY_DOWN]:
			var row: int = current - START[_tab] + (-1 if k == KEY_UP else 1)
			select(START[_tab] + posmod(row, START[_tab + 1] - START[_tab]))
		elif k in [KEY_LEFT, KEY_RIGHT] and not event.echo:
			_turn(_tab + (-1 if k == KEY_LEFT else 1))
		elif not event.echo:
			match k:
				KEY_F:
					_activate(TOGGLE)
				KEY_ENTER, KEY_KP_ENTER:
					_activate(RAISE)
				KEY_ESCAPE, KEY_I:
					_dismiss()
	elif event is InputEventMouse:
		var hit := _hit((event.position - _origin) / _zoom)
		if hit != _hover:
			_hover = hit
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if hit >= 0 else CURSOR_ARROW
			queue_redraw()
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_activate(hit)


func _camera_icon(at: Vector2) -> void:
	_panel(Rect2(at - Vector2(23, 15), Vector2(46, 31)), INK, GOLD, 5, 2.)
	draw_rect(Rect2(at + Vector2(-13, -20), Vector2(15, 5)), GOLD)
	draw_circle(at, 10., INK, true, -1., true)
	draw_arc(at, 10., 0, TAU, 32, GOLD, 2., true)
	draw_circle(at, 6., Color("1f6663"), true, -1., true)
	draw_circle(at + Vector2(-3, -3), 2.5, AQUA, true, -1., true)
	draw_circle(at + Vector2(16, -8), 1.8, PAPER)


func _draw() -> void:
	if not album or not visible:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("020d1bc7"))
	draw_set_transform(_origin, 0., Vector2.ONE * _zoom)
	var frame := Rect2(Vector2.ZERO, PAGE)
	_panel(frame.grow(7), Color("03101dbd"), Color.TRANSPARENT, 22)
	_panel(frame, Color("0a2333"), BRASS, 18, 1.6)
	_panel(Rect2(2, 2, 960, 75), SEA, Color.TRANSPARENT, 15)
	_camera_icon(Vector2(56, 40))
	draw_string(FONT, Vector2(94, 53), "Fieldwork", 0, -1, 33, PAPER)
	_text(Vector2(325, 34), "ITURI    /    PHOTO ALBUM", 14, BRASS)
	_text(Vector2(325, 56), album.lens_progress(), 15, PAPER)
	_text(Vector2(589, 34), album.rank(), 17, AQUA)
	_text(Vector2(747, 34), "%d / %d filed" % [album.count(), Album.PERMANENT.size()], 16, GOLD, 121)
	for i in Album.PERMANENT.size():
		var bar := Rect2(590 + i * 22 + floori(i / 3.) * 6, 48, 18, 6)
		draw_rect(bar, (GOLD if i % 3 == 2 else AQUA) if i < album.count() else RULE)
	var x := CLOSE.get_center()
	for d in [Vector2(8,8), Vector2(-8,8)]:
		draw_line(x - d, x + d, GOLD if _hover == DISMISS else MUTED, 2., true)
	for tab in PAGES.size():
		var rect := _tab_box(tab)
		var color := GOLD if tab == _tab else (AQUA if _hover == TABS + tab else RULE)
		_panel(rect, Color("204d50") if tab == _tab else SEA, color, 6.)
		var title: String = PAGES[tab]
		if not album.unlocked(START[tab]):
			title += "  ·  %d" % [0, 3, 6][tab]
		_text(rect.position + Vector2(0, 24), title, 15, GOLD if tab == _tab else PAPER, rect.size.x)
	for i in range(START[_tab], START[_tab + 1]):
		_choice(i)
	if _tab == 2:
		_stamps()
	elif _tab == 1:
		_panel(Rect2(30, 451, 348, 84), SEA, RULE)
		_text(Vector2(46, 475), "SPECIALIST FOLIO", 14, GOLD)
		_text(Vector2(46, 499), "Each print counts toward your next lens.", 15, PAPER)
		_text(Vector2(46, 521), "The six Walk prints hang in the cabin.", 15, MUTED)
	draw_line(Vector2(402, 98), Vector2(402, 588), RULE)
	_text(Vector2(30, 566), "Up / down   Browse      Left / right   Tabs", 15, MUTED)
	var tip := "Hand in your prints with F at the desk."
	if album.due():
		tip = "At the desk   ·   +%d cr   ·   +%d XP" % [album.due(), album.due_xp()]
	_text(Vector2(30, 594), tip, 16, GOLD)
	_page()


func _stamps() -> void:
	_panel(Rect2(30, 350, 348, 186), Color("0c2e3c"), RULE, 10)
	_text(Vector2(45, 376), "SET %d    /    %d OF 4" % [album.sets + 1, album.light_count()], 15, GOLD)
	_text(Vector2(205, 376), "%d completed" % album.sets, 15, AQUA, 162)
	for i in 4:
		var id := Album.DAWN + i
		var point := Vector2(78 + i * 84, 415)
		Art.stamp(self, point, i, album.complete(id, _day), album.pending(id))
		_text(point + Vector2(-39, 44), ["Dawn", "Noon", "Dusk", "Night"][i], 14, MUTED, 78)
	_text(Vector2(45, 488), "Four different species, one per light.", 16, PAPER)
	_text(Vector2(45, 515), "Set bonus   ·   +%d cr   ·   +%d XP" % [Album.SET_FEE, Album.SET_XP], 16, GOLD)


func _choice(i: int) -> void:
	var a := _row(i)
	var fill := Color("1d524f") if current == i else (SEA if _hover == i else INK)
	_panel(a, fill, GOLD if current == i else (AQUA if _hover == i else RULE), 7)
	var paid := album.complete(i, _day)
	var active := album.pinned == i
	var ready := album.pending(i)
	var p := a.position + Vector2(25, 22)
	var tint := AQUA if paid else (GOLD if active or ready else MUTED)
	if paid:
		draw_circle(p, 11., AQUA, true, -1, true)
		draw_polyline([p + Vector2(-6,0), p + Vector2(-1,5), p + Vector2(7,-5)], INK, 2.4, true)
	else:
		var mark := "%02d" % (i + 1 - START[_tab])
		if i == Album.ROUTE or i == Album.FREE:
			mark = "D" if i == Album.ROUTE else "+"
		_text(p + Vector2(-21, 5), mark, 15, tint, 42)
	var open := album.unlocked(i)
	if _tab == 2 and (paid or ready):
		_text(a.position + Vector2(48, 19), Album.TITLES[i], 16, PAPER)
		var species: String = album.prints[i].subject
		var px := 13 if ThemeDB.fallback_font.get_string_size(species, 0, -1, 13).x <= 210 else 11
		_text(a.position + Vector2(48, 36), species, px, MUTED)
	else:
		_text(a.position + Vector2(48, 28), Album.TITLES[i], 17, PAPER if open else MUTED)
	var tag := "Pinned" if active else "%d cr" % Album.FEES[i]
	if not open:
		tag = "3 prints" if _tab == 1 else "6 prints"
	elif i == Album.FREE:
		tag = "Latest" if album.prints.has(i) else "Empty"
	elif paid:
		tag = "Filed"
	elif ready:
		tag = "Ready"
	_text(a.position + Vector2(246, 28), tag, 15, tint, 92)


func _page() -> void:
	var at := Vector2(432, 107)
	var box := Rect2(at, Vector2(480, 270))
	draw_rect(box.grow(7), Color("0c1528"))
	draw_rect(box.grow(5), PAPER if _photo else BRASS)
	if _photo:
		draw_texture_rect(_photo, box, false)
	else:
		Art.paint(self, current, at)
		draw_rect(box.grow(2.5), BRASS, false, 5.)
	var lines: Array = Album.TIPS[current].duplicate()
	if current == Album.ROUTE:
		lines[0] = album.stop(_day) + "   ·   Day %d" % (_day + 1)
	if current >= Album.DAWN:
		var index := current - Album.DAWN
		lines = ["Wildlife portrait   ·   %s or press %d." % [Album.WINDOWS[index], index + 1],
			"Choose a species you haven’t used in this set.",
			"File all four to earn the bonus and start a new set."]
	if not album.unlocked(current):
		lines[2] = "File %d permanent prints to start." % (3 if _tab == 1 else 6)
	var title: String = Album.TITLES[current]
	if _photo:
		var shot: Dictionary = album.prints[current]
		lines[0] = "Day %d    ·    %02d:%02d" % [shot.day + 1, int(shot.minute / 60.), shot.minute % 60]
		if current == Album.ROUTE:
			lines[0] += "    ·    " + album.stop(shot.day)
		elif shot.subject:
			lines[0] += "    ·    " + shot.subject
		if current == Album.FREE:
			lines[1] = "Your next free frame will replace this one."
		elif album.pending(current):
			lines[1] = "Return to the trading desk and press F to file."
		elif current < Album.ROUTE:
			lines[1] = "Filed in the cabin gallery."
		elif current == Album.ROUTE:
			lines[1] = "Filed. Check back tomorrow."
		elif current >= Album.DAWN:
			lines[1] = "Filed in light set %d." % shot.series
		else:
			lines[1] = "Filed in the specialist folio."
		lines[2] = "Click the print to download it." if OS.has_feature("web") else "Saved with this walk."
		if album.previous_set(current):
			lines[1] = "New set   ·   %s or press %d." % [Album.WINDOWS[current - Album.DAWN], current - Album.DAWN + 1]
			lines[2] = "The next photo for this light replaces this one."
		if _status:
			lines[2] = _status
	_text(Vector2(432, 423), title, 25, GOLD)
	if current != Album.FREE:
		var reward := "%d cr    ·    %d XP" % [Album.FEES[current], Album.XP[current]]
		_text(Vector2(724, 422), reward, 18, AQUA, 190)
	for i in 3:
		_text(Vector2(432, 458 + i * 27), lines[i], 17, PAPER if not i else MUTED)
	if _can_track():
		_button(TRACK, "F    Unpin" if album.pinned == current else "F    Track", TOGGLE)
	elif not album.unlocked(current):
		_text(Vector2(432, 576), "Opens at %d prints" % (3 if _tab == 1 else 6), 17, MUTED, TRACK.size.x)
	elif _photo and OS.has_feature("web"):
		_button(TRACK, "Download JPG", DOWNLOAD)
	else:
		_text(Vector2(432, 576), "One print" if current == Album.FREE else "Filed", 17, AQUA, TRACK.size.x)
	_button(CAMERA, "Enter    Use camera", RAISE)


func _button(box: Rect2, label: String, id: int) -> void:
	var light := id == RAISE
	var fill := (PAPER if _hover == id else Color("f4cf83")) if light else (Color("22594f") if _hover == id else SEA)
	_panel(box, fill, GOLD if light else AQUA, 7)
	_text(box.position + Vector2(0, 31), label, 17, INK if light else PAPER, box.size.x)

extends "res://ui/field_panel.gd"
## Modal help can sit over the walk or the inventory. The caller restores the
## appropriate input owner and mouse mode after receiving dismissed.
signal dismissed

const FERN := preload("res://ui/fern.svg")
const TITLE := preload("res://ui/Cinzel.ttf")
const Caps := preload("res://forest/caps.gd")
const Glyph := preload("res://ui/cap_glyph.gd")
const TABS := ["Walking", "Forest", "Fieldwork", "Mushrooms"]
const PAGES := [
	[
		["On foot",
			["W A S D", "Walk · Move the mouse to look"],
			["O", "Journal · R inside for the river log"],
			["Shift", "Hold to sprint · Rest to refill"],
			["C", "Crouch quietly · Add Shift to run low"],
			["Space", "Jump    ·    Enter   Field camera"],
			["Esc", "Release the pointer · Click to resume"]],
		["Field gear",
			["1–6 / X", "Hotbar / cycle gear · Bind in pack"],
			["Tap X", "Break free from a crocodile’s grip"],
			["E", "Toggle focus · Scroll or ↑ / ↓ to zoom"],
			["Hold Shift", "Aiming · Steady focus and slow time"],
			["Left click", "Bows · Hold and release. Others · Click"]],
		["Pack & camp",
			["I", "Inventory · A inside for field atlas"],
			["I then B", "Game bag · I then F for fieldwork"],
			["P", "Save this walk"],
			["F", "Desk · Decorate or Expand cabin"],
			["Tab", "Switch pack pages or desk sections"],
			["R", "Return to camp"]],
		["Hauling",
			["F", "Pick up, load or deliver"],
			["Z", "Drag or release a body"],
			["Z", "Push, drive or park your vehicle"],
			["Shift", "Sprint or drive faster"],
			["U", "Unload one item"]]
	],
	[
		["Day & seasons",
			["Shift + 1 / 2", "Dawn / midday"],
			["Shift + 3 / 4", "Dusk / night"],
			["T", "Pause or resume the day cycle"],
			["Y", "Next month and seasonal weather"]],
		["Weather",
			["Shift + 5 / 6", "Clear sky / overcast"],
			["7 / 8", "Light rain / heavy rain"],
			["9 / 0", "Storm / clearing mist"],
			["V", "Toggle automatic weather"],
			["J", "Start a passing shower"],
			["G / L", "Change wind / toggle lightning"]],
		["View & sound",
			["M", "Full map · Also opens from the pack"],
			["N", "Show or hide the minimap"],
			["B", "Toggle camera bob and dizzy motion"],
			["F4", "Mute or unmute sound"],
			["Q / H", "Change quality / toggle statistics"]],
		["Developer mode",
			["I then F2", "Open developer tools"],
			["F3", "Fly or land in developer mode"],
			["F / H", "Tools · Fly or land / visit Reed Pool"],
			["Space / C", "Rise / descend in flight"],
			["Tab", "Move between controls"],
			["Arrows", "Change a value · Enter to select"]]
	],
	[
		["Field camera",
			["Enter", "Raise or put away the camera"],
			["Scroll", "Zoom · New lens every three prints"],
			["Up / Down", "Zoom in or out without a mouse"],
			["Click", "Take a photo when the frame is ready"],
			["F", "Browse fieldwork with camera raised"]],
		["Photo album & trails",
			["F1", "Field atlas · Tab for level rewards"],
			["I then F", "Open the album from your inventory"],
			["Arrows", "Browse assignments and saved prints"],
			["F", "Pin or unpin a job on the map"],
			["Click print", "Download a JPG in the browser"],
			["F at desk", "File prints for credits and XP"]],
		["Supply runs",
			["F", "Desk · Trading for special requests"],
			["Runs", "Pick a job with an empty cart"],
			["Load", "Strap the crate into the cart"],
			["Z", "Follow the green route with cargo"],
			["F at post", "Deliver the crate and open the post"]],
		["After delivery",
			["Resupply", "Return each forest day for XP and pay"],
			["Z", "Park the cart or truck"],
			["F", "Take one bandage per post each day"],
			["R", "Return to camp without the cart"],
			["Recall", "Bring an empty cart back from Runs"],
			["Cancel", "Give up a run at the desk for no pay"]]
	]
]
const NOTE := [
	["Tab   Counter rangers   ·   I then V   Supplies   ·   Right-click   Slice Back", "[  Bandage     ]  First aid kit     ·     Wear protection in Supplies"],
	["Field kit    ·    K  Goggles    ,  Flag    .  Instruments", "A day lasts 30 minutes. After a time preset, press T to restart."],
	["Look for a new daily walk each forest day.", "Six Walk prints fill the cabin gallery."],
	["F   Eat now    ·    Shift+F   Pack    ·    I then C   Pouch", "One vision at a time. Clusters regrow after one forest day."]
]
const PAGE := Vector2(920, 574)
const NARROW := Vector2(470, 1040)
const RULE := Color("295461")
const ACTIVE := Color("1c544e")
var page := 0
var _stack := false
var _frame := PAGE
var _origin := Vector2.ZERO
var _zoom := 1.
var _hover := -1


func _ready() -> void:
	hide()
	set_process_input(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 100
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)


func _fit() -> void:
	_stack = size.y > size.x * 1.18
	_frame = NARROW if _stack else PAGE
	var density := maxf(.1, get_viewport().get_screen_transform().get_scale().x)
	_zoom = maxf(.01, minf(clampf(1. / density, 1., 2.3),
		minf((size.x - 36.) / _frame.x, (size.y - 36.) / _frame.y)))
	_origin = ((size - _frame * _zoom) * .5).round()
	queue_redraw()


func open() -> void:
	page = 0
	_hover = -1
	mouse_default_cursor_shape = CURSOR_ARROW
	show()
	set_process_input(true)
	_fit()


func _dismiss() -> void:
	set_process_input(false)
	hide()
	dismissed.emit()


func _tab(index: int) -> Rect2:
	if _stack:
		return Rect2(16 + 110 * index, 66, 106, 37)
	return Rect2(305 + 135 * index, 22, 127, 38)


func _close_box() -> Rect2:
	return Rect2(_frame.x - 66, 19, 42, 42)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if key in [KEY_SLASH, KEY_QUESTION, KEY_ESCAPE] or event.unicode in [47, 63]:
			_dismiss()
		elif key in [KEY_TAB, KEY_RIGHT, KEY_LEFT]:
			page = posmod(page + (-1 if key == KEY_LEFT or event.shift_pressed else 1), TABS.size())
			queue_redraw()
	elif event is InputEventMouse:
		var point: Vector2 = (event.position - _origin) / _zoom
		var hit := TABS.size() if _close_box().has_point(point) else -1
		for i in TABS.size():
			if _tab(i).has_point(point):
				hit = i
		if _hover != hit:
			_hover = hit
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if hit >= 0 else CURSOR_ARROW
			queue_redraw()
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if hit == TABS.size():
				_dismiss()
			elif hit >= 0:
				page = hit
				queue_redraw()


# Keep the last key clear of the footer on both wide and stacked pages.
static func row_spacing(sections: Array, col: int) -> int:
	var rows: int = sections[col * 2].size() + sections[col * 2 + 1].size() - 2
	return mini(32, 320 / rows)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("020b19ba"))
	draw_set_transform(_origin, 0, Vector2.ONE * _zoom)
	var frame := Rect2(Vector2.ZERO, _frame)
	_panel(frame.grow(7), Color("03101dbd"), Color.TRANSPARENT, 21)
	_panel(frame, Color("0a2333"), BRASS, 17, 1.4)
	var top := 118 if _stack else 80
	_panel(Rect2(2, 2, _frame.x - 4, top - 3), Color("103742"), Color.TRANSPARENT, 16)
	draw_texture_rect(FERN, Rect2(21, 21, 66, 38), false)
	draw_string(TITLE, Vector2(98, 51), "Field guide", HORIZONTAL_ALIGNMENT_LEFT, -1, 31, PAPER)
	for i in TABS.size():
		var box := _tab(i)
		var selected := i == page
		_panel(box, ACTIVE if selected else INK, AQUA if selected or _hover == i else RULE, 6)
		_text(box.position + Vector2(0, 25), TABS[i], 16, PAPER if selected else MUTED, box.size.x)
	var cross := _close_box().get_center()
	for side in [-1., 1.]:
		var d := Vector2(8, 8 * side)
		draw_line(cross - d, cross + d, GOLD if _hover == TABS.size() else MUTED, 2.4, true)
	if not _stack:
		draw_line(Vector2(460, top + 22), Vector2(460, 472), RULE)
	for col in 2:
		if page == PAGES.size():
			_fungi(col, top)
			continue
		var x := 28 if _stack else 29 + 450 * col
		var y := top + 30 + (407 * col if _stack else 0)
		var step := row_spacing(PAGES[page], col)
		for group in 2:
			var section: Array = PAGES[page][col * 2 + group]
			y = _section(x, y, section, step)
	var bottom := _frame.y - (100 if _stack else 77)
	draw_line(Vector2(24, bottom), Vector2(_frame.x - 24, bottom), RULE, 1., true)
	_text(Vector2(28, bottom + 28), NOTE[page][0], 16, GOLD)
	_text(Vector2(28, bottom + 52), NOTE[page][1], 14 if _stack else 16, MUTED)
	var x := 28 if _stack else 640
	var y := bottom + (80 if _stack else 42)
	_text(Vector2(x, y), "Tab   Switch page      / or ?   Close", 15, AQUA)


func _section(x: int, y: int, section: Array, step: int) -> int:
	var title: String = section[0].to_upper()
	var w := ThemeDB.fallback_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var p := Vector2(x + 5, y - 5)
	draw_colored_polygon([p + Vector2.UP * 5, p + Vector2.RIGHT * 4,
		p + Vector2.DOWN * 5, p + Vector2.LEFT * 4], BRASS)
	_text(Vector2(x + 18, y), title, 15, AQUA)
	draw_line(Vector2(x + 31 + w, y - 5), Vector2(x + 411, y - 5), RULE, 1., true)
	y += 11
	for i in range(1, section.size()):
		_key(Vector2(x, y), 82, section[i][0])
		_text(Vector2(x + 96, y + 19), section[i][1], 16, PAPER)
		y += step
	return y + 27


func _fungi(col: int, top: int) -> void:
	var x := 28 if _stack else 29 + 450 * col
	var y := top + 7 + (407 * col if _stack else 0)
	for row in 4:
		var kind := col * 4 + row
		var pos := Vector2(x, y + row * 100)
		if row:
			draw_line(pos + Vector2(0, 1), pos + Vector2(410, 1), RULE, 1.)
		if kind >= Caps.NAMES.size():
			_text(pos + Vector2(14, 23), "Your mushroom pouch", 17, GOLD)
			_text(pos + Vector2(14, 45), "Keep up to nine of each kind. Press Enter to eat.", 15, MUTED)
			_text(pos + Vector2(14, 65), "Any colour can be a dud (%d%% chance per bite)." % Caps.DUD_PERCENT, 15, PAPER)
			_text(pos + Vector2(14, 85), "Duds cause %d s of hallucinations. B reduces motion." % Caps.TRIP_DURATION, 15, PAPER)
			continue
		var tint := Caps.ink(kind)
		Glyph.draw(self, kind, pos + Vector2(40, 49), 28.)
		draw_string(TITLE, pos + Vector2(87, 26), Caps.NAMES[kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tint)
		_text(pos + Vector2(287, 25), Caps.RARITY[kind], 15, tint, 120)
		_text(pos + Vector2(87, 47), "%s    ·    %d s" % [Caps.EFFECTS[kind], Caps.DURATIONS[kind]], 16, PAPER)
		for j in 2:
			_text(pos + Vector2(87, 68 + j * 19), Caps.DESCRIPTIONS[kind][j], 15, MUTED)

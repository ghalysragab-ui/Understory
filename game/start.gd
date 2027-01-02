extends Control
## The landing is the background. Keep the simulation at its initial instant
## until the player confirms the map, then hand over the same camera and world.

const FERN := preload("res://ui/fern.svg")
const AFRICA := preload("res://ui/africa.svg")
const CINZEL := preload("res://ui/Cinzel.ttf")
const PAPER := Color("fff3d1")
const GOLD := Color("ffdc91")
const INK := Color("09232b")
const CANVAS := Vector2(740, 440)

@onready var forest = $"../Ituri"
@onready var expedition = $"../Expedition"
var resume: Button
var slot_buttons: Array[Button] = []
var caption: Label
var warning: Label
var details: Label
var confirm := Control.new()
var replace_save: Button
var cancel: Button
var title := Control.new()
var maps := Control.new()
var new_game := Button.new()
var congo := Button.new()
var back := Button.new()
var shade := GradientTexture2D.new()
var _first_frame := true
var _plan_pending := true


func _ready() -> void:
	forest.process_mode = Node.PROCESS_MODE_DISABLED
	forest.minimap.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0., 0.32, 0.57, 0.79, 1.])
	shade.gradient.colors = PackedColorArray([
		Color("041521f5"), Color("041824e0"), Color("0719299c"),
		Color("05182419"), Color("05182400")
	])
	shade.width = 512
	shade.height = 1
	shade.fill_to = Vector2.RIGHT
	for panel in [title, maps, confirm]:
		add_child(panel)
		panel.size = CANVAS
	_make_title()
	_make_maps()
	_make_continue()
	_make_slots()
	_refresh_slot()
	resized.connect(_fit)
	_fit()
	_show_maps(false)


func _fit() -> void:
	var centre := Vector2(maxf(396., size.x * 0.31), size.y * 0.5)
	for panel in [title, maps, confirm]:
		panel.position = (centre - CANVAS * 0.5).round()
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(shade, Rect2(Vector2.ZERO, size), false)


# Let the title render before using spare frames to unpack nearby
# animal meshes. A click always takes effect immediately.
func _process(_delta: float) -> void:
	if _first_frame:
		_first_frame = false
		return
	var saved: Dictionary = expedition.previous if title.visible else {}
	set_process(forest.wildlife.prepare_title(saved, _plan_pending))
	_plan_pending = false


func _show_maps(show_picker: bool) -> void:
	_plan_pending = true
	set_process(true)
	title.visible = not show_picker
	maps.visible = show_picker
	confirm.hide()
	if show_picker:
		congo.grab_focus()
	elif expedition.previous.is_empty():
		new_game.grab_focus()
	else:
		resume.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if (maps.visible or confirm.visible) and event.is_action_pressed("ui_cancel"):
		_show_maps(confirm.visible)
		get_viewport().set_input_as_handled()


func _new_walk() -> void:
	if expedition.previous.is_empty() and not expedition.saves.damaged:
		_enter_forest(false)
		return
	maps.hide()
	confirm.show()
	cancel.grab_focus()


func _enter_forest(continuing: bool) -> void:
	# Request pointer lock in the user's gesture so it works on the Web.
	get_viewport().set_input_as_handled()
	set_process(false)
	hide()
	forest.player.clear_keys()
	forest.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	expedition.begin(continuing)
	forest.player.listen.emit()
	queue_free()


func _label(parent: Control, text: String, box: Rect2, px: int, tint: Color,
		serif := false, spacing := 0, centred := false) -> Label:
	var label := Label.new()
	var font := FontVariation.new()
	font.base_font = CINZEL if serif else ThemeDB.fallback_font
	font.spacing_glyph = spacing
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): 550}
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", tint)
	label.text = text
	label.position = box.position
	label.size = box.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centred:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(parent: Control, button: Button, box: Rect2, colors: Array, action: Callable) -> void:
	parent.add_child(button)
	button.position = box.position
	button.size = box.size
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.pressed.connect(action)
	var states := ["normal", "hover", "pressed", "focus"]
	for i in states.size():
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(5)
		if states[i] == "focus":
			style.draw_center = false
			style.set_expand_margin_all(5)
			style.set_border_width_all(2)
			style.border_color = PAPER
		else:
			style.bg_color = Color(colors[i])
			if button != back:
				style.set_border_width_all(2)
				style.border_color = GOLD
		button.add_theme_stylebox_override(states[i], style)


func _arrow(button: Button, centre: Vector2, color: Color, dir := 1.) -> void:
	var tip := centre + Vector2(12 * dir, 0)
	button.draw_line(centre - Vector2(12 * dir, 0), tip, color, 2., true)
	button.draw_polyline(PackedVector2Array([
		tip + Vector2(-9 * dir, -8), tip, tip + Vector2(-9 * dir, 8)
	]), color, 2., true)


func _make_title() -> void:
	title.draw.connect(func():
		title.draw_texture_rect(FERN, Rect2(308, 27, 124, 71), false)
		for side in [-1, 1]:
			var end := Vector2(370 + 219 * side, 248)
			title.draw_line(Vector2(370 + 110 * side, 248), end, GOLD, 1., true)
			title.draw_rect(Rect2(end - Vector2(2, 2), Vector2(4, 4)), GOLD)
	)
	_label(title, "UNDERSTORY", Rect2(0, 100, 740, 110), 86, PAPER, true, 2, true)
	_label(title, "FIRST WALK", Rect2(0, 225, 740, 46), 19, GOLD, false, 7, true)
	new_game.accessibility_name = "New Game"
	_button(title, new_game, Rect2(218, 325, 304, 66),
			["f4cf83", "ffe7a7", "d9aa60"], _show_maps.bind(true))
	_label(new_game, "New Game", Rect2(0, 0, 270, 66), 25, INK, false, 1, true)
	new_game.draw.connect(func():
		new_game.draw_rect(Rect2(5, 5, 294, 56), Color("82502099"), false, 1.)
		_arrow(new_game, Vector2(260, 33), INK)
	)


func _make_maps() -> void:
	_label(maps, "Choose a map", Rect2(65, 41, 610, 80), 49, PAPER, true, 1)
	congo.accessibility_name = "Congo Jungle, Ituri Forest, DR Congo, Africa"
	_button(maps, congo, Rect2(65, 152, 610, 192),
			["082531f7", "103d43", "071d26"], _new_walk)
	congo.draw.connect(func():
		congo.draw_texture_rect(AFRICA, Rect2(22, 21, 150, 150), false)
		congo.draw_circle(Vector2(554, 96), 28, GOLD, true, -1., true)
		_arrow(congo, Vector2(554, 96), INK)
	)
	_label(congo, "AFRICA", Rect2(202, 35, 285, 24), 16, GOLD, false, 5)
	_label(congo, "Congo Jungle", Rect2(200, 65, 325, 58), 34, PAPER, true)
	_label(congo, "Ituri Forest, DR Congo", Rect2(202, 126, 300, 30), 20, Color("bfdbd1"))
	back.accessibility_name = "Back to title"
	_button(maps, back, Rect2(54, 368, 130, 52),
			["00000000", "15434bab", "15434b"], _show_maps.bind(false))
	back.draw.connect(_arrow.bind(back, Vector2(26, 26), GOLD, -1.))
	_label(back, "Back", Rect2(54, 0, 74, 52), 21, PAPER)


func _make_slots() -> void:
	for i in expedition.saves.SLOTS:
		var tab := Button.new()
		tab.toggle_mode = true
		tab.accessibility_name = "Save slot %d" % (i + 1)
		_button(title, tab, Rect2(49 + 219 * i, 426, 204, 50),
			["092533e8", "165452", "176361"], _choose.bind(i))
		_label(tab, "Slot %d    ·    %s" % [i + 1, expedition.saves.summaries[i]],
			Rect2(0, 0, 204, 50), 18, PAPER, false, 0, true)
		slot_buttons.append(tab)


func _choose(index: int) -> void:
	expedition.previous = expedition.saves.choose(index, forest, expedition.ledger)
	_refresh_slot()
	_show_maps(false)


func _refresh_slot() -> void:
	var store = expedition.saves
	for i in slot_buttons.size():
		slot_buttons[i].set_pressed_no_signal(i == store.selected)
	var saved: Dictionary = expedition.previous
	resume.visible = not saved.is_empty()
	new_game.position = Vector2(387 if resume.visible else 218, 295)
	var info := "Start a new walk in this empty slot"
	if resume.visible:
		var c: Dictionary = saved.clock
		info = "Congo Jungle  ·  %d %s  ·  Year %d  ·  %02d:%02d  ·  %d cr" % [
			c.day_of_month, forest.clock.MONTH_NAMES[c.month - 1], c.year,
			int(c.hour), int(c.hour * 60) % 60, saved.trade.credits
		]
		if store.damaged:
			info += "  ·  Backup"
	elif store.damaged:
		info = "Unreadable save. Select another slot to keep this one."
	caption.text = info
	warning.text = "A new game will replace only the walk in slot %d." % (store.selected + 1)
	details.text = info


func _make_continue() -> void:
	resume = Button.new()
	resume.accessibility_name = "Continue Congo Jungle"
	_button(title, resume, Rect2(49, 295, 304, 66),
			["0c4849", "146162", "092b35"], _enter_forest.bind(true))
	_label(resume, "Continue", Rect2(0, 0, 270, 66), 25, PAPER, false, 1, true)
	resume.draw.connect(_arrow.bind(resume, Vector2(260, 33), GOLD))
	caption = _label(title, "", Rect2(0, 374, 740, 40), 18, PAPER, false, 0, true)

	_label(confirm, "Replace your save?", Rect2(60, 72, 620, 82), 45, PAPER, true)
	warning = _label(confirm, "",
			Rect2(62, 166, 650, 38), 22, PAPER)
	details = _label(confirm, "", Rect2(62, 207, 620, 32), 18, GOLD)
	cancel = Button.new()
	cancel.accessibility_name = "Go back"
	_button(confirm, cancel, Rect2(62, 285, 224, 60),
			["184640", "215f60", "0b2832"], _show_maps.bind(true))
	_label(cancel, "Go back", Rect2(0, 0, 224, 60), 21, PAPER, false, 0, true)
	replace_save = Button.new()
	replace_save.accessibility_name = "Replace save"
	_button(confirm, replace_save, Rect2(310, 285, 250, 60),
			["f4cf83", "ffe7a7", "d9aa60"], _enter_forest.bind(false))
	_label(replace_save, "Replace save", Rect2(0, 0, 250, 60), 21, INK, false, 0, true)

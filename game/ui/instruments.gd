extends "res://ui/field_panel.gd"
## One shared readout for the equipment roll. Draw it below prompts, the
## inventory and the atlas. There is no screen-copy pass with goggles off.
const Caps := preload("res://forest/caps.gd")
const Glyph := preload("res://ui/cap_glyph.gd")
const CAMP := preload("res://walker.gd").START
const FILTER := preload("res://ui/field_vision.gdshader")
const Mirage := preload("res://ui/forest_mirage.gd")
var _mirage: Mirage
var session
var _book: Trade
var _lens := ColorRect.new()
var _shader := ShaderMaterial.new()
var _mode := 0
var _elapsed := 0.


func setup(owner_session) -> void:
	session = owner_session
	_book = session.ledger
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_lens.mouse_filter = MOUSE_FILTER_IGNORE
	_lens.z_index = -80
	add_child(_lens)
	_lens.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_shader.shader = FILTER
	_lens.material = _shader
	_lens.hide()
	set_process(false)


func _exit_tree() -> void:
	if _mirage:
		_mirage.clear(session.world)
	RenderingServer.global_shader_parameter_set("field_vision", 0.)


func _vision() -> int:
	var temp: int = session.world.player.caps.vision()
	return temp if temp else _book.vision


func _hidden() -> bool:
	return not session.active or session.panel.trading or session.world.inventory.visible or session._modal != null


func _dream(caps: Caps) -> void:
	if not _mirage:
		_mirage = Mirage.new()
	var t := Caps.TRIP_DURATION - caps.trip_left
	var strength := smoothstep(0., 1.25, t) * smoothstep(0., 2.4, caps.trip_left)
	var motion: bool = session.world.player.step_motion
	_mirage.show_at(session.world, t, strength, motion)
	_shader.set_shader_parameter("reverie", Vector3(strength, t, float(motion)))


func refresh() -> void:
	var caps: Caps = session.world.player.caps
	var hidden := _hidden()
	var mode := 0 if hidden else _vision()
	if _mode != mode:
		_mode = mode
		RenderingServer.global_shader_parameter_set("field_vision", float(mode))
	# A working Moonbell can replace night goggles without changing mode.
	_shader.set_shader_parameter("heat", mode == 2)
	_shader.set_shader_parameter("goggles", mode == 1 and not caps.has(Caps.NIGHT))
	_shader.set_shader_parameter("moonbell", mode == 1 and caps.has(Caps.NIGHT))
	if caps.trip_left > 0. and not hidden:
		_dream(caps)
	elif _mirage:
		_mirage.clear(session.world)
		_mirage = null
		_shader.set_shader_parameter("reverie", Vector3.ZERO)
	_lens.visible = mode != 0 or _mirage != null
	queue_redraw()


func cycle() -> void:
	for offset in range(1, 4):
		var mode := (_book.vision + offset) % 3
		if not mode or _book.owns(Trade.NIGHT + mode - 1):
			_book.vision = mode
			break
	refresh()


func _process(dt: float) -> void:
	var caps: Caps = session.world.player.caps
	var trip := caps.trip_left > 0.
	if not trip and not _mirage and _book.kit.is_empty() and not _mode and caps.remaining.count(0.) == caps.remaining.size():
		return
	_elapsed += dt / Engine.time_scale
	var hidden := _hidden()
	if _elapsed >= .1 or _mode != (0 if hidden else _vision()) or (trip and not hidden) != (_mirage != null):
		_elapsed = 0.
		refresh()
	elif _mirage:
		_dream(caps)


func _bearing(eye: Vector3, other: Vector3, yaw: float, label: String) -> String:
	var offset := Vector2(other.x - eye.x, other.z - eye.z)
	if offset.length() < 2.:
		return label + "  ·  here"
	var angle := wrapf(atan2(offset.x, -offset.y) + yaw, 0., TAU)
	var arrow: String = ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"][roundi(angle * 8. / TAU) % 8]
	return "%s  %s  %d m" % [arrow, label, roundi(offset.length())]


func _draw() -> void:
	if not session or not session.active or session._modal or session.panel.trading or session.world.inventory.visible:
		return
	var p = session.world.player
	var at: Vector3 = p.position
	var lines := PackedStringArray()
	var caps: Caps = p.caps
	if _mode and not caps.vision():
		lines.append("K    " + ("THERMAL" if _mode == 2 else "NIGHT VISION"))
	if _book.instruments:
		if _book.owns(Trade.COMPASS):
			var degrees := posmod(roundi(-rad_to_deg(p.rotation.y)), 360)
			lines.append("%03d°    %s" % [degrees, _bearing(at, CAMP, p.rotation.y, "Camp")])
		if _book.flag != null:
			lines.append(_bearing(at, _book.flag, p.rotation.y, "Flag"))
		if _book.owns(Trade.WEATHER):
			var weather = session.world.weather
			var wet: float = weather.rain_at(Vector2(at.x, at.z))
			var rain := "Dry" if wet < .03 else ("Showers" if wet < .5 else "Heavy rain")
			var breeze: float = weather.breeze.strength
			var wind := "Still" if breeze < .15 else ("Breeze" if breeze < 1.1 else "Gusts")
			lines.append("%.1f °C   ·   %s   ·   %s" % [weather.temperature, rain, wind])
	var top := 26. if not session.world.stats.visible else 138.
	if not lines.is_empty():
		_panel(Rect2(24, top, 264, 20 + lines.size() * 25), Color("051a29cf"), Color("927e58"), 7)
		for i in lines.size():
			_text(Vector2(40, top + 27 + i * 25), lines[i], 15, GOLD if i == 0 and _mode else PAPER)
		top += 28. + lines.size() * 25.
	if caps.trip_left > 0.:
		var tint := Color("e9afff")
		_panel(Rect2(24, top, 228, 36), Color("160f2ded"), Color("9159ab"), 6.)
		for i in 3:
			var at_eye := Vector2(39. + i * 4.,top + 16.)
			draw_arc(at_eye, 6., 0., TAU, 24, [AQUA, GOLD, tint][i], 1.3, true)
		_text(Vector2(63,top + 22.), "Hallucinations", 15, tint)
		_text(Vector2(197,top + 22.), "%d s" % ceili(caps.trip_left), 14, PAPER, 49.)
		draw_rect(Rect2(32,top + 32.,212. * caps.trip_left / Caps.TRIP_DURATION, 2.), tint)
		top += 41.
	for kind in caps.remaining.size():
		if not caps.has(kind):
			continue
		var left: float = caps.remaining[kind]
		var tint := Caps.ink(kind)
		var origin := Vector2(24, top)
		_panel(Rect2(origin, Vector2(228, 36)), Color("051a29e6"), tint.darkened(.54), 6.)
		Glyph.draw(self, kind, origin + Vector2(20, 17), 11.)
		var label: String = Caps.EFFECTS[kind]
		if kind in [Caps.NIGHT, Caps.HEAT]:
			label += "   K"
		_text(origin + Vector2(39, 22), label, 15, tint)
		_text(origin + Vector2(173, 22), "%d s" % ceili(left), 14, PAPER, 49.)
		draw_rect(Rect2(origin + Vector2(8, 32), Vector2(212. * left / Caps.DURATIONS[kind], 2.)), tint)
		top += 41.

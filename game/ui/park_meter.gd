extends "res://ui/field_panel.gd"
## The four columns retain seat order, including those who have withdrawn.
const FRAME := Vector2(254, 79)
const Park := preload("res://forest/park_watch.gd")
var _session
var _hp := PackedInt32Array([0, 0, 0, 0])
var _check := 0.
var _ready_cost := false
var _delay := 0.


func setup(session) -> void:
	_session = session
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	get_viewport().size_changed.connect(queue_redraw)
	hide()


func _process(dt: float) -> void:
	if not _session:
		return
	var group: int = _session.park.patrols.pursuing
	if group < 0 or not _session._on_foot():
		hide()
		_check = 0.
		return
	var delay: float = _session.park.counter_delay
	var enough: bool = _session.world.player.stamina >= Park.COUNTER_COST
	_check -= dt
	# Refresh immediately on input. A resting badge can reuse its draw list.
	if _check > 0. and _delay == delay and _ready_cost == enough:
		return
	var refresh := not visible or delay != _delay or enough != _ready_cost
	if _check <= 0. or delay > _delay:
		_check = .08
		for member in _session.park.patrols.members(group):
			if _hp[member.member] != ceili(member.hp):
				_hp[member.member] = ceili(member.hp)
				refresh = true
	_delay = delay
	_ready_cost = enough
	if refresh:
		show()
		queue_redraw()


func _draw() -> void:
	# Above the lower-right controls, below the map and route panel.
	var density := maxf(.1, get_viewport().get_screen_transform().get_scale().x)
	var factor := clampf(.79 + .21 / density, .94, 1.16)
	var at := size - Vector2(24, 112) - FRAME * factor
	draw_set_transform(at.round(), 0., Vector2.ONE * factor)
	_panel(Rect2(Vector2.ZERO, FRAME), Color("051a29ef"), BRASS, 8)
	_text(Vector2(13, 21), "Rangers", 16, PAPER)
	_text(Vector2(172, 20), "%d active" % (4 - _hp.count(0)), 14, MUTED, 71)
	for i in 4:
		var start := Vector2(14 + i * 59, 29)
		var fraction := float(_hp[i]) / Park.Patrols.MAX_HP
		var tint := AQUA if fraction > .5 else (Color("fdb668") if fraction > .25 else Color("ff7a65"))
		draw_rect(Rect2(start, Vector2(49, 8)), Color("304957"))
		if fraction > 0.:
			draw_rect(Rect2(start, Vector2(49. * fraction, 8)), tint)
		for mark in range(1, 5):
			draw_rect(Rect2(start + Vector2(mark * 10 - 1, 0), Vector2(1, 8)), INK)
	var ready_now := _ready_cost and _delay <= 0.
	var key_color := GOLD if ready_now else MUTED
	_panel(Rect2(13, 46, 37, 23), Color("143644"), key_color, 4)
	_text(Vector2(13, 63), "Tab", 14, key_color, 37)
	_text(Vector2(56, 63), "•  Counter", 15, PAPER if ready_now else MUTED)
	_text(Vector2(146, 62), "%d%% stamina" % roundi(Park.COUNTER_COST * 100.), 14, GOLD if _ready_cost else Color("ff9177"), 97)
	if _delay > 0.:
		draw_rect(Rect2(58, 67, 74, 2), Color("304957"))
		draw_rect(Rect2(58, 67, 74 * clampf(1. - _delay / Park.COUNTER_DELAY, 0., 1.), 2), AQUA)

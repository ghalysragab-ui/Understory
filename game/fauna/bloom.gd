extends RefCounted
## A separate four-way arcade puzzle for an observed individual. Its layout
## depends on the journal identity and turns, never on the model or its pose.
const KEYS := [KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT]
const NAMES := ["Orchid", "Ember", "Tide", "Fern"]
const POINTS := [42, 18, 25, 22]
const RECHARGE := [4., 1.5, 2.75, 3.25]
const TURN_TIME := .38
const TIDE := 2
const FERN := 3
var remaining := 0.
var duration := 0.
var last := -1
var result := ""
var _turn := 0


func mark(subject: String, slot: int) -> int:
	var seed_value := subject.hash()
	var step := -1 if seed_value & 4 else 1
	return posmod(seed_value + step * (slot - _turn), 4)


func advance(seconds: float) -> void:
	remaining = maxf(0., remaining - seconds)


func turning() -> bool:
	return remaining > 0. and duration - remaining < TURN_TIME


func available(session) -> bool:
	var hp = session.world.player.health
	return (session._on_foot() and not session.camera.raised and not session.haul.busy()
		and not session._using_supply and not session.encounter.aiming and session.encounter.charge < 0.
		and hp.points > 0 and not (hp.rescued and hp.remaining > 0.))


func press(session, slot: int) -> void:
	if remaining > 0.:
		return
	var subject: String = session.panel._bloom_subject()
	if subject.is_empty():
		return
	var color := mark(subject, slot)
	# An arrow always belongs to the individual on the displayed compass.
	# Check the live sighting too, even within one HUD refresh interval.
	var focus: float = session.encounter.focus
	var animal = session.encounter.target(1., true)
	session.encounter.focus = focus
	var loss := 0
	if animal:
		loss = session.encounter.bloom_pulse(animal, subject, POINTS[color])
	elif subject.begins_with("river/"):
		loss = session.river.bloom_pulse(session, subject, POINTS[color])
	session.panel._refresh = 0.
	session.panel.queue_redraw()
	if loss <= 0:
		session.panel.clear_sighting()
		return
	last = color
	duration = RECHARGE[color]
	remaining = duration
	_turn = (_turn + 1) % 4
	result = "%s   −%d HP" % [NAMES[color], loss]
	var player = session.world.player
	if color == TIDE:
		var before: float = player.stamina
		player.stamina = minf(1., before + .35)
		if player.stamina >= player.RESUME_STAMINA:
			player.exhausted = false
		var gain := roundi((player.stamina - before) * 100.)
		if gain > 0:
			result += "   +%d%% sprint" % gain
	elif color == FERN:
		var hp = player.health
		var gain := mini(6, hp.MAX_HP - hp.points)
		if gain > 0:
			hp.points += gain
			session._health_dirty = true
			result += "   +%d life" % gain

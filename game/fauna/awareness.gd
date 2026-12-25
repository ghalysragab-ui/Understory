extends RefCounted
## A weak signal buys a short look. Only a close, converging or corroborated
## disturbance should interrupt the whole group. No reference to the player.
const H := preload("res://fauna/habitats.gd")
enum { SIGHT, STEP, SCENT }
var point := Vector3.INF
var until := -1.
var pursuer: Node3D
var _last := -100.
var _since := -100.
var _last_step := -100.
var _last_seen := -100.
var _seen_at := Vector3.INF
var _closing := 0.
var _steps := 0
var _patience := 1.


func initialise(a):
	# A calm adult ape can watch for longer than a juvenile or a small bird.
	# temper is stable across streaming, with no new population RNG draws.
	_patience = 1. / a.temper
	if a.kind in [H.CHIMP, H.GORILLA] or a.kind in H.PRIMATES or a.kind in [H.ELEPHANT, H.BUFFALO]:
		_patience *= 1.48
	elif a.kind in H.SMALL or a.kind in H.FROGS or a.kind in H.FISH:
		_patience *= .53
	elif a.kind in H.BIRDS:
		_patience *= .78
	elif a.kind in H.SNAKES or a.kind in [H.TORTOISE, H.PANGOLIN, H.TREE_PANGOLIN]:
		_patience *= 1.25


func clear():
	point = Vector3.INF
	until = -1.
	_last = -100.
	_last_seen = -100.
	_last_step = -100.
	_steps = 0
	_closing = 0.


func pausing(a) -> bool:
	return (
		until > a._age and a.state in [a.REST, a.FORAGE]
		and a._arc <= 0. and not a._hop and not a.mind.hunt.rushing
		and a.mind.hunt.duration <= 0.
	)


# During escape, look back for the individual that was actually seen.
# No second population scan, no updates when it passes behind a trunk.
func check_chase(a):
	if not is_instance_valid(pursuer):
		return
	if (
		pursuer.dead or not pursuer.visible or pursuer.is_queued_for_deletion()
		or a._memory <= 0. or pursuer.mind.hunt.quarry != a
	):
		pursuer = null
		return
	if not pursuer.mind.hunt.rushing or a._age - a._last_notice < .22:
		return
	if a.mind._attention(a, pursuer._ear()):
		a._notice(pursuer.position, false, true)


# Only visible movement contributes to approach distance.
func cue(a, where: Vector3, channel: int, urgent: bool, moving := false):
	if a.state not in [a.REST, a.FORAGE] or urgent:
		a._notice(where, false, moving)
		return
	var now: float = a._age
	if now - _last > 2.4 or (
		point.is_finite() and a.position.direction_to(point).dot(a.position.direction_to(where)) < .28
	):
		clear()
		_since = now
		until = now + .42 + .84 * _patience
	_last = now
	point = where
	if channel == SIGHT:
		if now - _last_seen < .65:
			# Compare successive sightings from the same origin. Walking
			# closer to a motionless observer is not evidence of a chase.
			var gain: float = a.position.distance_to(_seen_at) - a.position.distance_to(where)
			_closing = maxf(0., _closing + gain)
		else:
			_closing = 0.
		_last_seen = now
		_seen_at = where
	elif channel == STEP and now - _last_step > .16:
		_steps = 1 if now - _last_step > 1.45 else _steps + 1
		_last_step = now
	var margin := _patience * (.72 if a.young else 1.)
	var approaching := _closing > clampf(.065 * H.SIGHT[a.kind] * margin, .13, .92)
	var confirmed := now - _last_step < .92 and now - _last_seen < .48
	var repeated := now - _last_step < .7 and _steps >= (3 if margin > 1.18 else 2)
	if approaching or confirmed or repeated:
		a._notice(where, false, moving or approaching)
		return
	# Still or receding visitors eventually lose the animal's attention.
	# A new step or real advance can still provoke a second look.
	if now >= until and now - _since > 2. and (channel == STEP or _closing > .08):
		until = now + .57 * margin
		_since = now

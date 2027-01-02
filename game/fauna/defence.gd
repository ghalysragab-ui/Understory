extends RefCounted
## One short defensive response at a time. Hunting and food selection never
## receive a player reference. A charge uses one bearing taken after warning.
const H := preload("res://fauna/habitats.gd")
enum { IDLE, DISPLAY, RUSH, RECOVER, RECOIL, STOMP }
# Personal space, contact distance, chance of a stand and health points.
# Ape contact includes the extended knuckle and the player capsule.
# Group members alert one another but only one adult commits to a stand.
const PROFILE := {
	H.GORILLA: Vector4(10.4, 1.94, 1., 62),
	H.CHIMP: Vector4(9.9, 1.63, 1., 44),
	H.ELEPHANT: Vector4(11., 1.57, 1., 100),
	H.BUFFALO: Vector4(6.4, 1.65, .78, 54),
	H.GIANT_HOG: Vector4(5.2, 1.26, .57, 36),
	H.HOG: Vector4(4.3, 1.02, .37, 22),
	H.BABOON: Vector4(4.6, 1., .48, 19),
	H.LEOPARD: Vector4(4.2, 1.29, .36, 37),
	H.GOLDEN_CAT: Vector4(2.8, .82, .22, 20),
	H.CIVET: Vector4(2.1, .74, .13, 15),
	H.MONITOR: Vector4(2.3, .86, .21, 16),
	H.PYTHON: Vector4(2.1, 1.32, .24, 23),
	H.COBRA: Vector4(1.6, .87, .32, 26),
	H.VIPER: Vector4(1.4, .69, .38, 27),
	H.MAMBA: Vector4(1.7, .91, .23, 24)
}
const APES := [H.CHIMP, H.GORILLA]
const PROTECTORS := [H.CHIMP, H.GORILLA, H.ELEPHANT, H.BUFFALO, H.GIANT_HOG, H.HOG, H.BABOON]
const RECOVERY := .48
const STAMP_TIME := .66
const SCAN_TIME := .09
var subject: Node3D
var phase := IDLE
var elapsed := 0.
var _scan := 0.
var _cooldown := 0.
var _duration := 0.
var _direction := Vector3.ZERO
var _remaining := 0.
var _start_gap := 0.
var _reach := 0.
var _effort := 0.
var _planted := false


func cancel():
	if phase == IDLE:
		return
	if is_instance_valid(subject) and not subject.dead:
		subject.defence = null
		if subject.kind in APES:
			subject.rig.defending = 0.
			subject.rig.striking = 0.
		elif subject.kind == H.ELEPHANT:
			subject.rig.defence_pose(0., 0., 0., 0.)
		# WATCH with an expired wait enters the normal escape planner on
		# the next tick, including route choice and threat memory.
		subject.speed = 0.
		subject._wait = 0.
		subject._compression = 0.
	subject = null
	phase = IDLE
	_cooldown = 3.5


func _family_at_risk(a, visitor: Vector3) -> bool:
	if a.kind not in PROTECTORS:
		return false
	for child in a.group:
		if not is_instance_valid(child) or not child.young or child.dead:
			continue
		var gap: float = child.position.distance_to(visitor)
		var limit := 5.5 if a.kind == H.ELEPHANT else 5. if a.kind in APES else 3.6
		if gap > limit or a._occluded(a._ear(), child._ear()):
			continue
		if child._flinch_left > 0. or gap < 1.3 or _aware(child) or _aware(a):
			return true
	return false


func _aware(a) -> bool:
	return a._age - a._seen_visitor < .32 or a._age - a._heard_visitor < .62


# Give the family room to leave first. Only continued movement toward a
# resident counts, never the resident's movement toward a quiet observer.
func _pressing(a, pos: Vector3, velocity: Vector3, gap: float, radius: float) -> bool:
	var approach := velocity.dot(pos.direction_to(a.position))
	if approach <= .35 or (gap > 1.35 and not _aware(a)):
		a._last_advance = -100.
		return false
	if a.kind not in PROTECTORS:
		return gap < .52 * radius or (gap < .82 * radius and a._pressure > .3) or (gap < .89 * radius and approach > 4.)
	if a._age - a._last_advance > .23:
		a._crowded_since = a._age
	a._last_advance = a._age
	if a.kind in APES:
		# Recognise a sustained advance before the escape planner has run
		# far enough to carry the whole troop outside the response radius.
		if approach > 4. or gap < 3.35:
			return true
		var pursued: bool = a.state == a.FLEE and a._age - a._crowded_since >= .18
		return pursued and (gap < .91 * radius or a._pressure >= .4)
	var close := 3.85 if a.kind == H.ELEPHANT else 2.48
	if gap < close:
		return true
	# A retreat cut short, a charge toward the group, or a repeated
	# approach after a warning can turn an escape into a defensive rush.
	return (approach > 4. and gap < .86 * radius) or (
		a.state == a.FLEE and a._age - a._crowded_since >= .23
		and (gap < .83 * radius or a._pressure >= .4)
	)


func _visible(a, visitor: Vector3) -> bool:
	var height := minf(1., H.HEIGHT[a.kind] * a.size)
	return not a._occluded(a._ear(), visitor + Vector3.UP * height * .82)


func update(wildlife, dt: float):
	_cooldown = maxf(0., _cooldown - dt)
	var player = wildlife.forest.player
	if not wildlife.defence_enabled or player.flying:
		cancel()
		return
	if phase != IDLE:
		if not is_instance_valid(subject) or subject.dead or subject not in wildlife.active or subject.is_queued_for_deletion():
			cancel()
		return
	_scan -= dt
	if _cooldown > 0. or _scan > 0.:
		return
	_scan = SCAN_TIME
	var pos: Vector3 = player.position
	var velocity: Vector3 = player.velocity.slide(Vector3.UP)
	var best := INF
	var responder
	for a in wildlife.active:
		var dist: float = a.position.distance_squared_to(pos)
		if dist > 121. or a.kind not in PROFILE or a.young or a.dead or a.is_queued_for_deletion():
			continue
		var profile: Vector4 = PROFILE[a.kind]
		var gap := sqrt(dist)
		if gap > profile.x or a._age < a.stand_after or a._arc > 0. or (a._hop and a._hop.phase >= 0.):
			continue
		var fresh: bool = a._flinch_left > 0.
		var guarding := _family_at_risk(a, pos)
		var pressing := _pressing(a, pos, velocity, gap, profile.x)
		if not (fresh or guarding or pressing) or not _visible(a, pos):
			continue
		# One decision per encounter. Repeated proximity checks must
		# not convert an unlikely stand into a certain one.
		if profile.z < 1. and a._rng.randf() >= profile.z * (1. if fresh or guarding else .75):
			a.stand_after = a._age + 18. * a.temper
			a._notice(pos, false, true)
			continue
		var score := gap - (6. if fresh else 3. if guarding else 0.)
		# When several adults can stand, prefer the one with a clear
		# approach. Avoid sending a parent straight through the youngster.
		if a.kind in PROTECTORS and a.group.size() > 1 and not a.nav.corridor(a, a.position, pos):
			score += 12.
		if score < best:
			best = score
			responder = a
	if responder:
		_begin(wildlife, responder, pos)


func _begin(wildlife, a, pos: Vector3):
	subject = a
	var rest := 9. if a.kind in PROTECTORS else 18.
	if a.kind in APES:
		rest = 6.5
	a.stand_after = a._age + rest * a.temper
	_planted = false
	phase = DISPLAY
	elapsed = 0.
	_effort = 0.
	_duration = .91
	_start_gap = a.position.distance_to(pos)
	_reach = PROFILE[a.kind].y * a.natural_size
	if a.kind in APES:
		# Someone running at the group used to be behind the defender by
		# the end of its full display. Shorten the warning as the gap closes.
		var velocity: Vector3 = wildlife.forest.player.velocity
		var closing := velocity.slide(Vector3.UP).dot(pos.direction_to(a.position))
		_duration = 1.08 if a.kind == H.GORILLA else .96
		if closing > .35:
			_duration = clampf((_start_gap - _reach) / closing, .42, _duration)
	if a.kind == H.ELEPHANT:
		_duration = 1.48
		_reach = (a.rig.scale * a.rig.STAMP).length()
	a.defence = self
	a._notice(pos, false, true)
	a._warn_group()
	a.nav.invalidate()
	a._hop = null
	a.speed = 0.
	a.state = a.WATCH
	a._wait = _duration
	wildlife.warning.emit(a.kind)


func _recover(a):
	phase = RECOVER
	elapsed = 0.
	a.speed = 0.


func _stamp(a, pos: Vector3):
	if elapsed < STAMP_TIME:
		return
	_planted = true
	_recover(a)
	# Use the same planted foot as the rig. No tracking after takeoff.
	var foot: Vector3 = a.rig.to_global(a.rig.STAMP)
	var offset := (pos - foot).slide(Vector3.UP)
	if offset.length() > .38 + .42 * a.rig.scale.x or absf(foot.y - pos.y) > .62:
		return
	if absf(pos.y - a._floor(pos).y) > .42 or not _visible(a, pos) or not a.nav.corridor(a, a.position, pos):
		return
	a.forest.wildlife.contact.emit(a.kind, int(PROFILE[a.kind].w))


func _impact(a, pos: Vector3) -> bool:
	var delta: Vector3 = pos - a.position
	if a.kind == H.ELEPHANT:
		if delta.slide(Vector3.UP).length() > _reach + .08:
			return false
		phase = STOMP
		elapsed = 0.
		a.speed = 0.
		return true
	if delta.length_squared() > _reach * _reach:
		return false
	# A sidestep behind the resident, standing above it, a trunk, even
	# a thin low barrier between feet and nose can all prevent contact.
	if delta.length() > .2 and _direction.dot(delta.normalized()) < .45:
		return false
	if absf(pos.y - a._floor(pos).y) > .42 or not a.nav.corridor(a, a.position, pos):
		return false
	_recover(a)
	_effort = 1.
	a.forest.wildlife.contact.emit(a.kind, int(PROFILE[a.kind].w))
	return true


# Successful defence startles only the resident that made contact. The
# contact signal is synchronous, so this cannot select a passing neighbour.
func turn_away(kind: int) -> bool:
	if phase != RECOVER or elapsed != 0. or not is_instance_valid(subject) or subject.kind != kind:
		return false
	phase = RECOIL
	var a = subject
	a.react_to_encounter(a.forest.player.position, 11.)
	a.stand_after = maxf(a.stand_after, a._age + 32.)
	_remaining = clampf(.70 * _reach, .44, 1.36)
	return true


func _recoil(a, dt: float) -> void:
	# Retrace the last few steps with a quick weight shift. Check each
	# short stride against the floor, roots and the rest of the family.
	var t := elapsed / RECOVERY
	var prev := (elapsed - dt) / RECOVERY
	var travel := _remaining * (smoothstep(.03,.84,t) - smoothstep(.03,.84,prev))
	var distance := 0.
	while travel > .0001:
		var stride := minf(.09, travel)
		var step: Vector3 = a._floor(a.position - _direction * stride)
		if not a._step_clear(step, a.position, stride):
			_remaining = 0.
			break
		a.position = step
		distance += stride
		travel -= stride
	a._phase -= distance * TAU / (H.STRIDE[a.kind] * a.size)
	a.speed = distance / maxf(dt,.0001)
	_effort = 1. - smoothstep(0., .39, t)
	a._compression = .5 * sin(PI * clampf(t,0.,1.))
	if t >= 1.:
		cancel()


func _rush(a, dt: float, pos: Vector3):
	if _impact(a, pos):
		return
	var pace: float = H.BURST[a.kind] * a.natural_size
	var acceleration: float = H.ACCEL[a.kind]
	if a.kind in APES:
		acceleration *= 1.42
	a.speed = move_toward(a.speed, pace, dt * acceleration)
	var travel := minf(_remaining, dt * a.speed)
	while travel > .0001:
		var stride := minf(.1, travel)
		var step: Vector3 = a._floor(a.position + _direction * stride)
		if not a._step_clear(step, a.position, stride):
			_recover(a)
			return
		a.position = step
		var running := smoothstep(H.PACE[a.kind], H.BURST[a.kind], a.speed / a.natural_size)
		var extension := lerpf(1., H.EXTENSION[a.kind], running)
		a._phase += stride * TAU / (H.STRIDE[a.kind] * a.size * extension)
		_remaining -= stride
		travel -= stride
		if _impact(a, pos):
			return
	if _remaining <= .001 or elapsed >= (2.95 if a.kind == H.ELEPHANT else 1.6):
		_recover(a)


func move(a, dt: float):
	_advance(a, dt)
	# Feed the hand solver before the model draws this tick’s pose.
	if a.kind in APES and a == subject:
		a.rig.striking = _effort


func _advance(a, dt: float):
	elapsed += dt
	if phase == RECOIL:
		_recoil(a, dt)
		return
	if phase == RECOVER:
		if elapsed >= RECOVERY:
			cancel()
			return
		_effort = 1. - smoothstep(0., RECOVERY, elapsed)
		a._compression = .36 * sin(PI * elapsed / RECOVERY)
		return
	var pos: Vector3 = a.forest.player.position
	if phase == STOMP:
		_stamp(a, pos)
		return
	var diff: Vector3 = pos - a.position
	if diff.length() > _start_gap + .92 or not _visible(a, pos):
		cancel()
		return
	# Losing the visitor in dense leaves during the display ends the
	# confrontation. After the rush starts the bearing is already fixed.
	if phase == DISPLAY and elapsed >= _duration and not _aware(a) and diff.length() > 1.35:
		var visitor = a.forest.player
		if "camera" in visitor and a.forest.flora.concealment(pos, visitor.camera.position.y, a._ear()) > .65:
			cancel()
			return
	_effort = 1. - smoothstep(_reach, _reach + 1.1, diff.length())
	if phase == RUSH:
		_rush(a, dt, pos)
		return
	var heading: float = a._heading(diff)
	var t := minf(1., elapsed / _duration)
	if a.kind == H.ELEPHANT:
		# Line up the off-centre foot while the trunk is still raised.
		heading -= a._heading(a.rig.STAMP) * smoothstep(.69, 1., t)
	var turn: float = H.TURN[a.kind] * (1.32 if a.kind in APES else 1.)
	a.rotation.y = rotate_toward(a.rotation.y, heading, turn * dt)
	_effort *= smoothstep(.80, 1., t)
	if a.kind in APES:
		a.rig.defending = t
	a._compression = .48 * smoothstep(.72, .96, t)
	if elapsed >= _duration:
		if absf(angle_difference(a.rotation.y, heading)) > .35:
			cancel()
			return
		_direction = Vector3.FORWARD.rotated(Vector3.UP, a.rotation.y)
		_remaining = maxf(0., minf(_start_gap, diff.slide(Vector3.UP).length()) - .77 * _reach)
		if a.kind == H.ELEPHANT:
			_direction = diff.slide(Vector3.UP).normalized()
		phase = RUSH
		elapsed = 0.
		if a.kind in APES:
			a.rig.defending = 0.


func pose(a):
	if a.kind == H.ELEPHANT:
		var display := clampf(elapsed / _duration, 0., 1.) if phase == DISPLAY else 0.
		var charge := smoothstep(.79, 1., display) if phase == DISPLAY else 1.
		var lift := 0.
		var landing := 0.
		var plant := 0.
		if phase == STOMP:
			plant = smoothstep(0., .38, elapsed)
			lift = plant * (1. - smoothstep(.48, STAMP_TIME, elapsed))
		if phase == RECOVER:
			charge = 1. - smoothstep(0., RECOVERY, elapsed)
			if _planted:
				plant = 1. - smoothstep(.12, .44, elapsed)
				landing = smoothstep(0., .07, elapsed) * (1. - smoothstep(.07, .4, elapsed))
		a.rig.defence_pose(display, charge, lift, landing, plant)
	elif a.kind in [H.LEOPARD, H.GOLDEN_CAT, H.CIVET]:
		var display := sin(PI * elapsed / _duration) if phase == DISPLAY else 0.
		a.rig._jaw.rotation.x -= .32 * display + .46 * _effort
		a.rig._neck.rotation.x -= .19 * display + .23 * _effort
		for ear in a.rig._ears:
			ear.rotation.x -= .41 * display + .12 * _effort

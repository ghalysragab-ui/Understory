extends RefCounted
## One short defensive response at a time. Hunting and food selection never
## receive a player reference. A charge uses one bearing taken after warning.
const H := preload("res://fauna/habitats.gd")
enum { IDLE, DISPLAY, RUSH, RECOVER, RECOIL }
# Personal space, contact distance, chance of a stand and health points.
# Ape contact includes the extended knuckle and the player capsule.
# The two apes also defend nearby youngsters.
const PROFILE := {
	H.GORILLA: Vector4(5.3, 1.94, 1., 42),
	H.CHIMP: Vector4(4.8, 1.63, 1., 29),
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
const RECOVERY := .48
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


func cancel():
	if phase == IDLE:
		return
	if is_instance_valid(subject) and not subject.dead:
		subject.defence = null
		if subject.kind in APES:
			subject.rig.defending = 0.
			subject.rig.striking = 0.
		# WATCH with an expired wait enters the normal escape planner on
		# the next tick, including route choice and threat memory.
		subject.speed = 0.
		subject._wait = 0.
		subject._compression = 0.
	subject = null
	phase = IDLE
	_cooldown = 3.5


func _family_at_risk(a, visitor: Vector3) -> bool:
	if a.kind not in APES:
		return false
	for child in a.group:
		if not is_instance_valid(child) or not child.young or child.dead:
			continue
		if child.position.distance_squared_to(visitor) < 3.2 * 3.2 and not a._occluded(a._ear(), child._ear()):
			return true
	return false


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
	_scan = .09
	var pos: Vector3 = player.position
	var best := INF
	var responder
	for a in wildlife.active:
		var dist: float = a.position.distance_squared_to(pos)
		if dist > 36. or a.kind not in PROFILE or a.young or a.dead or a.is_queued_for_deletion():
			continue
		var profile: Vector4 = PROFILE[a.kind]
		var gap := sqrt(dist)
		if gap > profile.x or a._age < a.stand_after or a._arc > 0. or (a._hop and a._hop.phase >= 0.):
			continue
		# Only an advance by the visitor counts. Passing quietly or
		# standing still while a resident walks by is safe.
		var approaching: float = player.velocity.slide(Vector3.UP).dot(pos.direction_to(a.position))
		var fresh: bool = a._flinch_left > 0.
		var guarding := _family_at_risk(a, pos)
		var pressing: bool = approaching > .35 and (
			gap < .52 * profile.x or (gap < .82 * profile.x and a._pressure > .3)
			or (gap < .89 * profile.x and approaching > 4.)
		)
		if not (fresh or guarding or pressing) or not _visible(a, pos):
			continue
		# One decision per encounter. Repeated proximity checks must
		# not convert an unlikely stand into a certain one.
		a.stand_after = a._age + 18. * a.temper
		if profile.z < 1. and a._rng.randf() >= profile.z * (1. if fresh else .75):
			a._notice(pos, false, true)
			continue
		var score := gap - (6. if fresh else 3. if guarding else 0.)
		if score < best:
			best = score
			responder = a
	if responder:
		_begin(wildlife, responder, pos)


func _begin(wildlife, a, pos: Vector3):
	subject = a
	phase = DISPLAY
	elapsed = 0.
	_effort = 0.
	_duration = 1.32 if a.kind == H.GORILLA else 1.17 if a.kind == H.CHIMP else .91
	_reach = PROFILE[a.kind].y * a.natural_size
	_start_gap = a.position.distance_to(pos)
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


func _impact(a, pos: Vector3) -> bool:
	var delta: Vector3 = pos - a.position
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
	a.speed = move_toward(a.speed, pace, dt * H.ACCEL[a.kind])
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
	if _remaining <= .001 or elapsed >= 1.12:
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
	var diff: Vector3 = pos - a.position
	if diff.length() > _start_gap + .92 or not _visible(a, pos):
		cancel()
		return
	_effort = 1. - smoothstep(_reach, _reach + 1.1, diff.length())
	if phase == RUSH:
		_rush(a, dt, pos)
		return
	var heading: float = a._heading(diff)
	a.rotation.y = rotate_toward(a.rotation.y, heading, H.TURN[a.kind] * dt)
	var t := minf(1., elapsed / _duration)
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
		phase = RUSH
		elapsed = 0.
		if a.kind in APES:
			a.rig.defending = 0.


func pose(a):
	if a.kind in [H.LEOPARD, H.GOLDEN_CAT, H.CIVET]:
		var display := sin(PI * elapsed / _duration) if phase == DISPLAY else 0.
		a.rig._jaw.rotation.x -= .32 * display + .46 * _effort
		a.rig._neck.rotation.x -= .19 * display + .23 * _effort
		for ear in a.rig._ears:
			ear.rotation.x -= .41 * display + .12 * _effort

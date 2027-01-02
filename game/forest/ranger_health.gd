extends RefCounted
## One persistent slot per crew member. The shared effect uses fractions
## internally. The patrol and its saved records use HP in points.
const Bleeding := preload("res://fauna/bleeding.gd")
const Zones := preload("res://fauna/inner_zones.gd")
const LEGACY_MAX_HP := 100.
const MAX_HP := 300.
const REGEN := 2.
var counter_only := false
var _effect := {"health": 1., "progress": 0., "left": 0., "loss_rate": 0.}
var hp: float:
	get:
		return _effect.health * MAX_HP
var left: float:
	get:
		return _effect.left


func apply(points: float, color: int) -> void:
	if hp == 0. or not is_finite(points) or points <= 0. or hp - points == hp:
		return
	counter_only = false
	# The encounter has already applied the immediate color multiplier.
	var previous: float = _effect.progress
	_effect.progress += points / MAX_HP
	Bleeding.begin(_effect, previous, 0., Zones.rate_factor(color))
	if _effect.health <= .000001:
		_finish_effect()


func _finish_effect() -> void:
	_effect.progress = 0.
	_effect.left = 0.
	_effect.loss_rate = 0.
	_effect.erase("orb_active")
	if _effect.health <= .000001:
		_effect.health = 0.


func counter(points: int) -> void:
	if hp <= 0. or points <= 0:
		return
	_effect.health = maxf(0., hp - points) / MAX_HP
	if hp <= .000001:
		_finish_effect()
	elif left > 0.:
		_effect.left = minf(left, _effect.health / _effect.loss_rate)
	else:
		counter_only = true


func advance(dt: float, pursuing := false) -> void:
	if pursuing and counter_only:
		return
	if not is_finite(dt) or dt <= 0. or hp == MAX_HP or hp == 0.:
		return
	if left > 0.:
		var elapsed := minf(dt, left)
		Bleeding.advance(_effect, elapsed)
		if left > 0.:
			return
		_finish_effect()
		# Only the remainder of this frame can count toward recovery.
		dt -= elapsed
	# Only a new calendar day can replace a defeated crew member.
	if hp > 0.:
		_effect.health = minf(1., _effect.health + REGEN * dt / MAX_HP)


func snapshot() -> Dictionary:
	return {"counter_only": counter_only, "hp": hp, "max_hp": MAX_HP, "left": left,
		"progress": _effect.progress, "loss_rate": _effect.loss_rate, "orb_active": _effect.get("orb_active", false)}


static func valid(data) -> bool:
	if not data is Dictionary or not data.get("orb_active") is bool:
		return false
	for key in ["hp", "left", "progress", "loss_rate"]:
		if not data.get(key) is float or not is_finite(data[key]) or data[key] < 0.:
			return false
	if not data.get("counter_only", false) is bool or (data.get("counter_only", false) and data.left > 0.):
		return false
	# Untagged records use the original cap, including low and zero HP.
	var cap = data.get("max_hp", LEGACY_MAX_HP)
	if not cap is float or cap not in [LEGACY_MAX_HP, MAX_HP] or data.hp > cap:
		return false
	if data.left == 0.:
		return data.progress == 0. and data.loss_rate == 0. and not data.orb_active
	return (data.hp > 0. and data.hp < cap and data.progress > 0. and data.progress <= 1.
		and data.loss_rate > 0. and data.loss_rate <= 1.
		and data.left <= (Bleeding.duration(1.) if data.orb_active else Bleeding.RECOVERY_SECONDS))


func restore(data: Dictionary) -> void:
	if valid(data):
		counter_only = data.get("counter_only", false)
		_effect = {"health": data.hp / data.get("max_hp", LEGACY_MAX_HP), "left": data.left,
			"progress": data.progress, "loss_rate": data.loss_rate, "orb_active": data.orb_active}

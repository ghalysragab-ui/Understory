extends RefCounted
## The encounter's abstract score already accounts for equipment, the
## individual and species. Health belongs to the live encounter only.
const H := preload("res://fauna/habitats.gd")
const Zones := preload("res://fauna/inner_zones.gd")
const RECOVERY_SECONDS := 12.


static func duration(severity: float, stamina := .5) -> float:
	return 14. + 34. * severity + 9. * stamina


static func begin(t: Dictionary, previous_score: float, recovering: float, rate_scale := Zones.NORMAL_RATE) -> void:
	var health: float = t.get("health", 1. - previous_score - .08 * recovering)
	t.health = maxf(0., health - (t.progress - previous_score))
	var normal := rate_scale == Zones.NORMAL_RATE
	# A normal follow-up still costs immediate HP. It cannot cancel,
	# extend or multiply an existing orb's timed effect.
	if normal and t.get("orb_active", false) and t.left > 0.:
		t.left = minf(t.left, t.health / maxf(t.loss_rate, .000001))
		return
	var severity := clampf(t.progress, 0., 1.)
	# Rangers and river residents share the midpoint of the endurance curve.
	# Only forest wildlife has an entry in the species table.
	var stamina := .5
	if t.has("item") and t.item.kind < H.ENDURANCE.size():
		stamina = smoothstep(1., 4.2, H.ENDURANCE[t.item.kind])
	var window := duration(severity, stamina)
	t.loss_rate = rate_scale * severity * lerpf(.89, .77, stamina) / window
	# Shorten the duration only after computing the rate. Surviving
	# individuals leave the encounter when their timer runs out.
	if normal:
		window = minf(window, RECOVERY_SECONDS)
	else:
		t.orb_active = true
	t.left = minf(window, t.health / maxf(t.loss_rate, .000001))


static func advance(t: Dictionary, dt: float) -> void:
	# In older saves the encounter had only a countdown. Preserve both its
	# remaining duration and its original outcome when resuming that walk.
	if not t.has("health"):
		t.health = clampf(1. - t.progress, 0., 1.)
		t.loss_rate = t.health / maxf(t.left, .000001) if t.progress >= .57 else 0.
	var elapsed := minf(maxf(t.left, 0.), dt)
	t.left = maxf(0., t.left - elapsed)
	t.health = maxf(0., t.health - t.loss_rate * elapsed)
	if t.health <= .000001:
		t.health = 0.
		t.left = 0.
	if t.left <= 0.:
		t.erase("orb_active")


static func valid(t: Dictionary) -> bool:
	if not t.get("orb_active", false) is bool:
		return false
	if not t.has("health") and not t.has("loss_rate"):
		return not t.get("orb_active", false)
	return (t.get("health") is float and is_finite(t.health) and t.health >= 0. and t.health <= 1.
		and t.get("loss_rate") is float and is_finite(t.loss_rate) and t.loss_rate >= 0.)

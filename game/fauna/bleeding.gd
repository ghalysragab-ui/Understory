extends RefCounted
## The encounter's abstract score already accounts for equipment, the
## individual and species. Health belongs to the live encounter only.
const H := preload("res://fauna/habitats.gd")


static func begin(t: Dictionary, previous_score: float, recovering: float, rate_scale := 1.) -> void:
	var health: float = t.get("health", 1. - previous_score - .08 * recovering)
	t.health = maxf(0., health - (t.progress - previous_score))
	var severity := clampf(t.progress, 0., 1.)
	# River entries follow the forest roster. Their sheets have no
	# endurance rating, so use the midpoint of the same normalized curve.
	var stamina := smoothstep(1., 4.2, H.ENDURANCE[t.item.kind]) if t.item.kind < H.ENDURANCE.size() else .5
	var window := 14. + 34. * severity + 9. * stamina
	t.loss_rate = rate_scale * severity * lerpf(.89, .77, stamina) / window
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


static func valid(t: Dictionary) -> bool:
	if not t.has("health") and not t.has("loss_rate"):
		return true
	return (t.get("health") is float and is_finite(t.health) and t.health >= 0. and t.health <= 1.
		and t.get("loss_rate") is float and is_finite(t.loss_rate) and t.loss_rate >= 0.)

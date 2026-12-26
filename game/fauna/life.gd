extends RefCounted
## A resident's identity survives the removal of its animated body. The clock
## supplies elapsed cycling time, so changing the light cannot rewind age.
const H := preload("res://fauna/habitats.gd")
# Time from mobile young to adult, in 30-minute game days. Deliberately
# compressed. The order follows H.IDS. See docs/life.md.
const DAYS := [
	.5,
	.6,
	1.3,
	1.1,
	1.5,
	2.,
	2.1,
	3.5,
	2.6,
	3.6,
	.6,
	.8,
	2.,
	2.1,
	2.,
	3.,
	3.2,
	5.,
	4.,
	4.2,
	1.9,
	1.8,
	3.,
	3.1,
	1.8,
	2.,
	1.7,
	3.,
	3.5,
	12.,
	1.5,
	2.,
	1.5,
	1.6,
	2.4,
	2.7,
	3.5,
	5.5,
	10.,
	4.,
	3.392, 1.784, 1.274, 1.382, 3.014, 2.756, 2.216, 2.72, 2.534, 2.636,
	3.794, 2.57, 1.556, 1.796, 1.538, 1.442, 1.25, 1.196, 1.052, 1.202,
	0.632, 0.596, 0.608, 0.584, 0.746, 0.596, 0.764, 0.914, 0.71, 0.644,
	0.662, 0.62, 0.638, 0.71, 0.692, 0.842, 0.572, 0.776, 0.698, 0.704,
	0.926, 0.788, 3.224, 2.78, 4.16, 3.26, 3.86, 3.02, 4.84, 4.84,
	4.84, 4.84, 3.98, 1.07, 0.716, 0.644, 1.076, 0.638, 0.662, 1.898,
	1.61, 0.854, 6.0, 0.878, 6.0, 0.506, 0.584, 0.548, 0.512, 0.506,
	0.506, 0.5, 0.512, 0.506, 0.512, 0.566, 0.59, 0.524, 0.992, 0.944,
	0.854, 0.962, 11.
]
var individual: int
# Adult frame is inherited independently of current maturity. Parent IDs are
# unsigned 32-bit values, so -1 can denote an unknown founder.
var frame := 0.
var mother := -1
var father := -1
var female: bool
var progress: float
var stamp: float
var lost := false
var assigned := false
# Start and end in elapsed game days. This stays with the individual even
# while the family is outside the streamed forest.
var recovery := Vector2.ZERO


func _init(id: int, initial: float, elapsed: float):
	individual = id
	progress = clampf(initial, 0., 1.)
	stamp = elapsed
	female = bool(hash(id ^ 0x2378A) & 1)


# Each resident uses its seeded size draw once. Growth multiplies that
# frame, so two animals of the same age can remain visibly different.
static func build_scale(roll: float) -> float:
	return lerpf(.96, 1.04, roll)


static func inherit_scale(mother_scale: float, father_scale: float, child_id: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = child_id ^ 0x40CC75
	var inherited := lerpf(mother_scale, father_scale, rng.randf_range(.38, .62))
	# Siblings cluster around the two parental builds, with a small amount
	# of independent variation. Successive generations cannot drift in size.
	var spread := .009 * (rng.randf() + rng.randf() - 1.)
	return clampf(1. + .91 * (inherited - 1.) + spread, .96, 1.04)


static func now(world) -> float:
	if "clock" in world and world.clock and "elapsed_days" in world.clock:
		return world.clock.elapsed_days
	return 0.


func advance(kind: int, elapsed: float):
	progress = minf(1., progress + maxf(0., elapsed - stamp) / DAYS[kind])
	stamp = maxf(elapsed, stamp)


func limp_at(elapsed: float) -> float:
	if elapsed >= recovery.y:
		return 0.
	return 1. - smoothstep(recovery.x, recovery.y, elapsed)


func scale_at(kind: int) -> float:
	var first := 0.54
	if kind in [H.ELEPHANT, H.BUFFALO, H.HOG, H.GIANT_HOG, H.LEOPARD, H.GOLDEN_CAT, H.CHIMP, H.GORILLA]:
		first = 0.43
	elif kind in H.CANOPY or kind in [H.HERON, H.IBIS, H.OLIVE_IBIS]:
		first = 0.76
	elif kind in H.BIRDS:
		first = 0.4
	return lerpf(first, 1., 1. - pow(1. - progress, 1.52))

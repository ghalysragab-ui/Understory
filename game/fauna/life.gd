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
	4.
]
var individual: int
var female: bool
var progress: float
var stamp: float
var lost := false
var assigned := false


func _init(id: int, initial: float, elapsed: float):
	individual = id
	progress = clampf(initial, 0., 1.)
	stamp = elapsed
	female = bool(hash(id ^ 0x2378A) & 1)


static func now(world) -> float:
	if "clock" in world and world.clock and "elapsed_days" in world.clock:
		return world.clock.elapsed_days
	return 0.


func advance(kind: int, elapsed: float):
	progress = minf(1., progress + maxf(0., elapsed - stamp) / DAYS[kind])
	stamp = maxf(elapsed, stamp)


func scale_at(kind: int) -> float:
	var first := 0.54
	if kind in [H.ELEPHANT, H.BUFFALO, H.HOG, H.GIANT_HOG, H.LEOPARD, H.GOLDEN_CAT, H.CHIMP]:
		first = 0.43
	elif kind in H.CANOPY or kind in [H.HERON, H.IBIS, H.OLIVE_IBIS]:
		first = 0.76
	elif kind in H.BIRDS:
		first = 0.4
	return lerpf(first, 1., 1. - pow(1. - progress, 1.52))

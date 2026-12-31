extends RefCounted
## A reproductive pair supplies a nursery place. When an adult disperses
## the next brood can take that place. Reconstruct directly from elapsed
## days so a long absence needs no simulated ticks or extra save records.
const Life := preload("res://fauna/life.gd")
enum { TETRA, TIGER, ELEPHANTNOSE, HIPPO, NILE }
# Mobile young to adult, then the interval between broods in game days.
const GROW := [1.25, 3., 2., 10., 8.]
const INTERVAL := [4., 9., 6., 16., 36.]
const FIRST_SIZE := [.53, .43, .51, .54, .36]
var kind: int
var individual: int
var female: bool
var adult_scale: float
var progress := 1.
var mother_id := -1
var father_id := -1
var mother_scale: float
var father_scale: float
var born := -INF
var next_birth := INF
var _slot: int
var _first: float


static func founder(species: int, id: int, dam: bool):
	var adult = new()
	adult.kind = species
	adult.individual = id
	adult.female = dam
	adult.adult_scale = Life.build_scale((hash(id ^ 0x47593) & 65535) / 65535.)
	return adult


static func brood(dam, sire, slot: int, first: float, now: float):
	if not dam.female or sire.female or dam.kind != sire.kind or dam.individual == sire.individual:
		return null
	if dam.progress < 1. or sire.progress < 1. or first > now:
		return null
	var family = new()
	family.kind = dam.kind
	family.mother_id = dam.individual
	family.father_id = sire.individual
	family.mother_scale = dam.adult_scale
	family.father_scale = sire.adult_scale
	family._slot = slot
	family._first = first
	family.advance(now)
	return family


# Only the young that survive to join a school or occupy a stretch of
# river are represented. Their adult breeders live outside the active
# school or patrol. Stagger cohorts within a school, keeping siblings close.
static func nursery(species: int, reach: int, slot: int, now: float):
	var family := hash([species, reach, slot / 4])
	var dam = founder(species, hash([family, 0]), true)
	var sire = founder(species, hash([family, 1]), false)
	var offset := ((hash([family, 2]) & 65535) + .5) / 65536.
	# The original occupants are already adult at the beginning of a walk.
	var first: float = -GROW[species] - offset * (INTERVAL[species] - GROW[species])
	return brood(dam, sire, slot, first, now)


func advance(now: float) -> void:
	if mother_id == -1:
		return
	if born == -INF or now >= next_birth or now < born:
		var cycle := floori((now - _first) / INTERVAL[kind] + .000000001)
		born = _first + cycle * INTERVAL[kind]
		next_birth = born + INTERVAL[kind]
		individual = hash([mother_id, father_id, _slot, cycle])
		female = bool(hash(individual ^ 0x2378A) & 1)
		adult_scale = Life.inherit_scale(mother_scale, father_scale, individual)
	progress = clampf((now - born) / GROW[kind], 0., 1.)


# Local population identities are stable across streaming and Continue.
# The species occupies the upper bits so mixed shoals cannot collide.
func key() -> int:
	return (kind << 32) | (individual & 0xffffffff)


func refill_at(now: float) -> float:
	return next_birth if is_finite(next_birth) else now + INTERVAL[kind]


func growth() -> float:
	return lerpf(FIRST_SIZE[kind], 1., 1. - pow(1. - progress, 1.52))

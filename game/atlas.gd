extends RefCounted
## Trail observations are independent of wildlife sightings. A walk can
## switch routes freely. Only the current stop's short dwell is transient.
const Country := preload("res://forest/country.gd")
const Finishes := preload("res://gear_finishes.gd")
const CAP := 65
const TITLES := ["First footsteps", "Fern walker", "River scout", "Grove keeper",
	"Forest guide", "Night traveller", "Canopy ranger", "Basin explorer", "Ituri elder", "Trail master",
	"Valley warden", "Forest guardian", "Ituri legend"]
const RANKS := [1, 3, 6, 10, 15, 21, 28, 35, 42, 50, 55, 60, CAP]
const POCKETS := [32, 36, 40, 44, 48, 50, 53, 58, 63]
const ROUTES := ["Copper loop", "Rain on stone", "Night lilies", "The high ledge",
	"Raffia marsh", "Reed passage", "Western basin", "Crown traverse"]
const DESCRIPTION := [
	"Trace the lantern trail to the hall of tall trees.",
	"Cross the ford to hear the first rain on granite.",
	"Watch moonlight gather over the western pond.",
	"Climb out of the valley into the exposed forest.",
	"Find the palms where the river spills into shade.",
	"Follow the western bank to the hippo pools.",
	"Travel past the vines to the mineral clearing.",
	"Cross the outer basin to the northern heights."
]
# New chapters open through exploration, regardless of how XP was earned.
const REQUIRED := [0, 0, 1, 1, 2, 3, 4, 5]
const PAY := [45, 60, 85, 105, 130, 165, 220, 480]
const XP := [150, 200, 265, 330, 425, 565, 725, 1650]
enum { STOP, LOW, SHOWER, MOON, SUNRISE, REST }
const ACTION := ["Stand still", "Hold C and stay still", "Stand in rain · J", "Night · 4", "Dawn · 1", "Listen quietly"]
const DWELL := [1., 1.8, 1.5, 1.5, 1.5, 3.]
# Name, map location, observation, range in metres.
const STOPS := [
	[["Lantern bend", Vector2(-1.75,25), STOP, 3.5],
	 ["Split root", Vector2(-13,9), LOW, 5.],
	 ["Mbau Hall", Vector2(-22,12), REST, 6.]],
	[["The fork", Vector2(-13,9), STOP, 5.],
	 ["Storm gap", Vector2(19,-18), SHOWER, 7.],
	 ["Sunbreak", Vector2(39,-17), REST, 8.]],
	[["Ginger trail", Vector2(-55,16), LOW, 7.],
	 ["Flooded grove", Vector2(-79,35), STOP, 9.],
	 ["Lily pond", Vector2(-36,41), MOON, 8.]],
	[["Sunbreak", Vector2(39,-17), STOP, 8.],
	 ["East ridge", Vector2(87,10), SUNRISE, 12.],
	 ["North cascade", Vector2(4,-94), REST, 14.]],
	[["East ridge", Vector2(87,10), STOP, 10.],
	 ["Raffia swamp", Vector2(88,144), SHOWER, 13.],
	 ["Vine ravine", Vector2(165,-44), LOW, 12.]],
	[["Lily pond", Vector2(-36,41), STOP, 8.],
	 ["South trail", Vector2(-64,184), LOW, 17.],
	 ["Reed Pool", Country.LANDMARKS["Reed Pool"], REST, 21.]],
	[["Flooded grove", Vector2(-79,35), LOW, 10.],
	 ["Mineral lick", Vector2(-158,-50), STOP, 13.],
	 ["West pond", Vector2(-260,-85), MOON, 10.],
	 ["Granite dome", Vector2(-137,-149), SUNRISE, 16.]],
	[["Granite dome", Vector2(-137,-149), STOP, 16.],
	 ["Upper grove", Vector2(-420,-470), SHOWER, 21.],
	 ["Amber Gorge", Country.LANDMARKS["Amber Gorge"], LOW, 26.],
	 ["Crown Rock", Country.LANDMARKS["Crown Rock"], SUNRISE, 30.]]
]
var active := -1
var claimed := 1
var cleared := 0
var step := [0,0,0,0,0,0,0,0]
var last_day := [-1,-1,-1,-1,-1,-1,-1,-1]
var dwell := 0.


static func rank(level: int) -> int:
	for i in range(RANKS.size() - 1, 0, -1):
		if level >= RANKS[i]:
			return i
	return 0


static func pockets(level: int) -> int:
	var result := 0
	for n in POCKETS:
		if level >= n:
			result += 2
	return result


static func grant(level: int) -> int:
	if level < 2:
		return 0
	return 15 + 5 * rank(level) + (10 * rank(level) if level in RANKS else 0)


func due(level: int) -> int:
	var total := 0
	for i in range(claimed + 1, mini(CAP, level) + 1):
		total += grant(i)
	return total


func done(i: int) -> bool:
	return bool(cleared & (1 << i))


func count() -> int:
	var total := 0
	for i in ROUTES.size():
		total += int(done(i))
	return total


func eligible(i: int, day: int) -> bool:
	return i >= 0 and i < ROUTES.size() and count() >= REQUIRED[i] and last_day[i] < day


func select(i: int, day: int) -> bool:
	if i != -1 and not eligible(i, day):
		return false
	active = i
	dwell = 0.
	return true


func current() -> Array:
	return STOPS[active][step[active]] if active >= 0 else []


func reward(i: int, values: Array) -> int:
	return roundi(.4 * values[i]) if done(i) else values[i]


func matches(action: int, low: bool, rain: float, hour: float) -> bool:
	match action:
		LOW: return low
		SHOWER: return rain > .08
		MOON: return hour >= 20. or hour < 5.
		SUNRISE: return hour >= 5. and hour < 8.
	return true


# No partial seconds in saves. A full stop immediately advances the cursor,
# so a later call cannot pay twice for that observation.
func advance(dt: float, clock, here: Vector2, still: bool, low: bool, rain: float) -> Dictionary:
	if active < 0 or last_day[active] >= clock.day:
		dwell = 0.
		return {}
	var stop := current()
	var act: int = stop[2]
	if not still or here.distance_to(stop[1]) > stop[3] or not matches(act, low, rain, clock.hour):
		dwell = 0.
		return {}
	dwell += minf(dt, .2)
	if dwell + .000001 < DWELL[act]:
		return {}
	dwell = 0.
	var i := active
	step[i] += 1
	if step[i] < STOPS[i].size():
		return {"label": stop[0], "credits": 0, "xp": 0}
	var result := {"label": ROUTES[i], "first": not done(i), "credits": reward(i, PAY), "xp": reward(i, XP)}
	last_day[i] = clock.day
	cleared |= 1 << i
	active = -1
	step[i] = 0
	return result


func snapshot() -> Dictionary:
	return {"active":active, "claimed":claimed, "cleared":cleared, "step":step.duplicate(), "last":last_day.duplicate()}


static func valid(data) -> bool:
	if not data is Dictionary or not data.get("active") is int or data.active < -1 or data.active >= ROUTES.size():
		return false
	if not data.get("claimed") is int or data.claimed < 1 or data.claimed > CAP:
		return false
	if not data.get("cleared") is int or data.cleared < 0 or data.cleared >= (1 << ROUTES.size()):
		return false
	for field in ["step", "last"]:
		if not data.get(field) is Array or data[field].size() != ROUTES.size():
			return false
	var finished := 0
	for i in ROUTES.size():
		finished += int(bool(data.cleared & (1 << i)))
	for i in ROUTES.size():
		if not data.step[i] is int or data.step[i] < 0 or data.step[i] >= STOPS[i].size():
			return false
		if not data.last[i] is int or data.last[i] < -1 or bool(data.cleared & (1 << i)) != (data.last[i] >= 0):
			return false
		if (data.step[i] > 0 or data.active == i) and finished < REQUIRED[i]:
			return false
		if data.last[i] >= 0 and finished <= REQUIRED[i]:
			return false
	return true


func restore(data: Dictionary) -> void:
	active = data.get("active", -1)
	cleared = data.get("cleared", 0)
	claimed = data.get("claimed", 1)
	step = data.get("step", [0,0,0,0,0,0,0,0]).duplicate()
	last_day = data.get("last", [-1,-1,-1,-1,-1,-1,-1,-1]).duplicate()
	dwell = 0.

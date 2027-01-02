extends RefCounted
## Per-walk state for the six fictional luminous fungi. Active effects use
## real walking seconds. Regrowth follows the forest calendar across chunks.
enum { NIGHT, HEAT, FOCUS, QUIET, ENERGY, HEAL }
const NAMES := ["Moonbell", "Emberveil", "Duskfold", "Mosslace", "Sunburst", "Roseheart"]
const COLORS := [Color("76deff"), Color("ff923e"), Color("c680ff"), Color("62ebb0"), Color("ffe165"), Color("ff7caa")]
const EFFECTS := ["Night vision", "Heat vision", "Deep focus", "Quiet steps", "Endless sprint", "Regeneration"]
const DURATIONS := [90., 60., 90., 90., 60., 30.]
const REACH := 2.25
const MAX_PICKED := 2048
const REGROW := 1.
const HEAL_NOW := 20
const FOCUS_SCALE := .2

var remaining := [0., 0., 0., 0., 0., 0.]
var picked := {}
var _next_regrowth := INF


func has(kind: int) -> bool:
	return remaining[kind] > 0.


func vision() -> int:
	return 1 if has(NIGHT) else 2 if has(HEAT) else 0


func harvest(cluster: Dictionary, player, day: float) -> bool:
	var id: int = cluster.id
	var kind: int = cluster.kind
	if picked.has(id):
		return false
	# A held clock can keep a very long walk on one day. Bound the save
	# even then, retiring the oldest patch when the history is full.
	if picked.size() >= MAX_PICKED:
		picked.erase(picked.keys().front())
	picked[id] = day + REGROW
	_next_regrowth = minf(_next_regrowth, picked[id])
	match kind:
		NIGHT, HEAT:
			end_vision()
		ENERGY:
			player.stamina = 1.
			player.exhausted = false
		HEAL:
			_heal(player.health, HEAL_NOW)
	remaining[kind] = DURATIONS[kind]
	return true


func end_vision() -> void:
	remaining[NIGHT] = 0.
	remaining[HEAT] = 0.


func _heal(hp, amount: int) -> void:
	if hp.points > 0:
		hp.points = mini(hp.MAX_HP, hp.points + amount)


# True when a power ended. A second patch refreshes the same effect,
# without multiplying its intensity or granting overlapping vision modes.
func advance(seconds: float, hp) -> bool:
	var ended := false
	for kind in remaining.size():
		var left: float = remaining[kind]
		if left <= 0.:
			continue
		var after := maxf(0., left - seconds)
		if after < .00001:
			after = 0.
		if kind == HEAL:
			var amount := ceili(left) - ceili(after)
			if amount > 0:
				_heal(hp, amount)
		remaining[kind] = after
		if after == 0.:
			ended = true
	return ended


func regrow(day: float) -> bool:
	if day < _next_regrowth:
		return false
	_next_regrowth = INF
	var changed := false
	for id in picked.keys():
		if picked[id] <= day:
			picked.erase(id)
			changed = true
		else:
			_next_regrowth = minf(_next_regrowth, picked[id])
	return changed


func snapshot() -> Dictionary:
	return {"remaining": remaining.duplicate(), "picked": picked.duplicate()}


static func valid(data, day: float) -> bool:
	if not data is Dictionary or data.size() != 2:
		return false
	var times = data.get("remaining")
	var logbook = data.get("picked")
	if not times is Array or times.size() != DURATIONS.size() or not logbook is Dictionary or logbook.size() > MAX_PICKED:
		return false
	for i in times.size():
		if not times[i] is float or not is_finite(times[i]) or times[i] < 0. or times[i] > DURATIONS[i]:
			return false
	if times[NIGHT] > 0. and times[HEAT] > 0.:
		return false
	for id in logbook:
		if not id is int or id < 1 or (id > 9 and id < 101) or id > 2250100:
			return false
		var when = logbook[id]
		if not when is float or not is_finite(when) or when < 0. or when > day + REGROW:
			return false
	return true


func restore(data: Dictionary, day: float) -> void:
	remaining.fill(0.)
	picked.clear()
	_next_regrowth = INF
	if not data.is_empty():
		remaining.assign(data.remaining)
		picked.assign(data.picked)
		_next_regrowth = 0.
		regrow(day)

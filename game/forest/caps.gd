extends RefCounted
## Stored mushrooms and active powers belong to the current walk. Growth
## follows the forest calendar while active effects use real walking seconds.
enum { NIGHT, HEAT, FOCUS, QUIET, ENERGY, HEAL, SPEED }
const NAMES := ["Moonbell", "Emberveil", "Duskfold", "Mosslace", "Sunburst", "Roseheart", "Rushcap"]
const COLORS := [Color("76deff"), Color("ff923e"), Color("c680ff"), Color("62ebb0"), Color("ffe165"), Color("ff7caa"), Color("dc1021")]
const EFFECTS := ["Night vision", "Heat vision", "Deep focus", "Quiet steps", "Endless sprint", "Regeneration", "Swift steps"]
const DURATIONS := [90., 60., 90., 90., 60., 30., 60.]
const RARITY := ["Uncommon", "Rare", "Rare", "Common", "Uncommon", "Extra rare", "Uncommon"]
# Percent of wild colonies. Starter sites are hand placed.
const WEIGHTS := [16, 9, 9, 32, 16, 2, 16]
const DESCRIPTIONS := [
	["Brighten natural colours, even by day.", "K ends the effect early."],
	["See warm animals against cool trees.", "K ends the effect early."],
	["Hold Shift in focus for 2× breath", "and one-fifth speed."],
	["Your steps make half as much noise.", "Crouch for a quieter approach."],
	["Refill stamina and sprint without drain.", "Stuns still stop you sprinting."],
	["Recover 20 HP immediately,", "then 1 HP each second."],
	["Move 30% faster on foot.", "No boost while hauling or stunned."]
]
const REACH := 2.25
const MAX_PICKED := 2048
const STACK := 9
const REGROW := 1.
const HEAL_NOW := 20
const FOCUS_SCALE := .2
const HASTE := 1.3
const DUD_PERCENT := 20
const TRIP_DURATION := 60.

var remaining := [0., 0., 0., 0., 0., 0., 0.]
var pouch := [0, 0, 0, 0, 0, 0, 0]
var picked := {}
var trip_left := 0.
var last_dud := false
var _rolls := RandomNumberGenerator.new()
var _next_regrowth := INF


static func wild_kind(roll: int) -> int:
	for i in WEIGHTS.size():
		roll -= WEIGHTS[i]
		if roll < 0:
			return i
	return QUIET


# Keep the deep red cap readable on the night-blue UI.
static func ink(kind: int) -> Color:
	return Color("ff655b") if kind == SPEED else COLORS[kind]


func has(kind: int) -> bool:
	return remaining[kind] > 0.


func vision() -> int:
	return 1 if has(NIGHT) else 2 if has(HEAT) else 0


func harvest(cluster: Dictionary, player, day: float, store := false) -> bool:
	var id: int = cluster.id
	var kind: int = cluster.kind
	if picked.has(id) or (store and pouch[kind] >= STACK):
		return false
	# A held clock can keep a very long walk on one day. Bound the save
	# even then, retiring the oldest patch when the history is full.
	if picked.size() >= MAX_PICKED:
		picked.erase(picked.keys().front())
	picked[id] = day + REGROW
	_next_regrowth = minf(_next_regrowth, picked[id])
	if store:
		pouch[kind] += 1
	else:
		_activate(kind, player)
	return true


func eat(kind: int, player) -> bool:
	if kind < 0 or kind >= pouch.size() or pouch[kind] <= 0:
		return false
	pouch[kind] -= 1
	_activate(kind, player)
	return true


func _activate(kind: int, player) -> void:
	# Only roll when eaten. A dud refreshes the one shared timer and
	# leaves any benefits from previous mushrooms untouched.
	last_dud = _rolls.randi_range(1, 100) <= DUD_PERCENT
	if last_dud:
		trip_left = TRIP_DURATION
		return
	match kind:
		NIGHT, HEAT:
			end_vision()
		ENERGY:
			player.stamina = 1.
			player.exhausted = false
		HEAL:
			_heal(player.health, HEAL_NOW)
	remaining[kind] = DURATIONS[kind]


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
	if trip_left > 0.:
		trip_left -= seconds
		if trip_left < .00001:
			trip_left = 0.
			ended = true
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
	var data := {"remaining": remaining.duplicate(), "picked": picked.duplicate(), "pouch": pouch.duplicate()}
	if trip_left > 0.:
		data.trip_left = trip_left
	return data


static func valid(data, day: float) -> bool:
	if not data is Dictionary:
		return false
	var times = data.get("remaining")
	var logbook = data.get("picked")
	if not times is Array or not logbook is Dictionary or logbook.size() > MAX_PICKED:
		return false
	# The original six-species release had no pouch.
	if data.has("pouch"):
		var stock = data.pouch
		if data.size() != (4 if data.has("trip_left") else 3) or times.size() != NAMES.size() or not stock is Array or stock.size() != NAMES.size():
			return false
		var trip = data.get("trip_left", 0.)
		if not trip is float or not is_finite(trip) or trip < 0. or trip > TRIP_DURATION:
			return false
		for count in stock:
			if not count is int or count < 0 or count > STACK:
				return false
	elif data.size() != 2 or times.size() != 6:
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


func clear_carried() -> void:
	remaining.fill(0.)
	pouch.fill(0)
	trip_left = 0.
	last_dud = false


func restore(data: Dictionary, day: float) -> void:
	clear_carried()
	picked.clear()
	_next_regrowth = INF
	if not data.is_empty():
		trip_left = data.get("trip_left", 0.)
		for i in data.remaining.size():
			remaining[i] = data.remaining[i]
		if data.has("pouch"):
			pouch.assign(data.pouch)
		picked.assign(data.picked)
		_next_regrowth = 0.
		regrow(day)

extends RefCounted
## The expedition ledger is shared by the pack, landing counter and cabin.
signal bodies_aged(market_expired: bool, pack_expired: bool)
const BloodMarks := preload("res://fauna/blood_marks.gd")
const Bleeding := preload("res://fauna/bleeding.gd")
const River := preload("res://fauna/river_notes.gd")
const Supplies := preload("res://supplies.gd")
var supplies := Supplies.new()
const Deliveries := preload("res://deliveries.gd")
var runs := Deliveries.new()
const Decay := preload("res://fauna/decay.gd")
const Value := preload("res://fauna/valuation.gd")
const Loot := preload("res://fauna/yields.gd")
const LEGACY := [&"", &"echo_bloom", &"sunvine", &"folio"]
# Never reuse an inventory ID. The field kit still occupies IDs 12–19.
const SAVE_VERSION := 5
const SLOT_COUNT := 24
const HOTBAR_COUNT := 6
const GEAR := [1, 2, 3, 4, 10, 11, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31]
const CYCLE := [0] + GEAR
# Shortwing is an alternative illustration for the same pack slot.
const LONGVIEW := 3
const SHORTWING_NAME := "Shortwing"
# The original six stay available from the start. New designs share their
# controls and animation styles, with individual prices, stats and upgrades.
const FIRST_UNLOCK := 20
const UNLOCK_LEVELS := [2, 5, 9, 14, 20, 27, 34, 41, 49, 55, 60, 65]
# Screen magnifications are part of each design. Keep the control
# archetype independent so two designs can have different zoom menus.
const ZOOM_OPTIONS := {
	3: [2, 4], 4: [1, 2], 11: [4, 8],
	21: [2, 4], 23: [1, 2], 24: [4, 8], 26: [1, 2, 8, 16],
	27: [1, 2], 29: [1, 2, 8, 16], 30: [2, 4]
}
const ARCHETYPES := [1, 3, 2, 4, 11, 10, 3, 4, 2, 11, 4, 10]
enum { NIGHT = 12, HEAT, COMPASS, WEATHER, FLAG, LOUPE, FRAME, GUIDE }
const KIT := [NIGHT, HEAT, COMPASS, WEATHER, FLAG, LOUPE, FRAME, GUIDE]
const ITEMS := [&"", &"trail_bow", &"ridge_bow", &"longview", &"stormdrum",
	&"satchel", &"cart", &"field_kit", &"shears", &"pliers", &"copperwing", &"nightjar",
	&"night_goggles", &"thermal_goggles", &"compass", &"weather_meter",
	&"marker", &"loupe", &"pack_frame", &"price_guide",
	&"reedwing", &"mistfall", &"rainlily", &"hearth", &"kingfisher", &"wild_fig",
	&"cloudbreak", &"tamarind", &"moonvine", &"malachite", &"suncrest", &"crownstar"]
const NAMES := ["Free hands", "Trail bow", "Ridge bow", "Longview", "Lowland",
	"Field bag", "Wheelbarrow", "Skinning kit", "Shears", "Pliers", "Copperwood", "Nightjar",
	"Night goggles", "Thermal goggles", "Pocket compass", "Weather meter",
	"Trail flag", "Field loupe", "Pack frame", "Price guide",
	"Reedwing", "Mistfall", "Rainlily", "Hearth", "Kingfisher", "Wild fig",
	"Cloudbreak", "Tamarind", "Moonvine", "Malachite", "Suncrest", "Crownstar"]
const COST := [0, 0, 240, 650, 980, 65, 210, 35, 40, 50, 420, 800, 80, 280, 30, 40, 25, 60, 120, 95,
	150, 320, 480, 640, 880, 1050, 1300, 1500, 1750, 2000, 2300, 2600]
const DESCRIPTIONS := [
	"", "Bow & arrows", "Upgraded bow & arrows", "Sporting rifle", "Field shotgun",
	"+12 game bag slots", "Increase wheelbarrow capacity", "Unlock field dressing",
	"Unlock clipped trophies", "Unlock hard trophies",
	"Carved bow", "Hunting rifle", "Green low-light view", "Warm wildlife in violet shade",
	"Heading and distance to camp", "Local rain, wind and temperature",
	"Mark a place on both maps", "Identify species twice as fast",
	"Eight more game bag slots", "Show today's fresh price in the field",
	"Bow · light reed weave", "Sporting rifle · slate inlay", "Bow · lily motif",
	"Field shotgun · ember pattern", "Hunting rifle · kingfisher crest", "Bow · fig leaf carving",
	"Sporting rifle · cloud bands", "Field shotgun · tamarind wood", "Bow · pearl inlay",
	"Hunting rifle · green stone", "Field shotgun · sunburst", "Bow · gold constellations"
]
const MOTIF := ["Copper trim", "Green trim", "Dark walnut", "Brown oak", "Carved wood", "Chestnut",
	"Lime & flax", "Slate & silver", "Lilac & jade", "Ember & oak", "Teal & bronze", "Plum & rose",
	"Ivory & blue", "Umber & gold", "Navy & pearl", "Jade & copper", "Gold & scarlet", "Indigo & gold"]
const MODE := ["Balanced", "Reach", "Steady"]
const AMMO := ["Standard", "Silk", "Tempest"]
const Atlas := preload("res://atlas.gd")
const Finishes := Atlas.Finishes
const FINISH := Finishes.NAMES
var atlas := Atlas.new()
const POWER_SCALE := 0.75
# Game points for range, stability, power, and condition loss.
const BASE := [[], [24, 62, 39, 6], [34, 79, 56, 4], [54, 83, 75, 15], [30, 65, 108, 39],
	[], [], [], [], [], [40, 74, 65, 8], [43, 90, 82, 12],
	[], [], [], [], [], [], [], [],
	[29, 73, 47, 3], [49, 71, 60, 9], [38, 90, 63, 2], [33, 72, 95, 28],
	[48, 95, 85, 10], [44, 84, 89, 5], [64, 81, 90, 17], [37, 72, 118, 34],
	[51, 97, 103, 4], [61, 91, 106, 13], [43, 76, 133, 37], [56, 94, 116, 7]]
const QUALITY := ["Worn", "Fine", "Pristine"]
const FACTOR := [.48, .84, 1.25]
const RATES := [90, 100, 110, 125]
const Collectors := preload("res://collectors.gd")
const HOUSE_COST := [6500, 21000]
const HOUSE_NAMES := ["Trail cabin", "Collector’s lodge", "Grand gallery"]
const SHELVES := 6
const FURNITURE_COST := [0, 30, 45, 25, 75]
const PRESERVE := 15
const KEEP := 5
const CART_HOME := Vector3(-1.2, .55, 32.35)
const CART_SLOTS := 4
# The starter lives in the world. All six upgrades share the original
# paid cart slot, so a full inventory never blocks a further upgrade.
const REINFORCEMENT := 6
const SAFARI := 6
const TRUCK := 7
const CART_KG := [150, 300, 600, 1200, 2200, 5000, 10000]
const CART_COST := [COST[REINFORCEMENT], 370, 620, 950, 9000, 32000]
const STARTER_GRAMS := CART_KG[0] * 1000.
const MAX_LEVEL := Atlas.CAP
const CARRY_CAP := 31
# Piecewise linear game curves for the measured individual. Growth already
# affects weight. Never apply a second age or species multiplier to size.
const GRAMS := [100., 1000., 5000., 20000., 65000., 95000., 250000., 600000., 3000000.]
const LARGE_GRAMS := 95000.
const HEALTH := [6., 15., 25., 42., 69., 79., 118., 160., 225.]
const MIN_HEALTH := 1.
const ELEPHANT_HEALTH_FACTOR := 3.
const APE_HEALTH_FACTOR := 1.5
const SIZE_XP := [0., 0., 12., 45., 125., 175., 265., 330., 435.]
const XP := {"pack": 5, "drag": 8,
	"load": 10, "delivery": 15, "sale": 10, "preserve": 18}
# The field kit is a separate roll attached to the pack.
var kit := []
var vision := 0
var instruments := true
var flag = null
var credits := 100
var bribes_paid := 0
var equipped := 1
var hotbar: Array = [1, 0, 0, 0, 0, 0]
var shortwing := false
var zoom_by_item := {}
var slots: Array = []
var capacity: int:
	get:
		return (24 if owns(5) else 12) + (8 if owns(FRAME) else 0) + Atlas.pockets(level())

# Market stock is kept on the landing. It has no effect on what the
# player can pick up on the next walk.
var records: Array = []
var pack: Array = []
var xp := 0
var journal := []
var sightings := {}
var river_seen := {}
var last_kind := -1
var river_taken := {}
# Only affected individuals occupy a slot. Identity combines species and
# population generation. New entries store a live, normalized health state.
# Older saves recorded a pair of absolute lost HP and the forest date.
var river_hp := {}
var cart_at := CART_HOME
var cart_yaw := 0.
var _cart_tier := 1
# Only for a pre-tier save with several large passengers already aboard.
# The original IDs and weights never increase the actual loading limit.
var _legacy_cart := {}
var pushing := false
var dragging := ""
var collectors := Collectors.new()
var house := 1
var trophies: Array = []
var tracks: Array = []
var blood := BloodMarks.new()
# Transient only. A save made during a fall already has the landing point.
var falling := {}
var mounts := [-1, -1, -1, -1, -1, -1]
var furniture := [0, 0, 0, 0]
var unlocked := [true, false, false, false, false]
var ranks := _settings()
var modes := _settings()
var ammo := _settings()
var finishes := _settings()
var migrated_credit := 0


static func _settings() -> Array:
	var values := []
	values.resize(ITEMS.size())
	values.fill(0)
	return values


static func zoom_options(id: int) -> Array:
	return ZOOM_OPTIONS.get(id, [])


static func archetype(id: int) -> int:
	return ARCHETYPES[id - FIRST_UNLOCK] if id >= FIRST_UNLOCK and id < ITEMS.size() else id


static func is_bow(id: int) -> bool:
	return archetype(id) in [1, 2, 10]


static func required_level(id: int) -> int:
	return UNLOCK_LEVELS[id - FIRST_UNLOCK] if id >= FIRST_UNLOCK and id < ITEMS.size() else 1


static func unlock_at(n: int) -> int:
	var i := UNLOCK_LEVELS.find(n)
	return FIRST_UNLOCK + i if i >= 0 else -1


func start(gear: Array, grant_starter := true) -> void:
	slots = gear
	# Append empty slots so loading a previous walk keeps the map and every
	# existing item at its saved position, even in a full inventory.
	while slots.size() < SLOT_COUNT:
		slots.append(&"")
	if grant_starter and not owns(1):
		slots[slots.find(&"")] = ITEMS[1]


static func bribe_price(count: int) -> int:
	return 5000 + 2000 * count


func pay_bribe() -> bool:
	var cost := bribe_price(bribes_paid)
	if credits < cost:
		return false
	credits -= cost
	bribes_paid += 1
	return true


# A ranger defeat clears the pack, not the player's home or career.
# Keep the shared slot array and the marker for the purchased vehicle.
func lose_carried_goods() -> void:
	credits = 0
	for i in slots.size():
		if slots[i] not in [&"trail_map", ITEMS[REINFORCEMENT]]:
			slots[i] = &""
	equipped = 0
	hotbar.fill(0)
	shortwing = false
	zoom_by_item.clear()
	for settings in [ranks, modes, ammo, finishes]:
		settings.fill(0)
	supplies = Supplies.new()
	kit.clear()
	vision = 0
	flag = null
	pack.clear()
	for i in range(tracks.size() - 1, -1, -1):
		var t: Dictionary = tracks[i]
		if t.get("loaded", false) or (dragging != "" and t.item.id == dragging):
			tracks.remove_at(i)
	_legacy_cart.clear()
	runs.current = -1
	runs.returning = false
	dragging = ""
	pushing = false


static func weight(grams: float) -> String:
	if grams == 0.:
		return "0 kg"
	if grams < 1.:
		return "%d mg" % roundi(grams * 1000.)
	if grams < 1000.:
		return "%.1f g" % grams
	return "%.2f kg" % (grams / 1000.)


# The landing's fictional embargo follows the game's population table.
static func restricted(item: Dictionary) -> bool:
	return Collectors.restricted(item.kind)


static func rate(item: Dictionary, day: int) -> int:
	return RATES[posmod(hash(Vector2i(item.kind, day)), RATES.size())]


static func price(item: Dictionary, day: int, part := -1) -> int:
	var share: float = 1. if part < 0 else Loot.share(item.kind, part)
	var quote: float = item.price * rate(item, day) / 100. * FACTOR[item.quality] * share * Collectors.premium(item)
	return maxi(1, roundi(quote * Decay.multiplier(item)))


func river_loss(key: int, now: float, current_max := INF) -> float:
	if not river_hp.has(key):
		return 0.
	var entry = river_hp[key]
	# Keep absolute loss as young swimmers grow. If a pre-update save used
	# the old 6 HP floor, preserve the fraction instead of showing 0 HP.
	if entry is Dictionary:
		return 0. if now >= entry.day + 1. else (1. - entry.health) * minf(entry.maximum, current_max)
	var scale := minf(1., current_max / HEALTH[0])
	return float(entry[0]) * scale * (1. - smoothstep(.25,1.,now - float(entry[1])))


func age_bodies(elapsed_days: float) -> int:
	for key in river_hp.keys():
		if river_loss(key, elapsed_days) <= 0.:
			river_hp.erase(key)
	for id in river_taken.keys():
		if river_taken[id] <= elapsed_days:
			river_taken.erase(id)
	var at_market := records.size()
	var packed := pack.size()
	var removed := 0
	var updated := false
	for stock in [records, pack, tracks]:
		var field := is_same(stock, tracks)
		for i in range(stock.size() - 1, -1, -1):
			var row: Dictionary = stock[i]
			# Tracks still in progress are living animals.
			if field and not row.ready:
				continue
			var item: Dictionary = row.item if field else row
			var previous: float = item.get("age_days", 0.)
			if Decay.expired(item, elapsed_days):
				if dragging == item.id:
					dragging = ""
				stock.remove_at(i)
				removed += 1
			elif not field and item.age_days != previous:
				updated = true
	if at_market != records.size() or packed != pack.size() or updated:
		bodies_aged.emit(at_market != records.size(), packed != pack.size())
	return removed


static func bulk(item: Dictionary) -> int:
	return 2 if item.grams > LARGE_GRAMS else (1 if item.grams > 20000. else 0)


static func space(item: Dictionary) -> int:
	if item.grams <= 1000.:
		return 1
	if item.grams <= 5000.:
		return 2
	if item.grams <= 15000.:
		return 3
	if item.grams <= 30000.:
		return 5
	return 8


func level() -> int:
	var n := 1
	while n < MAX_LEVEL and xp >= _threshold(n):
		n += 1
	return n


static func _threshold(n: int) -> int:
	return 150 * n + 20 * n * (n - 1)


func claim_levels() -> int:
	var n := level()
	var payment := atlas.due(n)
	if payment:
		credits += payment
		atlas.claimed = n
	return payment


func next_xp() -> int:
	var n := level()
	return _threshold(n) if n < MAX_LEVEL else 0


func breath_max() -> float:
	return 3. + .15 * (mini(CARRY_CAP, level()) - 1)


static func carry_kg(n: int) -> int:
	return 70 + floori(40. * (mini(CARRY_CAP, n) - 1) / (CARRY_CAP - 1))


func limit() -> float:
	return 1000. * carry_kg(level())


func river_item(family) -> Dictionary:
	# Preserve the resident's original markings unless we still hold an
	# earlier generation from the same slot, e.g. a mounted hippo.
	var used_ids := {}
	for track in tracks:
		used_ids[track.item.id] = true
	for rows in [pack, records, trophies]:
		for item in rows:
			used_ids[item.id] = true
	var cycle := 0
	var row := Value.river_record(family)
	while used_ids.has(row.id):
		cycle += 1
		row = Value.river_record(family, cycle)
	return row


func award(item: Dictionary, action: String) -> void:
	# These flags travel with the individual through every transfer.
	var flag := "earned_" + action
	if item.has(flag):
		return
	item[flag] = true
	if action == "encounter":
		last_kind = item.kind
		if item.kind >= River.BASE:
			var info: Dictionary = river_seen[River.IDS[item.kind - River.BASE]]
			var prior: int = info.get("count", 0)
			var colour := Value.VARIANT.find(item.variant)
			xp += repeat_xp(item.kind, colour, item.grams) if prior else discovery_xp(item.kind, colour, item.grams)
			info.count = prior + 1
			return
		discover(item)
		var page: Dictionary = sightings[item.kind]
		var tier := Value.VARIANT.find(item.variant)
		if page.count == 0:
			xp += discovery_xp(item.kind, tier, item.grams)
			# Display the specimen that earned the first-hunt bonus.
			page = item.duplicate(true)
			page.count = 0
			sightings[item.kind] = page
		else:
			xp += repeat_xp(item.kind, tier, item.grams)
		page.count += 1
		# Reopen the most recently updated page even if something else was
		# spotted between first observation and the end of a chase.
		journal.erase(item.kind)
		journal.append(item.kind)
	else:
		xp += XP[action]


static func _scarcity(kind: int) -> int:
	var rate: float = Value.RATE[kind]
	return 0 if rate >= .50 else (1 if rate >= .25 else (2 if rate > .12 else 3))


static func _size_value(grams: float, curve: Array) -> float:
	if grams <= GRAMS[0]:
		return curve[0]
	for i in range(1, GRAMS.size()):
		if grams <= GRAMS[i]:
			return lerpf(curve[i - 1], curve[i], inverse_lerp(GRAMS[i - 1], GRAMS[i], grams))
	return curve[-1]


static func max_health(grams: float, kind := -1) -> float:
	# Growth and inherited build are already in grams. Health keeps varying
	# below 100 g and above 3 tonnes, even where the XP curve levels off.
	var hp: float
	if grams < GRAMS[0]:
		hp = lerpf(MIN_HEALTH, HEALTH[0], sqrt(maxf(grams, 0.) / GRAMS[0]))
	elif grams > GRAMS[-1]:
		hp = remap(grams, GRAMS[-2], GRAMS[-1], HEALTH[-2], HEALTH[-1])
	else:
		hp = _size_value(grams, HEALTH)
	# Apply species balance once, after growth, individual weight and size class.
	hp *= 1.20 if grams > LARGE_GRAMS else 1.10
	if kind == Value.H.ELEPHANT:
		return hp * ELEPHANT_HEALTH_FACTOR
	if kind == Value.H.CHIMP or kind == Value.H.GORILLA:
		return hp * APE_HEALTH_FACTOR
	return hp


static func health_label(current: float, maximum: float) -> String:
	# Whole numbers hide most growth in the smallest residents.
	if maximum <= max_health(GRAMS[0]):
		return "%.2f / %.2f HP" % [maxf(.01, current) if current > 0. else 0., maximum]
	return "%d / %d HP" % [ceili(current), ceili(maximum)]


static func discovery_xp(kind: int, tier: int, grams: float) -> int:
	var bonus := roundi(_size_value(grams, SIZE_XP))
	return [100, 145, 210, 340][tier] + [0, 15, 40, 75][_scarcity(kind)] + bonus


static func repeat_xp(kind: int, tier: int, grams: float) -> int:
	var bonus := roundi(.28 * _size_value(grams, SIZE_XP))
	return [18, 30, 48, 78][tier] + [0, 4, 9, 18][_scarcity(kind)] + bonus


func discover(item: Dictionary) -> bool:
	if sightings.has(item.kind):
		return false
	var page := item.duplicate(true)
	page.count = 0
	last_kind = item.kind
	journal.append(item.kind)
	sightings[item.kind] = page
	return true


func mass() -> float:
	var total := 0.
	for item in pack:
		total += item.grams
	return snappedf(total, .01)


func used() -> int:
	var total := 0
	for item in pack:
		total += space(item)
	return total


func needs(item: Dictionary) -> String:
	if item.grams + mass() > limit() + .001:
		return "Too heavy for your bag"
	if used() + space(item) > capacity:
		return "Not enough bag space"
	return ""


func drag_limit() -> float:
	return limit() + 10000.


func can_drag(item: Dictionary) -> bool:
	return item.grams + mass() <= drag_limit() + .001


func cargo() -> Array:
	var items := []
	for trail in tracks:
		if trail.get("loaded", false):
			items.append(trail.item)
	return items


func cart_count() -> int:
	var count := 0
	for trail in tracks:
		if trail.get("loaded", false):
			count += 1
	return count


func cart_mass() -> float:
	if runs.current >= 0:
		return float(Deliveries.MASS[runs.current]) * 1000.
	var total := 0.
	for trail in tracks:
		if trail.get("loaded", false):
			total += trail.item.grams
	return snappedf(total, .01)


func cart_tier() -> int:
	return _cart_tier


func cart_name() -> String:
	return "Trail truck" if _cart_tier == TRUCK else ("Safari cart" if _cart_tier == SAFARI else "Wheelbarrow")


func cart_limit() -> float:
	return CART_KG[_cart_tier - 1] * 1000.


func cart_upgrade_cost() -> int:
	return CART_COST[_cart_tier - 1] if _cart_tier < CART_KG.size() else 0


func cart_load_label() -> String:
	var mass := cart_mass()
	var amount := String.num(mass / 1000., 2).trim_suffix(".0") if mass >= 1000. else weight(mass)
	return "%s / %d kg" % [amount, CART_KG[_cart_tier - 1]]


func fits_empty_cart(item: Dictionary) -> bool:
	return item.grams <= cart_limit() + .001


func cart_requirement(item: Dictionary) -> String:
	for kg in CART_KG:
		if item.grams <= kg * 1000. + .001:
			return "Upgrade to %d kg at the desk" % kg
	return "Too heavy even for the trail truck"


func cart_needs(item: Dictionary) -> String:
	# Slot and weight limits are independent of the player's pack.
	if runs.current >= 0:
		return "Deliver the supply crate first"
	if not fits_empty_cart(item):
		return cart_requirement(item)
	var remaining := cart_limit() - cart_mass()
	if remaining < -.001:
		return "Old load over limit   ·   Deliver first"
	if cart_count() >= CART_SLOTS:
		return cart_name() + " full   ·   U to unload one"
	if item.grams > remaining + .001:
		return "%s free   ·   U to unload one" % weight(maxf(remaining, 0.))
	return ""


func deposit(item: Dictionary) -> void:
	records.push_front(item)
	award(item, "delivery")


func owns(id: int) -> bool:
	return id in kit if id in KIT else id > 0 and id < ITEMS.size() and ITEMS[id] in slots


func buy(id: int) -> bool:
	if id == REINFORCEMENT:
		var price := cart_upgrade_cost()
		if not price or credits < price:
			return false
		if not owns(id):
			var index := slots.find(&"")
			if index < 0:
				return false
			slots[index] = ITEMS[id]
		credits -= price
		_cart_tier += 1
		return true
	if id < 1 or id >= ITEMS.size() or credits < COST[id] or owns(id) or level() < required_level(id):
		return false
	if id in KIT:
		kit.append(id)
		credits -= COST[id]
		return true
	var empty := slots.find(&"")
	if empty == -1:
		return false
	slots[empty] = ITEMS[id]
	credits -= COST[id]
	if id in GEAR:
		equipped = id
		var free := hotbar.find(0)
		if free >= 0 and id not in hotbar:
			hotbar[free] = id
	return true


func stats(id: int) -> Array:
	var points: Array = BASE[id].duplicate()
	var rank: int = ranks[id]
	points[0] += rank * 3
	points[1] += rank * 4
	points[2] += rank * 6
	if modes[id] == 1:
		points[0] += 12
		points[2] -= 13
	elif modes[id] == 2:
		points[1] += 16
		points[0] -= 6
	if ammo[id] == 1:
		points[1] += 8
		points[2] -= 9
		points[3] -= 14
	elif ammo[id] == 2:
		points[1] -= 13
		points[2] += 18
		points[3] += 19
	# Scale the full configured value once. Preserve fractional power in the shop and game.
	points[2] *= POWER_SCALE
	points[1] = mini(100, points[1])
	points[3] = maxi(0, points[3])
	return points


func upgrade_cost(id: int) -> int:
	return 60 + 90 * ranks[id] + 25 * GEAR.find(id)


func finish_count() -> int:
	var unlocked := 0
	var n := level()
	for threshold in Finishes.LEVELS:
		if n >= threshold:
			unlocked += 1
	return unlocked


func set_finish(id: int, index: int) -> bool:
	if id not in GEAR or not owns(id) or index < 0 or index >= finish_count():
		return false
	finishes[id] = index
	return true


func is_shortwing(id: int) -> bool:
	return id == LONGVIEW and shortwing


func item_name(id: int) -> String:
	return SHORTWING_NAME if is_shortwing(id) else NAMES[id]


func customise(id: int, action: String) -> bool:
	if not owns(id) or id not in GEAR:
		return false
	match action:
		"shortwing":
			if id != LONGVIEW:
				return false
			shortwing = not shortwing
		"upgrade":
			if ranks[id] >= 3 or credits < upgrade_cost(id):
				return false
			credits -= upgrade_cost(id)
			ranks[id] += 1
		"mode":
			modes[id] = (modes[id] + 1) % MODE.size()
		"ammo":
			ammo[id] = (ammo[id] + 1) % AMMO.size()
		"finish":
			return set_finish(id, (finishes[id] + 1) % finish_count())
		_:
			return false
	return true


static func tool(part: int) -> int:
	return 6 + Loot.TOOLS[part] if Loot.TOOLS[part] else 0


func available(item: Dictionary, part: int) -> bool:
	if part == -1:
		return item.taken.is_empty()
	return part in Loot.types(item.kind) and part not in item.taken and (not tool(part) or owns(tool(part)))


static func keep_cost(item: Dictionary, part := -1) -> int:
	var flat := PRESERVE if part < 0 else KEEP
	if not restricted(item):
		return flat
	var share := 1. if part < 0 else Loot.share(item.kind, part)
	return flat * 2 + ceili(item.price * Collectors.premium(item) * share * .135)


static func collector_quote(item: Dictionary, offer: Dictionary) -> int:
	# A collector locks the price for the entire request, independent of
	# the desk's daily fluctuations. Preserved trophies no longer decay.
	if not Collectors.matches(offer, item):
		return 0
	var share := 1. if item.part == -1 else Loot.share(item.kind, item.part)
	var value: float = item.price * Collectors.premium(item) * FACTOR[item.quality] * share
	# Always pay more than the best daily sale plus the preservation fee.
	return keep_cost(item, item.part) + maxi(2, ceili(value * offer.percent / 100.))


func trade_trophy(request: int, index: int, days: float, expected_round: int) -> int:
	if expected_round != Collectors.period(days) or request < 0 or request >= Collectors.COUNT:
		return 0
	if index < 0 or index >= trophies.size() or collectors.filled(request, days):
		return 0
	var offer: Dictionary = collectors.offers(days)[request]
	var amount := collector_quote(trophies[index], offer)
	if amount <= 0:
		return 0
	collectors.receipt(request, days)
	credits += amount
	trophies.remove_at(index)
	for i in mounts.size():
		if mounts[i] == index:
			mounts[i] = -1
		elif mounts[i] > index:
			mounts[i] -= 1
	return amount


func expansion_cost() -> int:
	return HOUSE_COST[house - 1] if house <= HOUSE_COST.size() else 0


func expand_house() -> bool:
	var cost := expansion_cost()
	if cost <= 0 or credits < cost:
		return false
	credits -= cost
	house += 1
	for i in SHELVES:
		mounts.append(-1)
	return true


func exchange(index: int, day: int, private_sale: bool, part: int, keep: bool) -> bool:
	if index < 0 or index >= records.size():
		return false
	var item: Dictionary = records[index]
	if restricted(item) != private_sale or not available(item, part):
		return false
	if keep:
		var fee := keep_cost(item, part)
		if credits < fee:
			return false
		var trophy := item.duplicate()
		trophy.erase("taken")
		trophy.erase("fresh_at")
		trophy.erase("age_days")
		trophy.part = part
		trophies.append(trophy)
		credits -= fee
	else:
		credits += price(item, day, part)
	award(item, "preserve" if keep else "sale")
	if part >= 0:
		item.taken.append(part)
	if part == -1 or item.taken.size() == Loot.types(item.kind).size():
		records.remove_at(index)
	return true


func mount(spot: int, index: int) -> bool:
	if spot < 0 or spot >= mounts.size() or index < -1 or index >= trophies.size():
		return false
	var old := mounts.find(index)
	if index != -1 and old != -1:
		mounts[old] = -1
	mounts[spot] = index
	return true


func furnish(spot: int, id: int) -> bool:
	if spot < 0 or spot >= furniture.size() or id < 0 or id >= unlocked.size():
		return false
	if not unlocked[id]:
		if credits < FURNITURE_COST[id]:
			return false
		unlocked[id] = true
		credits -= FURNITURE_COST[id]
	furniture[spot] = id
	return true


func buy_supply(id: int) -> bool:
	if id not in Supplies.ALL or supplies.count[id] >= Supplies.LIMIT[id] or credits < Supplies.COST[id]:
		return false
	credits -= Supplies.COST[id]
	supplies.count[id] += 1
	supplies.toggle(id)
	return true


func _remaining_cargo() -> Dictionary:
	# Keep only the original, still loaded passengers. Unloading, delivering
	# or decay reduces the exception. It expires at the normal weight limit.
	var remaining := {}
	if not _legacy_cart.is_empty() and cart_mass() > cart_limit() + .001:
		for item in cargo():
			if _legacy_cart.has(item.id):
				remaining[item.id] = _legacy_cart[item.id]
	return remaining


func snapshot(gear: Array) -> Dictionary:
	return {"version": SAVE_VERSION, "supplies": supplies.snapshot(), "kit": kit, "vision": vision, "instruments": instruments, "flag": flag,
		"slots": gear.duplicate(), "hotbar": hotbar, "pack": pack, "xp": xp, "journal": journal, "sightings": sightings,
		"river_seen": river_seen, "last_kind": last_kind, "river_taken": river_taken, "river_hp": river_hp, "runs": runs.snapshot(),
		"cart_at": cart_at, "cart_yaw": cart_yaw, "pushing": pushing, "dragging": dragging, "equipped": equipped, "credits": credits,
		"cart_tier": _cart_tier, "legacy_cart": _remaining_cargo(),
		"atlas": atlas.snapshot(), "blood_marks": blood.snapshot(),
		"house": house, "collectors": collectors.snapshot(), "bribes_paid": bribes_paid, "lost_starter": ITEMS[1] not in gear,
		"records": records, "tracks": tracks, "trophies": trophies, "mounts": mounts, "furniture": furniture,
		"unlocked": unlocked, "zoom_by_item": zoom_by_item, "shortwing": shortwing,
		"ranks": ranks, "modes": modes, "ammo": ammo, "finishes": finishes}.duplicate(true)


static func _valid_river_state(entry: Dictionary) -> bool:
	for field in ["health", "progress", "maximum", "left", "loss_rate", "day"]:
		if not entry.get(field) is float or not is_finite(entry[field]):
			return false
	return (Bleeding.valid(entry) and entry.day >= 0. and entry.maximum >= max_health(0.) and entry.maximum <= max_health(GRAMS[-1])
		and entry.health > 0. and entry.health < 1. and entry.progress > 0. and entry.progress < 1.
		and entry.left > 0. and entry.left <= 60. and entry.loss_rate > 0. and entry.loss_rate < 1.)


static func _numbers(values, length: int, low: int, high: int) -> bool:
	if not values is Array or values.size() != length:
		return false
	for n in values:
		if not n is int or n < low or n > high:
			return false
	return true


func _valid_kit(data: Dictionary) -> bool:
	var roll = data.get("kit", [])
	if not roll is Array or roll.size() > KIT.size():
		return false
	for id in roll:
		if not id is int or id not in KIT or roll.count(id) != 1:
			return false
	var mode = data.get("vision", 0)
	if not mode is int or mode not in [0, 1, 2] or (mode and NIGHT + mode - 1 not in roll):
		return false
	if not data.get("instruments", true) is bool:
		return false
	var marker = data.get("flag")
	if marker != null:
		if FLAG not in roll or not marker is Vector3 or not marker.is_finite():
			return false
		if maxf(absf(marker.x), absf(marker.z)) > preload("res://forest/country.gd").LIMIT + 1. or absf(marker.y) > 80.:
			return false
	return true


static func _valid_cart(data: Dictionary, payload: float, loaded: Dictionary) -> bool:
	var paid: bool = data.slots.has(ITEMS[REINFORCEMENT])
	if data.version < 4:
		return paid or payload <= STARTER_GRAMS + .001
	var tier = data.get("cart_tier")
	if not tier is int or tier < 1 or tier > CART_KG.size() or paid != (tier > 1):
		return false
	var prior = data.get("legacy_cart")
	if not prior is Dictionary:
		return false
	if payload <= CART_KG[tier - 1] * 1000. + .001:
		return prior.is_empty()
	# A prior unlimited load may make one last trip. No spare allowance,
	# altered masses or extra passengers qualify. A paid legacy cart
	# now has a motor, and can carry that same load through a truck upgrade.
	return tier >= SAFARI and prior == loaded


func valid(data: Dictionary) -> bool:
	if data.has("runs") and not Deliveries.valid(data.runs):
		return false
	if data.has("atlas") and not Atlas.valid(data.atlas):
		return false
	if data.has("blood_marks") and not BloodMarks.valid(data.blood_marks):
		return false
	var recent = data.get("last_kind", -1)
	if not recent is int or recent < -1 or recent >= Value.IDS.size():
		return false
	var removed = data.get("river_taken", {})
	if not removed is Dictionary:
		return false
	for key in removed:
		if not key is int or not removed[key] is float or not is_finite(removed[key]) or removed[key] < 0.:
			return false
	var pages = data.get("river_seen", {})
	var injuries = data.get("river_hp", {})
	if not River.valid(pages) or not injuries is Dictionary:
		return false
	for key in injuries:
		if not key is int or key < 0 or (key >> 32) >= River.IDS.size() or removed.has(key):
			return false
		var entry = injuries[key]
		if entry is Dictionary:
			if not pages.has(River.IDS[key >> 32]) or not _valid_river_state(entry):
				return false
		elif not entry is Array or entry.size() != 2 or not entry[0] is float or not entry[1] is float:
			return false
		elif not is_finite(entry[0]) or entry[0] <= 0. or entry[0] >= max_health(GRAMS[-1]) or not is_finite(entry[1]) or entry[1] < 0.:
			return false
	if data.has("supplies") and not Supplies.valid(data.supplies):
		return false
	var legacy := not data.has("version")
	if not legacy and (not data.version is int or data.version < 2 or data.version > SAVE_VERSION):
		return false
	if data.get("version", 1) < 4 and (data.has("cart_tier") or data.has("legacy_cart")):
		return false
	var expanded: bool = data.get("version", 1) >= 5
	if expanded and (not data.has("kit") or not data.get("xp") is int):
		return false
	var slot_count := SLOT_COUNT if expanded else 12
	if not data.get("slots") is Array or data.slots.size() != slot_count or data.slots.count(&"trail_map") != 1:
		return false
	var items := LEGACY if legacy else ITEMS
	for slot in data.slots:
		if not slot is StringName or (slot != &"trail_map" and slot not in items):
			return false
		if slot != &"" and data.slots.count(slot) != 1:
			return false
		var id := items.find(slot)
		if id >= FIRST_UNLOCK and (not expanded or data.xp < _threshold(required_level(id) - 1)):
			return false
	if not legacy and (not _valid_kit(data) or data.slots.any(func(item): return ITEMS.find(item) in KIT)):
		return false
	if not data.get("equipped") is int or data.equipped not in ([0, 1, 2] if legacy else CYCLE):
		return false
	if data.equipped and items[data.equipped] not in data.slots:
		return false
	if data.has("hotbar"):
		if not data.hotbar is Array or data.hotbar.size() != HOTBAR_COUNT:
			return false
		for id in data.hotbar:
			if not id is int or (id != 0 and (id not in GEAR or ITEMS[id] not in data.slots or data.hotbar.count(id) != 1)):
				return false
	var skin = data.get("shortwing", false)
	if not skin is bool or (skin and ITEMS[LONGVIEW] not in data.slots):
		return false
	# Zoom choices are optional for saves from earlier releases.
	var zooms = data.get("zoom_by_item", {})
	if not zooms is Dictionary or zooms.size() > ZOOM_OPTIONS.size():
		return false
	for id in zooms:
		if not id is int or id not in ZOOM_OPTIONS or ITEMS[id] not in data.slots:
			return false
		if not zooms[id] is int or zooms[id] not in ZOOM_OPTIONS[id]:
			return false
	var paid = data.get("bribes_paid", 0)
	# Leave room in the 64-bit credit amount for the next quote as well.
	if not paid is int or paid < 0 or paid > 4611686018427384:
		return false
	if not data.get("credits") is int or data.credits < 0 or not data.get("records") is Array:
		return false
	var old_limit := 36 if &"folio" in data.slots or ITEMS[6] in data.slots else (24 if ITEMS[5] in data.slots else 12)
	if data.get("version", 1) < 3 and data.records.size() > old_limit:
		return false
	var ids := {}
	for row in data.records:
		if not row is Dictionary or not Value.valid(row) or ids.has(row.id):
			return false
		ids[row.id] = row.get("taken", [])
		if not legacy:
			if not _condition(row) or not row.get("taken") is Array:
				return false
			var types := Loot.types(row.kind)
			if row.taken.size() >= types.size():
				return false
			for part in row.taken:
				if not part is int or part not in types or row.taken.count(part) != 1:
					return false
	if legacy:
		return data.get("day") is int and data.get("seen") is Dictionary
	if not data.has("kit") and (ITEMS[10] in data.slots or ITEMS[11] in data.slots):
		return false
	var lost = data.get("lost_starter", false)
	if not lost is bool or lost != (ITEMS[1] not in data.slots) or (lost and not expanded):
		return false
	if not data.get("trophies") is Array:
		return false
	var current: bool = data.version >= 3
	if not data.get("tracks") is Array:
		return false
	if current and not _valid_haul(data, ids):
		return false
	if not current and data.tracks.size() > 12:
		return false
	var loaded := {}
	var payload := 0.
	var active := 0
	var attached := false
	for t in data.tracks:
		if not t is Dictionary or not t.get("item") is Dictionary or not Value.valid(t.item) or not _condition(t.item):
			return false
		if t.item.get("taken") != [] or ids.has(t.item.id) or not t.get("ready") is bool:
			return false
		ids[t.item.id] = []
		if not Bleeding.valid(t) or not t.get("guest", false) is bool:
			return false
		if not t.get("trace", .5) is float or not is_finite(t.get("trace", .5)):
			return false
		if not t.get("at") is Vector3 or not t.at.is_finite() or not t.get("points") is PackedVector3Array or t.points.size() > 84:
			return false
		if not t.get("loaded", false) is bool or not t.get("yaw", 0.) is float or not is_finite(t.get("yaw", 0.)):
			return false
		if t.get("loaded", false):
			if not t.ready or not current or data.get("runs", {}).get("job", -1) >= 0:
				return false
			loaded[t.item.id] = t.item.grams
			payload += t.item.grams
			if loaded.size() > CART_SLOTS:
				return false
		if not t.ready:
			if t.item.kind >= River.BASE:
				return false
			active += 1
		if current and data.dragging == t.item.id:
			if not t.ready or t.get("loaded", false) or data.pushing:
				return false
			var candidate := new()
			candidate.xp = data.xp
			candidate.pack = data.pack
			if not candidate.can_drag(t.item):
				return false
			attached = true
		if not t.get("drip", 0.) is float or not is_finite(t.get("drip", 0.)):
			return false
		if not t.get("serial", 0) is int or t.get("serial", 0) < 0 or t.get("serial", 0) > 65535:
			return false
		for point in t.points:
			if not point.is_finite():
				return false
		for key in ["left", "wear", "progress"]:
			if not t.get(key) is float or not is_finite(t[key]):
				return false
	if not _valid_cart(data, payload, loaded):
		return false
	if active > 12 or (current and data.dragging != "" and not attached):
		return false
	var kept := {}
	for row in data.trophies:
		if not row is Dictionary or not Value.valid(row) or not _condition(row):
			return false
		if not row.get("part") is int or (row.part != -1 and row.part not in Loot.types(row.kind)):
			return false
		if ids.has(row.id) and row.part not in ids[row.id]:
			return false
		if not kept.has(row.id):
			kept[row.id] = []
		elif row.part == -1 or -1 in kept[row.id] or row.part in kept[row.id]:
			return false
		kept[row.id].append(row.part)
	if data.has("collectors") and not Collectors.valid(data.collectors):
		return false
	var tier = data.get("house", 1)
	if not tier is int or tier < 1 or tier > HOUSE_NAMES.size():
		return false
	if not _numbers(data.get("mounts"), SHELVES * tier, -1, data.trophies.size() - 1):
		return false
	for t in data.mounts:
		if t != -1 and data.mounts.count(t) > 1:
			return false
	if not _numbers(data.get("furniture"), 4, 0, 4) or not data.get("unlocked") is Array or data.unlocked.size() != 5:
		return false
	for flag in data.unlocked:
		if not flag is bool:
			return false
	for id in data.furniture:
		if not data.unlocked[id]:
			return false
	var settings_count := ITEMS.size() if expanded else (12 if data.has("kit") else 5)
	for key in ["ranks", "modes", "ammo", "finishes"]:
		var maximum := 3 if key == "ranks" else 2
		if key == "finishes":
			maximum = FINISH.size() - 1
		if not _numbers(data.get(key), settings_count, 0, maximum):
			return false
	if current:
		for finish in data.finishes:
			if data.xp < _threshold(Finishes.LEVELS[finish] - 1):
				return false
	return true


func _valid_haul(data: Dictionary, ids: Dictionary) -> bool:
	if not data.get("pack") is Array or data.pack.size() > 32 + Atlas.pockets(MAX_LEVEL):
		return false
	if not data.get("journal") is Array or data.journal.size() > Value.H.IDS.size():
		return false
	if not data.get("sightings") is Dictionary or data.sightings.size() != data.journal.size():
		return false
	for kind in data.journal:
		if not kind is int or kind < 0 or kind >= Value.H.IDS.size() or data.journal.count(kind) != 1:
			return false
		var page = data.sightings.get(kind)
		if not page is Dictionary or not Value.valid(page) or page.kind != kind:
			return false
		if not page.get("young") is bool or not page.get("count") is int or page.count < 0:
			return false
	if not data.get("xp") is int or data.xp < 0 or not data.get("dragging") is String:
		return false
	if not data.get("pushing") is bool:
		return false
	if not data.get("cart_at") is Vector3 or not data.cart_at.is_finite():
		return false
	if not data.get("cart_yaw") is float or not is_finite(data.cart_yaw):
		return false
	var candidate := new()
	candidate.slots = data.slots
	candidate.kit = data.get("kit", [])
	candidate.xp = data.xp
	if data.get("atlas", {}).get("claimed", 1) > candidate.level():
		return false
	for row in data.pack:
		if not row is Dictionary or not Value.valid(row) or not _condition(row) or ids.has(row.id):
			return false
		if row.get("taken") != [] or not candidate.needs(row).is_empty():
			return false
		ids[row.id] = []
		candidate.pack.append(row)
	return true


static func _condition(row: Dictionary) -> bool:
	return row.get("quality") is int and row.quality in [0, 1, 2] and row.get("young") is bool and Decay.valid(row)


func restore(data: Dictionary, gear: Array) -> void:
	migrated_credit = 0
	house = data.get("house", 1)
	collectors = Collectors.new()
	if data.has("collectors"):
		collectors.restore(data.collectors)
	else:
		# Revisiting an old slot shouldn't reroll its first bulletin.
		collectors.key = hash([data.credits, data.get("xp", 0), data.slots])
	supplies = Supplies.new()
	if data.has("supplies"):
		supplies.restore(data.supplies)
	gear.assign(data.slots)
	credits = data.credits
	bribes_paid = data.get("bribes_paid", 0)
	equipped = data.equipped
	shortwing = data.get("shortwing", false)
	zoom_by_item = data.get("zoom_by_item", {}).duplicate()
	if not data.has("version"):
		# Retire the old keepsakes at their full original value. Their living
		# subjects remain in the population. The large folio becomes a barrow.
		for i in gear.size():
			var id := LEGACY.find(gear[i])
			if id > 0:
				gear[i] = ITEMS[6 if id == 3 else id]
		for item in data.records:
			migrated_credit += maxi(1, roundi(item.price * rate(item, data.day) / 100.))
		credits += migrated_credit
		if not equipped:
			equipped = 1
	else:
		for key in ["records", "tracks", "trophies", "mounts", "unlocked", "furniture", "ranks", "modes", "ammo", "finishes"]:
			set(key, data[key].duplicate(true))
	for key in ["ranks", "modes", "ammo", "finishes"]:
		while get(key).size() < ITEMS.size():
			get(key).append(0)
	kit = data.get("kit", []).duplicate()
	vision = data.get("vision", 0)
	instruments = data.get("instruments", true)
	flag = data.get("flag")
	pack = data.get("pack", []).duplicate(true)
	xp = data.get("xp", 0)
	journal = data.get("journal", []).duplicate()
	sightings = data.get("sightings", {}).duplicate(true)
	river_seen = data.get("river_seen", {}).duplicate(true)
	last_kind = data.get("last_kind", -1)
	river_taken = data.get("river_taken", {}).duplicate(true)
	river_hp = data.get("river_hp", {}).duplicate(true)
	atlas.restore(data.get("atlas", {}))
	blood.restore(data.get("blood_marks", PackedVector4Array()))
	if not data.has("blood_marks"):
		blood.import_legacy(tracks)
	if data.get("version", 1) == 2:
		var counted := {}
		var completed := records + trophies
		for t in tracks:
			if t.ready:
				completed.append(t.item)
			else:
				discover(t.item)
		for old in completed:
			discover(old)
			if not counted.has(old.id):
				sightings[old.kind].count += 1
				counted[old.id] = true
	runs.restore(data.get("runs", {}))
	cart_at = data.get("cart_at", CART_HOME)
	cart_yaw = data.get("cart_yaw", 0.)
	_cart_tier = data.get("cart_tier", SAFARI if ITEMS[REINFORCEMENT] in gear else 1)
	_legacy_cart = data.get("legacy_cart", {}).duplicate()
	if data.get("version", 1) == 3 and _cart_tier == SAFARI and cart_mass() > cart_limit() + .001:
		for item in cargo():
			_legacy_cart[item.id] = item.grams
	pushing = data.get("pushing", false)
	dragging = data.get("dragging", "")
	start(gear, not data.get("lost_starter", false))
	if data.has("hotbar"):
		hotbar = data.hotbar.duplicate()
	else:
		# Walks from before shortcuts start with the first six held items
		# in pack order. Once chosen, blank keys remain blank on Continue.
		hotbar.fill(0)
		var index := 0
		for item in slots:
			var id := ITEMS.find(item)
			if id in GEAR:
				hotbar[index] = id
				index += 1
				if index == HOTBAR_COUNT:
					break

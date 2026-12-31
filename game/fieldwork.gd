extends RefCounted
## Photo commissions are independent of journal sightings. Only a print
## handed in at the landing earns credits and XP. Old saves start with a blank roll.
const H := preload("res://fauna/habitats.gd")
const Country := preload("res://forest/country.gd")
const River := preload("res://fauna/river_notes.gd")
# The first eight keys belong to the original album. Do not renumber them.
enum {
	HALL, PORTRAIT, RAIN, BIRD, POND, POD, ROUTE, FREE,
	RIDGE, SHOAL, FAMILY, SHOWER, TINY, NIGHT,
	DAWN, NOON, DUSK, STARS, END
}
const PERMANENT := [HALL, PORTRAIT, RAIN, BIRD, POND, POD, RIDGE, SHOAL, FAMILY, SHOWER, TINY, NIGHT]
const LIGHTS := [DAWN, NOON, DUSK, STARS]
const WINDOWS := ["05:00–08:00", "10:00–15:00", "17:00–20:00", "20:00–05:00"]
const SET_FEE := 80
const SET_XP := 50
const TITLES := [
	"Copper path", "Eye level", "Breaking rain", "Above the leaves",
	"Moon water", "A pod surfaces", "Daily walk", "Free frame",
	"First light", "Silver shoal", "Family tree", "Raincoat", "Small wonders", "Night watch",
	"Daybreak", "High sun", "Last light", "Under the stars"
]
const FEES := [30, 45, 50, 65, 55, 90, 45, 0, 65, 90, 110, 85, 120, 105, 35, 35, 35, 35]
const XP := [30, 45, 45, 60, 50, 80, 25, 0, 55, 85, 100, 75, 110, 95, 20, 20, 20, 20]
const PLACES := [
	Vector2(-22, 12), null, Vector2(19, -18), null, Country.POOLS[0],
	Country.LANDMARKS["Reed Pool"]
]
const TIPS := [
	["Take a photo at Mbau Hall.", "Follow the ochre path past the split root.",
		"Turn left at the bend under the tall trunks."],
	["Crouch and photograph a forest animal.", "Hold C and centre a living animal.",
		"Keep your distance and use the zoom."],
	["Catch rain falling in the storm gap.", "Head for the opening in the canopy.",
		"J brings a passing shower."],
	["Photograph a bird.", "Scan the branches and low forest floor.",
		"Perched birds count too."],
	["Photograph the pond at night.", "Walk southwest to the edge of the pond.",
		"Visit from 20:00 to 05:00 or press 4."],
	["Photograph a hippopotamus.", "Reed Pool is one possible spot.",
		"Stay on the bank and zoom in."],
	["", "Visit the marked site and take a photo.", "A new route appears each forest day."],
	["Take a photo anywhere.", "Your latest unassigned photo stays here",
		"until the next one replaces it."],
	["Take a wide shot from the East ridge at dawn.", "Visit from 05:00 to 08:00 or press 1.",
		"Scroll back to 1× for the whole skyline."],
	["Photograph a live fish.", "Look through the shallows along the river.",
		"Wait for the name of a fish in the viewfinder."],
	["Photograph a monkey or ape at 3.5× or closer.", "Look for troops in the branches and on the ground.",
		"Scroll up to bring a face into focus."],
	["Photograph wildlife in falling rain.", "Follow a passing shower or call one with J.",
		"Check for rain where you are standing."],
	["Photograph a small animal at 4.5× or closer.", "Try a shrew, Jackson’s mouse or a frog.",
		"Scan leaf litter and the margins of pools."],
	["Crouch for a night portrait of any animal.", "Visit from 20:00 to 05:00 or press 4.",
		"Hold C to lower the camera."],
	[], [], [], []
]
# Stable IDs for scenic stops. The daily assignment follows the forest day,
# including a held clock, and an unpaid print is safe across midnight.
const STOPS := [
	["Flooded grove", Vector2(-79, 32)], ["East ridge", Vector2(87, 10)],
	["Mineral clearing", Vector2(-158, -39)], ["North cascade", Vector2(4, -94)],
	["Raffia swamp", Vector2(88, 155)], ["Granite dome", Vector2(-137, -149)],
	["Vine ravine", Vector2(165, -44)], ["Broadleaf tunnel", Vector2(-59, -171)]
]
const LENSES := [1., 1.6, 2.4, 3.5, 4.5, 6., 8., 10.]
const SIZE := Vector2i(480, 270)
const MAX_BYTES := 40960
# The two extra pages share a 180 KiB budget. The four light studies
# replace one another in place, so progress never grows the save.
const FOLIO_BYTES := 18432
var pinned := HALL
var prints := {}
var paid := 0
var paid_day := -1
var sets := 0


func complete(id: int, day: int) -> bool:
	if id == ROUTE:
		return paid_day >= day
	if id >= RIDGE:
		return prints.has(id) and prints[id].filed and not previous_set(id)
	return id >= 0 and id < ROUTE and (paid & (1 << id)) != 0


func previous_set(id: int) -> bool:
	return id >= DAWN and prints.has(id) and prints[id].series <= sets


func count() -> int:
	var total := 0
	for id in PERMANENT:
		if complete(id, 0):
			total += 1
	return total


func unlocked(id: int) -> bool:
	return id < RIDGE or count() >= (6 if id >= DAWN else 3)


func lens_limit() -> int:
	return 3 + floori(count() / 3.)


func lens_progress() -> String:
	match lens_limit():
		3:
			return "3 prints unlock 4.5× and Folio"
		4:
			return "6 prints unlock 6× and Light sets"
		5:
			return "9 prints unlock 8×"
		6:
			return "12 prints unlock 10×"
	return "10× lens unlocked" if sets else "10× lens   ·   One set to rank up"


func rank() -> String:
	var n := count()
	if n == PERMANENT.size():
		return "Keeper of light" if sets else "Master of Ituri"
	if n >= 9:
		return "Canopy artist"
	if n >= 6:
		return "Ituri naturalist"
	if n >= 3:
		return "Forest guide"
	return "Field scout" if n else "New arrival"


func pending(id: int) -> bool:
	if id == FREE or not prints.has(id) or previous_set(id):
		return false
	return not complete(id, prints[id].day)


func light_count() -> int:
	var total := 0
	for id in LIGHTS:
		if prints.has(id) and not previous_set(id):
			total += 1
	return total


func used(subject: String) -> bool:
	for id in LIGHTS:
		if prints.has(id) and not previous_set(id) and prints[id].subject == subject:
			return true
	return false


func _due(rewards: Array, bonus: int) -> int:
	var sum := bonus if light_count() == LIGHTS.size() else 0
	for id: int in prints:
		if pending(id):
			sum += rewards[id]
	return sum


func due() -> int:
	return _due(FEES, SET_FEE)


func due_xp() -> int:
	return _due(XP, SET_XP)


func place(id: int, day: int):
	if id == RIDGE:
		return STOPS[1][1]
	if id == ROUTE:
		return STOPS[day % STOPS.size()][1]
	return PLACES[id] if id >= 0 and id < ROUTE else null


func stop(day: int) -> String:
	return STOPS[day % STOPS.size()][0]


func available(id: int, day: int) -> bool:
	return id >= 0 and id < END and id != FREE and unlocked(id) and not pending(id) and not complete(id, day)


func waypoint(day: int):
	if not available(pinned, day):
		return null
	return place(pinned, day)


func at_site(id: int, day: int, pos: Vector2) -> bool:
	var site = place(id, day)
	if site == null or id == POD:
		return true
	var radius := 9. if id == HALL else (24. if id == POND else 14.)
	return pos.distance_squared_to(site) <= radius * radius


func hint(id: int, day: int, pos: Vector2, hour: float, rain: float, zoom := 1.) -> String:
	if id < 0 or id == FREE:
		return "Free frame"
	if pending(id):
		return "F at the trading desk"
	if complete(id, day):
		return "Filed at camp"
	if id == RIDGE and not at_site(id, day, pos):
		return "East ridge   ·   %d m" % ceili(pos.distance_to(place(id, day)))
	if not at_site(id, day, pos):
		var name: String = stop(day) if id == ROUTE else ["Mbau Hall", "", "Storm gap", "", "Pond"][id]
		return "%s   ·   %d m" % [name, ceili(pos.distance_to(place(id, day)))]
	match id:
		RAIN:
			if rain < .08:
				return "Wait for rain   ·   J"
		POND:
			if hour >= 5. and hour < 20.:
				return "Visit at night   ·   4"
		PORTRAIT:
			return "Crouch near wildlife"
		BIRD:
			return "Find a bird"
		POD:
			return "Find a hippo"
		RIDGE:
			if not in_light(DAWN, hour):
				return "Visit at dawn   ·   1"
			if zoom > 1.:
				return "Zoom out to 1×"
		SHOAL:
			return "Find a fish"
		FAMILY:
			return "Monkey or ape   ·   3.5×"
		SHOWER:
			return "Wait for rain   ·   J" if rain < .08 else "Find wildlife in rain"
		TINY:
			return "Small animal   ·   4.5×"
		NIGHT:
			return "Crouch near wildlife" if in_light(STARS, hour) else "Visit at night   ·   4"
		DAWN, NOON, DUSK, STARS:
			if not in_light(id, hour):
				return "%s   ·   %d" % [WINDOWS[id - DAWN], id - DAWN + 1]
			return "Find a new species"
	return "Take a photo here"


static func in_light(id: int, hour: float) -> bool:
	match id:
		DAWN:
			return hour >= 5. and hour < 8.
		NOON:
			return hour >= 10. and hour < 15.
		DUSK:
			return hour >= 17. and hour < 20.
		STARS:
			return hour >= 20. or hour < 5.
	return false


# The viewfinder and shutter evaluate the same current frame. Give the
# pinned job priority. One photo can fill at most one unpaid assignment.
func match_frame(day: int, pos: Vector2, hour: float, rain: float, low: bool, species: int,
		hippo: bool, zoom := 1., river := -1) -> int:
	if hippo:
		river = River.HIPPO
	var wildlife := species >= 0 or river >= 0
	for id in [pinned, POD, BIRD, PORTRAIT, HALL, RAIN, POND, ROUTE, RIDGE, SHOAL,
			FAMILY, SHOWER, TINY, NIGHT, DAWN, NOON, DUSK, STARS]:
		if not available(id, day) or not at_site(id, day, pos):
			continue
		match id:
			PORTRAIT:
				if not low or species < 0:
					continue
			RAIN:
				if rain < .08:
					continue
			BIRD:
				if species not in H.BIRDS:
					continue
			POND:
				if not in_light(STARS, hour):
					continue
			POD:
				if not hippo:
					continue
			RIDGE:
				if zoom != 1. or not in_light(DAWN, hour):
					continue
			SHOAL:
				if species not in H.FISH and (river < 0 or river >= River.HIPPO):
					continue
			FAMILY:
				if zoom < 3.5 or (species not in H.PRIMATES and species not in [H.LHOEST, H.CHIMP, H.GORILLA]):
					continue
			SHOWER:
				if not wildlife or rain < .08:
					continue
			TINY:
				if zoom < 4.5 or (species not in H.SMALL and species not in H.FROGS):
					continue
			NIGHT:
				if not wildlife or not low or not in_light(STARS, hour):
					continue
			DAWN, NOON, DUSK, STARS:
				if not wildlife or not in_light(id, hour):
					continue
				if used(H.NAMES[species] if species >= 0 else River.NAMES[river]):
					continue
		return id
	return FREE


func keep(id: int, day: int, hour: float, subject: String, jpeg: PackedByteArray) -> void:
	if id != FREE and not available(id, day):
		return
	if id >= DAWN and (subject.is_empty() or used(subject) or not in_light(id, hour)):
		return
	prints[id] = {"day": day, "minute": int(hour * 60.), "subject": subject, "jpeg": jpeg}
	if id >= RIDGE:
		prints[id].filed = false
	if id >= DAWN:
		prints[id].series = sets + 1
	if id != FREE and pinned >= 0 and (pinned == id or not available(pinned, day)):
		pinned = id


func submit(day: int) -> int:
	var amount := due()
	if amount == 0:
		return 0
	for id: int in prints:
		if pending(id):
			if id == ROUTE:
				paid_day = prints[id].day
			elif id >= RIDGE:
				prints[id].filed = true
			else:
				paid |= 1 << id
	if light_count() == LIGHTS.size():
		sets += 1
	if pinned >= 0 and not available(pinned, day):
		# Stay with the photographer's chosen series while it is unfinished.
		var choices := PERMANENT + [ROUTE] + LIGHTS
		if pinned >= DAWN:
			choices = LIGHTS
		elif pinned >= RIDGE:
			choices = PERMANENT.slice(6) + choices
		for id in choices:
			if available(id, day):
				pinned = id
				break
	return amount


func snapshot() -> Dictionary:
	var data := {"pinned": pinned, "paid": paid, "paid_day": paid_day, "prints": prints}
	if sets > 0:
		data.sets = sets
	return data


func restore(data: Dictionary) -> void:
	pinned = data.get("pinned", HALL)
	paid = data.get("paid", 0)
	paid_day = data.get("paid_day", -1)
	sets = data.get("sets", 0)
	prints = data.get("prints", {}).duplicate(true)


static func valid(data) -> bool:
	if not data is Dictionary or not data.get("prints") is Dictionary or data.prints.size() > END:
		return false
	if not data.get("pinned") is int or data.pinned < -1 or data.pinned == FREE or data.pinned >= END:
		return false
	if not data.get("paid_day") is int or data.paid_day < -1:
		return false
	var flags = data.get("paid")
	if not flags is int or flags < 0 or flags >= 1 << ROUTE:
		return false
	var series = data.get("sets", 0)
	if not series is int or series < 0 or series > 1000000000:
		return false
	var subjects := []
	var previous := []
	var lights := 0
	var gallery := 0
	var filed := 0
	for id in data.prints:
		if not id is int or id < 0 or id >= END:
			return false
		var item = data.prints[id]
		if not item is Dictionary or not item.get("day") is int or item.day < 0:
			return false
		if id == ROUTE and item.day < data.paid_day:
			return false
		if not item.get("minute") is int or item.minute < 0 or item.minute >= 1440:
			return false
		if not item.get("subject") is String or item.subject.length() > 80:
			return false
		if not item.get("jpeg") is PackedByteArray or item.jpeg.size() < 4 or item.jpeg.size() > (FOLIO_BYTES if id >= RIDGE else MAX_BYTES):
			return false
		if item.jpeg[0] != 255 or item.jpeg[1] != 216 or item.jpeg[-2] != 255 or item.jpeg[-1] != 217:
			return false
		if flags & (1 << id):
			gallery += 1
			flags &= ~(1 << id)
		if id >= RIDGE and not item.get("filed") is bool:
			return false
		if id >= DAWN:
			lights += 1
			if not item.get("series") is int or item.series < 1 or item.series not in [series, series + 1]:
				return false
			if not in_light(id, item.minute / 60.) or (item.subject not in H.NAMES and item.subject not in River.NAMES):
				return false
			if item.series == series:
				if not item.filed or item.subject in previous:
					return false
				previous.append(item.subject)
			else:
				if item.subject in subjects:
					return false
				subjects.append(item.subject)
				filed += int(item.filed)
	if flags or (data.paid_day >= 0 and not data.prints.has(ROUTE)):
		return false
	if filed == LIGHTS.size() or (series > 0 and lights != LIGHTS.size()):
		return false
	var check := new()
	check.paid = data.paid
	check.prints = data.prints
	# Later pages cannot unlock themselves through an invalid save.
	if gallery < 3 and (data.pinned >= RIDGE or data.prints.keys().any(func(key): return key >= RIDGE)):
		return false
	return check.unlocked(data.pinned) and (lights == 0 or check.unlocked(DAWN))


# Crop the centre of ultrawide / narrow windows to the outlined film area.
# Only the shutter reads a framebuffer. Neither aiming nor walking does so.
static func develop(frame: Image, id := FREE) -> PackedByteArray:
	if not frame or frame.is_empty():
		return PackedByteArray()
	var dims := frame.get_size()
	var ratio := minf(float(dims.x) / SIZE.x, float(dims.y) / SIZE.y)
	var crop := Vector2i(Vector2(SIZE) * ratio)
	if crop != dims:
		frame = frame.get_region(Rect2i((dims - crop) / 2, crop))
	frame.convert(Image.FORMAT_RGB8)
	frame.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_BILINEAR)
	var budget := FOLIO_BYTES if id >= RIDGE else MAX_BYTES
	var qualities := [.84, .66, .45, .25] if id < RIDGE else [.78, .64, .5, .4, .32, .25, .14, .08]
	for quality in qualities:
		var data := frame.save_jpg_to_buffer(quality)
		if not data.is_empty() and data.size() <= budget:
			return data
	return PackedByteArray()


func texture(id: int) -> ImageTexture:
	if not prints.has(id):
		return null
	var frame := Image.new()
	if frame.load_jpg_from_buffer(prints[id].jpeg) != OK or frame.get_size() != SIZE:
		return null
	return ImageTexture.create_from_image(frame)

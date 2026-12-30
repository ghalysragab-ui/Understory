extends RefCounted
## Photo commissions are independent of journal sightings. Only a print
## handed in at the landing earns credits. Old saves start with a blank roll.
const H := preload("res://fauna/habitats.gd")
const Country := preload("res://forest/country.gd")
enum { HALL, PORTRAIT, RAIN, BIRD, POND, POD, ROUTE, FREE }
const TITLES := [
	"Copper path", "Eye level", "Breaking rain", "Above the leaves",
	"Moon water", "A pod surfaces", "Daily walk", "Free frame"
]
const FEES := [30, 45, 50, 65, 55, 90, 45, 0]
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
		"until the next one replaces it."]
]
# Stable IDs for scenic stops. The daily assignment follows the forest day,
# including a held clock, and an unpaid print is safe across midnight.
const STOPS := [
	["Flooded grove", Vector2(-79, 32)], ["East ridge", Vector2(87, 10)],
	["Mineral clearing", Vector2(-158, -39)], ["North cascade", Vector2(4, -94)],
	["Raffia swamp", Vector2(88, 155)], ["Granite dome", Vector2(-137, -149)],
	["Vine ravine", Vector2(165, -44)], ["Broadleaf tunnel", Vector2(-59, -171)]
]
const LENSES := [1., 1.6, 2.4, 3.5, 4.5, 6.]
const SIZE := Vector2i(480, 270)
const MAX_BYTES := 40960
var pinned := HALL
var prints := {}
var paid := 0
var paid_day := -1


func complete(id: int, day: int) -> bool:
	return paid_day >= day if id == ROUTE else (paid & (1 << id)) != 0


func count() -> int:
	var total := 0
	for id in ROUTE:
		if complete(id, 0):
			total += 1
	return total


# Unlock lenses directly from the paid commissions in this save slot.
# The rotating daily stop never counts twice towards a permanent reward.
func lens_limit() -> int:
	var n := count()
	return 5 if n == ROUTE else (4 if n >= 3 else 3)


func lens_progress() -> String:
	match lens_limit():
		3:
			return "4.5× lens at 3 prints"
		4:
			return "6× lens at 6 prints"
	return "6× lens unlocked"


func rank() -> String:
	var n := count()
	if n == ROUTE:
		return "Ituri naturalist"
	if n >= 3:
		return "Forest guide"
	return "Field scout" if n else "New arrival"


func pending(id: int) -> bool:
	if id == FREE or not prints.has(id):
		return false
	return not complete(id, prints[id].day)


func due() -> int:
	var sum := 0
	for id: int in prints:
		if pending(id):
			sum += FEES[id]
	return sum


func place(id: int, day: int):
	if id == ROUTE:
		return STOPS[day % STOPS.size()][1]
	return PLACES[id] if id >= 0 and id < ROUTE else null


func stop(day: int) -> String:
	return STOPS[day % STOPS.size()][0]


func available(id: int, day: int) -> bool:
	return id >= 0 and id < FREE and not pending(id) and not complete(id, day)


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


func hint(id: int, day: int, pos: Vector2, hour: float, rain: float) -> String:
	if id < 0 or id == FREE:
		return "Free frame"
	if pending(id):
		return "F at the trading desk"
	if complete(id, day):
		return "Filed at camp"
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
	return "Take a photo here"


# The viewfinder and shutter evaluate the same current frame. Give the
# pinned job priority. One photo can fill at most one unpaid assignment.
func match_frame(day: int, pos: Vector2, hour: float, rain: float, low: bool, species: int, hippo: bool) -> int:
	for id in [pinned, POD, BIRD, PORTRAIT, HALL, RAIN, POND, ROUTE]:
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
				if hour >= 5. and hour < 20.:
					continue
			POD:
				if not hippo:
					continue
		return id
	return FREE


func keep(id: int, day: int, hour: float, subject: String, jpeg: PackedByteArray) -> void:
	if id != FREE and not available(id, day):
		return
	prints[id] = {"day": day, "minute": int(hour * 60.), "subject": subject, "jpeg": jpeg}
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
			else:
				paid |= 1 << id
	if pinned >= 0 and not available(pinned, day):
		pinned = ROUTE
		for id in ROUTE:
			if available(id, day):
				pinned = id
				break
	return amount


func snapshot() -> Dictionary:
	return {"pinned": pinned, "paid": paid, "paid_day": paid_day, "prints": prints}


func restore(data: Dictionary) -> void:
	pinned = data.get("pinned", HALL)
	paid = data.get("paid", 0)
	paid_day = data.get("paid_day", -1)
	prints = data.get("prints", {}).duplicate(true)


static func valid(data) -> bool:
	if not data is Dictionary or not data.get("prints") is Dictionary or data.prints.size() > FREE + 1:
		return false
	if not data.get("pinned") is int or data.pinned < -1 or data.pinned > ROUTE:
		return false
	if not data.get("paid_day") is int or data.paid_day < -1:
		return false
	var flags = data.get("paid")
	if not flags is int or flags < 0 or flags >= 1 << ROUTE:
		return false
	for id in data.prints:
		if not id is int or id < 0 or id > FREE:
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
		if not item.get("jpeg") is PackedByteArray or item.jpeg.size() < 4 or item.jpeg.size() > MAX_BYTES:
			return false
		if item.jpeg[0] != 255 or item.jpeg[1] != 216 or item.jpeg[-2] != 255 or item.jpeg[-1] != 217:
			return false
		flags &= ~(1 << id)
	return flags == 0 and (data.paid_day == -1 or data.prints.has(ROUTE))


# Crop the centre of ultrawide / narrow windows to the outlined film area.
# Only the shutter reads a framebuffer. Neither aiming nor walking does so.
static func develop(frame: Image) -> PackedByteArray:
	if not frame or frame.is_empty():
		return PackedByteArray()
	var dims := frame.get_size()
	var ratio := minf(float(dims.x) / SIZE.x, float(dims.y) / SIZE.y)
	var crop := Vector2i(Vector2(SIZE) * ratio)
	if crop != dims:
		frame = frame.get_region(Rect2i((dims - crop) / 2, crop))
	frame.convert(Image.FORMAT_RGB8)
	frame.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_BILINEAR)
	for quality in [.84, .66, .45, .25]:
		var data := frame.save_jpg_to_buffer(quality)
		if not data.is_empty() and data.size() <= MAX_BYTES:
			return data
	return PackedByteArray()


func texture(id: int) -> ImageTexture:
	if not prints.has(id):
		return null
	var frame := Image.new()
	if frame.load_jpg_from_buffer(prints[id].jpeg) != OK or frame.get_size() != SIZE:
		return null
	return ImageTexture.create_from_image(frame)

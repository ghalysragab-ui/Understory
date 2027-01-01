extends RefCounted
## A separate sighting record for the moving river populations. Their IDs
## survive roster reordering without changing existing forest journal pages.
const LIMIT := preload("res://forest/country.gd").LIMIT
const Schools := preload("res://fauna/shoals.gd")
# The first 123 journal IDs stay stable for existing walks. Only trade and
# the journal use the combined roster. River ecology retains its local IDs.
const BASE := preload("res://fauna/habitats.gd").GORILLA + 1
# Game weights and relative scarcity, in the same units as habitats.gd.
const MASS_MG := [15000, 3700000, 195000, 1520000000, 310000000]
const RATE := [.74, .31, .37, .18, .08]
const HIPPO := 3
const NILE := 4
const IDS := Schools.IDS + ["hippopotamus_amphibius", "crocodylus_niloticus"]
const NAMES := Schools.NAMES + ["Hippopotamus", "Nile crocodile"]
const NOTES := Schools.NOTES + [
	"Eyes, ears and nostrils sit high on the head. Watch for a cluster of ears breaking the surface together.",
	"Raised ridges run down the back. The eyes and nostrils can stay above the water while the rest of the body sinks."
]
const HABITAT := [
	"Sheltered shallows", "Open channel", "Soft sediment near the bed",
	"Deep pools with easy access to grass", "River margins and sandbanks"
]
const ACTIVITY := [
	"Tight schools along the margins", "Fast turns in open water", "Probes the bed with its chin",
	"Rests in pods and grazes after dusk", "Basks on sand and swims low in the water"
]
const FOOD := [
	"Insects, small crustaceans and plant matter", "Smaller fish", "Insect larvae and worms",
	"Mostly grasses", "Fish, birds and mammals"
]
const CLUE := [
	"Look for very small flashes of copper and blue near the bank.",
	"Follow the open current and watch for a flash of red at the tail.",
	"Look down through the water where the current slows over silt.",
	"Start at Reed Pool, about 325 m south of the landing. Give the whole herd plenty of room.",
	"Rare along the whole river. Watch the waterline from well back on the bank, especially where animals come to drink."
]
var subject
var framing := 0.
var _kind := -1
var _held := 0.


static func scientific(kind: int) -> String:
	var id: String = IDS[kind]
	return id.left(1).to_upper() + id.substr(1).replace("_", " ")


static func valid(pages) -> bool:
	if not pages is Dictionary or pages.size() > IDS.size():
		return false
	for id in pages:
		if not id is String or id not in IDS:
			return false
		var page = pages[id]
		if not page is Dictionary or not page.get("young") is bool:
			return false
		if not page.get("count", 0) is int or page.get("count", 0) < 0:
			return false
		if not page.get("day") is int or page.day < 1:
			return false
		if not page.get("z") is float or not is_finite(page.z) or absf(page.z) > LIMIT:
			return false
	return true


func reset() -> void:
	subject = null
	_kind = -1
	_held = 0.


# Frame, journal and HUD must agree where a fish and a larger animal overlap.
func frame(camera: Camera3D, schools, crowd: Array) -> int:
	var kind: int = schools.observe(camera)
	subject = schools.observed_fish
	framing = schools.framing
	var depth := 36.
	if subject != null:
		depth = (subject.position - camera.global_position).dot(-camera.global_basis.z)
	var giant = _visible_giant(camera, crowd, depth)
	if giant:
		subject = giant
		return HIPPO if giant.hippo else NILE
	return kind


# Require a clear, steady look. A crowd does not multiply the time spent
# watching, and moving across several members of one pod keeps the sighting.
func watch(camera: Camera3D, schools, crowd: Array, pages: Dictionary, day: int, dt: float) -> int:
	var kind := frame(camera, schools, crowd)
	if kind < 0 or pages.has(IDS[kind]):
		_kind = -1
		_held = 0.
		return -1
	if kind != _kind:
		_kind = kind
		_held = 0.
	_held += minf(.15, dt)
	if _held < .34:
		return -1
	var young: bool = subject.young if kind >= HIPPO else schools.observed_young
	pages[IDS[kind]] = {"day": day + 1, "young": young, "z": clampf(camera.global_position.z, -LIMIT, LIMIT)}
	# Keep the subject available to the HUD on the frame that unlocks it.
	_kind = -1
	_held = 0.
	return kind


func _visible_giant(camera: Camera3D, crowd: Array, nearest: float):
	var eye := camera.global_position
	var front := -camera.global_basis.z
	var best = null
	for animal in crowd:
		if not animal.is_visible_in_tree():
			continue
		var size: float = animal.rig.scale.y if animal.get("rig") else (.54 if animal.young else 1.)
		var center: Vector3 = animal.global_position
		center.y += (1.34 if animal.hippo else .5) * size
		var ray := center - eye
		var ahead := ray.dot(front)
		if ahead <= 0. or ahead >= nearest:
			continue
		var margin := (.83 if animal.hippo else .39) * size
		var offset := (ray - front * ahead).length()
		var radius := margin + ahead * .055
		if offset > radius:
			continue
		var query := PhysicsRayQueryParameters3D.create(eye, center, 1)
		if camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			best = animal
			framing = 1. - offset / radius
			nearest = ahead
	return best

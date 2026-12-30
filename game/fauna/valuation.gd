extends RefCounted
## The value of an animal is recorded when encountered. An individual's
## natural scale includes growth but excludes the presentation scale.
const H := preload("res://fauna/habitats.gd")
const Appearance := preload("res://fauna/appearance.gd")
const VARIANT := ["Natural", "Copper", "Shadow", "Moonlit"]
const RARITY := ["Common", "Uncommon", "Rare", "Legendary"]
const PREMIUM := [1., 1.45, 2.65, 5.]


static func price(kind: int, grams: float, tier: int) -> int:
	# A sublinear baseline keeps small species valuable. Within a species,
	# a heavier individual and a less frequent colour both raise the quote.
	var nominal: float = H.MASS_MG[kind] * .001
	var base := 5. + 19. * sqrt(nominal * .001)
	var scarcity: float = 1. + .58 * (1. - H.RATE[kind])
	return maxi(1, roundi(base * scarcity * pow(grams / nominal, .82) * PREMIUM[tier]))


static func describe(animal) -> Dictionary:
	var k: int = animal.kind
	var individual: int = animal.life.individual
	# Build contributes most to mass. A small condition offset lets two
	# similar-sized animals overlap, with no influence on habitat RNG.
	var condition := .98 + .04 * float(hash(individual ^ 0x3CA1) % 10001) / 10000.
	var growth: float = animal.life.scale_at(k)
	var build: float = animal.natural_size / growth
	var adult: float = H.MASS_MG[k] * .001 * pow(build, 3.) * condition
	if H.ADULT_RANGE_G.has(k):
		var bounds: Vector2 = H.ADULT_RANGE_G[k]
		adult = clampf(adult, bounds.x, bounds.y)
	var grams := roundf(adult * pow(growth, 3.) * 100.) * .01
	var tier := Appearance.morph(individual)
	return {
		"id": H.IDS[k] + "/" + str(individual),
		"kind": k,
		"name": H.NAMES[k],
		"variant": VARIANT[tier],
		"rarity": RARITY[tier],
		"natural_scale": animal.natural_size,
		"grams": grams,
		"price": price(k, grams, tier)
	}


static func valid(record: Dictionary) -> bool:
	if record.has("coat_mark") and not preload("res://fauna/coat_mark.gd").valid(record.coat_mark):
		return false
	if not record.get("id") is String or not record.get("kind") is int:
		return false
	for field in ["name", "variant", "rarity"]:
		if not record.get(field) is String:
			return false
	var k: int = record.kind
	if k < 0 or k >= H.IDS.size():
		return false
	var id: String = record.id
	var suffix := id.trim_prefix(H.IDS[k] + "/")
	if id == suffix or not suffix.is_valid_int() or suffix.length() > 10:
		return false
	var individual := suffix.to_int()
	if individual < 0 or individual > 0xffffffff or str(individual) != suffix:
		return false
	if not record.get("grams") is float or not record.get("price") is int:
		return false
	var scale: Variant = record.get("natural_scale", 1.)
	if not scale is float or not is_finite(scale) or scale < .3 or scale > 1.1:
		return false
	var grams: float = record.grams
	var nominal: float = H.MASS_MG[k] * .001
	if not is_finite(grams) or grams < nominal * .04 or grams > nominal * 1.30:
		return false
	var tier := Appearance.morph(individual)
	return (
		record.get("name") == H.NAMES[k]
		and record.get("rarity") == RARITY[tier]
		and record.get("variant") == VARIANT[tier]
		and record.price == price(k, grams, tier)
	)

extends SceneTree
## Baseline curve from the preceding release. Test the size-class boundary
## independently of the live HUD and its rounding to whole points.
const Trade := preload("res://trade.gd")
const H := preload("res://fauna/habitats.gd")
const GRAMS := [100., 1000., 5000., 20000., 65000., 95000., 250000., 600000., 3000000.]
const BASE := [6., 15., 25., 42., 69., 79., 118., 160., 225.]
var failures := 0


func verify(grams: float) -> void:
	var previous: float = BASE[-1]
	for i in range(1, GRAMS.size()):
		if grams <= GRAMS[i]:
			var fraction := clampf(inverse_lerp(GRAMS[i - 1], GRAMS[i], grams), 0., 1.)
			previous = lerpf(BASE[i - 1], BASE[i], fraction)
			break
	# The extension below 100 g starts at 1 HP. The last segment
	# continues beyond 3 tonnes to distinguish heavier adult frames.
	if grams < 100.:
		previous = 1. + .5 * sqrt(grams)
	elif grams > 3000000.:
		previous = 225. + (grams - 3000000.) * 65. / 2400000.
	var large := grams > 95000.
	var expected := previous * (1.20 if large else 1.10)
	if (Trade.bulk({"grams": grams}) == 2) != large or not is_equal_approx(Trade.max_health(grams), expected):
		failures += 1
		push_error("Health at %s grams should be %s" % [grams, expected])


func _initialize() -> void:
	for grams in GRAMS + [0., 1., 99., 94999., 95001., 3000001., 6000000.]:
		verify(grams)
	var count := 0
	for weights in [H.MASS_MG, Trade.River.MASS_MG]:
		for mass in weights:
			verify(mass / 1000.)
			count += 1
	# Old live river records have a saved maximum. Accept the new range and the two older floors.
	var state := {"health": .6, "progress": .4, "maximum": 6., "left": 5., "loss_rate": .01, "day": 1.}
	for maximum in [0., 1., 1.1, 2., 6., 6.6, 225., 270., 271., 810.]:
		state.maximum = maximum
		if Trade._valid_river_state(state) != (maximum >= 1.1 and maximum <= 270.):
			failures += 1
			push_error("River record at %s HP" % maximum)
	if not failures:
		print("PASS size bonus for %d species, large cutoff, curve limits and old river saves" % count)
	quit(int(failures > 0))

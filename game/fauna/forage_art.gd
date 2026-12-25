extends "res://forest/brush.gd"
## Reusable little studies at roughly hand scale. Colour alpha picks the
## same solid, non-flexing pigment used for fruit in river_trees.gd.


func tone(hex: String) -> Color:
	return Color(Color(hex), 0.71)


func fruit(palette: Array, count: int, size: Vector3):
	for i in count:
		var angle := 2.4 * i
		var p := radial(angle) * size.x * 1.52 * sqrt(i)
		var r := size * rand(0.76, 1.12)
		p.y = r.y * 0.79
		dome(p, r, tone(palette[i % palette.size()]), 7, 0.09)
		var cap := p + UP * r.y * 0.82
		dome(cap, r * Vector3(.31, .19, .34), tone("492537"), 5)
		if i == 0:
			limb([cap, cap + Vector3(.014, .023, .009)], [.005, .003], tone("8a6937"), 4)
		# A warm shoulder where the ripe skin catches the light.
		dome(p + Vector3(.58, .52, -.21) * r, r * Vector3(.26, .14, .28), tone("ffbe4c"), 5)
	leaf(Vector3(0, .007, 0), 0.64, .14, .04, .013, Color(.27, .42, .085, .25))


func seeds():
	# The two halves curl apart around exposed cream-coloured beans.
	for i in 2:
		var start := Vector3(-.16, .009, 0.)
		var a := .27 if i else -.27
		leaf(start, a, .32, .047, .018, Color(.69, .26, .046, .24), 6)
		leaf(start + UP * .009, a, .3, .032, .021, Color(.92, .55, .21, .25), 5)
	for i in 4:
		var p := Vector3(i * .069 - .096, .023, rand(-.046, .046))
		dome(p, Vector3(.031, .022, .026), tone("563034"), 7)
		dome(p + UP * .011, Vector3(.024, .016, .022), tone("ffc16a"), 7)


func nest():
	# Weathered flutes rise from the skirt of a broken termite chimney.
	dome(Vector3.DOWN * .01, Vector3(.29, .14, .25), tone("70373b"), 9, .24)
	for i in 8:
		var side := radial(i * 2.4)
		var foot := side * (.067 * sqrt(i))
		var top := foot * .65 + UP * (.42 - .033 * i + rand(-.036, .024))
		limb(
			[foot - UP * .06, foot + UP * .097, top - UP * .053, top],
			[.117, .095, .059, .036],
			tone(["ae5839", "76383b", "d98240"][i % 3]),
			7,
			.25
		)
		dome(top, Vector3(.033, .008, .032), tone("372535"), 6)
		if i % 2 == 0:
			dome(top - UP * .052 + side * .048, Vector3(.023, .03, .022), tone("34203a"), 6)


func fungus():
	for i in 5:
		var p := radial(2.4 * i) * .074 * sqrt(i)
		var s := 1.17 - i * .124
		var tip := p + Vector3(.016, .118, -.009) * s
		limb([p - UP * .02, tip], [.018 * s, .012 * s], tone("fbc581"), 5)
		dome(tip, Vector3(.067, .022, .058) * s, tone("ffcc79"), 8)
		dome(tip + UP * .014 * s, Vector3(.061, .034, .056) * s, tone("cc4d28"), 8)
		dome(tip + UP * .036 * s, Vector3(.042, .019, .037) * s, tone("f99232"), 7)


func gallery():
	# Ants on exposed heartwood. Two forked twigs frame the dark trail.
	var a := Vector3(-.23, .029, -.05)
	var b := Vector3(.22, .03, .04)
	limb([a, Vector3(0, .038, 0), b], [.053, .047, .038], tone("502c36"), 7, .21)
	limb(
		[Vector3.ZERO, Vector3(.08, .07, -.1), Vector3(.085, .08, -.16)],
		[.022, .015, .004],
		tone("7d4230"),
		5
	)
	leaf(a + UP * .052, .2, .45, .039, .006, Color(.71, .35, .14, .22), 6)
	for i in 7:
		var p := a.lerp(b, .11 + .124 * i) + UP * .072 + Vector3(0., 0., .009 * sin(i * 2.4))
		dome(p, Vector3(.008, .005, .005), tone("271929"), 5)
		dome(p + Vector3(.012, 0, .002), Vector3(.005, .004, .004), tone("472232"), 5)


func spoor(hoof: bool):
	for i in 3:
		var p := Vector3((i - 1) * .17, .008, .037 if i % 2 == 0 else -.037)
		if hoof:
			for z in [-.02, .02]:
				dome(p + Vector3(0., 0., z), Vector3(.049, .009, .017), tone("352130"), 6)
		else:
			dome(p, Vector3(.024, .009, .024), tone("291d29"), 6)
			for j in 3:
				dome(p + Vector3(.028, .001, (j - 1) * .018), Vector3(.01, .006, .007), tone("28192c"), 5)


# A small cache under curled leaves, with a tuft of fur and the end
# of the tail visible at one side. No extra live animal or animation.
func cache_meal():
	dome(Vector3(0., .025, 0.), Vector3(.13, .062, .071), tone("604235"), 9)
	dome(Vector3(.091, .029, 0.), Vector3(.056, .044, .041), tone("845641"), 7)
	limb(
		[
			Vector3(-.096, .034, 0.),
			Vector3(-.144, .013, .026),
			Vector3(-.18, .011, .09),
			Vector3(-.22, .01, .096)
		],
		[.011, .009, .006, .001],
		tone("9c6b5c"),
		5
	)
	for i in 4:
		var angle := i * 1.82
		leaf(
			Vector3(.0, .085, .0) - radial(angle) * .08,
			angle,
			.241,
			.068,
			-.063,
			tone(["7f422c", "9e592b", "66532c", "b07940"][i]),
			5
		)

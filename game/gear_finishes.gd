extends RefCounted
## The first three finish IDs also occur in older saves. New entries share
## their three main pigments with the little swatches at the trading desk.
const NAMES := ["Timber", "Jade", "Amber", "Water Lily", "Sunbird", "Moonpool", "Orchid", "Starfall"]
const LEVELS := [1, 1, 1, 3, 8, 16, 28, 45]
const MOTIFS := [
	"Warm grain and teal enamel",
	"Deep jade and copper",
	"Honey gold and garnet",
	"Lily pads on rippling teal",
	"Scarlet and turquoise plumes",
	"Silver moons on cobalt water",
	"Pink orchids with gold hearts",
	"Gold constellations on indigo"
]
const SWATCHES := [
	[Color("b95026"), Color("f09542"), Color("1c9394")],
	[Color("106663"), Color("45c1a2"), Color("c8562f")],
	[Color("df7829"), Color("ffc957"), Color("8b3345")],
	[Color("0b7779"), Color("98f3c3"), Color("ffcd70")],
	[Color("c12b42"), Color("ffb645"), Color("52e6d3")],
	[Color("2856b9"), Color("ddf7ff"), Color("54ccff")],
	[Color("77339c"), Color("ff83cc"), Color("ffdf81")],
	[Color("20244d"), Color("ffd065"), Color("67f1d4")],
]


static func colors(index: int) -> Array[Color]:
	var result: Array[Color] = []
	result.assign(SWATCHES[clampi(index, 0, SWATCHES.size() - 1)])
	return result

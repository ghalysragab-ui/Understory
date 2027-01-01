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


# Default pigments for the twelve atlas unlocks. The shop uses the same
# colors as the equipment artwork, including the foil on the enamel badges.
const SIGNATURES := {
	20: [Color("617c32"), Color("f6e5a0"), Color("cbef66")],
	21: [Color("485978"), Color("d6eeff"), Color("80c3e7")],
	22: [Color("824ca6"), Color("edc0ff"), Color("64efbb")],
	23: [Color("884532"), Color("ffb756"), Color("ff5835")],
	24: [Color("057578"), Color("e69a54"), Color("76ffef")],
	25: [Color("72315b"), Color("ff96b6"), Color("ffeabe")],
	26: [Color("eedaa5"), Color("a2daff"), Color("4987ff")],
	27: [Color("77412c"), Color("ffca56"), Color("d98534")],
	28: [Color("1d3b72"), Color("fff4db"), Color("76d9ff")],
	29: [Color("168558"), Color("f9a670"), Color("8feebb")],
	30: [Color("c87c23"), Color("ffdc73"), Color("ff4433")],
	31: [Color("3b2f89"), Color("ffda6d"), Color("88e3ff")]
}


static func signature(id: int) -> Array[Color]:
	var result: Array[Color] = []
	result.assign(SIGNATURES.get(id, SWATCHES[0]))
	return result

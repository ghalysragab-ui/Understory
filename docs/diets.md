# Food preferences

[Diet](../game/fauna/diet.gd) scores a point on the ground or a real branch from 0 to 1. The scores describe local feeding opportunities. They do not measure abundance, calories or observed diet percentages.

| Residents | What improves the score |
| --- | --- |
| African giant shrew, Jackson’s soft-furred mouse, forest giant pouched rat | Damp litter for invertebrates, fallen seeds for the mouse, a broader mix of fruit, seeds and invertebrates for the rat |
| Striped grass mouse, forest buffalo | Tussocks and sedges in open areas, with low shoots as an alternative. Buffalo favour damp margins |
| Black guineafowl, Congo peafowl, hadada ibis | Litter to scratch for seeds and insects, shaded humus for peafowl, open wet soil for ibis |
| African brush-tailed porcupine, red river hog | Root clumps, shoots and fallen fruit. Hogs also favour moist soil for rooting |
| Peters’ and yellow-backed duikers | Fruit fall and shoots, with more weight on raised leaves for the larger yellow-backed duiker |
| Bongo, okapi | Mixed browse for bongo, broad leaves near shoulder height for okapi |
| Gosling’s water rat, white-crested tiger heron, Pel’s fishing owl | A wet sand lip, shallow water, and low lookouts close to the river respectively |
| Black-and-white-casqued hornbill, great blue turaco, Böhm’s bush squirrel | Fruiting branches for both birds, additional young foliage for turaco and seed-bearing trees for squirrel |
| Blue duiker, water chevrotain | Both seek fallen fruit. The duiker also nibbles shoots, and the chevrotain favours humid patches by water |
| Sitatunga, giant forest hog | Wet sedges and shoots for sitatunga, grass mixed with tender plants for giant forest hogs |
| African civet, servaline genet, African golden cat | Fallen food, cover and invertebrates predict where small prey might forage. The civet also feeds directly on fruit, the genet seeks shade and the cat uses grass and cover |
| Marsh mongoose | Shallow wet banks with invertebrates |
| Giant pangolin | Root clumps and decaying litter as possible ant and termite sites |
| Forest elephant | A mixture of taller browse, low growth, grass and fallen fruit |

Rooted plant form, height and spread come from the vegetation index. Only settled loose leaves contribute to litter density, so a scuffed leaf moves that cue when it lands. The sampler also uses local soil wetness, terrain height, river bends and channel width. Nearby *Musanga* and strangler figs indicate extra fallen fruit. African oil palms provide a tighter cluster of dropped fruit and nuts. Mbau, *Julbernardia* and *Cynometra* indicate seed fall. Fruit availability varies across a crown and turns over with the existing game calendar.

These are habitat proxies. Individual fruits, seeds, roots, insects and fish have no independent inventory. Predators investigate likely prey habitat without pursuing or removing another resident. The servaline genet is shown on the ground during a foraging visit. Its arboreal activity is outside this depiction. The plant associations, ripening pattern, reach distances and score weights are design estimates.

## Evidence and checks

- [EltonTraits 1.0, Wilman et al. 2014](https://doi.org/10.1890/13-1917.1) provides broad food categories. The [mammal table](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Wilman_etal_2014/Wilman_etal_2014_MamFuncDat.csv) covers all 23 mammals, with buffalo pooled at *Syncerus caffer*, the giant pangolin as *Manis gigantea* and the golden cat as *Profelis aurata*.
- [AVONET, Tobias et al. 2022](https://doi.org/10.1111/ele.13898) provides the [trophic niches and lifestyles](https://github.com/gbravo1/dry_diagonal_traits_birds/blob/992b94b55769d76e7fbaba3458d9a863f3f2ee6b/AVONET_EcoData.csv) of all seven birds. The [catalogue](../future/wildlife/Understory-Wildlife.json) guides habitat and feeding gestures.
- Run `godot --headless --path game --script ../tests/test_diet.gd` from the repository root to check preferences on controlled patches without spawning residents.

# Wildlife studies · rivers, marshes and crowns

The [model registry](../game/fauna/river_new.gd) selects 40 species by their permanent [catalogue IDs](../future/wildlife/Understory-Wildlife.json). Each has an adult and juvenile mesh set. The models use original vertex-painted geometry, articulated joints and the forest coat shader. No photographs or imported animal meshes are used.

Look for the contrast between a long curved hornbill casque and the shorter hooked beak of an eagle. Herons have stripes that follow the bend of the neck. The African fish eagle has a white adult hood and a chestnut breast. The juvenile has mottled brown plumage. Younger birds have shorter flight feathers and tails.

On the ground a Gaboon viper carries its diamonds on a more tightly bent body than a python. The forest cobra spreads its hood while alert. The chameleon’s eyes pivot separately as the body rocks. A Nile monitor folds its legs in the water, leaving the banded tail free to sweep. Scutes surround the tortoise’s domed shell, while the flatter softshell has spots and a narrow breathing tube.

The frogs tuck, extend and collect their legs around each hop. The aquatic species kick with webbed feet. Banana and reed frogs have individual toe pads and pulsing throats. The four barbs have independently moving gill covers, jaws, paired fins and two caudal joints. The forked tail and fin rays follow the stroke.

## What to watch for

Try the river landing in daylight with a shoal of barbs. A hungry fish can turn toward a feeding neighbour it can see. A fish remembers where it just finished eating for fourteen seconds. On alarm, individuals fan out and give each other more space. The shoal can divide around a shallow bank. If a submerged root interrupts a stroke, the swimmer remembers the blocked direction briefly and can turn aside.

The softshell and the three aquatic frogs periodically swim up from their usual depths, pause just below the surface and descend. An alarm interrupts the trip and a blocked ascent prompts another attempt elsewhere. The timing and depth margins are illustrative. The game does not track blood oxygen.

In the trees, watch for a fishing owl or fish eagle turning to inspect a shallow fish. A crowned eagle can watch a climber. These glances require sight and the birds still use local feeding opportunities. An animal under threat in the canopy can favour lower, inner branches when danger comes from above, and higher ones when it comes from below. The last six footholds gradually lose their influence. Even on an isolated bough, an animal can stay put instead of pacing back and forth. A hungry animal can revisit the vicinity of a productive crown once its food has had time to recover.

[Controlled encounters](../tests/test_canopy_water.gd) exercise all eight aquatic species, including surfacing, interrupted trips, meal choices and a submerged obstacle. A single branch tests whether a fish eagle reverses immediately and whether its memory fades.

## Scale and evidence

All unsourced dimensions, colours, motions and age effects are modelling choices. The measurements below describe a neutral adult before individual variation. They do not establish local sex or size distributions. The game controls growth separately from juvenile markings and proportions. The juvenile frog is a small post-metamorphic frog.

### Birds

[AVONET](https://doi.org/10.1111/ele.13898) supplies pooled species values from the [species table](https://github.com/gbravo1/dry_diagonal_traits_birds/blob/992b94b55769d76e7fbaba3458d9a863f3f2ee6b/AVONET_EcoData.csv). The first two columns of measurements are Tail.Length and Beak.Length_Culmen in millimetres, with the fish eagle listed under *Haliaeetus vocifer*. The tail is measured from its attachment to the longest feather. The culmen guides the beak shape. Body length from bill to tail and full spread are provisional design targets. The resting projection of a heron with its neck folded can be much shorter.

| Species | Tail mm | Culmen mm | Bill to tail m | Span m |
|---|---:|---:|---:|---:|
| White-thighed hornbill | 268.1 | 132.8 | 0.74 | 1.17 |
| Trumpeter hornbill | 232.2 | 113.7 | 0.62 | 1.02 |
| Crowned eagle | 367.1 | 53.3 | 0.88 | 1.78 |
| Palm-nut vulture | 196.8 | 57.5 | 0.615 | 1.47 |
| African fish eagle | 228.0 | 58.4 | 0.73 | 1.99 |
| Spot-breasted ibis | 104.0 | 120.1 | 0.50 | 0.94 |
| Goliath heron | 228.6 | 198.8 | 1.42 | 2.19 |
| Purple heron | 113.2 | 125.9 | 0.86 | 1.40 |
| Saddle-billed stork | 280.8 | 288.1 | 1.50 | 2.51 |
| African woolly-necked stork | 193.0 | 152.8 | 0.87 | 1.72 |
| African darter | 242.7 | 86.9 | 0.88 | 1.23 |

### Frogs

[AmphiBIO](https://doi.org/10.1038/sdata.2017.123) provides a comparison in the [Body_size_mm column](https://github.com/rdmpage/amphibio/blob/c437acbc65b51b66e3dc4abd821ebe1cb06b200c/AmphiBIO_v1.csv). Its [metadata](https://github.com/rdmpage/amphibio/blob/c437acbc65b51b66e3dc4abd821ebe1cb06b200c/Metadata.pdf) defines this as **maximum adult snout-to-vent length** for frogs. The model targets are illustrative individuals, with the hind legs excluded. *Xenopus epitropicalis* appears in that dataset as *Silurana epitropicalis*.

| Species | Rig SVL mm | AmphiBIO maximum mm |
|---|---:|---:|
| *Hymenochirus boulengeri* | 31 | Unavailable |
| *Xenopus petersii* | 73 | 80 |
| *Xenopus epitropicalis* | 48 | 50 |
| *Phrynobatrachus auritus* | 31 | 37 |
| *Afrixalus equatorialis* | 25 | 38 |
| *Afrixalus fulvovittatus* | 28 | 30 |
| *Afrixalus laevis* | 24 | 25 |
| *Hyperolius langi* | 29 | 31 |
| *Hyperolius platyceps* | 30 | 37 |
| *Hyperolius rossii* | 28 | Unavailable |
| *Leptopelis christyi* | 48 | 62 |
| *Leptopelis millsoni* | 66 | 87 |
| *Arthroleptis variabilis* | 35 | 37.8 |

### Reptiles and fish

Species-specific published dimensions remain unverified for this group. These provisional sizes use the painted model’s own anatomical landmarks. Snake length follows the body centreline. Lizard measurements run from snout to tail base. Turtle measurements use the long axis of the carapace. Total fish length includes the longest caudal lobe.

| Species | Landmark | Model target mm |
|---|---|---:|
| Gaboon viper | Total | 1310 |
| Ornate water snake | Total | 940 |
| Angola green snake | Total | 790 |
| African rock python | Total | 3560 |
| Jameson’s mamba | Total | 1960 |
| Forest cobra | Total | 1830 |
| Owen’s chameleon | SVL | 152 |
| Boulenger’s pygmy chameleon | SVL | 52 |
| Striped skink | SVL | 106 |
| Nile monitor | SVL | 765 |
| Forest hinge-back tortoise | Shell | 289 |
| African softshell turtle | Shell | 587 |
| Large-headed Epulu barb | Total | 298 |
| Tail-striped barb | Total | 347 |
| Mawambi barb | Total | 298 |
| Long-dorsal barb | Total | 321 |

## Reproduce the checks

Run the following from the repository root. The second command needs a native display.

```sh
godot --headless --path game --script ../tests/test_river_new.gd
godot --path game --resolution 364x252 --audio-driver Dummy --fixed-fps 30 --script ../tests/capture_river_new.gd
```

Append `-- --motion` or `-- --young` to the second command for the other poses. The three PNGs in `build/shots` are named `river_new_adult`, `river_new_motion` and `river_new_young`. Read left to right in groups of birds, snakes, other reptiles, frogs and fish. Each animal is independently framed with an orthographic lens. These are studio checks of the live rigs. Relative size, habitat placement and encounter frequency cannot be inferred from these sheets.

The automated test checks 40 unique IDs, shared adult meshes, separate juvenile geometry, different markings and moving, finite joints across each pose. It also measures bird tail extent, snake centreline length, frog snout-to-vent length and fish projection. Limbs and scales use overlapping pieces, so small seams can show at extreme bends or close magnification.

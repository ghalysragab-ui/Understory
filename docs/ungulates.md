# Forest floor mammals

These original GDScript models use the catalogue IDs. The African brush-tailed porcupine shares a four-footed rig with the two ungulates and is a rodent. The models add no eligibility or encounter rules. Peters’ duiker retains its observation-only designation.

## Metric scale

[PanTHERIA, Jones et al. 2009, MSW05 table](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Jones_etal_2009/PanTHERIA_1-0_WR05_Aug2008.txt) reports adult head and body length in millimetres in column 13-1. The species rows do not split adults by sex. The table below gives those measurements and the reference builds before individual variation. The head and body measurement excludes the tail.

| Catalogue ID | Adult head and body | Model in neutral pose | Approximate model shoulder |
| --- | ---: | ---: | ---: |
| `cephalophus_callipygus` | 1,014.28 mm | 1.014 m | 0.52 m |
| `potamochoerus_porcus` | 1,369.30 mm | 1.369 m | 0.68 m |
| `atherurus_africanus` | 430.99 mm | 0.431 m | 0.18 m |

The shoulder heights are provisional modelling estimates. [Nowak 1999, p. 1058, transcribed measurement table](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Nowak__1999/Artiodactyla/Nowak_1999_Artiodactyla.csv) gives a 585–965 mm shoulder and a 300–432 mm tail for the genus *Potamochoerus*, pooling *P. porcus* and *P. larvatus*. Its measurement statement does not distinguish sex or age. Species-specific shoulder figures remain unverified. The mass and length columns are independent.

For the model check, measure the forward axis across the baked torso, neck and face vertices in the relaxed upright pose at unit scale. The stance, visual markings and limb timing are artistic approximations. Different neck poses change the projected length.

## Silhouette and movement

The [catalogue](../future/wildlife/Understory-Wildlife.json) and [behaviour notes](../future/wildlife/Behaviour.md) guided the marking and movement choices.

- Peters’ duiker has a russet flank, a dark saddle widening over the rump, a pale throat, short horns and independently turning ears. The neck bends to browse. Faster movement brings the feet into a staggered bound.
- The red river hog has a copper coat, a pale dorsal crest, cream cheek whiskers, a dark mask and pointed tasselled ears. The snout dips and sweeps during rooting, then lifts in alarm.
- The African brush-tailed porcupine has a low profile, overlapping pale-tipped spines, whiskers and a thin tail ending in a spreading brush. Alarm raises the tail and shakes the brush.

The three models share paired limb segments that fold at opposite angles in the forelegs and hind legs. Joint placement, rattle frequency, feeding rhythm and the transitions between gaits are animation choices. No photographic textures or external models are used.

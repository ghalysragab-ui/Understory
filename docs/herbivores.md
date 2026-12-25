# Forest browsers and grazers

These four original GDScript rigs use the IDs and field marks in the [wildlife catalogue](../future/wildlife/Understory-Wildlife.json). All geometry, coat patterns and animation are generated locally in [herbivores.gd](../game/fauna/herbivores.gd). No animal photographs, textures or external meshes are bundled.

## Scale

[PanTHERIA, Jones et al. 2009, MSW05 table](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Jones_etal_2009/PanTHERIA_1-0_WR05_Aug2008.txt) gives adult head and body length in millimetres in column 13-1. Those rows pool sexes. Model lengths are the forward extent of the baked torso, neck, face and jaw in the neutral standing pose, before individual variation. They exclude the tail. Heights are approximate at the shoulder.

| Catalogue ID | Adult reference length | Model length | Model shoulder |
| --- | ---: | ---: | ---: |
| `cephalophus_silvicultor` | 1,324.76 mm | 1.326 m | 0.78 m |
| `tragelaphus_eurycerus` | 2,274.99 mm | 2.273 m | 1.26 m |
| `syncerus_caffer_nanus` | 2,525.86 mm across *Syncerus caffer* | 2.189 m | 1.10 m |
| `okapia_johnstoni` | 2,000 mm | 1.998 m | 1.56 m |

[Nowak 1999, transcribed measurements](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Nowak__1999/Artiodactyla/Nowak_1999_Artiodactyla.csv) gives shoulder heights of 1.10–1.40 m for bongo and 1.50–1.80 m for okapi. The buffalo data cover all forms of *Syncerus caffer*, including savanna buffalo. The forest buffalo model uses the smaller end of the reported 2.10–3.40 m length and 1.00–1.70 m shoulder ranges. These are provisional choices for the forest subspecies. The yellow-backed duiker’s shoulder height is also provisional.

## Field marks and animation

- The yellow-backed duiker has a dark arched back, a triangular gold patch with a crest that lifts in alarm, short swept horns and a russet forelock. It reaches down to feed and switches to a staggered bound at speed.
- The bongo has a chestnut coat with twelve tapering white flank stripes on each side, a narrow mane, cheek spots, pale leg bands and spiral horns. Its head tips back when running.
- The forest buffalo has a reddish barrel, darker neck, heavy dewlap, flared ears with fringes and compact, upturned horns. It grazes close to the ground with a slow side sweep and flicks its ears.
- The okapi has a sloping back, velvet brown coat, striped haunches and limbs, pale socks, mobile ears and short ossicones. It reaches sideways to browse and swings the legs on each side nearly together at a walk.

The markings, proportions, jaw movement and gait timing are artistic approximations. The game supplies the motion and alertness signals. These rigs do not change encounter rates or eligibility.

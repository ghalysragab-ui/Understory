# Reading the animals

[Compare the original and enlarged troop](screens/chimp-scale.jpg). The two Godot captures use the same player camera, trail, poses, light and age mix. The player's eye is 1.65 m above the trail. In the forest, the typical adult chimpanzee now stands about **1.85 m to the crown** and **1.55 m to the top of the shoulders** while walking on its knuckles. Look for the steep slope from shoulders to hips, a deep brow, a projecting muzzle, long forearms and curled fingers. On the base model the adult’s two arm bones total 75 cm on each side, against 56 cm for the two leg bones. At a walk the ape shifts its chest over the supporting side and swings its free hand out around the body. The much smaller L’Hoest’s monkey plants an open palm, wears a pale bib and carries a long balancing tail.

## Eyes and faces

[Matched views in the forest](screens/forest-faces.jpg) show the gorilla, leopard, baboon, duiker and mouse before and after the facial pass. See [the second comparison](screens/river-and-canopy-faces.jpg) for the chimpanzee, civet, red river hog and birds. These are staged shots made with the game renderer.

The [eye mesh](../game/fauna/eye.gd) curves the pupil and iris over the same surface. A small reflection and [staggered blinks](../game/fauna/eye.gdshaderinc) use the existing material. Animals without movable eyelids keep their eyes open. Brow lines, cheek pads, nostrils, beak shapes and markings vary between species. Both age stages use the same joints as the old models.

## Scale in the forest

The [species settings](../game/fauna/habitats.gd) apply these deliberate exaggerations to adult and juvenile bodies in the forest. Unlisted species retain their former sizes, including all rodents, birds, bats, the potto and the elephant.

| Species | Increase in height, width and length |
| --- | ---: |
| Chimpanzee | 65% |
| Baboon | 38% |
| Mantled guereza and Angola colobus | 32% and 30% |
| Mangabey | 28% |
| Blue, De Brazza’s and owl-faced monkeys | 25% |
| L’Hoest’s and red-tailed monkeys | 23% and 20% |
| Leopard and African golden cat | 22% and 15% |
| Red river hog and giant forest hog | 18% and 12% |
| Yellow-backed duiker | 14% |

An animal needs room for its enlarged body. Its clearance, shadow, reach and stride follow its growth. Its pace, escape speed, jump power and voice still use its underlying build and age.

## Base model measurements

The dimensions of the limbs above describe the original adult model, which measures 1.12 m to the crown and 0.94 m to the shoulders. The chimpanzee represents a robust adult. [PanTHERIA](https://doi.org/10.1890/08-1494.1) lists 796.09 mm for average adult head and body length. [Nowak's primate table, p. 622](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Nowak__1999/Primates/Nowak_1999_Primates.csv) gives a range of about 635–940 mm. The rig measures 871 mm in horizontal projection. Crown height in a quadrupedal stance, bone lengths, shoulder breadth and the timing of the gait are modelling choices.

## Individuals and young

A resident retains the same underlying traits through growth. In good light compare the contours of the dark saddle, the width of the pale forehead blaze, highlights on the shoulders, spacing of the flank markings and the tips of wing feathers. The leopard keeps its characteristic broken rosettes with smaller shifts and less variation in tone. Every marking stays attached to a moving joint. The [coat shader](../game/fauna/coat.gdshader) and the original procedural meshes use no animal photographs.

Each species has a juvenile form. Young animals have proportionately wider heads. Most have shorter tails, softer facial markings and warmer fur or plumage. A young bird's bill is shorter and its flight feathers are still growing. Several antelope models lack horns or show only the first points. Piglets carry pale stripes, young elephants have short tusks and young chimpanzees have lighter facial skin and a pale rump tuft. Proportions and pigments are illustrative. The game scales the body as it grows and switches to the adult features at maturity.

## How the scale was checked

[The size table](../game/fauna/appearance.gd) uses millimetres. The test below measures actual vertices on a stationary adult with neutral traits and appetite set to zero. For mammals, it projects the head, neck and trunk onto the forward axis, excluding the tail and separate appendages such as the elephant's trunk. Poses, fur and individual variation can change this projection. For birds it measures the tail from its attachment to the longest feather along the local tail axis. **Bird entries are tail lengths**, a consistent museum measurement that avoids the large changes in head position as a bird feeds.

The [PanTHERIA WR05 table](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Jones_etal_2009/PanTHERIA_1-0_WR05_Aug2008.txt) supplies adult mammal lengths in column 13-1. Its older names include *Profelis aurata* and *Cercopithecus lhoesti*. The [AVONET species table](https://github.com/gbravo1/dry_diagonal_traits_birds/blob/992b94b55769d76e7fbaba3458d9a863f3f2ee6b/AVONET_EcoData.csv) supplies Tail.Length for all ten birds. These [species summaries](https://doi.org/10.1111/ele.13898) pool specimens across localities. They do not establish local sex, age or individual size distributions.

| Species | Target mm | Rig mm | Basis |
|---|---:|---:|---|
| *Crocidura olivieri* | 108.11 | 108.6 | PanTHERIA |
| *Praomys jacksoni* | 105 | 105.5 | Genus estimate |
| *Cricetomys emini* | 335 | 336.7 | Genus estimate |
| *Paraxerus boehmi* | 125.62 | 126.2 | PanTHERIA |
| *Agelastes niger* | 135.8 | 135.8 | AVONET tail |
| *Bostrychia hagedash* | 162.4 | 162.4 | AVONET tail |
| *Atherurus africanus* | 430.99 | 430.9 | PanTHERIA |
| *Bycanistes subcylindricus* | 253 | 253.0 | AVONET tail |
| *Cephalophus callipygus* | 1014.28 | 1015.4 | PanTHERIA |
| *Potamochoerus porcus* | 1369.3 | 1370.0 | PanTHERIA |
| *Lemniscomys striatus* | 102.79 | 104.1 | PanTHERIA |
| *Colomys goslingi* | 124.62 | 125.7 | PanTHERIA |
| *Corythaeola cristata* | 366.8 | 366.8 | AVONET tail |
| *Afropavo congensis* | 159.8 | 159.8 | AVONET tail |
| *Tigriornis leucolopha* | 121 | 121.0 | AVONET tail |
| *Cephalophus silvicultor* | 1324.76 | 1326.8 | PanTHERIA |
| *Scotopelia peli* | 216.6 | 216.6 | AVONET tail |
| *Syncerus caffer nanus* | 2190 | 2186.5 | Forest form estimate |
| *Tragelaphus eurycerus* | 2274.99 | 2276.1 | PanTHERIA |
| *Okapia johnstoni* | 2000 | 2001.0 | PanTHERIA |
| *Philantomba monticola* | 692.3 | 692.9 | PanTHERIA |
| *Hyemoschus aquaticus* | 750 | 750.6 | PanTHERIA |
| *Tragelaphus spekii* | 1520.84 | 1522.2 | PanTHERIA |
| *Hylochoerus meinertzhageni* | 2028.75 | 2034.2 | PanTHERIA |
| *Civettictis civetta* | 790.14 | 789.6 | PanTHERIA |
| *Genetta servalina* | 486.39 | 486.8 | PanTHERIA |
| *Atilax paludinosus* | 499.01 | 499.6 | PanTHERIA |
| *Caracal aurata* | 797.61 | 797.3 | PanTHERIA |
| *Smutsia gigantea* | 877 | 877.0 | Genus estimate |
| *Loxodonta cyclotis* | 3780 | 3777.3 | Forest form estimate |
| *Guttera plumifera* | 103.2 | 103.2 | AVONET tail |
| *Bostrychia olivacea* | 143.5 | 143.5 | AVONET tail |
| *Thryonomys swinderianus* | 445 | 445.3 | Genus estimate |
| *Crossarchus alexandri* | 448.99 | 450.9 | PanTHERIA |
| *Cephalophus nigrifrons* | 944.21 | 941.0 | PanTHERIA |
| *Cephalophus dorsalis* | 849.99 | 849.4 | PanTHERIA |
| *Ceratogymna atrata* | 256.3 | 256.3 | AVONET tail |
| *Allochrocebus lhoesti* | 510 | 518.9 | PanTHERIA |
| *Pan troglodytes* | 870 | 870.6 | Within Nowak range |
| *Panthera pardus* | 1377.71 | 1383.7 | PanTHERIA |

The remaining estimates use broader checks from the Nowak transcriptions.

- [Rodents, pp. 1495, 1578 and 1650](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Nowak__1999/Rodentia/Nowak_1999_Rodentia.csv) give 240–450 mm for *Cricetomys*, 89–140 mm for *Praomys* and about 350–610 mm for *Thryonomys*.
- The [pangolin account, p. 1239](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Nowak__1999/Pholidota/Nowak_1999_Pholidota.csv) gives a broad historical genus range of about 300–880 mm. The giant pangolin uses its upper end.
- [Forest buffalo](herbivores.md) use the smaller end of the range across buffalo forms. For the forest elephant, [Nowak p. 998](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Nowak__1999/Proboscidea/Nowak_1999_Proboscidea.csv) lists shoulder heights up to 2.86 m under *Loxodonta africana cyclotis*. The model's shoulder stands about 2.45 m. Its head and body length excluding the trunk remains provisional.

## Reproduce the comparison

Run from the repository root. The first check exercises both ages, repeatability of traits, mesh sharing, the reference lengths and the ape's knuckle contact. The second requires a native display.

```sh
godot --headless --path game --script ../tests/test_appearance.gd
godot --path game --resolution 768x432 --fixed-fps 30 --script ../tests/capture_growth.gd
```

The second command saves `build/shots/growth.jpg`. Each row shows two adults with different traits followed by a juvenile staged at 62% scale, with the same camera and midday light. From the top the rows show chimpanzee, L’Hoest’s monkey, plumed guineafowl, bongo and leopard. The portraits use controlled poses and show a selection of the species. Small differences in foot placement can occur on uneven ground.

## Web mesh preparation

`python3 tools/check_web.py --strict --export` builds the adult and juvenile joint meshes in a temporary copy of the project. Each species and age has its own compressed resource. The game loads that resource on first encounter and reuses its geometry. Colour, proportions, joint movement and gaze remain individual. The source project builds meshes procedurally as before.

The export compares every surface array with the original, then opens the finished PCK in headless Godot and checks all 1,816 joints for packaged geometry and separate coats. In one Linux Godot 4.7.2 run, constructing the first animal of each of the 80 variants took 637 ms in total from source and 207 ms from the PCK. This measures native construction time only. The tradeoff is about 7 MB of extra Web package data.

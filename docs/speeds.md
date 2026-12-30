# Escape speeds in the Ituri walk

A [pursuing hunter](hunting.md) moves slowly while stalking, then accelerates towards 97% of the species’ escape speed for a short, limited chase.

The [player](../game/walker.gd) covers 25.5 m in ten seconds of level walking. Hold **C** for quiet steps, then add **Shift** to hurry without standing up. Release Shift to return to a quiet walk. Both low gaits keep the same 1.05 m eye height on dry ground and can step over 22 cm roots. Hauling and focus prevent sprinting.

| Gait | Hold while moving | Speed | [Steps per second](../game/player_body.gd) | [Hearing range](WILDLIFE.md#footfalls-and-site-occupancy) |
|---|---|---:|---:|---:|
| Crouch walk | C | 0.88 m/s | 2.0 | 0.22× |
| Crouch sprint | C + Shift | 2.05 m/s | 3.3 | 0.65× |
| Walk | — | 2.55 m/s | 3.0 | 1× |
| Sprint | Shift | 6.30 m/s | 4.5 | 2.25× |

On a clear course, 94 of the 123 standard adult profiles can outpace a walk in a short burst and 53 can outpace a sprint. Of the 40 species in the table below, the giant pangolin and African giant shrew move more slowly than a walking player. A mouse can still evade a faster runner by disappearing into nearby plants.

## How to read the table

The [profiles](../game/fauna/habitats.gd) specify **game estimates** for a standard adult. We lack verified local escape measurements for these species. A burst is a short escape through forest. The player and animals share a metre scale and elapsed seconds. Adult body scale of 0.94–1.04 changes stride, reach and speed. Young animals use a [species-specific growth curve](life.md). The forage column describes routine travel. Animals move at 1.9 times that pace when rejoining a group and slow down when stalking prey. Elapsed time, turning, cover, companions, prior disturbance, obstacles and available footing all change how far an animal actually gets. Endurance below gives the base sprint time. A [sustained escape](navigation.md#escaping-pursuit) can last much longer. Birds marked *flight* use a checked arc between destinations. Their speed applies along the curve.

| Resident | Escape mode | Forage m/s | Burst m/s | Burst km/h | Acceleration m/s² | Endurance s |
|---|---|---:|---:|---:|---:|---:|
| African giant shrew | ground | 0.24 | 2.45 | 8.8 | 17.0 | 1.12 |
| Jackson’s soft-furred mouse | ground | 0.31 | 3.05 | 11.0 | 19.5 | 1.32 |
| Forest giant pouched rat | ground | 0.37 | 4.35 | 15.7 | 16.0 | 1.60 |
| Böhm’s bush squirrel | boughs | 0.42 | 4.75 | 17.1 | 22.0 | 1.40 |
| Black guineafowl | ground | 0.46 | 5.50 | 19.8 | 13.2 | 2.20 |
| Hadada ibis | flight | 0.34 | 9.70 | 34.9 | 15.3 | 2.80 |
| African brush-tailed porcupine | ground | 0.28 | 3.25 | 11.7 | 8.1 | 1.90 |
| Black-and-white-casqued hornbill | flight | 0.49 | 10.50 | 37.8 | 16.1 | 3.20 |
| Peters’ duiker | ground | 0.59 | 10.60 | 38.2 | 17.7 | 2.30 |
| Red river hog | ground | 0.53 | 8.55 | 30.8 | 12.1 | 2.10 |
| Typical striped grass mouse | ground | 0.34 | 3.55 | 12.8 | 21.0 | 1.31 |
| Gosling’s water rat | ground | 0.26 | 3.15 | 11.3 | 18.0 | 1.51 |
| Great blue turaco | flight | 0.53 | 9.10 | 32.8 | 15.4 | 2.55 |
| Congo peafowl | ground | 0.44 | 5.35 | 19.3 | 12.8 | 2.40 |
| White-crested tiger heron | flight | 0.19 | 8.40 | 30.2 | 13.5 | 2.65 |
| Yellow-backed duiker | ground | 0.63 | 10.10 | 36.4 | 15.6 | 2.52 |
| Pel’s fishing owl | flight | 0.35 | 9.60 | 34.6 | 14.5 | 3.10 |
| African forest buffalo | ground | 0.67 | 9.40 | 33.8 | 8.5 | 2.70 |
| Bongo | ground | 0.78 | 11.00 | 39.6 | 13.2 | 2.85 |
| Okapi | ground | 0.72 | 10.40 | 37.4 | 12.3 | 2.75 |
| Blue duiker | ground | 0.51 | 9.80 | 35.3 | 21.0 | 2.00 |
| Water chevrotain | ground | 0.44 | 8.30 | 29.9 | 19.0 | 1.92 |
| Sitatunga | ground | 0.72 | 10.30 | 37.1 | 14.0 | 2.75 |
| Giant forest hog | ground | 0.71 | 8.80 | 31.7 | 10.0 | 2.42 |
| African civet | ground | 0.52 | 6.70 | 24.1 | 14.4 | 2.30 |
| Servaline genet | ground | 0.49 | 7.50 | 27.0 | 21.0 | 1.86 |
| Marsh mongoose | ground | 0.43 | 6.50 | 23.4 | 16.3 | 1.94 |
| African golden cat | ground | 0.62 | 11.20 | 40.3 | 20.6 | 2.21 |
| Giant pangolin | ground | 0.32 | 2.05 | 7.4 | 3.4 | 1.62 |
| African forest elephant | ground | 0.93 | 6.00 | 21.6 | 3.1 | 4.20 |
| Plumed guineafowl | ground | 0.47 | 5.83 | 21.0 | 14.1 | 2.13 |
| Olive ibis | flight | 0.29 | 9.24 | 33.3 | 15.8 | 2.61 |
| Greater cane rat | ground | 0.36 | 4.58 | 16.5 | 13.9 | 1.76 |
| Alexander’s cusimanse | ground | 0.45 | 5.95 | 21.4 | 19.6 | 1.83 |
| Black-fronted duiker | ground | 0.55 | 10.21 | 36.8 | 18.4 | 2.47 |
| Bay duiker | ground | 0.48 | 9.92 | 35.7 | 17.2 | 2.12 |
| Black-casqued hornbill | flight | 0.57 | 10.80 | 38.9 | 16.4 | 3.15 |
| L’Hoest’s monkey | ground | 0.66 | 8.16 | 29.4 | 19.2 | 2.54 |
| Chimpanzee | ground | 0.83 | 7.23 | 26.0 | 11.7 | 2.87 |
| Leopard | ground | 0.74 | 13.80 | 49.7 | 21.4 | 2.32 |

## Speed evidence

- Garland (1983), *The relation between maximal running speed and body mass in terrestrial mammals*, underlies the [107 observations in the R quantreg Mammals table][data]. The [data notes][notes] identify kilograms and km/h. Excluding the records marked as hoppers or special locomotor cases leaves 86 observations. Median recorded maxima were 10.05 km/h below 0.1 kg (10 records), 16 km/h from 0.1 to under 1 kg (12), 62 km/h from 1 to under 10 kg (4), 65 km/h from 10 to under 100 kg (27), 58 km/h from 100 to under 1,000 kg (28) and 35 km/h at 1,000 kg and above (5). These coarse comparisons help bound the speed of small mammals and the decline in maximum speed at very large sizes. The table has no species names. Open-ground maxima give little guidance on reaction time, escape duration or sharp turns between trunks.
- [Hutchinson et al. (2003)][elephant] recorded Asian elephants moving up to 6.8 m/s. That is a related-species comparison for the forest elephant. Its 6.0 m/s burst, slower acceleration and grounded gait are design choices.
- [Alerstam et al. (2007)][flight] found airspeeds of about 8–23 m/s across migrating birds. The flying residents use the low end for short flights in clutter. The two guineafowl and Congo peafowl run. Migration and escape flights differ, and the source does not establish speeds for these particular species.
- [PanTHERIA][mass] supplies comparative body mass and dimensions. The small insectivore and rodent speeds sit near the small-body bands. Larger, longer-legged mammals can open up their stride and move much faster. The quilled porcupine and armoured pangolin have more conservative bursts. The leopard has the fastest short burst at about 50 km/h. L’Hoest’s monkey and the chimpanzee use ground speeds, with the chimpanzee moving on its knuckles. All accelerations, gait lengths, agility, activity windows, escape times, recovery and sensory tuning are estimates.

## Which animals occur here?

The [catalogue][catalogue] lists the blue, bay and black-fronted duikers, chimpanzee and forest elephant under local literature. The three additional birds, plumed guineafowl, olive ibis and black-casqued hornbill, have province checklist support.

Twelve mammals remain under **regional review**. They are water chevrotain, sitatunga, giant forest hog, African civet, servaline genet, marsh mongoose, African golden cat, giant pangolin, greater cane rat, Alexander’s cusimanse, L’Hoest’s monkey and leopard. The American Society of Mammalogists’ [Mammal Diversity Database][mdd] includes the Democratic Republic of the Congo in the country distribution of all twelve. The cat appears there as *Caracal auratus*. We retain the catalogue ID `caracal_aurata`.

The [PanTHERIA range extrema][mass] span the study point near Epulu (1.40° N, 28.58° E) on both axes for all twelve. The historical names there include *Profelis aurata*, *Manis gigantea* and *Cercopithecus lhoesti*. Country lists and rectangular geographic bounds cannot confirm a local population or current abundance. Site selection, social alarm distances and occupancy rates are gameplay estimates. The research catalogue and observation designations stay unchanged.

## Reproduce the movement check

Run `godot --headless --path game --script ../tests/test_speeds.gd` from the repository root. It measures distance each tick on a clear course, checks acceleration and compares each peak speed with the species profile and the player’s walk and sprint. The retreat, crossings and animals tests separately exercise obstacles, escape decisions, perching and recovery. None measures encounter difficulty.

[data]: https://github.com/vincentarelbundock/Rdatasets/blob/1dcc2bf5f955cc1224a3e1307256e1fe86b68dae/csv/quantreg/Mammals.csv
[notes]: https://github.com/vincentarelbundock/Rdatasets/blob/1dcc2bf5f955cc1224a3e1307256e1fe86b68dae/doc/quantreg/rst/Mammals.rst
[elephant]: https://doi.org/10.1038/422493a
[flight]: https://doi.org/10.1371/journal.pbio.0050197
[mass]: https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Jones_etal_2009/PanTHERIA_1-0_WR05_Aug2008.txt
[catalogue]: ../future/wildlife/Understory-Wildlife.json
[mdd]: https://github.com/mammaldiversity/mammaldiversity.github.io/blob/749c2de16a949099cfc13ccbd2b86d427641e844/_data/mdd.csv

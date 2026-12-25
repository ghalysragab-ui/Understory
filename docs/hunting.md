# Wildlife encounters

A leopard can pause when a duiker looks back, creep closer from behind and break into a short sprint. The duiker can alert companions, turn away or disappear into cover. An animal that escapes can be seen again later. The player remains an observer.

![A leopard closing on a bay duiker](screens/pursuit.jpg)

![The same encounter during feeding](screens/meal.jpg)

The starting positions, hunger and camera were staged in Godot. The animals ran their ordinary movement, detection and feeding logic.

## What can be hunted

| Adult pursuer | Choices in the walk |
| --- | --- |
| Leopard | Peters’, bay and black-fronted duikers are favoured. Other options include blue duikers, water chevrotains, L’Hoest’s monkeys, cane rats, peafowl and guineafowl. Only small young yellow-backed duikers, red river hogs and sitatunga qualify. |
| African golden cat | Giant pouched rats and cane rats lead the list, followed by blue duikers, ground birds and smaller rodents. It can also pursue small young Peters’, black-fronted and bay duikers. |
| Servaline genet | Mice, water rats, shrews and small young giant pouched rats. |
| African civet | Giant pouched rats, mice, water rats and shrews alongside its fruit and invertebrate diet. |
| Marsh mongoose | Small mammals, especially water rats. The river remains an important source of food. |
| Chimpanzee | A rare opportunity to pursue a small young L’Hoest’s monkey or blue duiker. A hungry adult leader needs a nearby adult companion who can also see the animal. Ordinary foraging chimpanzees cause no alarm. |

[Diet](../game/fauna/diet.gd) treats a juvenile as small during the first half of its growth. A pair on this list may seldom meet because of daily activity, population sizes or habitat. Alexander’s cusimanse continues to forage mostly for invertebrates. Fish, insects and other tiny prey remain [food patches](diets.md).

## How a pursuit ends

[Mind](../game/fauna/mind.gd) ranks visible candidates by suitability, distance and concealment. It gives priority to danger. [Hunt](../game/fauna/hunt.gd) follows one animal at a time. A pursuer remembers a sighting for up to 3.4 seconds while stalking and 0.68 seconds during a sprint. It cannot steer toward an animal moving unseen behind a tree. Each route still has to pass the ordinary ground and obstacle checks.

A capture requires a live, grounded target within reach in front of the pursuer. Both head and low contact lines must be clear. A moving or alerted animal has a better chance of escaping. A failed rush costs eight seconds of recovery. Chimpanzees approach separately, and only the individual making the catch feeds.

[Wildlife](../game/fauna/wildlife.gd) removes a caught animal from its group and active population and records the loss. Its model rolls onto its side and fades after a short interval. The pursuer turns to the same animal and eats for roughly four to seven seconds. Larger portions reduce hunger more and delay the next pursuit longer. A disturbance or removal of the body interrupts the meal. Hunger and recovery survive streaming.

## Evidence and limits

- [EltonTraits 1.0](https://doi.org/10.1890/13-1917.1) gives broad diet estimates. In the [mammal table](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Wilman_etal_2014/Wilman_etal_2014_MamFuncDat.csv), warm-blooded vertebrates account for 100% for both cats, 70% for the servaline genet, 30% for the marsh mongoose and 20% for the African civet. Body mass estimates guided the size limits. For example, the servaline genet averages about 1.05 kg in this table and the giant pouched rat about 1.30 kg.
- [MammalDIET, Kissling et al.](https://doi.org/10.1002/ece3.1136) distinguishes occasional foods. The [interaction table](https://github.com/millerse/MammalDIET/blob/6f7dacefaccc40cac93d075b171552d0fd0efdbf/interactions.tsv) lists occasional vertebrate intake for chimpanzees, despite a zero in the coarser EltonTraits category. It also distinguishes occasional bird consumption by leopards from primary bird and mammal consumption by African golden cats. The entries for servaline genet and Alexander’s cusimanse are extrapolations.
- These worldwide categories guide the species choices. Exact prey pairings, group roles, hunger thresholds, contact probabilities and compressed times are game design estimates. They do not establish local feeding frequencies in Ituri.

Run `godot --headless --path game --script ../tests/test_hunting.gd` from the repository root. The test uses a controlled clearing, real movement and population code, fixed seeds and a low barrier. It exercises both moving catches and escapes, interruptions, disappearing targets and adult chimpanzee recruitment.

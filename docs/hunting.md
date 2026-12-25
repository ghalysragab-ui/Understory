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
| Giant forest genet | Small rodents, shrews and striped skinks. |
| Gaboon viper and African rock python | Both lie in wait. Vipers favour small mammals. Pythons can also take ground birds and blue duikers. |
| Jameson’s mamba, Angola green snake, forest cobra and ornate water snake | Mambas take small mammals and skinks. Green snakes pursue small reptiles and frogs. Cobras pursue rodents and frogs. Water snakes take frogs. |
| Nile monitor | Skinks, small mammals and frogs. |
| Goliath and purple herons, saddle-billed stork and African darter | A single strike at a passing barb. In the walk all four strike from the bank, a simplification especially for the diving darter. |

[Diet](../game/fauna/diet.gd) treats a juvenile as small during the first half of its growth. A pair on this list may seldom meet because of daily activity, population sizes or habitat. Alexander’s cusimanse continues to forage mostly for invertebrates. The four fishing birds can target individual fish. [Food patches](diets.md) represent other fish, insects and small food opportunities.

## What to watch for

- A stalking leopard or golden cat compares the short route ahead with foliage to either side. It can veer into leaves high enough to conceal its torso, then freeze briefly when prey turn to look. A lookout can spot the stalker earlier. A rush or a close approach breaks that advantage.
- When prey run across a trail, mobile hunters can aim slightly ahead. They need two recent sightings. A sudden reversal reduces the lead and an unseen turn leaves the hunter heading the wrong way. A recruited chimpanzee aims farther ahead than its leader.
- A coiled snake or a fishing bird turns toward prey and takes one chance. If a rat dodges or a fish dives during that turn, the hunter stays put and recovers.
- A pursuer can end a sprint early when the escaping animal has moved beyond its remaining reach. After losing a trail it briefly looks toward the last likely way out. It can still react to danger during that pause.

## How a pursuit ends

[Mind](../game/fauna/mind.gd) ranks visible candidates by suitability, distance and concealment. It gives priority to danger. [Hunt](../game/fauna/hunt.gd) follows one animal at a time. A pursuer remembers a sighting for up to 3.4 seconds while stalking and 0.68 seconds during a sprint. It cannot steer toward an animal moving unseen behind a tree. Each route still has to pass the ordinary ground and obstacle checks.

A capture requires a live target within reach in front of the pursuer. An animal in mid-leap or flight escapes that contact. Both head and low contact lines must be clear. A moving or alerted animal has a better chance of escaping. A failed rush costs eight seconds of recovery. Chimpanzees approach separately, and only the individual making the catch feeds.

[Wildlife](../game/fauna/wildlife.gd) removes a caught animal from its group and active population and records the loss. Its model rolls onto its side and fades after a short interval. The pursuer turns to the same animal and eats for roughly four to seven seconds. Larger portions reduce hunger more and delay the next pursuit longer. A disturbance or removal of the body interrupts the meal. Hunger and recovery survive streaming.

## Evidence and limits

- [EltonTraits 1.0](https://doi.org/10.1890/13-1917.1) gives broad diet estimates. In the [mammal table](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Wilman_etal_2014/Wilman_etal_2014_MamFuncDat.csv), warm-blooded vertebrates account for 100% for both cats, 70% for the servaline genet, 30% for the marsh mongoose and 20% for the African civet. Body mass estimates guided the size limits. For example, the servaline genet averages about 1.05 kg in this table and the giant pouched rat about 1.30 kg.
- [MammalDIET, Kissling et al.](https://doi.org/10.1002/ece3.1136) distinguishes occasional foods. The [interaction table](https://github.com/millerse/MammalDIET/blob/6f7dacefaccc40cac93d075b171552d0fd0efdbf/interactions.tsv) lists occasional vertebrate intake for chimpanzees, despite a zero in the coarser EltonTraits category. It also distinguishes occasional bird consumption by leopards from primary bird and mammal consumption by African golden cats. The entries for servaline genet and Alexander’s cusimanse are extrapolations.
- These worldwide categories guide the species choices. Exact prey pairings, group roles, hunger thresholds, contact probabilities and compressed times are game design estimates. They do not establish local feeding frequencies in Ituri.

Run `godot --headless --path game --script ../tests/test_hunting.gd` from the repository root. The test uses a controlled clearing, real movement and population code, fixed seeds and a low barrier. It exercises both moving catches and escapes, interruptions, disappearing targets and adult chimpanzee recruitment.

[The pursuit tests](../tests/test_pursuit.gd) exercise all 18 species with live hunting profiles in controlled clearings and at a shallow bank. They cover concealment, crossing and reversing prey, separate chimpanzee roles, giving up and the escape window during a strike. Run `godot --headless --path game --fixed-fps 60 --script ../tests/test_pursuit.gd`.

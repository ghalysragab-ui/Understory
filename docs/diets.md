# Food in the Ituri walk

Look beneath the fig trees on the approach to the lily pond. The red and gold clusters on the ground mark places where a duiker or chimpanzee can feed. A second animal reaching the same spot after a mouthful has to look elsewhere. In Mbau Hall look for a split pod with pale beans, small ochre termite chimneys and ants along pieces of broken wood.

## What each resident seeks

| Residents | Sources and preferences |
| --- | --- |
| African giant shrew | Ant galleries in deadwood and termites |
| Jackson’s soft-furred mouse | Exposed seeds, palm nuts, grass seed heads, figs and ants |
| Forest giant pouched rat | Pods, fallen fruit, fungi, roots and ants |
| Böhm’s bush squirrel | Seeds on mbau, *Julbernardia* and *Cynometra*, plus fruit on accessible limbs |
| Black guineafowl, plumed guineafowl | Both scratch for seeds and insects. Black guineafowl favour split pods, plumed guineafowl favour ants and termites |
| Hadada ibis, olive ibis | Invertebrates in bank mud, damp deadwood and insect colonies |
| African brush-tailed porcupine | Rhizomes, mushrooms, palm fruit, seed pods and other fruit fall |
| Black-and-white-casqued hornbill, black-casqued hornbill | Fruit on real branches. The first favours figs and *Musanga*, the second gives greater weight to oil palms |
| Peters’ duiker, yellow-backed duiker | Fallen fruit and shoots. Peters’ also takes seeds and berries. The yellow-backed duiker browses taller leaves and takes fungi |
| Red river hog | Root clumps, palm fruit, deadwood insects, mushrooms, pods and fallen fruit |
| Striped grass mouse, greater cane rat | Grass and sedge clumps, shoots and seeds. The cane rat also seeks rhizomes and favours damp ground |
| Gosling’s water rat, white-crested tiger heron, Pel’s fishing owl | A nearly dry sand lip for the rat, shallow pools at the channel margin for the heron and fishing lookouts overlooking the river for the owl |
| Great blue turaco | Fruiting limbs and young leaves on saplings and flushing crowns |
| Congo peafowl | Forest fruit, seeds, termites and ants |
| Forest buffalo, bongo, okapi | Grazing for buffalo, mixed shoots and broad leaves for bongo, predominantly raised browse for okapi |
| Blue duiker, water chevrotain | Fallen figs, palm and *Musanga* fruit, berries and shoots. Blue duikers also take fungi. Chevrotains favour humid margins |
| Sitatunga, giant forest hog | Wet sedges and shoots for sitatunga. Grass, shoots, roots and taller leaves for giant forest hogs |
| African civet, servaline genet | Both investigate small tracks and ant galleries and hunt small mammals. Civets also feed directly on fruit |
| Marsh mongoose, Alexander’s cusimanse | Mongoose favour wet banks and pursue small rodents there. Cusimanses seek ant galleries and termites with some fruit. Both check small tracks |
| African golden cat, leopard | Small mammal tracks for the cat. Hoofprints are a stronger cue for the leopard. They can feed on a cached rodent concealed under leaves. Both can stalk, catch and feed on suitable prey |
| Giant pangolin | Termite colonies and ant galleries |
| Forest elephant | Taller browse, fallen fruit, grasses and shoots |
| Black-fronted duiker, bay duiker | Both use leafy plants and fallen fruit. The black-fronted duiker favours damp shoots. The bay duiker gives greater weight to forest fruit |
| L’Hoest’s monkey, chimpanzee | Both seek figs, palm fruit, *Musanga* and berries. Monkeys also pick up seeds. Chimpanzees use shoots, leaves and termite colonies. Hungry adults sometimes join a short pursuit |

## How it works

[Forage](../game/fauna/forage.gd) indexes actual stems and plants in 12 m squares as the forest streams. A tree’s position determines its fallen crop. Short terrain and obstacle checks place each cluster near the tree. [Original field models](../game/fauna/forage_art.gd) share ten instanced batches with the forest’s wood shader. They include three kinds of fruit, opening pods, mushrooms, termite nests, ant galleries, two kinds of tracks and small food caches. Plants already in the forest provide the other visible feeding sites.

[Diet](../game/fauna/diet.gd) returns up to eight nearby targets and checks the resource at the end of the muzzle. The score runs from zero to one. It combines species preference, reach, moisture and crop ripeness. Wet litter and tracks provide search cues worth at most 0.20. They cannot trigger a bite. Living residents never enter this food index. A separate [hunting system](hunting.md) requires an actual sighting, a chase and contact before an animal can become a meal. Tracks are placed scenery, independent of the path taken by a particular animal.

A ground mouthful temporarily exhausts the shared resource. A fruit cluster, split pod, small cache or group of mushrooms disappears. Browsed plants, ant-bearing wood and termite mounds remain standing while that food recovers. Recovery takes 22–130 seconds of simulation time, including time spent away from the patch. The forest calendar drives variation in ripeness. These times and score weights are gameplay estimates.

The ground objects represent portions of food. Canopy availability is estimated from the kind of tree supporting a real branch. Fishing opportunities depend on river geometry, water depth and perch height. The simulation does not track individual fish, insects or every fruit in a crown. Predators only gain nutrition while eating. Tracks and failed attempts provide no food.

## Evidence and verification

- [EltonTraits 1.0, Wilman et al. 2014](https://doi.org/10.1890/13-1917.1) provides broad mammal food categories. The [mammal table](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Wilman_etal_2014/Wilman_etal_2014_MamFuncDat.csv) lists L’Hoest’s monkey as *Cercopithecus lhoesti*, the giant pangolin as *Manis gigantea* and the golden cat as *Profelis aurata*. Buffalo data pool *Syncerus caffer*.
- [AVONET, Tobias et al. 2022](https://doi.org/10.1111/ele.13898) supplies [bird trophic niches and lifestyles](https://github.com/gbravo1/dry_diagonal_traits_birds/blob/992b94b55769d76e7fbaba3458d9a863f3f2ee6b/AVONET_EcoData.csv). It classifies the black-casqued hornbill as a frugivore and both the plumed guineafowl and olive ibis as terrestrial omnivores.
- The [catalogue](../future/wildlife/Understory-Wildlife.json) guides habitat and gestures. Exact local plant associations, prey pairings, wetness preferences and feeding distances are illustrative choices. The sources support broad categories and do not establish these choices for each resident at this site.
- Run `godot --headless --path game --script ../tests/test_diet.gd` from the repository root. Controlled patches check all forty species, reach, food identity, depletion and recovery, the rendered instance counts, and the separation between prey detection and food queries.

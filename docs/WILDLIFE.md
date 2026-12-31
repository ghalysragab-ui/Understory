# Wildlife in First Walk

See [the full 122-species field guide](decisions.md) for the new residents, habitat choices and six preview-only entries. The tables below record the original forty.

Residents are free to explore beyond their starting habitats. Watch for a shrew nosing through leaves, a hornbill gliding over the trail or a family of hogs rooting near wet ground. Crouch with **C** to soften your steps. The animals stay unmarked on the map.

![Ten animal portraits rendered in the Ituri forest](screens/wildlife.jpg)

![The second ten animal portraits rendered in the Ituri forest](screens/second-wildlife.jpg)

![Ten new mammals rendered on the trail and at the water](screens/third-wildlife.jpg)

![The latest ten residents rendered in Godot](screens/fourth-wildlife.jpg)

These are close-ups of the game models in Godot. The camera moves closer for the smaller species. The frame sizes do not represent relative body size.

## Movement and appearance

[Compare the real dimensions used by the models](appearance.md), see [how juveniles grow](life.md) and read how the animals [find a route past low limbs](navigation.md).

![An adult leopard pursuing a bay duiker in the forest](screens/pursuit.jpg)

![Pairs of red river hogs, great blue turacos and striped grass mice rendered in Godot](screens/individuals.jpg)

Each pair shares a camera and lighting setup. These are staged poses from the game. A separate seed controls each individual's colouring and small features such as crest, ears and tail, so appearance changes leave habitat rolls alone. Watch the feet, folded wings and head as animals move from feeding to alertness.

Ground animals check the height of a root, space overhead and room to land. They may take a detour, especially when a leap would use most of their reach. Shorter legs can clear small sticks. Hooves tuck under the body on bigger jumps. The species limits are tuned for this forest. Perching birds still fly between limbs and the squirrel leaps between branches.

To compare animals, open **I → Enable developer mode**. Choose a species on one of eight pages, choose **Adult** or **Young** for solitary animals and **Adults** or **Family** for [groups](parties.md), then close with **I**. Flight lets you watch without causing a disturbance. New arrivals pause while the pack is open. They use the regular behaviours when you return. The tool looks for clear ground or a suitable branch and turns the camera towards the animal. Try a different view if placement fails. Bank species may be placed on dry ground for inspection.

There is room for 24 developer placements at once. **Clear** removes only these animals. Natural site rates are unchanged.

## What the rates mean

A fresh walk randomises the habitat patches as well as their occupants. No wild resident starts within 12 m of the landing. In the inner forest, each species has up to twelve candidate sites, or nine for bank specialists. Farther out, the game samples 100 m squares as you explore. It remembers each visit without keeping distant models in memory.

## Following an animal

New wildlife still appears within 29–58 m, depending on the species. A model is prepared up to 4 m before entering view. Getting within 20 m of a party, an alarm or a hunt extends its active range to **84 m** where terrain is loaded. The nearest member can keep a scattered party moving. The game waits until every member is **more than 120 m away** to release the group's models. The old release distance was 42–71 m.

The buffer keeps a distant animal ready without having to draw or simulate it on every frame. Coming back after the group has unloaded can restore the last ground position and the remaining [alarm and pursuit memory](navigation.md#escaping-pursuit) on the same game day. The animal gets time to calm down while you are away. Canopy animals find a suitable limb again. Developer placements stay available until cleared, with an active range of 84 m.

## Footfalls and site occupancy

On the same surface in the same conditions, a crouched step carries 22% as far as a walking step. Holding **C + Shift** keeps the player low but increases that range to 65%. An upright sprint reaches 225%. Both crouched gaits soften the sound in the player's ears. Rain, wind, obstructions and temperament affect detection. See the [speed comparison](speeds.md) for estimated bursts relative to a player on foot.

The rates below describe the **chance that one suitable site is occupied for a game day**. A site may be empty, have no safe space, or have a resident hidden in the undergrowth. Eighteen species start in [travelling groups](parties.md).

| Species | Site rate | More active | Behaviour |
|---|---:|---|---|
| African giant shrew | 92% | Day and night | Sweeps the leaf litter with its snout and darts away at a close footfall |
| Jackson’s soft-furred mouse | 87% | Dusk and night | Sniffs at roots and escapes in quick bounds |
| Forest giant pouched rat | 81% | Dusk and night | Forages under the canopy, then runs for cover with its pale tail trailing |
| Böhm’s bush squirrel | 76% | Daylight | Flicks its bushy tail and runs along a feeding branch |
| Black guineafowl | 71% | Daylight | Scratches through the litter in a group and runs when alarmed |
| Hadada ibis | 66% | Daylight | Probes the banks and takes flight when it has room |
| African brush-tailed porcupine | 61% | Dusk and night | Searches near timber and raises its rattling tail in alarm |
| Black-and-white-casqued hornbill | 56% | Daylight | Travels between perches with alternating wingbeats and glides |
| Peters’ duiker | 51% | Daylight | Browses in mixed forest, raises its head, then bounds away |
| Red river hog | 46% | Dusk and night | Roots near wet ground and moves with a companion |
| Typical striped grass mouse | 44% | Daylight | Works the edge of tussocks and listens between short runs |
| Gosling’s water rat | 42% | Night | Sifts the wet sand lip with its whiskers and forepaws |
| Great blue turaco | 40% | Daylight | Seeks fruit and tender foliage, crossing canopy gaps in short flapping flights |
| Congo peafowl | 38% | Twilight | Pecks in shaded litter and spreads its tail between bouts |
| White-crested tiger heron | 36% | Day and night | Stands in the shallows, strikes at the surface and can escape across the river |
| Yellow-backed duiker | 34% | Twilight | Searches under fruiting crowns for fallen food and low leaves |
| Pel’s fishing owl | 32% | Night | Watches water from lower branches, turns its head and flies in shallow arcs |
| African forest buffalo | 30% | Day and night | Grazes damp grassy edges and can wade into shallow water |
| Bongo | 28% | Twilight | Browses mixed understory and favours gentler slopes when escaping |
| Okapi | 26% | Daylight | Reaches for higher broad leaves among dense cover |
| Blue duiker | 24% | Daylight | Browses low foliage and seeks fallen fruit beneath trees |
| Water chevrotain | 22% | Night | Searches near damp cover and crosses shallow margins |
| Sitatunga | 20% | Twilight | Grazes wet ground and can wade farther than other antelopes |
| Giant forest hog | 18% | Day and night | Moves with a companion and crops low grass |
| African civet | 16% | Night | Searches for fallen fruit and food in the litter |
| Servaline genet | 14% | Night | Investigates sheltered patches in short, agile runs |
| Marsh mongoose | 12% | Night | Sniffs along the wet bank and searches the waterline |
| African golden cat | 10% | Twilight | Stalks through cover and accelerates in short bursts |
| Giant pangolin | 8% | Night | Investigates woody ground with snout and foreclaws |
| African forest elephant | 6% | Day and night | Travels in a family and reaches for food with its trunk |
| Plumed guineafowl | 43% | Day | Scratches near termites as the flock spreads out |
| Olive ibis | 33% | Twilight | Probes wet ground near a companion |
| Greater cane rat | 41% | Night | Seeks grass and sedges at humid margins |
| Alexander’s cusimanse | 27% | Day | Searches deadwood in close groups |
| Black-fronted duiker | 25% | Day | Seeks shoots near marshes on its own |
| Bay duiker | 21% | Night | Searches for fruit alone and watches for leopards |
| Black-casqued hornbill | 23% | Day | Chooses fruiting limbs and favours palms |
| L’Hoest’s monkey | 17% | Day | Forages with a troop and picks up seeds and fruit |
| Chimpanzee | 9% | Day | Travels in small parties, handles fruit and grooms |
| Leopard | 4.5% | Twilight | Investigates hoofprints, stalks visible prey and pauses if watched |

The [catalogue](../future/wildlife/Understory-Wildlife.json) contains appearance, behaviour and occurrence evidence, but no rarity labels. The ten new species occur in the DRC. Four of them and eight earlier mammals remain [provisional for this locality](speeds.md#which-animals-occur-here). The first thirty rates are unchanged. They do not measure wild population abundance, conservation status or a player's likelihood of spotting an individual.

## How the forest responds

- The game rolls once per site from the walk seed, date and site ID. Turning, walking away, returning to the landing or changing the lighting does not trigger a new roll. On a new day, nearby animals stay in place until the player leaves the area.
- A site gives a starting area. Each individual has a stable size and temperament. Familiar habitat influences choices, but a threat can drive a resident well beyond it. Daylight, time of day and rain influence activity. Animals can remain at rest outside their more active hours.
- Solid scenery can interrupt sight and attenuate footsteps. Disturbance depends on the surface, speed and background weather. Wind carries a short-lived scent trace for some mammals. Animals use a remembered direction when startled.
- Small mammals react quickly. Larger mammals pause and orient before moving off. A frightened resident chooses a route based on distance from the threat, obstacles and cover tall enough to hide it. New evidence of a pursuer can change that route. Ibis and herons can arc across water to a clear landing.
- A hornbill, turaco or fishing owl samples new points along branches of nearby trees at each departure. It weighs food, flight distance, recent trees and danger. Flight checks cover the chest and spreading wings. A squirrel can run along wood or leap a short gap. None has a fixed list of landing positions.
- [Food preferences](diets.md) depend on the actual plants, crowns, litter, soil and shoreline. A hungry animal gives more weight to food. It remembers recent meals and avoids searching the same spot immediately. A poor patch can prompt exploration without a feeding animation.
- A resident pauses in shelter and watches the last known direction of danger. After a quiet interval it may backtrack in short stages, pausing to scan. If the route still seems dangerous it can settle at the refuge. Canopy birds resume from their new tree. If you approach again it can retreat a second time. A blocked animal may hold its ground. Groups can warn one another, separate, then regroup.
- Players can observe and hunt every species in the [research catalogue](../future/wildlife/Understory-Wildlife.json). A sighting records discovery and leaves hunting optional. [Hungry predators](hunting.md) can chase and feed on other animals.

See the [small mammal](small.md), [large mammal and porcupine](ungulates.md) and [bird](birds.md) notes for measurements, provisional dimensions and animation references. [Habitats and rates](../game/fauna/habitats.gd) are separate from [movement and sensing](../game/fauna/animal.gd).


## Listening near wildlife

Click once to enable sound. Listen for movement or a contact call as a resident starts foraging. A disturbance can interrupt that sound with an alarm. Red river hogs and black guineafowl can answer each other with a second recording. Each sound follows its animal. Distance and solid obstacles reduce the volume. Muting with **M** also clears pending replies.

| Resident | Calm | Startled |
|---|---|---|
| Shrew | A leaf stirs | A quick flurry through litter |
| Mouse | Nibbling | Squeak |
| Pouched rat | Shuffle and quiet note | Two sharper notes |
| Bush squirrel | Nut cracking | Chatter |
| Guineafowl | Short clucks | Sharp cry and a longer reply |
| Hadada ibis | Single call | Three quick cries |
| Porcupine | Gnawing | Puff and quill rattle |
| Hornbill | Nasal call | Faster, rasping series |
| Duiker | Cropping vegetation | Warning snort |
| Red river hog | Snuffling | Grunt and short reply |
| Grass mouse | Grass rustle and bite | Two chirps |
| Water rat | Small splash | Squeak and wet scramble |
| Great blue turaco | Opening trill | Rolling phrase |
| Congo peafowl | One short note | Two rising cries |
| Tiger heron | Low grunt | Double rasp |
| Yellow-backed duiker | Grazing | Two warning blows |
| Fishing owl | One hoot | Two high hoots |
| Forest buffalo | Snuffle | Bellow |
| Bongo | Leaf pull and breath | Low bark |
| Okapi | Twig and leaves | Forceful breath |

The hadada ibis, great blue turaco and chimpanzee recordings match the exact species. The other cues use related or substitute recordings and foley. Calm and alarm describe the game’s use of the clips. The original recordings do not establish the animal’s emotional state. See the [bird](bird-audio.md) and [mammal](mammal-audio.md) recording credits for licenses, edits and sources.

# Reading the forest

A buffalo with its head down may be drinking. A deer looking up at a fleeing neighbour may have heard nothing itself. A waiting viper may already have seen a mouse. These are observations you can make without opening a wildlife menu.

[The expanded walk](expansion.md) has 117 species eligible for natural encounters. Six more can be placed through **I → Enable developer mode**. All 123 have separate adult and juvenile geometry. See the [mammal studies](mammals-new.md), [river and canopy studies](river-new.md) and [original residents](WILDLIFE.md).

## Warnings and retreat

Most animals leave when they notice a person. An adult chimpanzee or Grauer’s gorilla may stand its ground if pressed, startled at close range or guarding a nearby youngster. Eight other species can occasionally respond, including the leopard, African golden cat, African civet, Nile monitor and four snakes. The player is never prey in the food simulation.

Only one animal can take the lead. A [warning display](screens/guard-warning.jpg) precedes a short rush in one direction. Giving the animal room can end the display. A solid obstacle or a sidestep can prevent contact. The animal then breaks off and rejoins the usual escape behaviour. Recovery time limits repeated encounters. These are game rules and timing choices.

The historic research catalogue has 122 entries. The runtime adds Grauer’s gorilla (*Gorilla beringei graueri*) from eastern DR Congo to this fictional Ituri setting. Its presence in the game makes no claim about a specific survey site. Small family groups have adults and young. The male has a silver saddle. The two gorilla calls are original synthetic effects. The historic catalogue is unchanged.

## Watching a family reunite

![Two adult chimpanzees turn back when a youngster falls behind](screens/reunion.webp)

The guide on the left waits and turns around. The other adult doubles back. The youngster closes the gap to the guide from 6.0 to 3.1 metres in 3.8 seconds. [The capture](../tests/capture_reunion.gd) stages the starting positions on a forest path and uses a fixed observer camera. All three animals use their normal decision and movement code. The last frame holds briefly before the clip repeats.

To watch without disturbing a family, use **I → Enable developer mode → Flight → page 8 → Chimpanzee → Family**. Close the panel with **I**. Press **F** over a safe part of the trail to land. Try standing still, then walking toward the group. The timing and outcome depend on the terrain, the individuals and what they have already detected.

## Listening before running

An animal can break off a bite, raise its head and turn toward one faint footstep. The first listener keeps its current route. A second step from a similar direction, a sound confirmed by sight or a closing approach can turn hesitation into an alarm. A sprint within sight or a close disturbance can prompt an immediate escape. A distant visitor standing still can lose the animal’s attention. Wind transports scent. Several samples of the same faint scent alone cannot imitate approaching footsteps.

A small animal typically makes a shorter check than a chimpanzee or elephant. Juveniles react to a smaller approach than adults. Individual temperament affects these thresholds. A fleeing animal can check for a pursuing predator it has seen. Once a trunk hides the pursuer, it continues to evade the last known danger. See [awareness](../game/fauna/awareness.gd) and [the controlled tests](../tests/test_awareness.gd).

## Finding food again

An exploring animal gives less weight to ground it walked over in the last 24 seconds. A real feeding target, a straggler or danger can outweigh that preference. After finishing a meal it remembers the feeding patch at its mouth. The last four feeding spots have separate recovery times. Tender shoots take 53 seconds and a fallen fig 104 seconds. After that time a hungry animal may return to the area even outside its normal search radius. It still has to find food when it arrives. A competitor can get there first. The clock for these memories accounts for time spent away from the active area.

When the species’ active period ends, a ground animal can take a short route to a leafy resting place. Cover must be high enough for that animal and the party must be together. A nearby alarm still interrupts the rest.

## What changes an animal's mind

- **Immediate danger** interrupts ordinary activity. Animals check what they can see before picking a threat. An animal rushing directly at them can outrank a closer animal walking past. A fleeing neighbour outside the party can draw a glance and interrupt a meal. The observer still needs its own evidence to flee.
- **Families** try to reunite before looking for a meal. A leader can wait, turn or go back. A troop in the canopy chooses branches that the youngest follower can reach more easily. An animal that sees a companion feeding remembers the productive crown for thirteen seconds. It samples its own foothold and avoids recent mouthfuls.
- **Ground routines** compare hunger and a reachable food target with thirst, heat, exertion and rain. A thirsty elephant, buffalo or other regular drinker can choose safe footing by the main channel and lower its head to drink. Thirst decreases at the bank. A hot, tired animal can pick screened ground instead. A cool monitor can find an exposed spot to warm up, then stop basking when rain starts. State persists across a same-day unload. A committed goal lasts across short detours.
- **Space** matters during quiet exploration. A solitary animal can shift away from a crowded patch or take a longer exploratory leg. A youngster stays close to its party. Space, canopy cover, nearby food and remembered danger all affect the next landing or step.
- **Predators** must be hungry. A Gaboon viper waits for prey to come close. A hungry genet can follow a sighting. Four large fishing birds watch for barbs at the edge and commit to one short strike. A moving fish can escape during the head turn. In addition to the original hunters, the giant genet, six snakes, Nile monitor and these birds have live quarry choices. See [hunting](hunting.md) for the existing chase, contact, chance and interruption rules.
- **Swimmers** steer through the actual water volume. Barbs combine nearby headings, a pull toward the shoal and short-range separation. Individual preferred depths, movement phase and appetite differ. Fish can turn toward deeper water under pressure. Wet terrain is checked between ticks so a fish cannot take a shortcut across a point of land. Clawed frogs spend more time resting low in the water. Land frogs hop more frequently when it rains.
- **Travel in trees** depends on the animal. A potto or tree pangolin takes short steps along wood, colobus monkeys can cross larger gaps, and an anomalure must lose height to glide a long distance. Fruit bats hang by their hind feet and favour familiar roosts near daylight. A visible adult crowned eagle can alarm arboreal monkeys. Aerial hunting and many small foods still use feeding opportunities in the habitat, without simulating a separate live prey animal.

## Research translated into game rules

I read the following implementations and wrote the forest behaviours in GDScript. No code, game assets or characters were imported from these projects.

| Reference | Idea used here |
| --- | --- |
| [Widelands critter roaming](https://github.com/widelands/widelands/blob/master/src/logic/map_objects/world/critter.cc) | More competition for the same space can make a longer search worthwhile. UNDERSTORY uses local body spacing and the heading of an exploratory leg. |
| [Cataclysm DDA creature planning](https://github.com/CleverRaven/Cataclysm-DDA/blob/master/src/monmove.cpp) | Weigh visible candidates and the effect of nearby allies. Here the animal ranks threats by distance and current pursuit, and nearby adults affect the balance between feeding and cover. |
| [Veloren agent actions](https://github.com/veloren/veloren/blob/master/server/agent/src/action_nodes.rs) | Separate choosing an activity from following terrain, and give different responses to uncertain stimuli. Here a witnessed escape, an indirect warning and a direct sighting carry different information. |
| [OpenSteer steering library](https://github.com/meshula/OpenSteer/blob/master/include/OpenSteer/SteerLibrary.h) | Local separation, alignment and cohesion inform the barbs' steering. The forest adds species depth preferences, bank probes, startle response and small feeding patches. |

The [catalogue](../future/wildlife/Understory-Wildlife.json) supplies IDs, occurrence categories and habitat cues. I consulted the [EltonTraits mammal table and AVONET bird data](diets.md#evidence-and-verification) for broad feeding and activity tendencies. The leaf-heavy diets of the two colobus monkeys, fruit-oriented canopy monkeys and bats, invertebrate-feeding shrews and the distinction between fruit-eating hornbills and fishing waders guide their choices. The sizes, speeds, call frequencies, search distances, party sizes, physiological rates, success probabilities and other tuning are approximate. Real wild populations vary more than these small parties do.

## Finding the additions

On the wildlife list, the page arrows wrap both ways. The first eight pages keep the old order.

| Pages | Examples |
| --- | --- |
| 9–11 | White-bellied duiker, giant genet, guereza, mangabey, hammer-headed bat |
| 12–17 | Fruit bats, glider, shrews, mice, squirrels, hornbills and crowned eagle |
| 18–21 | Waterbirds, snakes, chameleons, monitor and turtles |
| 22–25 | Clawed frogs, reed frogs, variable squeaker and four barbs |

Look at the river landing for water, visit **Lily Reach** for pond margins and **Mbau Cathedral** for branching forest. Placement checks for water or real branches and can fail in unsuitable terrain. Keep **C** held when approaching quietly. The forest starts at dusk, so try changing the hour as well as the location.

### What the evidence supports

The catalogue contains 46 entries supported by local literature and 14 by province checklists. Another 49 regional candidates are provisional. An additional seven species require broad water. Their natural sites require a channel at least 11.1 m wide or proximity to a pond. The last six retain their site-check hold. The olive baboon, Egyptian fruit bat, Boulenger’s pygmy chameleon, striped skink, African softshell turtle and Peters’ clawed frog are marked **Preview**. You can place them explicitly. These categories describe evidence for this landscape, independent of in-game encounter weights.

The original forty keep their recording credits. The additional 164 sound cues are original synthesis and foley from [the generator](../tools/basin_sounds.py). Movement, contact and alarm cues serve as illustration. They should not be used as reference recordings.

[Decision tests](../tests/test_decisions.gd) use controlled encounters, including a fish escaping a bill strike and a mouse passing outside a viper's range. [The full motion test](../tests/test_animals.gd) tests each species at a habitat sample, including preview species, without waiting for a random encounter. [Social tests](../tests/test_herds.gd) run groups on live terrain. These checks establish specific behaviours, not real-world encounter frequencies.

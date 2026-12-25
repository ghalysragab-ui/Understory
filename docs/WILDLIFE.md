# Wildlife in First Walk

The first ten species are free to move. Watch for a shrew nosing through leaves, a hornbill gliding over the trail or a pair of hogs rooting near wet ground. Crouch with **C** to soften your steps. The animals stay unmarked on the map.

![Ten animal portraits rendered in the Ituri forest](screens/wildlife.jpg)

These are close-ups of the game models in Godot. The camera moves closer for the smaller species. The frame sizes do not represent relative body size.

## What the rates mean

Each species has twelve suitable home sites. A fresh walk gives each site an independent chance to be occupied. The rates below describe the **chance that one suitable site is occupied for a game day**. A site may be empty, have no safe space, or have a resident hidden in the undergrowth. Hogs and guineafowl can form small groups at one occupied site.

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

The [catalogue](../future/wildlife/Understory-Wildlife.json) contains appearance, behaviour and occurrence evidence, but no rarity labels. We sampled within animal groups to include different body sizes and habitats. Seven records have local literature and three birds have province checklist records. We assigned distinct game rates to this first common set. They do not measure wild population abundance, conservation status or a player's likelihood of spotting an individual.

## How the forest responds

- The game rolls once per site from the walk seed, date and site ID. Turning, walking away, returning to the landing or changing the lighting does not trigger a new roll. On a new day, nearby animals stay in place until the player leaves the area.
- A site fixes the general habitat. Each individual has a stable size and temperament there. Daylight, time of day and rain influence activity. Animals can remain at rest outside their more active hours.
- Solid scenery can interrupt sight and attenuate footsteps. Disturbance depends on the surface, speed and background weather. Wind carries a short-lived scent trace for some mammals. Animals use a remembered direction when startled.
- Small mammals react quickly. Larger mammals pause and orient before moving off. Residents resume foraging after a quiet interval. Speeds and reactions are animation and play settings.
- These are observation models. No animal calls, prompts, objectives, hunting or rewards are active. The source catalogue and its permissions are unchanged.

See the [small mammal](small.md), [large mammal and porcupine](ungulates.md) and [bird](birds.md) notes for measurements, provisional dimensions and animation references. [Habitats and rates](../game/fauna/habitats.gd) are separate from [movement and sensing](../game/fauna/animal.gd).

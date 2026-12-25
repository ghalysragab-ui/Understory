# Travelling together

From the landing, press **I**, enable developer mode and choose **Bongo** on page 4. Click **Family**, switch flight on and press **I**. Look for the smaller animal with short horns, adults taking turns to look up and a companion pausing if the group spreads out. Try **Chimpanzee → Family** on page 8. Switching off flight and approaching on foot changes what the animals see and hear.

![Bongos crossing a clearing in Godot](screens/herd.jpg)

The image uses developer placement with a fixed seed. The normal movement controller advances the herd. A separate camera photographs it.

## Group sizes in the walk

A suitable site gets a single [occupancy roll](WILDLIFE.md). The 39 social species start in groups, including groups placed in developer mode. Where terrain limits room for companions the group can be smaller. A lone placement is rejected. After a disturbance a group can scatter, and a hunt can leave a survivor alone.

| Species | Starting size |
| --- | --- |
| Bongo, forest buffalo, red river hog | 3–5 |
| Giant forest hog, forest elephant | 3–4 |
| Blue duiker, olive and spot-breasted ibises, all four hornbills, both storks | 2 |
| Chimpanzee, L’Hoest’s monkey, Alexander’s cusimanse | 3–5 |
| Greater cane rat, Congo peafowl, hadada ibis, great blue turaco | 2–3 |
| Black and plumed guineafowl | 3–6 |
| Mantled guereza, Angola colobus, red-tailed, blue, De Brazza’s and owl-faced monkeys, olive baboon and grey-cheeked mangabey | 3–6 |
| All four bats | 2–4 |
| All four barbs | 4–7 |

The other 83 species start singly, including the okapi, sitatunga, Peters’ duiker, black-fronted duiker, bay duiker, yellow-backed duiker and leopard. In nature some species use both social arrangements. The walk uses the typical one chosen for this population. [Juveniles](life.md) grow into adults with their own stable traits.

The developer panel follows these rules too. Choose **Adults** for an all-adult group or **Family** for a group with one youngster. For a solitary species the options are **Adult** and **Young**. There is space for 24 placed animals. Use **Clear** to remove them.

## Watch for a reunion

If a young chimp falls behind, watch the guide turn to look. One nearby adult can double back beside the youngster, leaving a path open between the youngster and the guide. A companion busy drinking, taking cover or hunting will leave the job to another adult. If a trunk blocks the guide’s view, the guide remembers the last sighting for a few seconds. The guide can lose track of the youngster.

Try following a red river hog family from a distance. As the piglet grows, it can wander farther before turning back. While fleeing, a piglet favours the far side of the guide relative to the alarm. Adult hogs, buffalo, elephants and chimps have a preference for an escape route that screens nearby young. A root, intervening trunk or the location of the threat can split the group anyway.

Ground followers compare both sides of the guide as they rejoin. The nearest shoulder can lose out if a sibling is in the way or the follower remembers danger there. After a detour, a familiar bend in the route can still bring them back together.

[Controlled family tests](../tests/test_families.gd) check turns, a helper walking back, sight blocked by a wall, a change of guide, age and the choice of flank. [Live terrain tests](../tests/test_herds.gd) exercise every social species. These are game behaviours. The distance, timing and division of roles are design choices.

## What changes a decision

- A companion can choose a food source near a neighbour that is eating. A moving group leaves room between prospective feeding spots. An adult occasionally looks outwards and pauses feeding. Younger animals stay closer to the guide.
- The guide retains the last 22 turns and stretches of the route. A follower can pick up the trail around a trunk. When a member falls behind, the guide pauses, looks back and can turn towards the straggler. A companion must still check its own body clearance, roots and landing room.
- A warning travels with a short delay and an approximate direction. The group can scatter when pressured. A follower that has lost contact can approach the guide again after checking that it is safe. Paired birds favour separate branches within calling distance and can move apart when chased.
- On the ground, a hungry predator can approach a suitable animal it sees, pause if watched and investigate its last visible position briefly. Prey may spot the predator and alert companions. A [successful hunter](hunting.md) can feed on the captured animal. Cats can also feed from small concealed caches. See [food sources](diets.md).
- The active group keeps its bearings, hunger and recent ground feeding locations across same-day unloading. An unloaded group resumes growth from elapsed calendar time when it returns. The developer tool clears its own animals separately.

## Evidence and choices

[Jones et al., PanTHERIA (2009)](https://doi.org/10.1890/08-1494.1) provides comparative mammal traits. In the [MSW05 table](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Jones_etal_2009/PanTHERIA_1-0_WR05_Aug2008.txt), field `10-2_SocialGrpSize` gives 13.5 for bongo, 12 for African buffalo across the species, 3.4 for forest elephant, 10.56 for red river hog, 10 for giant forest hog, 17.4 for L’Hoest’s monkey and 50 for chimpanzee. Okapi, yellow-backed duiker and bay duiker have a value of one. The leopard's population grouping entry is one and the social field is missing.

These are broad comparisons. A whole community need not travel as one party. The smaller groups, family composition, alarm delays, lookout rotation and the decision to use a consistent social structure for each species in [party.gd](../game/fauna/party.gd) are design choices to keep the browser playable and the behaviours readable. No local herd survey or population prediction is implied. Local occurrence evidence and its limits are in [the species notes](speeds.md#which-animals-occur-here).

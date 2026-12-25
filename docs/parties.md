# Travelling together

From the landing, press **I**, enable developer mode and choose **Bongo** on page 4. Click **Herd**, switch flight on and press **I**. Stay still for a moment. Look for the smaller animal with short horns, the adults taking turns to look up and a companion pausing if the group spreads out. Try **Chimpanzee → Troop** on page 8. Switching off flight and approaching on foot changes what the animals see and hear.

![Bongos crossing a clearing in Godot](screens/herd.jpg)

The image uses developer placement with a fixed seed. The normal movement controller advances the herd. A separate camera photographs it. The [chimpanzee troop](screens/troop.png) shows the regular first-person view in Chromium.

## Group sizes in the walk

A suitable site gets a single [occupancy roll](WILDLIFE.md). A second draw picks the size of the party. In the wild, placement requires space for at least two if a group was drawn. A narrow site can reduce the size. The developer panel offers a single or a group, up to 24 placed animals in total.

| Species | Usual party at a group site | Other encounters |
| --- | --- | --- |
| Bongo, forest buffalo, red river hog | 3–5 | Family |
| Giant forest hog | 3–4 | Family |
| Forest elephant | 2–4 | Family |
| Sitatunga | 2–3 | Sometimes solitary |
| Blue, black-fronted and Peters’ duikers | 2 | Blue duikers more often paired, the others usually alone |
| Chimpanzee, L’Hoest’s monkey | 2–4 and 3–5 | Small travelling parties |
| Alexander’s cusimanse, greater cane rat | 3–5 and 2–3 | Cane rats also travel alone |
| Black and plumed guineafowl | 3–6 | Flocks |
| Congo peafowl, hadada ibis, great blue turaco | 2–3 | Sometimes solitary |
| Olive ibis and both hornbills | 2 | Also solitary |

The other 19 species travel singly, including the okapi, bay duiker, yellow-backed duiker and leopard. Family parties of at least three include a smaller juvenile. A young hog has pale longitudinal stripes, a young bongo has shorter horns and a young chimpanzee has a lighter face.

## What changes a decision

- A companion can choose a food source near a neighbour that is eating. A moving group leaves room between prospective feeding spots. An adult occasionally looks outwards and pauses feeding. Younger animals stay closer to the guide.
- The guide retains the last 22 turns and stretches of the route. A follower can pick up the trail around a trunk. When a member falls behind, the guide pauses, looks back and can turn towards the straggler. A companion must still check its own body clearance, roots and landing room.
- A warning travels with a short delay and an approximate direction. The group can scatter when pressured. A follower that has lost contact can approach the guide again after checking that it is safe. Paired birds favour separate branches within calling distance and can move apart when chased.
- On the ground, a hungry predator can approach a suitable animal it sees, pause if watched and investigate its last visible position briefly. Prey may spot the predator and alert companions. The animals do not kill other residents. The cats can feed from small concealed caches. See [food sources](diets.md).
- The active group keeps its bearings, hunger and recent ground feeding locations across same-day unloading. No world simulation runs for an unloaded group. The developer tool clears its own animals separately.

## Evidence and choices

[Jones et al., PanTHERIA (2009)](https://doi.org/10.1890/08-1494.1) provides comparative mammal traits. In the [MSW05 table](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Jones_etal_2009/PanTHERIA_1-0_WR05_Aug2008.txt), field `10-2_SocialGrpSize` gives 13.5 for bongo, 12 for African buffalo across the species, 3.4 for forest elephant, 10.56 for red river hog, 10 for giant forest hog, 17.4 for L’Hoest’s monkey and 50 for chimpanzee. Okapi, yellow-backed duiker and bay duiker have a value of one. The leopard's population grouping entry is one and the social field is missing.

These are broad comparisons. A whole community need not travel as one party. The smaller groups, family composition, alarm delays, lookout rotation and species-specific pair chances in [party.gd](../game/fauna/party.gd) are design choices to keep the browser playable and the behaviours readable. No local herd survey or population prediction is implied. Local occurrence evidence and its limits are in [the species notes](speeds.md#which-animals-occur-here).

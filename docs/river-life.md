# Along the Ituri

[Play the walk](https://ghalysragab-ui.github.io/Understory/) · [Map and landmarks](expansion.md)

![The herd from the trail above Reed Pool at dusk](screens/confluence-reed.jpg)

Turn south from the landing and keep the river on your left. Follow its **west bank for about 325 m**. A gap in the palms opens onto Reed Pool. From the trail, scan along the waterline for ears and the backs of calves. For a shortcut open **I**, click **Dev tools**, press **H** and close with **I**. The shortcut puts you close enough for a hippo to charge. Step back if the herd warns you. To watch from above, switch **Flight** on in Dev tools. The other three pools are in **Places**. While walking, **R** returns to camp.

[Watch the pod in motion](screens/confluence-pod.mp4) · [See a wide bend](screens/confluence-bend.jpg) · [Browser view](screens/confluence-web.jpg)

## River families

The four hippo pods have resident mothers and a shared bull in each pod. Calves grow over ten forest days. Crocodiles and the three fish species use breeding pairs outside the visible patrol or school. Each new generation gets individual traits and an adult build influenced by both parents. Young crocodiles and hippos do not challenge the player.

These five river species use [a lighter population model](../game/fauna/river_families.gd). The game reconstructs each brood from the location, parents and elapsed forest days. Grown animals make room for the next generation in the same stretch of river. Returning to a bend or continuing a save keeps a caught animal out of the group until its next generation. An adult hippo’s place can refill after 16 game days. A sighting alone gives no XP.

## Close to the water

| Look for | Where and when to watch |
|---|---|
| Hippos | Reed, Fig, Sunbird and Mist pools. Groups of 11 to 15 drift around their home bends during the day and come closer to the grass after dusk. Calves follow particular adults. Other adults close ranks when a visitor approaches. |
| [Nile crocodile](screens/confluence-nile.jpg) | Scan sandy shallows and quiet edges. A solitary crocodile can surface along any reach. Sunny conditions favour basking. The population seed and date determine which reaches are occupied. |
| [Congo tetra](screens/confluence-tetras.jpg) | Copper and blue flashes give away a moving shoal. Look down in the shallow margins. |
| [African tigerfish](screens/confluence-tiger.jpg) | Look for the long, striped flank of a larger fish in open current. Hungry tigerfish turn after smaller tetras. |
| [Peters’ elephantnose](screens/confluence-elephantnose.jpg) | The two curved light bands are easiest to spot near the bed. |

Stay on the bank to watch a pod. An adult may raise its head, open its mouth and charge. Approaching a calf can bring a response from farther away. Several adults can respond in succession. The landing and open menus give the player a safe pause.

A Nile crocodile can [follow you up the bank](screens/riverbank-chase.jpg). It can turn after you early in the chase. It runs faster than you walk, so sprint to put distance between you. The chase lasts at most 1.85 seconds on land and reaches up to 5.5 m inland. Dodging or drawing a second warning uses up part of that same time. After a miss it follows its route back to the water.

### Breaking free

![Four-second crocodile escape at the river](screens/escape-struggle.jpg)

An unblocked grab takes up to 30 HP. Protection reduces the loss. Even a player down to their last HP gets the full four seconds to escape. **Tap X eight times.** Each press lights a segment. Holding the key counts once. Switching out of the game pauses the countdown.

Break free and you [regain your footing](screens/escape-bank.jpg) with the HP you have left. The crocodile retreats. If the timer runs out, you go under and recover at camp with 50 HP. Your pack stays with you. The cart stays where you dropped the handles. Closing the game during an unfinished struggle uses the camp checkpoint. Once the last tap registers, Continue returns you to the escape point.

[At a deep bend](screens/current-water.jpg), the riverbed and animals just beneath the surface are easier to see. Watch how the reflected canopy returns as you look farther along the channel.

An adult Nile crocodile with an appetite of at least 55% can [follow a floating fish](screens/drift-crocodile.jpg) or come ashore for a carcass. It checks for the closest reachable meal within 16 m and can go up to 5.5 m inland. It must reach the body to eat. Dragging it, packing it or putting it in a vehicle takes it out of reach. After feeding, the crocodile retreats and needs time to get hungry again.

Hungry crocodiles can also take live fish or make a brief rush toward a bird or mammal at the water. Others can escape before the animal reaches their last position. A large adult elephant or a hippo can displace a crocodile. Waterbirds, monitors and other fishing residents can catch a passing fish. Shoals scatter from the player, approaching giants and other fish.

## Wait for a drink

![Two forest buffalo take a drink at the edge of the channel](screens/confluence-buffalo.jpg)

Try early morning or late afternoon for buffalo, daylight for baboons and okapi, and the light changes around dawn and dusk for bongos. Forest elephants tend toward afternoon visits along the river and later visits in the forest clearing. Red river hogs and civets lean toward evening or night. **1** holds dawn, **2** midday, **3** dusk and **4** night. **T** resumes the 30-minute day.

Seventeen ground mammals can approach the river, a wet forest clearing or a pond. The group can follow a thirsty member. Look for one adult lifting its head while others dip and swallow. An elephant reaches down with its trunk. Heat and exertion increase thirst, rain slows it, and a risky bank can interrupt the approach or the drink. Each visitor has its own timing. No hour or weekday guarantees a visit.

## How the timings were chosen

[EltonTraits 1.0](https://doi.org/10.1890/13-1917.1) provides broad activity and diet classifications. The [mammal table](https://github.com/AleAliSousa/Evo-Trait-Data/blob/HEAD/Wilman_etal_2014/Wilman_etal_2014_MamFuncDat.csv) records activity across day and night for forest elephants, daytime for okapi and olive baboons, twilight and day for bongos, and night for red river hogs, civets and hippos. These are clues to when an animal might be moving.

I also checked [the 2015 Kruger camera annotations](https://github.com/maxfarrell/eDNAcamtrap/blob/e96483189ccd5f31306bb6c240cfb4b5271f9820/data/annotation_clean_dec12.csv) from the [artificial waterhole study](https://github.com/maxfarrell/eDNAcamtrap/tree/e96483189ccd5f31306bb6c240cfb4b5271f9820). To reduce repeated frames, each species counted once per site and dated hour when at least one animal made contact with water. Grouping the recorded hours in local three-hour bins gave the following examples.

| Camera label | Site-hours with contact | Pattern in the records |
|---|---:|---|
| Elephant | 209 | 101 from noon to 18:00, with some contact in every three-hour bin |
| Buffalo | 23 | 5 from 06:00 to 09:00 and 10 from noon to 18:00 |
| Baboon | 8 | All between 06:00 and 18:00 |
| Civet | 6 | 5 from 18:00 to midnight |

The cameras measured contact at South African savanna waterholes. Drinking is one possible reason for contact. The records cover different populations and habitats, with small samples for some species. They support broad timing differences only. The game's hours, group sizes, feeding chances, distances and rainfall responses are design choices. The river is a fictional interpretation of Congo Basin habitats. Some small fish are enlarged for readability.

## River log

![The five river entries in the Hunted filter](screens/river-journal-hunted.jpg)

Keep the animal in view briefly. **O** opens the journal and **R** inside the journal toggles the river log. Each entry retains its first sighting day and the observer's approximate position along the river for that save slot. The same five entries appear in the main book alongside the 123 forest species. Seeing one unlocks its notes. A successful hunt adds a count without erasing the original sighting.

The [river HUD](screens/escape-hp.jpg) identifies the individual you are watching and shows current and maximum HP. The camera and journal choose the nearer river subject when a fish overlaps a larger animal. Each individual’s size sets its maximum HP. New encounters use the same variable score and health timer as forest animals.

Each individual keeps its own health across changes of view and Continue. Minor effects can clear and other encounters can finish over time. Only a resident still present can leave a collectible. Each catch earns XP once. Older saves keep their recorded HP loss and the original calendar recovery until another encounter updates the record.

Fish [roll onto one side and float](screens/riverbank-fish.jpg) directly above where they died. This applies to the three schooling species and all four barbs. They drift downstream at about 11 m per minute in the open channel. They slow near the banks and may catch on the shallows. The gold diamond travels with each fish, and Continue restores its latest position. Wade up and press **F** to collect one. Fish you drop back in the water drift again.

A crocodile caught on shore stays where it stopped. Large animals that die in the channel still come to rest on the bank. Walk to the gold diamond and press **F** to collect the animal or load it into a nearby wheelbarrow. [Usual carrying limits](trading.md#bringing-animals-back) apply. For loads above 150 kg, check the next capacity in Tools. The final tier holds up to 5,000 kg in total. At the desk you can sell, preserve a miniature or keep one of the [17 new pieces](specimens.md).

Only nearby groups and schools animate. Their movement and individuals' immediate reactions resume locally when the player returns. Home pools stay put. Crocodiles already nearby remain through midnight until the player leaves the reach. Individual fish, hunger and a rush in progress are transient.

![Moonlight on the forest floor near the landing](screens/confluence-night.jpg)

The gallery and silent clip are native Godot captures. The browser view comes from Chromium. The cameras, time, buffalo visit and journal example were staged for review. Underwater views show the fish artwork up close. On foot the camera stays above the water. The glow comes from the existing foliage, fungi, bark, animal markings and lights. The wider reaches have a distant layer of mist and tree silhouettes beyond the streamed forest.

# First Walk • the playable brief

Make the forest worth exploring before adding anything else. Build in game/ with Godot 4, GDScript, Compatibility and metric scale. The first demo is a continuous **120 × 120 m** core. The first stage of [the expansion plan](../future/ROADMAP.md) extended the forest to 250 × 250 m. The current walk covers [**12 km × 12 km**](expansion.md). Stream terrain, understory and wildlife around the player. Include open glades, ponds and distinct forest communities. Keep the original walk intact. Build the core in the following order. A missing browser tool must not stop work on the playable source.

## 1 · Open on the bend

![River concept](art/River.png)

Place the first-person camera on a low timber landing. Show the UNDERSTORY title over the landing. New Game opens a map picker with just Congo Jungle in Africa. Keep the clock, player and wildlife still until the player chooses that map, then give control immediately. Move the pictured lantern onto a fixed post at the left edge. Replace the duiker's focal point with a patch of amber-lit bark, ochre earth and curled leaves. Keep the warm trail on the left, a split indigo buttress near centre, and flowing teal water on the right. Frame a sliver of coral sky beyond the bend. Keep dark space between light sources.

Author the view by hand. Use three-dimensional branching forms, bold curved leaves, two or three bands of colour, a few sharp navy edges and short painted marks that follow the surface. Keep bark strokes anchored when turning. Use cool receding crowns for distance and broad foreground leaves for parallax. No billboard forest, background PNGs, crawling screen-space dots, excessive bloom or noisy photo textures.

**First check** — Walk ten metres, turn back and circle the nearest root. The lantern stays on the post, the trunk has a back, and the river continues around the bend. Try the first Web export before filling the rest of the world.

## 2 · Compose one memorable loop

![Habitats in reading order, shaded mbau stand, mixed forest, storm gap and river](art/Habitats.png)

Build a winding 180–220 m route. The 215 m route takes about 84 seconds at 2.55 m/s on level ground. Keep the return path clear behind the cabin. Keep lateral space to explore. Place landmarks in this core independently of the archived map coordinates.

| Segment | What the player notices | Detail at their feet |
|---|---|---|
| Landing to split root | A warm path narrows beside the river. A wedge of roots conceals the next view. | Overlapping boards, wet edges, trapped leaves |
| Mbau Hall | Repeated tall trunks, dark upper canopy, a suspended limb and an unexpectedly open floor | Thick copper litter, flat pods and pockets of seedlings |
| Mixed forest | Uneven crowns, angled plank buttresses, looping woody vines, shifting light | Damp bark, fern clumps and small roots following the slope |
| Storm gap | A fallen root plate gives way to a bright pocket of pioneer growth | Broken limbs from the same tree, soil clods, fresh shoots |
| Ford and return | The river bends back into view. The lantern identifies the landing from across the water. | Visible riverbed, ripple rings, stones and a line of flood debris |

Use seeded clumps around authored landmarks. Keep low relief, carve the channel into the terrain and set a consistent downstream direction. Deep bends, windthrow and layered crowns conceal the edges. Preserve a safe exit from the shallows. Add physical collision to major roots, trunks and rocks. Keep fronds passable. Do not fence in the player with identical collision walls.

![Plants in two rows of three](art/Plants.png)

**Plant key** — Top row from left to right: mbau (*Gilbertiodendron dewevrei*), *Cynometra alexandri* and *Musanga cecropioides*. Bottom row: *Megaphrynium macrostachyum*, *Marantochloa purpurea* and *Marattia fraxinea*. Add *Julbernardia seretii* to mixed crowns. Use the studies for silhouette and colour. Check botanical details against [Ituri plot research](https://forestgeo.si.edu/node/10436) and [regional plant records](https://jambo.africa.kyoto-u.ac.jp/kiroku/asm_normal/abstracts/pdf/24-12/ichikawa_terashima2003.pdf).

Put mbau dominance in one stand. Distinguish stilt roots in the opening, broad paddle leaves on separate stems, curled purple undersides and finely divided fern fronds. Keep growth patchy according to shade, recent disturbance, slope and moisture. Vary height, lean, branch sockets, scars and crown gaps. Concentrate geometry within reach. Group distant instances by small terrain cells so a visible leaf does not keep the whole forest drawn.

Continue west from Mbau Hall past the ginger flowers toward the flooded grove, cascade and ridge. Branch west again at the grove for a mineral clearing, granite outcrop, dense broadleaf tunnel, vine-hung ravine and open raffia swamp. Keep the swamp distinct from the first grove and leave views of the canopy from the high ground. Follow the [field notes](FIELD_NOTES.md).

## 3 · Direct the light

Instantiate [forest_clock.gd](../game/environment/forest_clock.gd) once. Call advance(delta) with real seconds each frame. Read hour as decimal hours and lighting_interval() for the two neighbouring key times and blend weight. Use select_preset(1–4) on a fresh Shift+1–4 press in the expedition and toggle_cycle() on T. Initialise the clock at **18:15** on 1 January, Year 1. The walk starts the **30-minute** day cycle immediately. Advance the calendar at midnight, including leap years. Presets blend for three seconds and hold. T pauses or resumes the cycle. Y advances to the first day of the next month and restores seasonal weather. Keep water, wind, rain and sound running when time is held.

| Key | Light and atmosphere |
|---|---|
| 00:00 | Low navy ambient fill. Use shadow shapes to retain a readable path. |
| 05:00 | Violet undergrowth and faint low mist by the river. |
| 06:15 · 1 | Long amber breaks through the canopy, cool roots and lifting mist. |
| 09:00 | Soft green highlights, less mist, clearer distant crowns. |
| 12:30 · 2 | Short shadows at the ford. Keep the grove shaded and limit white glare. |
| 15:30 | Lengthening shadows, softer yellow-green leaf edges. |
| 17:45 | Warm bark and copper litter against cool blue-green shade. |
| 18:15 · 3 | Match River.png. Rose sky #ED6480, indigo #24274D, cyan accents #43D9CF and amber #FFB94F. |
| 19:00 | Thin pink horizon remains. Increase the lantern's relative importance. |
| 22:00 · 4 | Moonlit crown layers, sparse teal strokes on the river and a pool of gold on boards. |

Animate sun direction, shadow length, sky, ambient fill, haze, water and lamp independently. Blend through midnight without a discontinuity. Use a single shadow-casting sun, painted material ramps, distance fog and local light. Use selective tapered shaft meshes where useful. Avoid dependencies on volumetric fog and screen-space reflections.

## 4 · Make the weather move through the same space

Use the calendar to set seasonal tendencies and the movement of weather across the map. Let wind, sound, ripples and falling drops animate independently of a held clock. V toggles automatic weather. J demonstrates a passing shower near the player. Use deterministic presets for repeatable review. Blend conditions gradually. Do not replace a scene or reset the player. First finish a full clear → shower → drip sequence, then complete these variations.

- 5 clear, 6 overcast, 7 light rain, 8 heavy rain, 9 storm, 0 post-rain mist. Interpolate partly cloudy light between clear and overcast. Combine morning mist with dawn and local low ground.
- Use one low-frequency travelling gust field for crowns, branches, tips, lianas and water. Vary strength and heading with lulls between gusts. Draw a few tapered white streaks during gusts. Offset phase by position. Hold roots still. Bend nearby soft leaves aside and let them recover smoothly. A fern moves faster than a broad leaf. Long vines stay attached.
- Start with canopy rustle, then leaf movement and sparse drops. Put splashes on surfaces. Keep rain out of solid cover. Give the storm stronger gusts and delayed thunder. Leave lightning off by default and provide an opt-in key L with restrained flashes.
- Store wetness separately. Water gathers in depressions and shallow prints. Bark and soil darken, waxy leaves get a narrow broken highlight, and the canopy keeps dripping after rain stops. Dry sunlit patches first.
- Animate broken horizontal turquoise strokes over a darker river. Keep the shallows translucent and let some riverbed show through deep water when looking down. Split the pattern around stones, add contact rings at actual footfalls and preserve current direction in changing wind.
- Keep the sound quiet when standing still. Crossfade river, canopy and showers with proximity and conditions. Trigger rustles on plant contact and match each footstep to boards, soil, sand, dry leaves, wet leaves or water. Check actual browser audio playback. Use original or licensed assets and document their source.

## 5 · Controls and limits

WASD move, mouse look, hold Shift to sprint, C crouch, C and Shift together to run low, Space small grounded jump, R recover to landing. Eye heights 1.65 m and 1.05 m. Speeds are 2.55, 6.30, 0.88 and 2.05 m/s for walk, sprint, crouch and crouch sprint. Normalise diagonals and check head clearance. Add a slight vertical dip on foot contact. B toggles it off or on. Keep the horizon level. First click captures the pointer and enables sound, Esc releases, click resumes. Clear input on focus loss. Use browser-safe keys H for optional statistics, G for wind intensity, Q for quality, M for the full map and F4 for mute. Show a compact north-up map with a heading marker, date and time in the upper right. N toggles it. Keep statistics hidden by default.

Looking down reveals a hunter in field clothes with a wristwatch, moving hands, trouser legs and boots. Plant the feet on the terrain and use each sole to move only the leaves under it. Preserve their size and let them settle back on the ground. Nearby soft plants bend under contact and spring back.

Use the visible curved root shape for collision. Step up when grounded and the body fits, up to 38 cm standing or 22 cm crouched. Smooth the eye through the step. Taller roots require a jump or a route around their lower ends. Keep trunks, high rocks and low ceilings solid.

## 6 · Forest residents

The [123 forest species](decisions.md) include 117 eligible for natural placement and six preview-only entries under local review. Keep the original ten occurrence rates. Keep distinct rates for the additional species. Give each species its own habitat occupancy rate, activity rhythm, movement, awareness and retreat. Use the existing clock and weather. A common animal can still be small and quick to hide. Allow a whole walk spent observing without requiring any hunts. Preserve the quiet sound mix. Keep the full catalogue outside the game.

Roll starting habitats on a fresh launch. Keep the landing clear and retain only nearby wild models. Crouching softens footfalls and sprinting makes them carry. Nearby residents have distinct calm and alarm sounds. Tie sounds to actual activity and position. Let startled companions answer each other at different times, including natural overlaps. A renewed approach should extend a retreat. Animals use their last observations, seek safe cover and scan before moving back to feed. Retain encountered groups to 120 m, with active pursuit up to 84 m on loaded ground. Keep the original quality settings, geometry, shadows, weather and resolution.

Use habitat to guide the first placement and later movement. Animals may cross into other areas, including when pursued. Birds choose a point on nearby wood for each flight. Avoid immediate reversals and forced returns. Base feeding on species-specific opportunities in the landscape. See [food preferences](diets.md). Follow the [social behaviour guide](parties.md) for family groups, lookouts, foraging, spacing, warnings and reunions. Use a consistent social structure for each species. [Hungry predators](hunting.md) can stalk, pursue, miss, capture and eat suitable prey. The player observes these interactions. Use [species-specific dimensions](appearance.md), stable individual patterns and [juvenile growth](life.md). Let chimpanzees learn from nearby companions, remember productive trees and take care of younger followers.

Check the space above each obstacle and beyond it. Use [short detours](navigation.md) around obstacles and check flight paths against branches. Ground animals should weigh a detour against a jump based on their size, speed, species and urgency. Keep the feet clear during the leap and flex the limbs on landing. Give each individual subtle, stable differences in colour, features and movement while keeping the species recognisable.

## 7 · Inventory

I opens a 24-slot inventory with the existing trail map. Tab switches between the two pages of 12. Support dragging and keyboard navigation, a map preview and the minimap toggle. Keep the world running while blocking movement and camera input. Keep slot positions across saves. Include manual Save and Save & title actions.

Include an optional [developer panel](screens/developer.png), off by default. Flight bypasses solid obstacles without footsteps. Find room to stand when landing. Let the player change the month and seasonal forecast, hold or resume the shared clock, vary air temperature and place any of the 123 animals nearby in suitable terrain. Include direct travel to the sixteen landmarks. Place social species in groups and solitary species individually. Support previewing natural growth for placed young. Clearing them must leave natural residents alone.

## 8 · Continue and trade

Continue loads the latest valid local save and defaults to keyboard focus when available. Ask before replacing a saved walk. Save the view, location, clock, weather settings, wildlife population, gear, active trails, trophies, cabin layout and credits. Keep a backup for interrupted writes.

Place the [trading desk](trading.md) physically on the right side of the spawn landing. F opens the shop and market only in reach of the counter. Start with a bow, allow equipment upgrades and let players follow fleeing animals on foot. Use the same arcade scoring ring across all 123 species. Count individual weight, coat variant, condition and daily demand. Let players choose between a whole sale, preservation and individual collectibles. The two counters have separate fictional stock rules.

Give the cabin beside the desk six trophy spaces and four furnishing spots. Keep the main route clear. The same animal must never be collected twice. Save recovery with the individual and preserve the older release’s local walks.

## 9 · Journal, progress and physical collection

On foot or in flight, a clear look unlocks the animal’s journal page as Seen for zero XP. All 128 species support both observing and hunting. A completed hunt adds the animal to Hunted and keeps it in Seen. Award the large bonus once per species. Subsequent hunts have a smaller award, with species and colour rarity affecting both. Keep the portrait, count, XP and level benefits on Continue. O opens the book. The slash key opens the controls.

Start the game bag at 70 kg and reach 110 kg at level 31. Weight and space both matter. Allow another 10 kg for a single dragged animal. The combined limit grows from 80 to 120 kg. Leave completed animals in the world until collected or decomposed. Show the hands pulling or pushing. Let the player sprint with the wheelbarrow at a pace below their foot sprint. Show remaining stamina and account for cargo weight. Let large mammals and long loads drape over the rim, sway in motion and settle when parked. Start each walk with a physical 150 kg wheelbarrow at the landing. Allow four loads within that weight. Keep four places and offer 300, 600, 1,200, 2,200 and 5,000 kg tiers at the desk. Convert older unrestricted carts to the final tier and let any existing overweight cargo finish its trip. Keep the bag, the cart, the ground and the desk as separate locations. See the [transport rules](trading.md#bringing-animals-back).

## 10 · Movement and decomposition

Start each fall from the live pose. Use the height of the branch or flight path, let grounded animals buckle sideways and settle on the local slope. Keep the animal visible through contact. Only show the gold marker and allow collection once it lands. Keep bleeding residents active through streaming and Continue. Draw falling drops and marks that fade faster in wet weather.

Keep the hand on all 18 equipment designs during movement. Start steady focus at three real seconds and run the simulation at 40% while active. Track [decomposition](trading.md#decomposition) with elapsed days on the same forest clock as the rest of the game.

## 11 · Field kit and collection

Give each species a recognisable [signature collectible](specimens.md) with an original illustration, distinct name and a note about its appearance. Show the same design at the desk and in the trophy cabin. Give each [field kit](trading.md#field-kit) purchase a practical purpose. Preserve each of three expeditions independently and load the original save in slot 1.

Let lower roots carry a footstep smoothly across the taper. Make wet leaves move less than dry ones, bushes bend with a passing limb and shallow water throw a small spray. Keep night markings local to the animal’s coat. A trunk must still obscure an animal through either pair of goggles.

## 12 · Defensive wildlife and health

Keep the player out of the wildlife prey system. Adult chimpanzees and Grauer’s gorillas can warn, stand their ground and briefly rush when pressed. Give other large or dangerous predators a preference for flight and an occasional defensive response. Require clear, close contact for damage. End the response when the player gives them enough room. Do not let a troop take turns hitting the player without a break.

Show health on the walking display. Keep camp, menus and developer flight safe. Recover slowly after quiet time or faster at camp. Return the player to the landing when health reaches zero. Keep each walk’s health independently and start an older save at full health. Use grounded wood and metal artwork for the original sporting designs and keep purchases compatible.

## 13 · Iridescent forest, animal coats and survival supplies

Let patches of violet and turquoise follow the light across foliage, bark, mist and water. Keep the paths legible and the species’ colours recognizable. Round the profiles of larger forms, add dimensional fur to gorillas and chimpanzees, and preserve the silhouettes of smaller details and the markings of each individual.

Use the physical desk for supplies. Let players buy and use medicine, see protection on their bodies, wear pieces independently and briefly guard against a defensive rush. Keep these purchases with the selected walk. Existing walks should load without losing their equipment or health.

## 14 · Forest detail and night markings

Preserve the Ituri palette and drawn silhouettes. Smooth the fine edges in High, curve the nearby leaf blades and keep the dense detailing at close range. Carry warm and cool reflections along the river. Anchor the small lights and fluted caps to the forest. Let recognisable animal markings pick up different colours in moonlight. Keep the pupils dark and nearby foliage opaque.

After a successful defence, let the startled animal step back where there is room. Keep its feet on the ground, respect the trees and let the normal retreat behaviour take over. Show the change of direction with a short spray of loose leaves.

## 15 · Along the great river

Quadruple the area while retaining the landing, original forest walks and clock. Follow the wider channel past sandbars, reeds and quiet pools. Let pods of adults and calves keep distinct home reaches and react together to intrusions. A rare solitary Nile crocodile may appear anywhere along the river. Let fish school and scatter, predators feed opportunistically and other animals choose a drinking spot with regard to time, heat, thirst and danger.

Include the five river residents in global journal search and preserve the separate river log. Give each individual persistent size-based HP and the usual transport and trading rules. Let all seven fish species roll and rise where they died, then drift downstream with their markers. Slower bank water, rocks and the jetty affect the route. Let hungry adult Nile crocodiles follow a drifting fish or take a reachable body from shore. Keep packed, dragged and loaded animals safe. Keep large river catches accessible on the bank. Let crocodiles follow the player briefly up the bank, turn with the slope and return to the river after a miss. Keep submerged animals visible in nearby water. Use the same encounter score and timed health rules as the forest roster. Give the player four seconds to escape a crocodile by tapping X eight times. Return them to their original position on success or recover at camp on timeout. Keep old saves readable. Add a restrained blue-green glow to the forest after dusk. Preserve the established daytime colours.

## 16 · Generations and ground trails

Draw each wild group from the local habitat. Let eligible adults have young of their species with individual markings, sex and a modest inherited variation in adult size. Each animal reaches its own peak at adulthood. A large adolescent can outweigh a smaller adult. Preserve forest families through travel and Continue. Keep river populations bounded. Support a temporary family preview without advancing wild time.

Base health and XP on the individual’s weight. Retain scarcity, coat and first discovery bonuses. Let every print and drop weather independently where it landed. Keep active animals present until recovery or collapse and let the player follow the last marks to the body.

## 17 · Field photography and supply runs

Offer six Walk assignments, six specialist Folio commissions, repeatable four-species Light sets and a daily destination. Let the player take a photo at any time on foot. Award credits and XP at the desk, display the six Walk prints in the cabin and unlock lenses through 10×. Keep photography separate from journal XP. Save the album locally with the walk.

Offer three supply routes at the trading desk. A crate occupies the whole cart. Show its destination and mark a clear route. Deliver in person to open a rest stop and earn credits and XP. Allow one order per post per forest day with a rotating priority bonus on resupply. Each stocked post supplies one bandage per forest day. Allow empty carts to return to the landing from the Runs tab. Keep old saves playable.

## 18 · Field atlas

Track eight routes across the basin with 26 observations. Save each stop and a separate first-completion medal on the cabin rail. Use local weather, the shared clock and the player’s stance for observations. Retain partial walks when switching objectives. Follow the [atlas rules](trading.md#field-atlas) for repeat rewards, level grants through 65, new bag slots and painted finishes. Unlock 12 additional designs over the original six. Show their level, price and outstanding XP at the trading desk. Preserve earlier purchases, inventory order and earned rewards.

## 19 · Hidden wildlife colors

Keep the animal's original materials. Fit the main invisible volume to each animated model with four regions that meet at the center. Keep the layout stable through turns, growth and new individuals. Use a continuous layout across articulated chains and follow the moving river meshes.

Reduce configured power by 25% for all 18 items before scoring. Apply at most one [color multiplier](../README.md#hidden-wildlife-colors) to the primary action. Use the base value outside all zones. Show a brief color name and factor. Keep observation passive and preserve journal, XP, collection, camera, menu and save behavior.

Preserve the size of the main body orb and keep the pearl strand connected to the separate yellow orb. The [X-ray illustration](screens/orb-models.jpg) and game use the same shapes. All solid yellow shapes award the same single ×3 bonus with the usual timed rate. Keep the halo and transparency confined to the artwork. Require model contact. Schooling fish have a continuous hull and use the front ring for the yellow orb.

## 20 · Health and recovery

Increase wildlife HP by 10%, or 20% total for individuals above the existing 95 kg large-size boundary. Apply the same rule to forest and river residents. Halve the ordinary bleeding rate and stop it after 12 simulation seconds if the animal survives. Preserve every colored rate and duration, including when a normal hit follows a colored one. Preserve active timers across Continue.

## 21 · Adjustable zoom

Offer [four sets of zoom choices](../README.md#adjustable-zoom) across the ten gun designs. Show the values before purchase, highlight the selected magnification during focus and remember it per item. Keep bow focus, photo lenses, non-focus arrow keys and menus independent. Restore the normal view on exit and after Continue.

The images describe the look only. Finish the [verification checklist](VERIFY.md) before expansion.

## 22 · Field map, stealth and protective groups

Use M in the forest or pack to open the same north-up map. Show the river, paths, ponds, clearings, the player, named landmarks, trail stops and 12 named outlying areas. Support pointer and keyboard navigation. Keep up to 32 personal labels per walk in world metres. Markers should return after Continue and appear in the local minimap when nearby. Keep typing isolated from field controls. Preserve N for the minimap and move mute to F4.

Resolve sight and hearing independently. Use eye height, motion, facing, ambient light, physical obstacles and the height and direction of nearby plants. Dense cover should be most effective when crouched. Let distant sounds draw attention before a full retreat. Factor in gait, distance, weather and actual material underfoot. Include riverbank cover and splashes in the reactions of fish and river residents.

Keep avoidance as the normal response to an ordinary approach. Adults may stand when pressed, startled or guarding young. Prefer a clear route for the defending adult. Turn toward the visitor during a warning, then commit to a short rush. Break off on retreat or obstruction. Animate the elephant's ears, trunk and raised forefoot. Only a landed stomp can cause immediate rescue at the landing. Keep menus, flight, camp and young animals safe.

Use the individual's existing growth and inherited build to determine mass through adulthood. Keep health changing below 100 g and above 3,000 kg. Triple forest elephant HP after the size bonus in section 20. Preserve older walks, including small river residents with a saved maximum.

## 23 · Defensive contact and luminous mushrooms

On a damaging defensive hit the player survives, limit movement to 32% of the current gait, suspend sprinting and show a five-second countdown with a small fading camera roll. Keep mouse look responsive. Honor the motion toggle. Misses, warnings, blocks and protected contacts must leave the player free to move. Keep the elephant rescue and crocodile escape sequence. Start the countdown at the end of a successful escape.

Place six [fictional fungi](../README.md#glowing-mushrooms) on the bank and across the forest with stable locations, distinct markings and a soft glow. Make a visible cluster within reach pickable with F. Give existing camp, cargo and camera interactions priority. Remove the cluster immediately, leave nearby fireflies alone and regrow the cluster after one day on the forest clock.

Show the effect and duration before collection, active timers during the walk and all six entries in the field guide. Use active play time for powers and stun, independent of slow motion. Pause timers in menus. Preserve harvested clusters and remaining time per save. Allow earlier walks to start without any pending timers.

## 24 · Collectors, transport and the cabin

Give each glowing cluster two choices. **F** eats immediately. **Shift+F** saves it in the pouch for later use with **I** then **C**. Reduce the density of wild patches. Mosslace is common. Moonbell, Sunburst and dark red Rushcap are uncommon. Duskfold and Emberveil are rare. Pink Roseheart is extra rare. Keep Rushcap distinct from healing and limit its speed bonus to unencumbered movement on foot.

Moonbell should brighten the forest without tinting it, even by day. Keep the separate night goggles green. Give every colour the same 5% chance on consumption to cause 60 seconds of hallucinations in place of its ordinary effect. Show a countdown, distort the scenery, enlarge nearby wildlife visually and introduce fleeting apparitions without adding animals to the simulation. Use 90% of the original motion for ripples, size changes and passing figures. Keep this effect independent of the walking motion toggle. Respect menu pauses and saved time.

Provide species and variant premiums for restricted game in the fictional economy. Show the whole offer, combined value of parts, tool availability and preservation fees before the first exchange. Keep existing piece IDs stable. Preserve individual trophies for display or a matching timed collector request. Show the exact specimen and payment, expire requests after two elapsed forest days and prevent repeat payments. See [Trading](trading.md#trading).

Allow four manual wheelbarrow upgrades, then a motorized safari cart and a faster, wider truck. Preserve existing cargo, supply runs, parking location and the prior top tier. The trophy cabin gains two permanent expansions with six additional positions each. Keep furniture and unsold exhibits when moving, selling or expanding.

Make apes stand their ground more readily and shorten the warning when the player is rapidly approaching. Keep cover, stealth, retreat and the existing five-second stun. Preserve the elephant response.

## 25 · Ranger cars and patrols

Use the existing forest clock for the shift change. Assign four original uniformed characters to each of eight daytime cars and six nighttime cars. Put the cars on roads and reuse the game’s engine sound with directional playback. Show a shield on all three map views only for nearby cars. Preserve the crew’s assignment, search progress and last sighting across Continue.

Keep routine travel, investigating, pursuit and returning to the car distinct. A group can park and continue on foot. Give each ranger a separate part of the search area. Leave room for uncertainty, cover and movement. Tie encounters to the same restricted species as the trading desk. Use only the original arcade pulse effect for the patrol, with individual contributions to the existing health bar and recovery at camp.

Add the optional Shortwing artwork to Longview’s shelf. Retain old inventory IDs, selection, saves and finishes.

## 26 · Ranger stop

Offer a choice at the end of a ranger encounter when the walk can afford it. The initial price is 5,000 credits and each accepted offer increases the next price by 2,000. Show the balance, the total due, the next quote and both outcomes. Require an explicit decision. A payment dismisses that group and preserves location, remaining health and cargo. Declining or being unable to pay triggers recovery at camp and loss of carried goods and credits. Keep the price and unresolved offer with the walk across Continue.

## 27 · Field shortcuts and ranger pursuit

Use **1–6** to switch held items. Select a piece of equipment in the inventory and assign it to a numbered space. Preserve blank spaces and assignments across Continue. Keep the map’s own shortcuts. Move the first six light and weather presets to **Shift+1–6**.

Each ranger wears long sleeves and gloves, has 300 HP and can withdraw independently. Show a four-person meter during a pursuit. **Tab** uses a stamina counter that works even with free hands. Preserve the crew’s health and cooldown across Continue.

Only a ranger defeat removes credits, carried items, mushroom stock and effects, and all loaded cargo. Leave the vehicle, cabin, stored trophies, field map and progression intact. Offer a free starter replacement at camp so a player can continue with an empty wallet.

## 28 · Persistent ranger crews and patrol cars

Keep one animated character per ranger as the crew boards, walks and returns. Store each member’s health, timed effect and defeated state by crew and seat. All 18 equipment items share the wildlife color bonuses, ordinary bleeding and timer rules. Keep the Tab counter and use the same HP meter. Keep rangers out of the wildlife ledger and rewards.

Leave a crew’s vehicle available to the player only after all four members are defeated. Use Z for taking, parking and resuming a ride. Keep each taken car separate from personal hauling and preserve parked and active cars across Continue. A second patrol that spots the player driving a stolen car starts a pursuit. Use the existing contact and HP rules. Return to camp only after defeat and skip the bribe dialog for that pursuit.

Use the existing forest calendar. At midnight replace missing members alongside their current teammates. Preserve the survivors, their location, their car and their active effects. If no one survived, return all four together with a vehicle on a new randomly chosen road location.

## 29 · Finding a stolen patrol car

Remember each stolen car’s original crew. When that crew returns to duty, have it follow the car along the linked forest trails and approach on foot. Keep this separate from chasing a player. Update the destination if the car moves. Only a surviving member of the original crew can recover an unattended car by reaching it. Keep the secured car visible while nearby and disable boarding.

While the player is driving, use the existing pursuit and HP rules. A victory by any pursuing crew reclaims the car involved. Leave other vehicles alone. Preserve the search, the identified car and the result across Continue.

## 30 · Ranger incidents and orb review

Separate ordinary sound investigations from confirmed wildlife incidents. When a crew discovers an injured or dead member of a restricted species, start an extended search centered on the discovery. Let each crew investigate the same incident independently. Repeated reports must preserve progress. Save the reports and the search with the walk.

Start a pursuit when the crew finds the player in the search area. A direct attack on a ranger also prompts an immediate response from any surviving teammates, including a crew leaving after payment. Preserve the existing defeat and bribe rules. Give the player cover on foot inside a full-sized bush. Grass and small shrubs do not count.

Keep the ranger’s 15% yellow size increase and the main disc’s original size. Center the yellow orb on the animated head of each ranger and every wildlife model. Ignore decorations. For wildlife, limit the radius where needed to keep the orb inside the mesh. Keep all X-ray materials in the review scenes.

Show **Headshot** for yellow. Keep the four body sectors on wildlife and label animal red **Heart shot**. Merge the upper two ranger sectors into one red area labeled **Heartshot**, with the same effect on both sides.

## 31 · Group defence and ranger teamwork

Let adult elephants, apes, buffalo and hogs respond immediately to a direct encounter at a greater distance than an ordinary approach. Allow nearby witnesses to defend their own group or scatter. Give adults independent staggered responses. Keep young animals out of charges and let threatened animals escape faster. Preserve the player's brief protection after contact. Returning to a saved trail must not trigger another encounter.

Give a visible warning before a rush, let the animal adjust its direction early and commit to the last strides. Aim for about half the previous range of successful sidestep timings. Keep a successful dodge possible on either side. Let hippos protect their calves, crocodiles respond to direct encounters and nearby fish scatter.

Speed up ranger movement on foot. Let the available crew spread out, share the next set of search stops and keep their progress when an incident repeats. Preserve ordinary patrol routes, crew identity, recovery, bribes and save compatibility.

## 32 · Return charges

After a missed charge or stomp, let the same animal pause, turn, warn and charge again while the visitor stays in range and the path remains clear. Apply this to every charging land species, hippos and crocodiles. Repeat after successive dodges. Keep the direction fixed during each final approach. Give an elephant enough room to place its foot again if the visitor stepped under it.

End the sequence on contact, a block, loss of a clear path or departure from range. Respect camp, menus, flight, young animals and existing recovery rules. Preserve the initial dodge timing and the crocodile escape sequence.

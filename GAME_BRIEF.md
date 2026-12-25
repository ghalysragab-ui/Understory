# First Walk · The Ituri forest

[Play UNDERSTORY on GitHub Pages](https://ghalysragab-ui.github.io/Understory/). GitHub [deployed](https://github.com/ghalysragab-ui/Understory/actions/runs/51716546936) Web revision [`ebea7f2`](https://github.com/ghalysragab-ui/Understory/commit/ebea7f29145d95bac7b482ead43603a1e2e61656) from [`c590649`](https://github.com/ghalysragab-ui/Understory/commit/c590649c856c974c2fbee67f0089432f2d81e844) on `codex/first-walk`. Only the Web export goes to `gh-pages`.

## Travelling groups and foraging

The 2 km × 2 km walk now has [40 species](docs/WILDLIFE.md). The [new portraits](docs/screens/fourth-wildlife.jpg) show plumed guineafowl, olive ibis, greater cane rat, Alexander’s cusimanse, black-fronted duiker, bay duiker, black-casqued hornbill, L’Hoest’s monkey, chimpanzee and leopard.

![A bongo family crossing the forest floor in Godot](docs/screens/herd.jpg)

Open **I → Enable developer mode**. Select **Bongo → Herd** on page 4 or **Chimpanzee → Troop** on page 8. Enable flight and close with **I** to watch without disturbing them. For a quieter approach on foot, hold **C**.

- [21 species can travel together](docs/parties.md). Individuals adjust their route around roots, catch up via the guide's recent trail, keep room for one another and pass on warnings. Adults pause to look around while others feed. Eight family species have smaller juveniles with distinctive features.
- [All 40 diets](docs/diets.md) use plants, wood, food patches, the river or canopy opportunities. A hungry animal can pursue a food choice through several turns. A completed mouthful depletes a shared ground patch. Animals remember what they have eaten. Cats follow tracks and approach visible prey. Other live residents can flee and escape. Cats can feed from caches.
- The original 30 site rates are unchanged. There are ten new pairs of sound cues. Chimpanzee calls use a recorded pant-hoot. The other nine additions use sound substitutes. [Local occurrence](docs/speeds.md#which-animals-occur-here) is provisional for four new mammals. The game represents small travelling groups and estimates food supply and recovery times.

### Checks for this update

Godot 4.7.2 passed the species, diet, party, herd, range, speed, crossing, pursuit, retreat, inventory, developer, panel, voice and sound checks. A fixed clearing test checked one group waiting for a young bongo, a lookout change, an alarm relay and a feeding bout at a rosette. A separate real-forest test ran 66 animals across all 21 social species and recorded six kinds of food. The first test missed an opportunity to place a hornbill pair. Trying other visible limbs and leaving room to spread wings resolved the failure.

Seed 61283 gave 24 visible residents near the landing and 20 by the remote pond. The test travelled to each corner and returned to the original positions. A forest buffalo detected one of three crouched steps, two of three walking steps and three of three sprinting steps. The controller completed the 212 m loop and 730 m outer loop in both directions during development. The [verification guide](docs/VERIFY.md) lists commands. Native family scenes and portraits are staged Godot renders.

## The 2 km × 2 km basin

Turn around at the landing, walk south to the end of the deck and take the west fork towards the palms. A 139 m trail curves around a lily pond. For a longer walk, head through the flooded grove towards the mineral clearing, then follow a new branch out to the western ponds. The inventory map shows the entire network. The top-right map follows you at a local scale.

![Lily pond, open glades, fruiting understory, fig forest and palms in Godot](docs/screens/regions.jpg)

The game adds nine ponds and nine glades. Moving between riverbank forest, palms, fig groves, copper-tipped crowns, mbau, grass and ridge woodland changes the mix of trees, shrubs, ferns and grasses. The paths and terrain stay fixed. Each fresh game chooses new wildlife sites and rolls their occupancy. **R** returns you to the landing in the same game.

- The [previous ten mammals](docs/screens/third-wildlife.jpg) remain in the forest. See the [species guide](docs/WILDLIFE.md), [escape speeds and evidence](docs/speeds.md) and [food preferences](docs/diets.md). Speeds are estimates. Eight new species await confirmation in this part of the DRC. The twenty new audio cues are edits of CC0 stand-ins.
- **Shift** sprints at 6.30 m/s. **C** crouches at 0.75 m/s. Walking is 1.65 m/s. Short bursts let 26 species outpace a sprint at standard size on clear ground. Weather and surface affect the reach of footsteps. Look down to see your [field clothes, boots and working watch](docs/screens/hunter.jpg).
- Visible range varies from 29 to 58 m. A nearby party can keep moving as its leading members pass out of view. Beyond a 13 m margin, the entire group unloads. Ground positions, hunger and recent meals are remembered for the same day.
- Outer terrain, collisions, branches, understory and loose leaves load in 24 m squares. A separate unload boundary reduces repeated work while turning. The first 12 m around the landing are clear of wildlife on arrival.

Chromium 156 at 960 × 540 on Mesa llvmpipe loaded the WebGL 2 export. The test enabled sound by clicking, placed [four chimpanzees by the river](docs/screens/troop.png), changed the month, temperature and time, flew, landed, cleared the placed group, walked, crouched and sprinted. Mute reduced the measured output to zero and unmute restored it. The exported site and separately served single-file version reported zero console errors. The source ZIP matched the current game scripts, shaders, audio and scenes, and a fresh import and launch succeeded. Mac performance and subjective sound balance still need review.

GitHub confirmed the deployment of the exact Pages revision above. A fresh fetch matched the tested HTML, PCK, JavaScript, WebAssembly and credits byte for byte. The public address returned HTTP 403 from this cloud environment. The independent browser check used the local HTTP copy.

### Rendering cost with 40 species

Godot 4.7.2 native Compatibility on Mesa llvmpipe at 960 × 540, seed 61283. After one warm-up, the renderer sampled 16 camera positions on each of three laps. The software driver could not change VSync. Both quality settings missed the target on this machine. This test does not measure a Mac GPU.

| Quality | Median FPS | 95th percentile frame | Median draws | Godot static / render memory, all three laps |
| --- | ---: | ---: | ---: | ---: |
| High | 2.00 | 743.98 ms | 740.0 | 373.83 / 42.48 MiB |
| Low | 2.13 | 642.17 ms | 624.5 | 373.77 / 44.25 MiB |

## Earlier basin verification

The new network adds 12,998.69 m in plan. **52,339** samples along the trail centrelines found a maximum grade of 40.6°. A controller test covered 1,471.56 m on the pond loop, the entrance to every outer branch and both distant fords. The first eastern exit stalled at a ravine wall. Moving the junction north to higher ground resolved the stall. The tests sample the long branches and leave some ground for a full human walkthrough.

The range test used population seed 61283. It counted 15 visible residents at the start, reached all four corners and found 17 residents near the northeastern pond. Distant rigs were released. Positions of ground animals were preserved on return. A Peters’ duiker heard one of three test steps at a crouch, two while walking and all three while sprinting. A separate test exercised all thirty developer placements and their cleanup.

Chromium 156 rendered the local Web export at 960 × 540 using WebGL 2 and Mesa llvmpipe. The smoke test opened the inventory, changed month, time and temperature, [placed a forest elephant](docs/screens/elephant.jpg), flew, landed, disabled developer mode, walked, crouched and sprinted. The sound meter showed silence before interaction and while muted, with sound again after unmuting. The Web export and the separately served single-file launch logged zero console errors. The packaged source passed a fresh import and 120-frame launch. Mac hardware and Safari remain untested. GitHub reported a successful Pages deployment and the published branch contains the tested data file. The cloud network returned HTTP 403 on a direct request to the public URL, so the browser checks used the identical local export.

All 25 Godot checks passed, including the three older trails in both directions. The 100-year simulated gauge averaged 149.64 wet days and 1,679.92 mm per year. The [verification guide](docs/VERIFY.md) includes the commands to rerun the checks.

### Performance on the cloud computer

These measurements use Godot 4.7.2, native Compatibility, Mesa llvmpipe software rendering at 960 × 540 and population seed 61283. Each quality setting has one warm-up lap and three measured laps at 16 camera positions each. The headless route check shared the CPU for part of the High test. The driver could not change VSync. Neither run met the frame-rate target. The new release still needs a hardware test on Mac, particularly when crossing terrain boundaries.

| Quality | Median FPS | 95th percentile frame | Median draws | Godot static / render memory on measured laps |
|---|---:|---:|---:|---:|
| High | 1.79 | 917.68 ms | 613.5 | 360.01–360.02 / 40.97 MiB |
| Low | 2.48 | 645.00 ms | 557.5 | 359.95 / 42.74 MiB |

## Try developer mode

Open **I → Enable developer mode**. Pick an animal on any of eight pages, click **Spawn** and press **I** to see it. The camera faces the new arrival. Placement searches for a gap between plants and solid obstacles. If the view is too crowded, move a few steps and try again. The panel pauses animals you placed while the rest of the forest keeps running.

- Press **F** to fly or land. Aim with the mouse and use WASD, Space to rise, C to descend and Shift to fly faster. The player makes no footsteps or scent trail in flight. Landing searches for stable ground with standing room and falls back to the starting platform if there is no room nearby.
- Choose a month within the current year for the Ituri forecast. December to February is drier, March to May has the first rains, June and July have a lull, and August to November brings the second rains. A wet month can still have dry hours. Set time in 15-minute increments and press **Resume** to restart the 30-minute day.
- Set temperature between 14 and 38 °C in half-degree increments. Cold air increases mist and slows drying. **Use auto** restores the game's shaded air estimate based on the month, sunlight, cloud and rain. These temperatures are illustrative.
- **Clear** removes the animals you placed, up to 24 at once. **Disable** also lands you and restores automatic temperature. Your chosen month, hour and clock setting remain. Restarting resets the walk.

![Developer tools in the inventory, captured in Godot](docs/screens/developer.png)

[See a red river hog placed from the landing](docs/screens/spawned-hog.png) · [Fly over the ford](docs/screens/flight.png)

## Crossing the forest floor

Walk across the tapered end of a root. The standing limit for an automatic step is 35 cm, falling to 22 cm when crouched. The camera eases through the rise. Jump with Space at a higher edge, or follow the root towards its tip. Root and stone collisions follow the rendered facets. Trunks and high rock faces still block movement.

Ground animals check the crest, overhead space and landing area. In a controlled escape a red river hog cleared a 24 cm obstacle. Jackson’s mouse took a detour there and jumped a 3.8 cm twig. Jointed limbs fold in flight and flex on impact. Colour, ear, crest, tail and gait differences vary by species and individual.

[Compare three pairs in the forest](docs/screens/individuals.jpg) · [Movement and developer checks](docs/screens/developer-checks.txt)

The automated walker crossed all 64 stone approaches and 51 of 52 sampled low-root approaches. It could back out of the remaining narrow gap. These samples cover part of the map. Small details can still intersect limbs, and foliage can hide a newly placed animal. The next step is a Mac playthrough to review off-trail movement, animal poses and the developer panel. Hardware performance and subjective sound balance remain unverified.

## Animals beyond their starting areas

[See the new models](docs/screens/second-wildlife.jpg) or [compare all forty residents](docs/WILDLIFE.md). The original ten site rates are unchanged. The second group ranges from 44% for the striped grass mouse to 26% for the okapi. These are game settings for daily occupancy of a suitable starting site. Each animal can leave that area.

Watch a hornbill choose a way out when approached. On each flight the bird samples positions along real, tapered limbs near its current location. It avoids the previous tree, checks the flight path and can continue into another stand. Perched bodies share the wind movement of the wood beneath them. A ground animal can change direction to reach cover, remain at a refuge or work back towards familiar ground as danger fades.

[Food preferences](docs/diets.md) use vegetation height, plant form, tree species, litter, moisture and water depth. Hunger, previous meals and remembered danger influence the next move. Food abundance and aquatic prey are estimates. The simulation does not track individual fish, insects or every fruit in a tree. Eating motions and the accompanying bite sounds depend on a suitable feeding location.

## Inventory

Press **I** to open or close the pack. It holds the existing trail map and eleven empty slots. Drag it, click a source and destination or use arrows and Enter twice. Right-click cancels a move. N and the map button control the minimap. Esc closes with the pointer free. The forest clock continues, and item positions last for the current walk.

![Trail map selected in the inventory, captured in Godot](docs/screens/inventory.png)

## Earlier inventory and animal checks

Godot 4.7.2 passed the animal, diet, retreat, sound and inventory checks. Seven successive disturbances at each of nine starting positions produced 63 checked flights. Every bird landed on a branch, with no immediate return to the previous tree. All nine travelled beyond the initial search radius and settled after the disturbance. The controlled test also verified that a heron stopped fishing on dry ground. The [test and browser notes](docs/screens/inventory-checks.txt) distinguish staged checks from natural encounters.

The short and ridge routes passed in both directions during development. The outermost branch and fords passed both ways with the terrain and player controller. The clock, body, brush, litter, ambience, wind and climate tests passed. The exported source archive started in a clean directory. A Mac playthrough, target-device performance and subjective review of the calls remain open. The portraits show the actual Godot rigs in staged close-ups. Small pieces of vegetation may intersect a body, and a blocked animal may wait in place.

## Hearing the forest

After clicking, approach a feeding animal slowly. Listen for the change when it detects you. Each of the forty species has a quiet activity sound and a separate alarm or escape sound. Guineafowl and hogs can give an overlapping reply from a companion. A maximum of four animal sounds play together. Distance, solid cover and the caller’s movement affect the mix. Hiding and scanning generate no feeding sounds.

Animals remember the direction of a disturbance. They can change course if intercepted, use vegetation suited to their size and wait in cover before checking for danger. A new disturbance can send them back into hiding. They use short local routes and can stay in place when blocked. The original ten site rates are unchanged.

The [bird](docs/bird-audio.md) and [mammal](docs/mammal-audio.md) recording credits cover 82 short WAV files. The hadada ibis, great blue turaco and chimpanzee are confirmed species matches. Other sounds use substitutes and foley. The meanings of the calls are interpretations for the game.

In the previous release, the [browser audio checks](docs/screens/calls-browser.txt) found a 268 ms pause between river buffers in the previous build under load. In the revised Web export and single HTML, Web Audio kept one continuous river source through two loop boundaries and a deliberate audio suspend and resume. Both builds passed capture, movement, mute and unmute in Chromium 156 on Linux over local HTTP with zero console errors. Ambient fades maintain power through the transition between river and canopy. Footstep levels are unchanged.

The Godot 4.7.2 import, headless launch, behavioural checks, sound tests, movement, vegetation, weather and route checks passed during this revision. The sound checks include muted startup, source positions, distance, obstruction, overlapping answers and cleanup. The source archive imported and started from a clean unpack. The [verification guide](docs/VERIFY.md) includes a short staged recording of the two groups. Browser tests used software rendering. Mac playback, sound balance on the target speakers and direct opening from disk need review.

## Looking through the river

The riverbed stays faintly visible at standing depth when looking down. The surface still reflects the sky at low viewing angles. Below, the earlier build is on the left and this revision is on the right. Each pair uses the same player camera. The top row shows the bend at midday in 1.08 m of water. The lower row looks along the river at dusk.

![Godot captures of the river before and after the change](docs/screens/clearer-water.jpg)

## First wildlife group · earlier release

[See the original species and their rates](docs/WILDLIFE.md). The first group uses 120 candidate sites. Shrews can be frequent yet flee very quickly. Each species has a distinct response to footsteps, a normal pace, an escape speed and a recovery period. The existing weather and calendar influence activity. The controls are unchanged.

![Wildlife in the browser build](docs/screens/wildlife-landing.jpg)

The original Godot 4.7.2 animal checks passed for all ten IDs, distinct rates, articulated movement, shared meshes, startle responses, recovery, perches and calendar streaming. [Native close-ups](docs/screens/wildlife.jpg) use controlled poses with a separate inspection camera. The single HTML loaded in [Chromium over HTTP](docs/screens/wildlife-browser.txt) with click, movement, active audio, release and recapture and zero console errors. The source ZIP also imported and ran headlessly after extraction. The short and ridge loops passed in both directions with wildlife enabled, including recovery, footfall and clock checks.

The source catalogue has no rarity values. The rates are gameplay choices. Several body dimensions are provisional and contact with irregular ground or leaves can clip. No discovery difficulty test was performed. Mac performance and direct opening from disk remain unverified.

## Play

Open `game/project.godot` with Godot 4.7.2 stable and press F5. On the command line use `godot --headless --path game --import` once, then `godot --path game`. If configured in this cloud, source `/workspace/.understory-godot/env.sh` first.

| Controls | Effect |
|---|---|
| Click, mouse, Esc | Enable sound and mouse look, turn, release the pointer. Click again to resume. |
| WASD, Shift, C, Space | Walk, sprint, crouch, jump. R returns to the landing. |
| I | Open or close the inventory. Drag the map or use arrows and Enter. |
| Enable developer mode or F2 in the inventory | Open tools for flight, time, temperature, month and animals. Use Tab, arrows and Enter or the mouse. |
| F in developer mode | Toggle flight. Aim and use WASD, Space to rise, C to descend and Shift to accelerate. |
| N, B, M | Toggle the map, the small footstep dip and mute respectively. |
| 1, 2, 3, 4 | Blend to dawn, midday, dusk or night over three seconds, then hold. T pauses or resumes the day cycle. |
| Y | Go to the first day of the next month at the same hour and restore seasonal weather. |
| V, J, G | Toggle automatic weather, start a passing shower or cycle wind strength. |
| 5, 6, 7, 8, 9, 0 | Review clear sky, overcast, light rain, heavy rain, storm or clearing mist. L enables optional flashes. |
| Q, H | Switch between High and Low quality, toggle statistics. |

The [daylight cycle](docs/screens/daylight.jpg) runs from 18:15 on 1 January, Year 1. A full day takes 30 minutes. The calendar handles month boundaries and leap years. The north-up map shows your heading, trails, river, weather, date and local time. Restarting the game resets the walk.

## Where to walk

The 120 × 120 m core, ridge loop and 400 m forest all sit inside the larger landscape. The map extends 1 km from the centre in each direction. Slopes, trees and rocks affect which routes can be walked.

Start on the [timber landing](docs/screens/arrival.jpg). Walk under the arch and follow copper leaves into Mbau Hall.

- **River loop** · Keep right for a 212 m walk through mixed forest and the windthrow gap. Look for the lantern on the return across the ford.
- **Flooded grove and ridge** · Turn left by the pink ginger. Walk past two root islands, the cascade, the upstream ford, the ridge and finally umbrella trees before the southern ford. The extension is 677 m in plan. The full walk from the landing takes about 7 minutes 22 seconds at normal pace.
- **Mineral clearing circuit** · Follow the western branch at the flooded grove. The new 1.45 km trail joins the grove at two points. From the northern fork it runs through a muddy mineral clearing, over a granite summit, through a dense broadleaf tunnel, down a vine-hung ravine and into a raffia swamp. Look for two more river crossings along the way.

![Clearing, outcrop, broadleaf tunnel, ravine, raffia swamp and a step in Mbau Hall](docs/screens/forest.jpg)

The [field notes](docs/FIELD_NOTES.md) describe the Congo Basin influences and regional climate data. The trees, plants, body, map and shaders are original. The [river and pools](docs/screens/river.jpg) have broken reflections, visible shallows and footfall rings. Painted strokes follow the current. Intermittent gusts carry white strokes along the direction of the moving foliage. The [active design](docs/FIRST_WALK.md) still governs the art direction.

## Physical contact and sound

Look down to see the articulated walker in field gear. The visible sole landing on the floor determines which surface sounds, where ripples start and which fallen leaves move. Up to four blades under the foot can tip and slide a short way, settling on the local terrain. Damp leaves move less. The planted foot stays in place during a stride. The camera dips up to 11 mm at a walk, 5 mm crouched or 16 mm moving briskly. B switches off camera motion independently.

Hands, torso and legs press nearby foliage aside. Flexible growth springs back around a fixed base. Moving through a plant can trigger a rustle at most once every 1.6 seconds. The canopy, river, waterfall and pools fade with location. Footsteps respond to boards, soil, sand, dry litter, wet litter and water. Three [CC0 recordings](game/CREDITS.md) supply wind, stream and leaf sounds.

## Baseline verification before wildlife

The [checks](docs/VERIFY.md) cover brief integrity, Godot import, 120-frame headless launch, 1,440 lighting samples, the calendar, wind, wetness and seasonal behaviour. Strict single-thread Web export passed. The source ZIP imported and launched from a clean unpack.

| Check | Result |
|---|---|
| Short loop | Forward 212.24 m in 128.58 s and reverse 212.25 m in 128.57 s of simulation. All 30 and 31 water contacts produced rings. The 37.12 m split-root detour covered all six surfaces. |
| Flooded grove and ridge | Forward 729.80 m in 442.15 s and reverse 729.94 m in 442.28 s. All 55 and 57 water contacts produced rings. Both walks returned to the landing. |
| Outermost trail | The 1,434.01 m plan measured 1,448.00 m and 1,447.88 m with controller physics, streaming ground and collision at brisk pace. The walker reached both fords and a high point of 16.39 m in both directions. |
| Controller and body | 16.500 m in ten seconds on level ground. Foot placement, visible feet and hands, six gaits, stopping, jump, head clearance, focus loss, return, camera motion and B passed. |
| Foliage | Checked 19,759 loose leaves, contact under the sole, lift, shape retention and settlement. Of 260, 789 and 1,902 sampled land strides, 118, 284 and 642 moved leaves respectively. Nine plant forms passed bend and recovery checks. |
| Audio | In comparable four-second stationary captures of the stereo master at the landing, RMS fell from −28.8 to −39.8 dBFS. Voice routing, brush cooldown and step length passed. A fixed 30 FPS, 18.7 s Godot recording captured 22 distinct loose leaves and five rooted plants responding to the walk. |
| [Browser evidence](docs/screens/browser.txt) | Chromium 156, WebGL 2, 960 × 540, ANGLE Mesa llvmpipe. Multi-file export and single HTML both loaded over local HTTP. Click capture, looking down, walking, Esc, recapture and audio passed with zero console errors on both. The multi-file run also checked map visibility, month advance, controls and mute. |

Godot viewport captures use 1280 × 720, world seed 61283 and a 67° vertical field of view. The [river](docs/screens/poses.txt), [ridge](docs/screens/outer-poses.txt) and [outer trail](docs/screens/frontier-poses.txt) capture logs include lighting and exact camera transforms. The short recording was made during development before minor minimap and weather adjustments. The [browser image](docs/screens/arrival.jpg) shows the packaged build.

## Performance before wildlife and remaining review

The benchmark uses Mesa llvmpipe software rendering at 960 × 540 with one warm-up lap and three measured laps of 48 camera samples each along the original trail at dusk. Run `godot --path game --disable-vsync --resolution 960x540 --script ../tests/performance.gd -- --samples=48`, adding `--low` for Low.

| Quality | Median FPS | p95 frame | Median draws | Static / render memory at measured lap boundaries |
|---|---:|---:|---:|---:|
| High | 3.54 | 498.41 ms | 274 | 260.33–260.69 / 31.09 MiB |
| Low | 3.13 | 496.63 ms | 255 | 260.33–260.69 / 32.86 MiB |

The software renderer missed both frame-rate targets. Low reduced draw calls but ran slightly slower in this test. The driver could not change VSync. Hardware performance on Mac, a continuous human playthrough and subjective sound balance still need review. Foliage uses contact samples and the body uses simplified collision, so small grazes may be missed and feet can clip irregular surfaces. The regional habitats and weather are approximations.

## Build and review

Run `python3 tools/check_web.py --strict --export` with matching standard Web templates, then `python3 tools/package_walk.py`.

- `build/UNDERSTORY-First-Walk.html` is a single file for a current browser with WebGL 2 and gzip decompression. This cloud browser blocked direct file navigation. The single-file test served just that HTML and recorded one HTTP request.
- `build/UNDERSTORY-Web.zip` contains the Web export for HTTP hosting. Keep the extracted contents together.
- `build/UNDERSTORY-Source.zip` has the Godot project at its root.

Generated builds and video stay outside Git. Review the steps, jumps, appearance and developer controls on the target device. Publish each completed game update using the [Pages release steps](docs/VERIFY.md#publish-a-completed-game-update).

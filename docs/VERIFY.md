# First Walk • evidence for handoff

Run from the repository root. Report failed, blocked and unrun checks separately. Never count a generated illustration or a successful import as a playtest.

## Before building

```sh
python3 tools/check_brief.py
python3 tools/check_wildlife.py
python3 tools/check_web.py
godot --headless --script tests/test_clock.gd
```

The first check validates the active brief, links, four times, reference integrity and folder boundaries. The second checks catalogue IDs and permissions. The third reports the editor, standard templates and project status. Use strict mode to require the game and matching templates. The clock test needs no project.

Use Godot 4.7.2 stable to reproduce this build. Use GDScript, gl_compatibility and the committed single-threaded Web preset. For the official Godot 4.8 stable standard editor, if templates are missing and the environment allows downloads, run this once in the cloud environment setup. Prefer an existing package via `--archive /path/to/file.tpz` if available.

```sh
python3 tools/install_web_templates.py --download
python3 tools/check_web.py
```

This downloads the [official template package](https://github.com/godotengine/godot-builds/releases/tag/4.8-stable) (1.35 GB temporary space plus extraction overhead), checks its full SHA-512 against the release manifest and installs only the two single-thread Web templates into the editor data directory. It skips existing files. Cache them in the published environment when possible. Do not commit the templates. With any other editor version use its matching official templates. If setup is restricted, give the precise missing dependency and continue with source tests.

See [Godot export templates](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html) and [web requirements](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html).

## Once the main scene exists

```sh
godot --headless --path game --import
godot --headless --path game --quit-after 120
godot --headless --path game --fixed-fps 60 --script ../tests/test_start.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_start.gd -- --keyboard
godot --headless --path game --fixed-fps 60 --script ../tests/test_walk.gd
for check in steps offtrail crossings animals appearance navigation life hunting speeds range trails expeditions roaming diet retreat parties herds voices inventory developer dev_panel environment_edits frontier body brush litter sound breeze climate
do
  godot --headless --path game --fixed-fps 60 --script "../tests/test_${check}.gd" || exit 1
done
python3 tools/check_web.py --strict --export
python3 tools/package_walk.py
python3 -m http.server 4182 --bind 127.0.0.1 --directory build/web
```

Read the logs for script, shader and resource errors. Open the served index.html from a browser on the same host or use the environment's supported preview. A remote loopback address will not open on a different Mac. Keep all export companions together. A source ZIP should have project.godot at its root, include all runtime files and exclude .godot caches, reference art and credentials.

## Ranger incidents and large bushes

Run `patrol_incident`, `large_bush`, `ranger_encounter` and `park_watch` in the patrol loop below. Repeat with the exported pack. The main-scene incident test covers sound alone, unrestricted wildlife, an injured forest elephant, a later discovery, a river resident, independent crew reports, Continue, payment and a new incident. Check that duplicate reports leave the same search in progress and that older walks load without a reports field.

The foliage test checks full-sized bushes, small plants, grass and streamed patch boundaries. The encounter test checks immediate crew responses, a first member withdrawing, a paid departure, the moving pearl strand, the 15% larger ranger yellow orb and the unchanged disc radius. Run the graphics checks under [Hidden wildlife colors](#hidden-wildlife-colors) before replacing the review images.

## Stolen car recovery

Run `patrol_routes`, `patrol_tracking` and `patrol_recovery` on both the source and the exported game pack. The route test checks all 64 pairs of patrol areas. The tracking test moves the destination during a distant trip, saves the route and checks dismounting, approach, shift changes, further searches and older saves. The main-scene test uses isolated saves and keyboard input. It checks a driver's defeat by the owner and by another patrol, an unrelated crew beside a parked car, the owner's approach on foot, the two notices, and Continue during a chase, a search and after recovery.

## Ranger health, respawn and vehicle transfer

Run the patrol checks below on the source and the exported pack. The ranger encounter check exercises 18 equipment items, both sides of the upper red sector and the two distinct lower sectors, the yellow head center, pink, blue, an ordinary event and a passive HUD refresh. Use `-- --capture` on a graphics run to review `status.png`, `headshot.png` and `heartshot.png` in `build/shots/patrol/`. The health check covers non-stacking timers, healing and save validation. The day check covers each number of missing members, rig identity, delayed defeat and separate car ownership. The ride check drives and parks a vehicle using the main scene, reloads a save, advances the day and exercises a second patrol’s pursuit with enough credits for an ordinary bribe. Check that sight alone leaves HP unchanged, that contacts reduce the bar and that only defeat returns the player to camp.

## Ranger counter, losses and hotbar

Use the loop below to run the main-scene tests. Add `-- --capture` to a native graphics run of `test_park_counter.gd` and `test_hotbar.gd` for screenshots. Use an isolated walk. Verify four independent 300 HP bars, the stamina cost and cooldown, the end of pursuit and Continue after partial recovery. Check that an ordinary contact or an accepted bribe preserves cargo. Check decline and insufficient funds separately. The empty vehicle, stored trophy, cabin and XP must survive a reload. Reclaim the starter at zero credits. Check keyboard and mouse bindings, repeated keys, cleared and empty slots, older saves, and **Shift+1–6** presets.

## Ranger stop and payment

Run `bribes` and `bribe_panel` along with the ranger checks below. The first test stages a loaded cart, an offer, Continue and two successive payments using isolated in-memory saves. The panel test checks pointer release, keyboard focus, exact funds and an inactive choice. Add `-- --capture` on a graphics display to compare the first and second offers in `build/shots/bribes/`. Verify that reloading an unpaid decision restores the prompt, and reloading a paid decision keeps the departing group and the updated balance. Earlier saves start at 5,000 credits.

## Ranger patrols

Run the following checks from the repository root after importing the game.

```sh
for check in patrol_incident large_bush patrol_routes patrol_tracking patrol_recovery ranger_health ranger_encounter patrol_day patrol_ride hotbar park_counter bribes bribe_panel ranger_art ranger_patrols park_watch patrol_map shortwing health stealth note_saves world_map expedition
do
  godot --headless --path game --fixed-fps 60 --script "../tests/test_$check.gd" || exit 1
done
godot --headless --path game --fixed-fps 60 --script ../tests/test_ranger_patrols.gd -- --forest
```

The forest option checks water along all eight routes and exercises the western road with collision tiles around the Mbau fork. The small obstacle course checks parking, walking around a pool and a wall, searching in separate sectors, resuming and returning to the vehicle. The main-scene test uses in-memory saves. Verify backward compatibility, shift changes, markers and audio, routine visits, cargo, co-operative search, health and recovery, ongoing searches after Continue and corrupted state.

With a graphics display, use the following captures.

```sh
for check in ranger_art park_watch patrol_map shortwing
do
  godot --path game --resolution 1280x720 --fixed-fps 60 --script "../tests/test_$check.gd" -- --capture || exit 1
done
```

Review the staged views in `build/shots/ranger-art`, `rangers`, `patrol-map` and `shortwing`. Compare lighting on the parked vehicle, occupants, uniform details and the four separate silhouettes on foot. Keep camp and patrol markers distinct in both map views. Confirm that changing the Shortwing style retains the chosen finish after Continue. Stage no developer encounters in the shipped game.

## Collector requests, cabin, vehicles and the mushroom pouch

Run after the project import. For multiple walk tests use a separate Godot process per script.

```sh
for check in trading gallery market specimens trophies pantry glade_lights mushrooms cap_art defence stealth health vehicle_routes
do
  godot --headless --path game --fixed-fps 60 --script "../tests/test_${check}.gd" || exit 1
done
for check in safari hauling cart_sprint starter_barrow deliveries
do
  godot --headless --path game --fixed-fps 30 --script "../tests/test_${check}.gd" || exit 1
done
```

Run `trading`, `pantry`, `safari` and `gallery` again with a graphical display, leaving out `--headless` and adding `--resolution 1280x720 -- --capture` after the script name. Check the following in the running game.

* Test **Shift+F** on Moonbell. Check the missing patch, unopened effect and pouch count. Use **I** then **C**, choose a mushroom and press **Enter**. Confirm the original **F** shortcut still works at another cluster. Try consuming Rushcap while walking, stunned and carrying a load. Check a full stack, saves from the six-mushroom release and Continue.
* Check the desk's offer for the same individual whole, as a set and as a matching preserved trophy. Try a nonmatching trophy, a second sale, expiration while viewing the quote and Continue with a completed request. Verify that a sold trophy leaves its shelf after Godot processes the pending removal and other displays keep their occupants.
* Check the actual cabin at all three tiers with furniture and exhibits. Confirm two upgrade payments, 6, 12 and 18 numbered shelves, an insufficient balance and no further charge at maximum.
* Buy all upgrades through Tools and test each vehicle with **Z**, **W/S**, **A/D** and **Shift**. Test reverse, parking, steering, loaded Continue, a gap 1.51 m wide and the three marked supply routes with a crate. Verify the truck is faster than the cart.
* Approach an adult ape slowly, then at a sprint. Verify stronger contact, a warning shortened by rapid approach, a surviving hit with a five-second stun, and retreat when given space. Also check stealth and blocked approaches.

## Defensive contact and luminous mushrooms

Run the following from the repository root after import.

```sh
for name in buffalo_contact stun cap_art mushrooms duds mirage controls glade_lights elephant_contact river_pull cart_sprint kit health
do
  godot --headless --fixed-fps 60 --path game --script "../tests/test_${name}.gd" || exit 1
done
```

For rendered evidence, repeat `test_stun.gd`, `test_mushrooms.gd` and `test_cap_art.gd` without `--headless` and append `-- --capture`. Review the pictures in `build/shots/caps/`. Check the full guide, the nearby prompt, the colored patterns at dusk and night, the timed effects and the countdown during recovery.

Run `test_mirage.gd` with a display and `-- --capture` to compare the same forest with and without Moonbell at noon and at night. The [filter](screens/drift-light.jpg) should lift the exposure without a green cast. Check the three staged apparitions in `build/shots/mirage/`. Press **B** during a dud. The ripples and moving apparitions should continue at 90% of their original motion. Open the pack and resume. Check the timer resumes where it left off and the view settles after 60 seconds of active play. `test_duds.gd` checks both eating paths, the 5% chance for each colour and save compatibility. For testing the ordinary powers manually, try another cluster if you get a dud.

- In a fresh slot, walk straight off the landing and look slightly left. Pick Moonbell with **F**. Confirm the cluster and glow vanish and night vision activates without any purchases. Walk further to try Emberveil. End the effect with **K**. Check the other powers in **/** → **Mushrooms**.
- Pick Duskfold. With the pointer captured, confirm **Shift** in focus gives six real seconds at level one and time runs at 20% speed. Exhaustion and releasing Shift must restore normal speed. Expiry mid-breath should keep the fraction of breath left.
- Save, leave and Continue. Check the remaining timers, missing patches, original equipment settings and independent regrowth after a forest day. Check an older save with no mushroom data.
- Run `test_buffalo_contact.gd` on the source and the Web pack. On the trail, confirm a single 54 HP hit and a stagger in the open, while sprinting toward the animal and with an obstacle behind the player. A low barrier between the two should prevent contact. During post-hit protection, contact should leave HP unchanged.
- Check that only damaging contact starts the five-second stun. Try a warning, a blocked rush, a surviving hit during Sunburst, an elephant stomp and a successful crocodile escape. Check that **B** removes camera roll and that menus pause the countdown.

## Field map and wildlife responses

~~~sh
for check in growth_health wildlife_health defence herd_defence repeat_charge charge_timing river_defence elephant_pose elephant_contact stealth concealment awareness retreat range river_life shoals world_map note_saves controls minimap inventory
do
  godot --headless --fixed-fps 60 --path game --script "../tests/test_$check.gd" || exit 1
done
~~~

With a display, run world_map and elephant_contact again with --resolution 1280x720 --fixed-fps 30 and append -- --capture. Review the forest, saved points, elephant warning and return to camp in build/shots/stands. A dark frame at initial rescue fades as the player recovers.

1. Open the map with M in the forest, then from the pack. Check 1 and 2, drag, scroll, keyboard pan, click to name, H to mark here, Tab, rename, cancel and confirm removal. Verify M, I and movement keys type normally in a label. Check that each save retains only its own points. Check F4 and N separately.
2. Compare the same observer behind tall grass, upright above it and exposed with the grass behind them. Repeat footfalls on sand, soil, water, boards and wet and dry litter. Test one faint step, repeated steps, a low sprint and an ordinary sprint.
3. Verify a quiet observer and retreating visitor are safe. Crowd an adult without causing injury and check for a single warning. Repeat with a direct encounter and watch nearby adults respond independently as the young flee. The elephant should raise its foot before contact. Check a sidestep, a blocked route, a clear route and rescue with protective clothing.
4. Test five ages and two inherited builds for all 128 species, plus adult weight stability. At 3,000 kg the ordinary curve gives 270 HP after the size bonus and the elephant receives 810.

The herd test exercises the encounter input, a witnessed loss, a later loss, a restored trail, an interrupted warning and a guard during overlapping responses. The river test covers the two phases of the rush, calf protection, cover and nearby fish. Run the ranger patrol checks above with full and partial crews.

The repeat charge test checks all 15 land defenders in both ordinary and provoked encounters. Verify three consecutive dodges followed by one contact, fresh warnings, physical turns, sprinting clear and an exit followed by immediate reentry. The elephant contact test stages a miss on a real forest trail and checks the return, protection, rescue and save. The river defence test checks successive hippo charges and a crocodile turning back and then disengaging.

The charge timing test varies the start of a sidestep in 50 ms steps after the warning, at 60 Hz on level ground. It checks walking and sprinting in both directions against five species. Commit `b1e4fd7` allowed 436 of 540 starts to escape. Keep the combined count within 40–60% of that baseline, with early sprint success on either side and contact for stationary controls. These are scripted timing samples. A player's success rate depends on distance, terrain and reactions.

## Field atlas, progression and cart tiers

```sh
for check in gear_progression gear_input gear_menu gear_art focus_art atlas atlas_walk atlas_sites trail_display gear_finishes finish_selection market starter_barrow wheelbarrow hauling
do
  godot --headless --path game --fixed-fps 30 --script "../tests/test_${check}.gd" || exit 1
done
```

The gear tests check all 12 unlock thresholds, independent upgrades, 24-slot migration, all 18 sets of controls, shop locks, both pack pages and level 65 after Continue. Use a display and add `-- --capture` for gear_menu, gear_finishes, atlas_walk, trail_display and finish_selection. The atlas test checks every stop with a simulated observer and the real terrain heights. The atlas_sites test streams all 26 destinations, stages each arrival and checks the final save, weather, physical footing, rewards and medals. The main-scene walk test stages the three Copper loop positions and checks ground contact, map pins, input, rewards and Continue. In the browser use **I → A**, **Tab**, then return to Trails and start a walk. Check that closing the pack restores movement. Verify that a loaded legacy cart can unload but cannot add excess cargo and that no purchase removes the weight limit.

## Adjustable zoom

```sh
for check in gear_zoom gear_input focus_art lens camera controls gear_menu
do
  godot --headless --path game --fixed-fps 60 --script "../tests/test_${check}.gd" || exit 1
done
```

The zoom test measures the projected width of the same scene interval at each of 24 settings across ten designs. Check both ends of the scroll range, rapid steps, independent zoom memory, invalid saves, Continue, the inventory and field camera. Review the [captured zoom choices](screens/zoom-choices.jpg) for a clear circular view. Bow art and focus should be unchanged.

## Fieldwork and supply routes

```sh
for check in controls minimap fieldwork fieldwork_slots camera photo_safari photo_folio starter_barrow deliveries expedition lodge
do
  godot --headless --path game --fixed-fps 30 --script "../tests/test_${check}.gd" || exit 1
done
```

The slots test fills three albums with detailed images, saves both generations and truncates one in memory to verify recovery. The photo safari stages a gorilla and hornbill, streams the Reed Pool pod, sets the weather and time and visits all six sites. It checks both zoom rewards and loads a full gallery. The delivery test pushes all three loaded carts at normal walking speeds and resumes one mid-route. It checks the credit balance, parking, cargo limits, changed markers and restocking after midnight. The lodge test traverses both directions behind the furnished cabin. Check that C and Shift together keep the character below a low ceiling, including when C is released.

Run the next commands with a display. The camera test uses a real framebuffer here. The supply run captures stage each destination to keep rendering time short. The headless route test above verifies the drive itself. The face portraits use fixed poses, times and camera positions for comparison.

```sh
godot --path game --resolution 1152x648 --fixed-fps 30 --script ../tests/test_camera.gd -- --capture
godot --path game --resolution 1152x648 --fixed-fps 30 --script ../tests/test_photo_safari.gd -- --capture
godot --path game --resolution 1152x648 --fixed-fps 30 --script ../tests/test_deliveries.gd -- --capture
godot --path game --resolution 800x600 --fixed-fps 30 --script ../tests/capture_faces.gd
```

In a served Web export, continue an older walk. Press Enter, zoom with the wheel or arrow keys and click. Press F with the camera raised to view the print. Download it and check the 480 × 270 JPG contains no HUD. Return to the walk and save. Reopen the same slot. Check the photo, other save slots and credit balance. Verify a second visit to the trading desk pays nothing for previously filed prints.

## Check pursuit and pauses during a sprint

Run the retreat, range and navigation tests above. The first uses an open clearing, a runner moving at 6.3 m/s and a quiet period. The second checks the same individual at 76, 112 and 128 m, including the remaining alarm on return. The third compares a single search with a search spread over multiple ticks. Both routes must leave the same pocket safely.

For a repeatable CPU profile run the following on each exported PCK from the repository root.

```sh
godot --headless --path "$PWD/build/web" --main-pack "$PWD/build/web/index.pck" --fixed-fps 60 --script "$PWD/tests/performance_wildlife.gd"
```

The test uses seed 61283, ten seconds at the landing and a 30-second sprint along the original trail at midday. It times the wildlife controller at 30 Hz and terrain requests at 60 Hz. The first update is reported separately. Check the mean, the slower 1% of updates and the number of active residents. Compare rendering separately with the performance scene below. The Web export also checks every packaged [joint mesh](appearance.md) against the procedural originals.

### Compare the first wildlife update in Chromium

Before exporting, copy the previous complete `build/web` directory to `build/previous-web`. Use a matching Godot Web engine for both versions. After the new export, run one benchmark at a time with no other builds or tests running. Use Node with `playwright-core` available in the module search path and set `CHROMIUM` to your Chromium executable. For a Linux machine without a display, prefix the Node command with `xvfb-run -a`.

```sh
node tools/benchmark_arrivals.mjs build/previous-web build/web build/arrivals
```

Each pair uses two fresh browser processes. The order alternates. By default the test repeats seed 61283 three times. To try another population, append one or more integer seeds. Use `TITLE_FRAMES=3` to check an early selection during preparation. The loopback server serves the original Web engine, audio worklets and game packs. A temporary Godot override in browser memory launches [the measurement scene](../tests/browser_arrivals.gd) with the real start scene as its child. No benchmark files go into the release. Confirm the normal Pages package separately.

The test uses a 640 × 360 viewport and fixed 30 Hz simulation. It shows the title and picker for at least 22 frames in total, confirms the map with Enter and requires pointer lock. Timing markers run immediately before and after the normal wildlife controller in scene order. `wild_us[0]` measures the first update, including population creation. `title_us` measures menu work per frame, including model preparation. `first_draw_us` measures from hiding the picker until Godot finishes submitting the first frame with an active population. It includes the handoff and drawing work, excludes downloads and cannot measure display latency. Compare the medians across runs. Treat the simulated rate separately from real browser FPS.

The output directory contains screenshots and JSON records, including pack checksums, browser renderer and the first eight wildlife updates. Each pair must agree on population count, movement, targets, random states and sampled poses. Run the following against the new pack for slot changes, early entry, temporary resource cleanup and plant coverage.

```sh
for check in title_arrivals start arrival_cache territory_cache plant_cover diet concealment grip_art
do
  godot --headless --path build/web --main-pack "$PWD/build/web/index.pck" --fixed-fps 60 --script "$PWD/tests/test_$check.gd" || break
done
```

### Check crowded wildlife

Export before testing. Keep the old and new `index.pck` files in separate directories. Run this same script against each pack with Godot 4.7.2, alternating order on the same idle machine. Compare the median result across at least three runs per build.

```sh
pack="$PWD/build/web"
godot --headless --path "$pack" --main-pack "$pack/index.pck" --fixed-fps 60 --script "$PWD/tests/performance_crowd.gd" -- --verbose-ticks
for check in terrain_clearance herd_spacing arrival_cache navigation territory_cache growth_health park_watch bribes
do
  godot --headless --path "$pack" --main-pack "$pack/index.pck" --fixed-fps 60 --script "$PWD/tests/test_$check.gd" || break
done
```

The replay adds 24 developer animals to the usual residents at midday. It measures 480 wildlife updates at a simulated 30 Hz, including the first activation, periodic footsteps, group reactions, navigation and posing. The player stands for 1.5 seconds and then travels at 4.5 m/s. Terrain streaming, rendering, log output and checksums are outside the timed section. A tick over 33.33 ms exhausts a full 30 Hz budget on wildlife alone. Check the slower 5% and 1% as well as the mean. This cannot predict a browser frame rate.

With the current seeds, expect 27,474 active and 5,235 fleeing animal samples, decision checksum `835315490` and pose checksum `262298423`. Both builds should also agree on the separate landing and sprint replay above. Inspect any differences before using timings. The clearance check compares actual physics queries with and without the terrain shortcut. The arrival test checks both a turn away from a herd and a return to it.

To compare pictures on the same renderer, pass an output PNG path instead of the timing flag. The capture uses a fixed view and prints the active count and draw calls. Compare the output files before publishing.

```sh
godot --audio-driver Dummy --path "$pack" --main-pack "$pack/index.pck" --fixed-fps 60 --resolution 960x540 --script "$PWD/tests/performance_crowd.gd" -- "$PWD/crowd.png"
```

### Check startup and streaming

Use Godot 4.7.2 and the same computer for each run. Keep a copy of the previous Web pack outside the export directory. Change `pack` to that directory for the baseline. Run one measurement at a time, with no other builds running.

```sh
pack="$PWD/build/web"
godot --headless --path "$pack" --main-pack "$pack/index.pck" --fixed-fps 30 --script "$PWD/tests/performance_landing.gd"
godot --headless --path "$pack" --main-pack "$pack/index.pck" --fixed-fps 60 --script "$PWD/tests/performance_landing.gd" -- --ground
godot --headless --path "$pack" --main-pack "$pack/index.pck" --fixed-fps 60 --script "$PWD/tests/test_minimap_relief.gd" -- --timing
```

The first run measures loading the title scene, then follows the trail for 960 frames at 6.3 m/s after 30 warm-up frames. Compare the landing fingerprints outside the timed section, including the state used for the next moving leaf. The second test isolates 1,500 ground updates over 150 m. The third replays 6,800 minimap positions. Compare the slowest 1% of ground updates and slowest 0.1% of map updates across alternating runs. Headless measurements exclude WebGL, the network and browser compilation.

The release export builds the trail grids, tree and rock placements, plants, movable leaves, 36 terrain tiles and map relief in a fresh temporary project. Run these checks on the new pack with no extra arguments. They also work on the procedural source project by omitting `--main-pack` and using `--path game`.

```sh
for test in start litter ground_stream minimap minimap_relief river_giants expansion
do
    godot --headless --path "$pack" --main-pack "$pack/index.pck" --fixed-fps 60 --script "$PWD/tests/test_$test.gd" || exit 1
done
python3 tests/test_package_pages.py
```

Check the title, leaf motion and settlement, height and normal over both triangles of every terrain cell, moving map images and trail lines, individual river coats and all landmark sprints. The sprint fixture gives the walker full stamina for each independent crossing.

### Verify wildlife optimizations

Use the same editor and platform for both revisions. Run the current performance script against both packs and compare the two wildlife fingerprints. The script records each active animal's identity, position, destination, state and random sequence after timing the update. Browser and native fingerprints can differ.

```sh
godot --headless --path game --fixed-fps 60 --script ../tests/test_navigation.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_territory_cache.gd
godot --headless --path "$PREVIOUS_GAME" --script "$PWD/tests/test_pose_fingerprint.gd"
godot --headless --path game --script ../tests/test_pose_fingerprint.gd -- --expect="$PREVIOUS_FINGERPRINT"
```

Set `PREVIOUS_GAME` to an imported copy of the previous game directory. Use the number printed after "Pose fingerprint" as `PREVIOUS_FINGERPRINT`. Append `--details` after the argument separator on both runs to locate a changed species or age. The test samples joint transforms and visibility through 128 poses per rig. Check actual renders separately for lighting and materials.

## Review one scene under controlled changes

Save the seed, transform, field of view, resolution, weather, quality and engine version. Use an identical viewpoint for each comparison. Provide the actual images when rendering works. Otherwise mark visual review pending.

| Test | Acceptance |
|---|---|
| Start screen | New Game opens one map, Congo Jungle in Africa. Back and Esc return to the title. Verify WASD and I stay inactive, the clock holds at 18:15 and the minimap stays hidden until map selection. Use the mouse and repeat with Return. |
| Landing at 06:15, 12:30, 18:15 and 22:00 | Same framing. Shadows change direction and length. The path stays visible at night. At sunset a warm left path and bright river marks on the right lead around a dark buttress. |
| Walk away and return | Visible parallax, no backdrop tricks, crawling texture, detached shadow, obvious disappearing plant or flat rear of a root. |
| Ford before, during and after rain | Current moves downstream at every time. Rings occur at contact. Drips and wet patches persist after the rain. |
| Wind and canopy | A gust reaches the crown and undergrowth at different times. Root bases remain fixed. Touch a fern and wait for it to settle. |
| Movement | Traverse the loop both ways, leave the trail and recover to the landing. No stuck keys after focus loss. No snag on soft plants, sinking through rocks or standing into a low branch. Ten seconds of steady walking on level ground covers 25.5 m within 2%. |
| Clock | Hold sunset for an entire walk. Change time during a blend, cross midnight, then pause. Confirm rain and water motion continue. |
| Browser | In a WebGL 2 browser verify loading, click capture, mouse movement, click-enabled sound, Esc release and recapture. Record browser, resolution, device or software renderer and any console errors. |
| Performance | After warm-up, walk the same loop three times. Record median FPS, 95th percentile frame time, draw calls and memory trend. Aim for 60 FPS, with 30 on Low as a fallback. Give actual measurements. Never infer Mac performance from a cloud renderer. |

Compare Low and High at the same pose. Retain the silhouettes, paths and palette on Low. Reduce distant motion, shadow distance and extra light effects before thinning the nearby forest. Recheck the worst visible problem after fixing it.

### Compare rendered frames

Use Godot 4.7.2 and the same renderer on both revisions. Run these from the repository root. Set `PREVIOUS_GAME` to an imported copy of the earlier game directory. Compare the three expanded mesh fingerprints before checking the rendered images.

```sh
godot --headless --path "$PREVIOUS_GAME" --script "$PWD/tests/test_render_meshes.gd" -- --reference
godot --headless --path game --script ../tests/test_render_meshes.gd
godot --headless --path game --script ../tests/test_minimap.gd
godot --headless --path game --script ../tests/test_glade_lights.gd
godot --path "$PREVIOUS_GAME" --audio-driver Dummy --disable-vsync --resolution 960x540 --fixed-fps 30 --script "$PWD/tests/performance.gd" -- --samples=6 --capture-dir="$PWD/build/views-before"
godot --path game --audio-driver Dummy --disable-vsync --resolution 960x540 --fixed-fps 30 --script ../tests/performance.gd -- --samples=6 --capture-dir="$PWD/build/views-after"
```

Compare corresponding PNGs at full resolution. Omit `--capture-dir` to time one warm-up lap and three measured laps without encoding images. Fixed FPS sets the simulation step. The test measures elapsed time between draws separately.

The depth prepass change applies to Web only. Check the exported game in WebGL 2 as well. Compare identical viewpoints with High selected, including wind, close leaves and low sunlight. Check the minimap after scrolling and open the full map to confirm that distant landmarks remain visible. On a Mac press **H** while walking to see FPS, the quality setting and Godot’s draw count. A WebGL capture counts additional passes that Godot’s counter can omit.

## Expanded walk

The trails test checks junctions and samples grade every 25 cm or less. The expeditions test checks every new trail segment against the path field. It walks the pond route, the start of each long branch and both remote fords with the real controller. The range test compares layout seeds, checks the empty landing buffer, tests the four footstep gains against a live listener and visits all four corners and a distant pond. It checks that old residents leave memory and the outer stands unload. The speeds test measures all 123 speed profiles on a clear test course. See [the field notes](speeds.md) for assumptions.

At the fork in Mbau Hall take the path with the ginger flowers. Walk the outer loop in both directions and verify both new fords, the wetland, the cascade view and the ridge. Return to the landing with R after walking beyond the original boundary. Try walking through a drift and turning back. Only the contacted leaves should move. Crouch, sprint while crouched, walk and run with the camera movement enabled, then compare with B. Check the level of both the main footfall and the occasional step rustle.

Go west from the flooded grove to reach the 1.45 km circuit. Check the muddy clearing, granite summit, broadleaf thicket, ravine, raffia swamp and both crossings in either direction. Look down and check that the foot landing in view agrees with the ripple, leaf movement and sound. Walk through a bush and wait for the fronds to settle. Stop and listen for stray footsteps or repeated brush sounds. Compare sand, dry and wet leaves, soil, water and timber.

Check the minimap marker against movement and rotation. Use N to hide and restore it. Start on 1 January, Year 1. Try Y three times to reach April, T to hold the sun, J for a nearby shower and V to restore seasonal weather. Test the standard export and the single HTML separately. Check for silence before clicking and while muted, then check that sound returns.

For repeatable views and an audio/video sample, run from the repository root with a display.

```sh
godot --path game --audio-driver Dummy --resolution 1280x720 --fixed-fps 30 --script ../tests/test_start.gd -- --capture
godot --path game --audio-driver Dummy --resolution 1152x648 --fixed-fps 30 --script ../tests/capture_world.gd
godot --path game --audio-driver Dummy --fixed-fps 60 --script ../tests/capture_hunter.gd
godot --path game --audio-driver Dummy --resolution 1024x576 --fixed-fps 30 --script ../tests/capture_third.gd
godot --path game --audio-driver Dummy --resolution 1024x576 --fixed-fps 30 --script ../tests/capture_fourth.gd
godot --path game --audio-driver Dummy --resolution 1152x648 --fixed-fps 30 --script ../tests/capture_party.gd
godot --path game --audio-driver Dummy --resolution 768x432 --fixed-fps 30 --script ../tests/capture_growth.gd
godot --path game --audio-driver Dummy --resolution 1152x648 --fixed-fps 30 --script ../tests/capture_pursuit.gd
godot --path game --script ../tests/capture.gd
godot --path game --script ../tests/capture.gd -- --expansion
godot --path game --script ../tests/capture.gd -- --frontier
godot --path game --write-movie "$PWD/build/steps.avi" --fixed-fps 30 --script ../tests/footfalls.gd
```

The movie uses a fixed frame rate. Measure interactive frame times separately.

## Stepping and developer controls

The steps test includes low and tall ledges, a crouched approach, a ceiling, a trunk and a curved buttress. Approach both test stones at 16 different angles at walking and sprinting speeds. The off-trail test samples real low roots near the landing, checks eye movement and attempts to back away if blocked. The crossings test compares a hog and a mouse on the same obstacle, checks a smaller twig, a curved root, overhead clearance and stable variations across the forty rigs.

The developer test spawns all 123 species, fills the 24 available places, flies away and returns, then checks cleanup and landing near a trunk. The panel test drives inventory input and checks the 25 wildlife pages, group placement and return trips to landmarks. The environment test covers calendar edits, temperature, mist and evaporation.

In the browser select New Game, then Congo Jungle for sound and mouse look. Open I, click Dev tools, select a different month, drag the sliders and choose Chimpanzee on page 8. Click Family and verify that the count includes one youngster. Press Grow young +25% and check that maturity reaches 45%. Look for the troop when you return to the forest. Use F3, Space, C and Shift to fly and land. Check that disabling tools clears placed animals, restores the normal temperature and leaves ordinary movement working. Press T to resume a held clock.

## Animal checks

The life check covers development for all species, sex and identity after reloading, a changed leader, a hidden observer and a remembered food source. The appearance check measures both stages, patterns and knuckle walking. Navigation covers dead ends, clearance during growth and flight between limbs. Hunting covers a full predator, pursuit, contact, failure, interrupted feeding and chimpanzee recruitment. The capture script starts a hungry leopard near a bay duiker on actual terrain. The controller resolves the encounter.

The parties check uses a clearing for catch-up, lookouts, danger, stalking and a measured bite of a rosette. The herds check drives every social species on real ground and branches, then checks group membership, activity, juvenile rigs, spacing, meals and cleanup.

The headless animal check uses a fixed population seed. It verifies 122 original catalogue IDs, the additional gorilla and distinct occupancy rates, mesh reuse, activity periods, flight, reactions to nearby steps, locomotion, recovery and continuity across midnight. The retreat check covers plant height, blocked routes, pursuit, threat memory and group warnings. The voices check covers distinct calm and alarm samples, attenuation, overlap and mute. The roaming test triggers seven consecutive escapes per bird at three starting areas for each canopy species. Check that the bird lands on real wood, avoids an immediate reversal, leaves its starting stand and settles away from the disturbance. The diet and decision checks cover litter, real plant forms, tree types, moisture and water depth. Keep encounter difficulty outside these checks.

Open the inventory with I. Check that walking stops, the mouse is free and the map matches the player position. Move the map by dragging or using Enter, arrows and Enter again. Check N, the minimap button and right-click cancellation. Reopen with I to check the changed slot. Esc should leave the cursor free. Test both the served Web build and a direct file launch of the single HTML.

Run the following checks with a display. The movie places two groups on the trail, starts a foraging bout and triggers one heard disturbance per group. Their responses and spatial audio come from the game. The water captures use the same camera poses on each run.

```sh
godot --path game --audio-driver Dummy --fixed-fps 20 --write-movie "$PWD/build/calls.avi" --script ../tests/capture_calls.gd
godot --path game --audio-driver Dummy --fixed-fps 30 --script ../tests/capture_depth.gd
```

Use the strict export command above for browser playback. It sets continuous Web Audio looping on whole-file forward loops in the generated Godot 4.7.2 launcher. The standard editor template remains intact. Check that the river stays audible across at least one 14.25-second boundary, suspend and resume audio, then check rain, mute and unmute. The source ZIP includes RecordingCredits.txt. The Web export links to index.credits.txt and the single-file HTML embeds it.

Use a display for portraits. The test scene disables normal animal placement and positions each model for close inspection. It uses the same geometry, lighting and poses as the game. The optional silent movie shows feeding and alert animations.

```sh
godot --path game --audio-driver Dummy --resolution 960x540 --script ../tests/capture_animals.gd
godot --path game --audio-driver Dummy --resolution 1440x810 --script ../tests/capture_animals.gd -- --new
godot --path game --audio-driver Dummy --fixed-fps 30 --script ../tests/test_inventory.gd -- --capture
godot --path game --audio-driver Dummy --fixed-fps 30 --script ../tests/test_dev_panel.gd -- --capture
godot --path game --audio-driver Dummy --resolution 1920x1080 --fixed-fps 30 --script ../tests/capture_variation.gd
godot --path game --audio-driver Dummy --resolution 896x504 --fixed-fps 60 --script ../tests/capture_crossing.gd -- "$PWD/build/crossing"
ffmpeg -framerate 20 -i build/crossing/%03d.png -c:v libx264 -crf 15 -pix_fmt yuv420p -movflags +faststart build/UNDERSTORY-Root.mp4
godot --path game --audio-driver Dummy --fixed-fps 20 --write-movie "$PWD/build/wildlife.avi" --script ../tests/capture_animals.gd -- --showcase
```

The crossing clip shows a staged escape over a real root in a small test scene. The controller runs at 60 physics steps per second. Playing the frames at 20 fps slows the jump down to one-third speed.

## Outer forest and wildlife decisions

Run these checks in addition to the original walk and wildlife tests. The decisions check uses a controlled bank and keeps predators, observers and fish in the actual simulation. It checks both positive and negative responses, including an aborted strike. The new mammal and river checks cover the 164 additional age variants. The expansion check samples the outer network and visits all sixteen travel points. See [expansion](expansion.md) and [decisions](decisions.md).

```sh
godot --headless --path game --fixed-fps 60 --script ../tests/test_decisions.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_new_mammals.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_river_new.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_expansion.gd
godot --path game --audio-driver Dummy --resolution 1152x648 --fixed-fps 30 --script ../tests/capture_basin.gd
```

The last command needs a display. It saves staged portraits at the in-game scale with the lens repositioned for each animal. For browser verification, step back from page one to the partial final page, place a family of barbs from the river landing, try Grow and clear the shoal. Visit Amber Gorge and Mbau Cathedral through Places and verify that walking, flight, sound and the local map resume.

## Verify animal decisions

Run the following from the repository root. The four headless checks use controlled stimuli and terrain. The last two commands need a display and FFmpeg to reproduce the [chimp reunion](screens/reunion.webp).

```sh
godot --headless --path game --fixed-fps 60 --script ../tests/test_awareness.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_pursuit.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_families.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_canopy_water.gd
godot --path game --audio-driver Dummy --resolution 768x432 --fixed-fps 30 --script ../tests/capture_reunion.gd -- --sequence
ffmpeg -framerate 15 -pattern_type glob -i 'build/shots/reunion/sequence/*.png' -vf 'tpad=stop_mode=clone:stop_duration=0.72' -c:v libwebp_anim -quality 76 -compression_level 3 -loop 0 build/reunion.webp
```

Omit `-- --sequence` for three stills. In the walk, compare approaching on foot with observing from flight. Try watching a family, then a single leopard. Compare a quiet pause near the edge of hearing with a sustained approach. After leaving the area, check for renewed feeding where the vegetation has recovered. These checks establish possible outcomes. Encounter probabilities remain unmeasured.

## Check animal size at eye level

Run the growth and speed checks, then capture the same family at both sizes with a display attached.

```sh
godot --headless --path game --fixed-fps 60 --script ../tests/test_life.gd
godot --path game --resolution 1440x810 --fixed-fps 30 --script ../tests/capture_player_scale.gd
```

Compare the two PNGs in `build/shots/scale/`. Feet should stay on the trail and contact shadows should grow with the animals. The camera and poses stay fixed. In the browser, enable developer mode, select the chimpanzee on page 8 and choose **Family**. Compare the young chimp with the adults, then try **Grow +25%**.

## Check animated trail marks

Use Godot 4.7.2 from the repository root. The last two commands need a rendering display.

```sh
for check in coat_marks field_paint blood_marks encounter field_falls falling_body resting_body decay canopy_water shoals breeze climate
do
  godot --headless --path game --fixed-fps 60 --script "../tests/test_${check}.gd" || exit 1
done
godot --path game --resolution 480x320 --fixed-fps 30 --script ../tests/test_coat_marks.gd -- --render
godot --path game --resolution 1152x648 --fixed-fps 30 --script ../tests/test_field_paint.gd -- --capture
```

The roster test compares clean and marked pixels near the centre of a posed model, once for each adult and young forest figure. It checks attachment after movement, the origin and landing of each drop, marks on separate individuals, wing folding, save reconstruction and the transition to a single resting mesh. It also checks that a fast drop landing between two slower ones releases the correct stain.

The field test uses a red-tailed monkey on a swaying branch and a red river hog on the landing path. It stages their poses in the main scene with in-memory save slots. Inspect `build/shots/paint/` for the coat texture, the gap between a falling bead and the ground, and occlusion by leaves. Continue should restore the mark to the same individual. Recovery should clear its coat while previous stains remain.

To check exported meshes, substitute `--path build/web --main-pack "$PWD/build/web/index.pck" --script "$PWD/tests/test_coat_marks.gd"` for the source path and script arguments after the strict export. This runs Godot against the Web assets on the host. Check the WebAssembly game separately in a browser.

## Check encounters, trails, trade and the cabin

Run these tests with the imported project. The expedition test uses isolated memory and exercises the same save encoding as the browser. The capture commands require a display.

```sh
godot --headless --path game --fixed-fps 60 --script ../tests/test_expedition.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_trade_fauna.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_market.gd
godot --headless --path game --fixed-fps 30 --script ../tests/test_hauling.gd
for check in encounter escape footprints gear_art lodge trophies focus_art haul_arms controls journal wheelbarrow resting_body bag_panel minimap grip_art falling_body field_falls decay; do
    godot --headless --path game --fixed-fps 60 --script "../tests/test_$check.gd" || exit 1
done
godot --path game --resolution 1280x720 --fixed-fps 30 --audio-driver Dummy --script ../tests/test_expedition.gd -- --capture
for check in grip_art falling_body field_falls decay; do
    godot --path game --resolution 1280x720 --fixed-fps 30 --audio-driver Dummy --script "../tests/test_$check.gd" -- --capture || exit 1
done
```

Use an isolated profile with the same local URL on both runs. Choose New Game and the Congo map. At the landing press F, select Customize on the trail bow and buy the first rank. Change finish. Close with F, walk away and save with P. Close the browser and reopen it. Choose Continue. Verify the position, inventory, finish, rank and 40 credits. Use R to return. Exercise each desk tab and reopen the inventory to check pointer capture. Also test a profile from the previous version. Avoid clearing real players' saves.

Look at a visible animal briefly. Open O to check Seen and zero XP, then try turning the model and searching for it. A completed hunt should show Hunted · 1 even before pickup. Check that an escape never increments the count. A second successful encounter with the same species must pay the smaller rate for its own variant. Check I then B and /, then interrupt focus with the inventory and verify normal time resumes.

The expedition test stages a herd, checks both journal states, reinforces the starter wheelbarrow, stages the approach on the path, loads two bodies and pushes them onto the landing. It also exercises both buyers, item preservation and the cabin. In a rendered run it clicks the controls and writes to `build/shots/haul/`. The hauling test checks range, obstacles, dragging, release and two saved transitions. To capture the pull and release in `build/haul/`, run `tests/test_hauling.gd` with a display and `-- --capture`. For detailed tracks in `build/lodge/`, run `tests/test_footprints.gd` with the same display arguments. Walk, jump, water, boards and a test relocation must leave no marks. A full-speed retreat on exposed sand or soil should make subtle prints that weather away.

Check falls in `build/fall/` and the live canopy in `build/shots/fall/`. The 244 age and species cases must preserve the first pose and settle into the same geometry used on Continue. Compare ground contact, folding wings, the last bounce and the final shadow. No gold marker or pickup should be available midair. Check the hand while running and looking down, then switch to the cart. With level 1 steady focus, check 40% speed through 2.99 real seconds and normal speed at three.

The range test takes a tracked resident beyond its usual streaming radius. The field test saves an active trail and resolves it once on Continue. Verify the time remaining and value in the bag and at the desk, including older stock, preserved items and an expired load still attached to the player.

## Save slots, field kit and collection

With an imported project, run these from the repository root.

```sh
for check in kit specimens surface_light market steps brush litter body gear_art grip_art focus_art; do
    godot --headless --path game --fixed-fps 60 --script "../tests/test_$check.gd" || exit 1
done
```

For rendered review run the kit, specimens and surface_light scripts without `--headless`, using `--resolution 1280x720 --fixed-fps 30 --audio-driver Dummy` and appending `-- --capture`. The kit writes to `build/shots/kit/`. The other two write to `build/field/`. Check a signature piece at the desk, on the cabin menu and on the wall. Compare the same staged hog by moonlight and through both lenses. Verify that spray falls back, the step ring starts under the foot and the player can back out of a high root.

Use an isolated browser profile with an existing walk. Continue from slot 1, then start a separate game in slot 2. Buy night goggles, leave the desk and try K after dark. Save, reopen and verify that both generations in slot 1 stayed intact. The kit test also simulates a damaged slot and checks its fallback generation.

## Check defensive wildlife and health

```sh
godot --headless --path game --fixed-fps 60 --script ../tests/test_defence.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_health.gd
godot --path game --resolution 1280x720 --fixed-fps 30 --script ../tests/test_health.gd -- --capture
godot --path game --resolution 1280x720 --fixed-fps 30 --script ../tests/test_kit.gd -- --capture
```

Check that backing off ends a display and a blocked path prevents contact. In the staged gorilla encounter the player begins at 100 HP and takes a single 62 HP hit. Check recovery, safe menus, damage persistence, backup loading and return to camp. Review captures under `build/shots/guard/` and `build/shots/kit/` for HUD contrast, hand contact, current names and matching shop artwork. Reopen a pre-health browser save. Its first HP value should be 100 and the other slots should stay independent.

## Check coats and survival supplies

```sh
for test in coats appearance families surface_light supplies supply_art health inventory controls kit; do
  godot --headless --path game --fixed-fps 60 --script "../tests/test_${test}.gd" || exit 1
done
for test in supplies supply_art; do
  godot --path game --resolution 1280x720 --fixed-fps 30 --script "../tests/test_${test}.gd" -- --capture || exit 1
done
```

Inspect `build/shots/survival/` for the desk, pouch, health display and contact feedback. Compare the unprotected health test with the guarded rush. The same gorilla must break off in both cases. After a successful guard, a second 42-point contact with both pieces worn should cost 25 HP. Check the pouch at full health, charge limits and per-slot restoration. Review the sleeves, cuffs and first-person poses in `build/shots/supplies/`.

Check that the export verifies both ages of all 123 species and all 5,208 joints. In a browser, start in a spare slot and spend 100 credits on a bandage, bracers and Briar. Save, restart the browser and use Continue. Open **I** then **V**, check the counts and remove the bracers. Confirm that the other slots are unchanged. Review the desk at 960 × 540 and check the forest near dusk for legible paths and water.

## Check forest detail and Slice Back

```sh
for test in glade_lights coats brush litter steps surface_light defence health supplies controls; do
  godot --headless --path game --fixed-fps 60 --script "../tests/test_${test}.gd" || exit 1
done
```

Compare the same view at dusk and at night. Check that the caps return at the same locations after leaving and coming back. From one side of the river, look at the lantern frame, the large leaf tips, and the outline of the canopy against the sky. Press **Q** twice. Verify that High restores 4× 3D multisampling, the HUD stays crisp, and the canvas is readable at 960 × 540.

The defence checks cover a clear retreat and one with a wall behind the animal. In the staged encounter, expect the animal to step away continuously and flee. The player remains at 100 HP and the animal remains alive. Review the [recorded encounter](screens/opal-encounter.mp4) at normal speed and check that the leaves stay in the scene.

## Check the riverbank chase and floating fish

```sh
for name in croc_banks croc_scavenge floating_shoals floating_roster river_access river_pull river_defence
do
  godot --headless --path game --fixed-fps 60 --script "../tests/test_${name}.gd" || exit 1
done
```

Run `croc_banks` and `floating_shoals` again with a display, removing `--headless` and appending `-- --capture`. Compare the [bank chase](screens/riverbank-chase.jpg) and [floating tigerfish](screens/riverbank-fish.jpg) with the renders in `build/shots/croc-banks` and `build/shots/floating`.

Check that a moving player draws a turn, a miss leads back to the water, and repeated warnings share the same 1.85-second limit. The crocodile should stay within 5.5 m of the waterline. Check a grab on land, the pull into water and escape back onto dry ground.

Run `test_croc_scavenge.gd` with a display and `-- --capture` for the [scavenging scene](screens/drift-crocodile.jpg). Verify a hungry adult follows a moving fish, takes a carcass from the bank and returns to the water. Check it cannot take a claimed body or award duplicate XP.

For all seven fish species, verify that the body rises above the original position before the current moves both the marker and fish downstream. Repeat after leaving the area and using Continue. Pick up with **F**, drop on land and in water, and check expiry. In the browser, [resume beside a drifting fish](screens/drift-browser.png) with an active hallucination. Check the position and remaining time change on a checkpoint while standing still. Check the saved item ID before pickup, after pickup and after another checkpoint. There should only be one copy.

## Check the river and drinking behaviour

```sh
for name in floodplain expansion river_giants river_life shoals watering sips decisions journal river_journal river_access river_specimens range climate
do
  godot --headless --path game --fixed-fps 60 --script "../tests/test_${name}.gd" || exit 1
done
```

Visit Reed Pool with **I → Dev tools → H → I**. Stay above the bank, pan across the pod and hold the view on an adult. Open **O → R** and check its date. The log must return with the selected save slot. Repeat with an existing slot that predates the river log. Visit other pools under **Places**, watch for calves following adults and check that walking back inland clears distant residents.

Check that **O** lists 128 species, with **Observe & hunt** on every page. Watch a river animal until its sighting records and confirm zero XP. Check the HP display against the resident’s size. A long button hold by itself must never complete an encounter. Verify separate HP across residents, lost sight, growth, save and Continue. After a completed encounter, collect with **F**, deliver and continue the slot. The entry should appear in both **Seen** and **Hunted**, retaining the original day and position.

### River, cargo and sprint checks

```sh
for check in stamina cart_sprint wheelbarrow barrow_load river_journal river_access river_pull river_life lens
do
  godot --headless --path game --fixed-fps 30 --script "../tests/test_${check}.gd" || exit 1
done
godot --headless --path game --fixed-fps 30 --script ../tests/test_deliveries.gd -- --sprint
```

With a display, repeat the cart sprint, barrow load, river access, river pull and lens tests without `--headless`, adding `--resolution 1152x648` before `--script` and appending `-- --capture`. For six matched river scenes run `godot --path game --fixed-fps 30 --resolution 1152x648 --script ../tests/capture_water_visibility.gd`. These are staged Godot renders.

Check the [loaded cart](screens/current-cargo.jpg) from both ends. The Nile crocodile should extend past the rails, sway over bumps and settle when parked. Check Shift with an empty barrow and a load. Exhaust the meter, keep moving and check for automatic resumption. Check [the lens](screens/current-glass.jpg) when entering and leaving focus and when opening a menu. Check [large mammal loads](screens/escape-loads.jpg) for visible overhang, independent movement and clearance at the handles.

Stage a crocodile charge at the waterline. With full health and no protective clothing, verify 70 HP at contact. Hold X and check for just one segment. Change focus and confirm a paused clock. Make the eighth press just before expiry and confirm a return to the same position with unchanged gear and 70 HP. Let a second attempt expire and verify the underwater transition and recovery at camp. Check saves during both the struggle and a successful release.

The river access test checks variable scores, old HP saves, recovery, delayed completion, single rewards, invalid timers, absent animals and journal consistency. Run `test_encounter.gd` and `test_trails.gd` alongside it for the forest regression checks.

Try the same bend at midday, dusk and night. Look for both surface glints and fish below the water. Check muzzle contact and the lookout during a herd visit. A threat at the bank should interrupt the drink. Verify that adult warnings precede contact, a retreat ends a charge, and travel, flight and menus preserve player safety. Compare [the scene captures and ecology notes](river-life.md).

## Generations and ground trails

From the repository root, check species coverage, growth, pairing, saved families, individual marks and progression.

```sh
for test in wildlife_health inheritance breeding_profiles wild_birth developer_families river_families river_life shoals blood_marks footprints encounter trade_fauna market field_falls expedition
do
  godot --headless --path game --fixed-fps 60 --script "../tests/test_$test.gd" || exit 1
done
```

In **I → Dev tools**, place a gorilla **Family** on page 25. Use **J** to preview days until a [new arrival](screens/generations-panel.jpg). Close the pack and inspect the [family](screens/generations-gorilla.jpg). Check that the forest date did not advance with the preview. For wild births, compare an uninterrupted group with the same group restored from a save while expecting. Check both parents, appearance, build and membership.

Look for [individual ground marks](screens/generations-drops.jpg) along a path. Return after a detour and check that later marks outlast earlier ones in the same weather. Resume an old Web save and save again in the same slot. Confirm the other slots still match.

## Hidden wildlife colors

Run the first five tests headlessly. The remaining commands use a graphics display.

```sh
godot --headless --path game --script ../tests/test_patch_palette.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_patch_roster.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_patches.gd
godot --headless --path game --script ../tests/test_yellow_shapes.gd
godot --headless --path game --fixed-fps 60 --script ../tests/test_yellow_effect.gd
godot --path game --resolution 1152x648 --fixed-fps 30 --script ../tests/test_patches.gd -- --capture
godot --path game --script ../tests/render_inner_zones.gd
godot --path game --script ../tests/render_orb_comparison.gd
godot --path game --script ../tests/render_orb_comparison.gd -- --hogs
godot --path game --script ../tests/render_orb_gallery.gd
```

The first test checks four connected, equal-sized sectors throughout the body orb, including the former yellow center. It also checks the tie at the origin and rejects invalid or exterior points. The roster test samples each animated model at both ages, checks consistency under rotation and scaling, and checks three shoals at two phases. The walk test checks a single 25% power reduction across 648 configurations and uses the existing primary action on a gorilla and all five river residents. It covers multipliers at several base values, timer rates, repeat events, neutral events, passive observation, navigation, camera zoom, saves and single rewards.

Review `build/shots/zones/Understory-Orbs.png` against the [four-model X-ray](screens/orb-models.jpg) and `build/shots/zones/Understory-Hogs.png` against the [hog comparison](screens/orb-hogs.jpg). Check the front and side views of the ranger for a single red upper half with pink and blue below it and a centered yellow orb. Check the bongo’s horns and the ranger’s hat do not alter the placement. Review the four numbered gallery sheets against all 128 models. Look for a connected pearl strand in both poses and an unchanged main orb.

In normal play, natural coats and scales should stay visible with no review materials. Check the brief result against the [multiplier table](../README.md#hidden-wildlife-colors). The shape test covers a known mesh, both ages in two poses, neighboring overlaps, an empty gap, the halo and a no-decal event. It probes the head surface in 96 directions in each pose and checks measured centers for both hogs, the elephant, bongo and both river giants. The shoal checks use animated vertex midpoints, and the ranger art test covers 40 variants from four angles. The input test isolates the yellow orb and a pearl in turn and checks a single ×3, normal rate, cooldown and HUD feedback.

Use `test_wildlife_health.gd` to check both sides of 95 kg and all 128 nominal species masses. Run `test_blood_marks.gd`, `test_encounter.gd` and `test_river_access.gd` for the half-rate ordinary timer, 12-second recovery, active orb effects, repeated hits and Continue.

### Split the Web export for GitHub Pages

When the upload channel limits encoded requests to 16 MiB, run `python3 tools/package_pages.py` after `tools/package_walk.py`. The script verifies that the content-named parts in `build/UNDERSTORY-Pages.zip` reproduce the original PCK byte for byte. Test this ZIP under the site path in a browser, then use it as the Web ZIP in the release steps. Remove superseded pack files while preserving site configuration. The standalone Web ZIP and offline HTML stay unchanged.

The Pages launcher starts fetching the engine and game together and decompresses supported files in the browser. Test with a fresh browser profile at the same network speed and latency on each build. Measure navigation to the first animation frame following the first WebGL draw of the title scene. For the 32 Mbit/s replay, use 4,000,000 bytes/s, 25 ms latency and a 640 × 360 viewport. Compare the first screenshot, request sizes and console errors. Confirm each part is fetched once. Repeat with `DecompressionStream` unavailable to exercise the uncompressed path. Resume a saved walk, verify mouse capture and audio, pick up an item and save twice.

## Publish a completed game update

The user wants GitHub Pages updated as part of each finished game update. If the user asks to wait, leave the live release in place.

1. Run the relevant tests, export with `python3 tools/check_web.py --strict --export`, package with `python3 tools/package_walk.py` and check the Web build in a browser. Keep the previous live build if a release check fails.
2. Push the tested source to `codex/first-walk`. Fetch the latest `gh-pages` and use a separate Git worktree based on that commit. Copy the verified Web ZIP contents to its root. Preserve the empty `.nojekyll` and any site configuration. Keep source, credentials, archives and local logs out of the site.
3. Check the diff, commit with the tested source revision in the message and push to `gh-pages` without forcing. A documentation-only change needs no redeployment.
4. Verify that GitHub's Pages deployment succeeded for that exact commit. Check the live game when the network permits. Share [Play UNDERSTORY](https://ghalysragab-ui.github.io/Understory/) and report any deployment or verification issue.

## Completion report

Record the route length, traversable dimensions, controls, tests with evidence, temporary assets and known defects in GAME_BRIEF.md. Provide the source artifact and a working browser preview or export when possible. Identify the commit and changes that still need merging. Stop at the core for review.

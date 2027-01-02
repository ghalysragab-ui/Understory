# First Walk · The Ituri forest

[Play UNDERSTORY on GitHub Pages](https://ghalysragab-ui.github.io/Understory/).

## Buffalo charges, patrol health and mushroom effects

- Each ranger now has **300 HP**. The four pursuit bars show health relative to that maximum. Both earlier save formats retain each ranger’s remaining fraction, so an old 50/100 becomes 150/300. Defeated members stay down until their usual return. Player HP and incoming patrol damage are unchanged.
- A buffalo shortens its warning when the player closes quickly. Checking the approach to the near edge of the player prevents an obstacle behind the player from blocking the hit. On the open trail, while sprinting toward the buffalo and with a barrier behind the player, ordinary contact dealt 54 HP once and caused a five-second stagger. A barrier between them still prevented contact. The protection period after a hit still prevented a second loss of HP.
- Every mushroom has a **5% chance per bite** of causing 60 seconds of hallucinations. **F** eats immediately. **Shift+F** stores a mushroom without rolling. Use **I** then **C** to eat from the pouch. Screen ripples, the pulse in apparent animal size and the passing figures’ movement use 90% of the previous amplitude. Colour, duration and menu pauses are unchanged. **B** still controls walking bob and stun sway. Neither **B** nor changing goggles cancels hallucinations.

The 12 km × 12 km forest, 214.79 m Copper loop and 30-minute day are unchanged. No new assets or placeholders were used. [Contact and mushroom tests](docs/VERIFY.md#defensive-contact-and-luminous-mushrooms) covered both ways to eat, the 5 and 6 roll boundary, 10,000 bites per colour, exact motion scaling, expiry and Continue. The original missed charges were reproduced in the main scene. Movement checks included 540 sidesteps and repeat charges across 15 land species. Desktop rendering showed the mushroom countdown and apparitions. The export checked all 250 animal figures, three hand poses and 36 initial terrain tiles. The source ZIP passed a fresh import and boot.

All 17 checks against the Web pack passed. In Chromium 156 a separate test scene used the exported pack to repeat the five buffalo cases and restore a half-health ranger from an old save. The regular Pages package continued an older walk with a mushroom timer at 58.05 seconds. Pressing **B** switched off walking bob, and the hallucination continued to 52.45 seconds across two checkpoints. Audio, pointer capture, river drift and pickup passed with no console errors.

[Source `597831d`](https://github.com/ghalysragab-ui/Understory/commit/597831dc3284dd95c7f7e0a66878ea0b44cb5a84) is on `codex/first-walk`. All 16 files from the tested Pages package matched [`gh-pages` revision `ae0e4e1`](https://github.com/ghalysragab-ui/Understory/commit/ae0e4e194d4b818e4d2dc0d686b91f132b966fac). GitHub [confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53324862902) for that revision. The cloud environment received HTTP 403 on both attempts to open the public site. A live check from the player’s network remains open.

## Smoother first wildlife load

After the first title frame, the menu prepares nearby adult and juvenile models for the selected save or a new walk. It can open up to two packs per frame, checking a 2 ms budget between reads. One synchronous read can still take longer. Selecting the map immediately skips any remaining preparation. The game creates the animals at the usual time.

The Web build skips the geometry calculations for fur and markings already stored in the model. It also includes three prebuilt hand poses. Habitat and food checks reuse plant positions and widths. These changes add about 1 MB of plant data at the landing and 79 kB to the compressed download. The 12 km × 12 km forest, 214.79 m Copper loop, 30-minute day, controls, saves, animal counts, AI frequency and graphics settings are unchanged. No new art or placeholders were added.

[Chromium replay](docs/VERIFY.md#compare-the-first-wildlife-update-in-chromium) compared the previous Pages build (`37a17f2`) and this Web export. Each value is the median of three fresh Chromium 156 runs per build, alternating the order. Seed 61283 produced the same 26 animals in all six runs. The updated menu prepared 20 model packs.

| Browser measurement | Previous | Updated |
|---|---:|---:|
| Scene setup before the title | 8,744.5 ms | 10,824.6 ms |
| First wildlife update | 368.5 ms | 178.7 ms |
| Map confirmation to first frame with animals | 3,229.8 ms | 3,257.1 ms |
| Slowest of the next seven wildlife updates | 17.1 ms | 9.6 ms |
| Menu updates combined | 0.2 ms | 405.6 ms |
| Longest menu update | 0.1 ms | 107.7 ms |

These are elapsed times in Linux Chromium at 640 × 360 with software WebGL. The simulation ran at a fixed 30 Hz for comparison. Frame submission includes the menu handoff and rendering work, and excludes network transfer and display latency. The first wildlife update took 52% less time. The time to the first frame with animals was essentially unchanged. A pause remains on arrival, and moving work into the menu caused an occasional hitch there. The longest menu update in any trial was 192.6 ms. Scene setup varied from 7.0 to 15.5 seconds on this shared host. Check frame pacing on a hardware-accelerated Mac before drawing conclusions about player FPS.

In three additional pairs with seed 93831 we confirmed the map after just three menu frames. Only 1 to 3 packs were ready. Both builds activated the same 19 animals. Median wildlife activation took 404.3 ms before and 305.2 ms after. The median time to the first frame with animals went from 3,586.7 to 3,007.8 ms. These early entry tests are separate from the table above.

Movement, targets, random states and sampled poses matched for eight browser updates. A separate 960 × 540 desktop capture with 53 active animals matched pixel for pixel at 782 draw calls. The crowded replay reproduced 27,474 active samples and 5,235 fleeing samples. The export checked 250 figures and three hand meshes. Packed tests covered slot changes, early entry, family forecasts, food, cover and concealment. The normal Pages package passed save continuation, pointer lock, sound, river drift, pickup and checkpoint checks in Chromium with no console errors. The source ZIP also passed a clean import and boot.

[Source `feb32ea`](https://github.com/ghalysragab-ui/Understory/commit/feb32ea55c00cffccd2dbef6f3ba587b0a7393a6) is on `codex/first-walk`. All 16 files from the tested Pages package matched [`gh-pages` revision `309304f`](https://github.com/ghalysragab-ui/Understory/commit/309304f4daee5e0dbcb47d294272790fad0c64ea). GitHub [confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53320178829) of that revision. Both requests to the public URL from the cloud environment returned HTTP 403. Loading from the public URL on the player's network remains unverified.

## Crowded wildlife and patrol balance

The forest still covers 12 km × 12 km, with the same 214.79 m Copper loop, 30-minute day, controls and saves. No assets or placeholders were added. The population, update intervals, animation detail and rendering settings stay the same.

- Animals skip a terrain collision check only when all the ground under the movement is clear. Adjacent tiles, rocks, roots and branches still use their normal checks. Groups avoid extra calculations for distant neighbours. Species water limits are computed once, and a planned hop skips unused height samples.
- When a new group is just ahead, an exported build can prepare one model resource on a quiet wildlife update. This uses spare time before a group appears. It never creates animals early, and a turn away releases unused resources.
- Each ranger deals 10 HP per hit before protection, up to four times per second. Multiple rangers count independently. All eight bows remain silent to patrols. Visual encounters still count. Chimpanzees and Grauer’s gorillas get 50% more maximum health at the same individual weight, with saved health fractions preserved.

[The crowded replay](docs/VERIFY.md#check-crowded-wildlife) uses the same 24 extra animals and the same walking route on both builds. Terrain clearance matched full physics in 22,140 tests. In a recorded crowd run 30,001 of 37,333 movement checks could omit the starting terrain tile. Obstacles and adjoining ground still take part in every sweep. The suite also covered 23,616 herd spacing cases, 2,952 family predictions, 86 territory scans, health through growth for 128 species and all four ranger group sizes.

A 960 × 540 desktop Compatibility capture at the landing with 53 active animals matched the previous release pixel for pixel, with 782 draw calls in each. Landing and running behaviour checksums matched. The Web export verified all 250 animal figures. Chromium 156 loaded the compressed Pages package, continued a previous save and verified audio, pointer lock, river movement, pickup and two checkpoints with no console errors. All packages passed, including a clean import and boot of the source ZIP. The remaining device check is sustained frame pacing in a busy part of the forest on the player’s Mac.

We tested the previous Pages pack (`83712a8`) and this export on the same CPU core in Linux with Godot 4.7.2. Each column reports the median of 5 runs in alternating order. The times measure elapsed work inside wildlife updates with an average of 57.2 active animals and a peak of 64. The first update includes population activation. Browser rendering and other systems take additional time.

| Wildlife work | Previous | Updated |
|---|---:|---:|
| Mean | 18.47 ms | 14.78 ms |
| Median | 11.99 ms | 10.13 ms |
| 95th percentile | 52.90 ms | 40.40 ms |
| 99th percentile | 90.43 ms | 65.84 ms |
| Longest update | 208.03 ms | 212.16 ms |
| Updates over 33.33 ms out of 480 | 73 | 46 |
| First activation | 204.95 ms | 212.16 ms |

All ten runs reproduced the same positions, targets, states, random sequences and sampled poses. The separate WebAssembly benchmark did not return timings. These are headless engine measurements and are subject to variation on the shared host. First activation still caused a pause and took about 7 ms longer in the median run.

[Source `f43d70e`](https://github.com/ghalysragab-ui/Understory/commit/f43d70e412a34f7a668c4d00eb1c8b2ba1a67cab) is on `codex/first-walk`. All 16 files from the Chromium-tested package matched `gh-pages` commit `37a17f2`. GitHub [confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53317098621) for that revision. Two requests to the public URL from the cloud environment returned HTTP 403, so live loading on the player’s network remains unverified.

## Faster startup and smoother terrain streaming

The [Pages build](https://ghalysragab-ui.github.io/Understory/) downloads the engine and the forest together. Browsers with streaming gzip support fetch **49.19 MB** of engine and game data, down from **70.93 MB** in the previous Pages package. These counts are the actual asset sizes before any additional compression by the host. Older browsers can load the raw 79.77 MB version. The full Web ZIP and offline HTML include the new prebuilt resources as well.

Godot 4.7.2 now prepares the trail grids, forest placements, loose leaves, starting terrain, map and river animal geometry during export. The source project still generates these from the same seeds. A new walk gets its own movable leaves and resumes the same animation sequence. Terrain streaming builds nearby tiles first. The walking surface reuses their heights, including the original diagonal across each cell. As the player moves the minimap samples only the newly visible strips and skips paths outside the local view.

The 12 km × 12 km forest, 214.79 m Copper loop, 30-minute day, controls, saves, wildlife logic, visual settings and sound are unchanged. No new assets or placeholders are needed. The export check compared all 36 starting tile meshes and the geometry of 250 animal models with their procedural originals. Tests covered 20,850 movable leaves, 46,080 ground triangles within 0.06 mm, both directions of the inner and outer walks and the full minimap with rain. The landmark sprint test now starts each independent route with full stamina. The old fixture exhausted the player partway through the survey on both builds.

In the [startup replay](docs/VERIFY.md#check-startup-and-streaming), the previous Pages version (`583422f`, source branch at `2d2273c`) took **51.8 seconds** to the first title frame and the new version took **36.8 seconds**. This was one cold run per build in Chromium 156 with a simulated 32 Mbit/s connection, 25 ms latency and software WebGL at 640 × 360. The title submitted 292 draws in each version. Both delivery paths rendered and fetched each asset once. Continue, pointer capture, audio, item pickup and two further checkpoints passed in the compressed version with zero console errors. Mac and Safari performance still need a device test.

Headless measurements used the median of three runs per version. Lower times are better.

| Work measured | Previous | Updated |
| --- | ---: | ---: |
| Load and initialize the title scene from the pack | 11.18 s | 7.17 s |
| Starting terrain, 36 tiles | 1,351 ms | 68 ms |
| Ground update, 99th percentile across 150 m | 12.89 ms | 3.20 ms |
| Minimap update, 99.9th percentile across 6,800 positions | 27.55 ms | 2.63 ms |
| Walk, median frame | 10.83 ms | 10.30 ms |
| Walk, 95th percentile | 32.59 ms | 34.43 ms |
| Walk, 99th percentile | 54.23 ms | 47.20 ms |
| Walk, longest frame per run | 181.46 ms | 181.92 ms |

The 960-frame walks used the same seed and route, with matching paths, stones, tree and plant transforms, leaf positions and motion state. The isolated map comparison used the staged relief and the previous pack. The other measurements used both exported packs. The full walk still has occasional long frames and varied across runs. The 95th percentile worsened slightly and the median of the maximum frame times was essentially unchanged. These headless timings exclude rendering and do not establish Mac FPS.

Source [`0f263a0`](https://github.com/ghalysragab-ui/Understory/commit/0f263a096accd37fea2cefc81211aa9f6e07c23e) is on `codex/first-walk`. All 16 files from the browser-tested package matched the retrieved `gh-pages` commit `83712a8`. GitHub [confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53313581501). The public URL returned HTTP 403 to two direct checks from the cloud environment, so live loading on the player's network is unconfirmed. The next performance pass should profile the remaining long frames on a Mac during a normal walk.

## Drifting catches and mushroom visions

Fish of all seven species rise above their last position, then travel downstream with the surface rings. Open water carries them at 0.18 m/s. Shallows slow them down, obstacles can divert them, and the marker and save follow the fish. Out of sight, only the saved position needs updating. Press **F** to collect a fish where it floats.

A hungry adult Nile crocodile can [follow a fish](docs/screens/drift-crocodile.jpg) or approach a carcass near the river. It looks for food within 16 m once its appetite reaches 55%. It must get its jaws to the body before eating. Crocodiles keep the 5.5 m and 1.85 s limits on shore and back off after feeding. Loaded, dragged and packed items stay safe. A successful meal removes the record and saves the change.

[Moonbell](docs/screens/drift-light.jpg) boosts brightness without adding a tint. The two left images show ordinary light and the two right images show Moonbell, at noon and at night. **K** returns to the previous optics. The field guide, pickup prompt and pouch show the 5% risk per bite for every colour. A dud causes [60 seconds of hallucinations](docs/screens/drift-vision.jpg) in place of a new power. It bends the image, shifts colours and enlarges nearby wildlife. Five animated figures pass through the player's view without changing wildlife behaviour or journal records. **B** controls walking bob and stun sway independently of mushroom effects. The timer uses active walking seconds and survives Continue.

Godot 4.7.2 tests covered a tigerfish passing rocks and the jetty, every species in and out of view, player pickup during a crocodile approach, automatic feeding and repeated saves. Seeded tests exercised 10,000 bites of each colour, both eating routes, timer expiry, the inventory pause and older saves. Native renders used staged views of the same forest under normal light and Moonbell. The 12 km × 12 km forest, 214.79 m Copper loop and 30-minute day are unchanged. The visual effects use the game's own models and original shaders. No external assets or placeholder art were added.

The strict Web export verified 5,208 joints. All seven exported-pack tests passed for drift, scavenging, shore pursuit, river access, mushroom effects and visuals. Chromium 156 ran the local Pages package with a [moving fish and an active vision](docs/screens/drift-browser.png). The fish advanced 35 cm along the river between saves while the timer fell from 58.05 to 55.92 seconds. **F** transferred the same individual to the pack once and the next checkpoint retained it. Audio and pointer capture worked and the console had no errors. The source ZIP imported and booted in a clean directory. A Mac playtest is still open.

[GitHub Pages deployed](https://github.com/ghalysragab-ui/Understory/actions/runs/53310555972) source `e32b25d` from `codex/first-walk` as `583422f` on `gh-pages`. All 13 files on the published branch matched the browser-tested ZIP. Two direct requests to the public URL from this workspace returned HTTP 403. Live access from a Mac remains unverified. The source is on the development branch for review.

## Crocodiles on shore and floating fish

Nile crocodiles can [chase a moving visitor up the bank](docs/screens/riverbank-chase.jpg). Their feet follow the slope and they turn back toward the water after a miss. One 1.85-second limit covers the chase, braking and any further warning on land. They can reach 5.5 m inland. The existing grab and **X** escape also work on land.

All seven fish species [roll onto their side and float](docs/screens/riverbank-fish.jpg) above their last position. The body moves gently while its gold marker stays fixed. Wade close and press **F** to collect. Continue restores the same catch at the waterline. Fish schools now avoid the solid base of the landing. Large river animals that die in the channel still come to rest on the bank.

Godot 4.7.2 rendered a pursuit that reached 5.08 m inland in 1.2 seconds before the crocodile returned to the river. A second test checked the pull from land into water and the return to dry footing on escape. Tests covered all seven fish, pickup, delivery, leaving and returning, save recovery, dropping fish on land and in water, and decay. The 12 km × 12 km forest, 214.79 m Copper loop, 30-minute day and controls are unchanged. This update adds no external assets.

The strict Web export verified 5,208 joints. All six riverbank checks passed against the exported game pack. Chromium 156 opened the local Pages package with a [floating African tigerfish](docs/screens/riverbank-browser.png), picked it up with **F** and saved again. The same individual appeared once in the pack across both checkpoints. Audio, pointer capture and the browser console checks passed. The source ZIP also imported and started in a clean directory. The remaining review is to play the chase on a Mac and check the timing by feel.

[GitHub Pages deployed](https://github.com/ghalysragab-ui/Understory/actions/runs/53308808328) source `6aee0dd` from `codex/first-walk` as `3518138` on `gh-pages`. All 13 published files matched the local browser test package byte for byte. Direct checks of the public URL from this workspace returned HTTP 403 twice, so the live page still needs a check from another network. The source remains on the development branch for review.

## Return charges

All 15 charging land species, hippos and crocodiles can turn back after a miss. Each pass has its own warning and committed finish. The same adult can try again after each dodge until contact, a blocked route, loss of sight or departure from range. Elephants take short steps back when needed to make room for the next stomp. Active defences still stop in camp and menus.

Godot 4.7.2 checked three dodges followed by a single contact for every land profile in both ordinary and provoked encounters. The trail test recorded two elephant warnings, one landed stomp and one rescue. Hippos completed two misses and a third pass. Crocodiles turned back after a miss and disengaged when the player left. The first pass still allowed 208 of the 540 scripted sidesteps. The 12 km × 12 km forest, 214.79 m Copper loop, 30-minute day and controls are unchanged. This update adds no assets.

The strict Web export verified 5,208 joints. Seven checks passed against the exported pack, including the crocodile escape sequence. Chromium entered the forest and verified two save generations with no browser errors. A human playtest of successive turns and Mac Safari coverage remain open.

## Group defence and ranger teamwork

Direct encounters can now draw several adult defenders from the same group. They react independently to nearby losses, stagger their charges and turn early before committing. Young animals and other retreating group members break away faster. Provoked land defenders deal 25% more damage, rounded to whole HP and capped at 100. The existing player protection interval and elephant stomp still apply. Hippos defend their calves and crocodiles can respond to direct encounters. Ranger crews move faster on foot and divide search stops among the available walkers.

Godot 4.7.2 tested direct encounters at 14 m, group responses, blocked views, simultaneous actions, cancelled charges, saved trails, river families and ranger searches with missing crew members. In 540 scripted sidesteps against elephants, gorillas, chimpanzees and both hog species, 208 timings avoided contact, down from 436 on `b1e4fd7`. Every early sprint still worked in both directions.

The strict Web export verified 5,208 joints. The exported pack reproduced the timing results. Chromium loaded the Pages package, entered the forest and verified two save generations without console errors. The 12 km × 12 km forest, 214.79 m Copper loop, 30-minute day and controls are unchanged. This update adds no assets. The next balance check is a human playtest in the forest. Mac Safari remains unverified.

## Ranger incidents and orb review

[Ranger and wildlife X-rays](docs/screens/orb-models.jpg) · [Both hog models](docs/screens/orb-hogs.jpg)

An attack prompts an immediate response from the surviving crew. Sound starts an investigation. Finding injured or dead restricted wildlife starts a longer local search. A crew that then finds the player in the area gives chase. Full-sized bushes provide cover on foot. The existing HP, bribe and stolen-car rules still apply. Continue preserves search progress and each crew’s wildlife reports.

The yellow orb now follows the center of each animated head. The first connected solid defines that center, excluding hats and horns. Schooling fish use the moving center of the front ring. The ranger keeps the 15% larger yellow orb, and the main disc keeps its radius. Yellow shows **Headshot**. Wildlife red shows **Heart shot**. The top half of the ranger disc is one continuous red area labeled **Heartshot**. The lower half is pink on the left and blue on the right.

The [wildlife gallery](README.md#hidden-wildlife-colors) shows all 128 adult models. The review renders use the original game models and colors. The adult bongo and both ages of the hippo and crocodile use smaller radii to stay inside the centered mesh. Compact models keep overlapping pearls even when the original span was nearly zero.

Godot 4.7.2 checked 40 ranger variants from four angles, all 250 articulated adult and young wildlife models in two poses, and three schooling fish at two phases. The rendered ranger checks verified both popup titles. The strict Web export verified 5,208 joints. Chromium loaded the packaged Pages build, entered the forest and verified two save generations without console errors. Mac Safari remains unverified. The 12 km × 12 km forest, 214.79 m Copper loop, 30-minute day and controls are unchanged.

## Recovering a missing patrol car

The original crew remembers which car it lost. When it returns at midnight, it follows the linked forest trails toward that car and changes course as the car moves. The crew walks the last stretch. A living member must reach the parked car before the crew can reclaim it. A different patrol can reclaim the car by defeating its driver. Seeing the driver starts a chase and leaves the player in control. The **Z** key still takes or parks an available car. Recovered cars stay locked until they leave view.

Continue preserves the route, driver pursuit and recovery. Prior saves without a crew ID can link one stolen car to one missing patrol vehicle. When the original crew is unknown, a patrol can still take back the car by defeating the driver.

Godot 4.7.2 passed all 64 patrol route pairs, a redirected trip across the map, shift changes, save restoration, the on-foot approach, a parked car beside an unrelated group and separate driver defeats by the owner and another group. The route, tracking, day, ride and recovery tests passed again on the exported pack. The strict Web export verified 5,208 joints. Chromium opened the split Pages build locally, entered the forest and verified two save generations with no console errors.

The 12 km × 12 km forest, 214.79 m Copper loop, 30-minute day and controls are unchanged. The crew uses the existing rigs, cars and trails. No new art or temporary assets were needed. A full Mac Safari playthrough remains unverified.

## Ranger crews, patrol cars and midnight

[Ranger health display](docs/screens/ranger-status.jpg) · [Patrol car interior](docs/screens/ranger-drive.jpg)

At midnight, one to three defeated rangers return alongside the survivors. The survivors keep their positions, HP, active effects and car. Only a crew that lost all four members returns together on a randomly chosen road. Continuing the same day or leaving the area keeps defeated members out of action. Each ranger uses the same model while seated and walking.

All 18 equipment items and the **Tab** counter affect individual 100 HP bars. The five color effects, ordinary bleeding and recovery apply independently. Ranger encounters grant no wildlife rewards.

After all four members are defeated, use **Z** beside their car to take it. Use **W/S** to drive or reverse, **A/D** to steer, **Shift** for extra speed and **Z** to park. The car stays separate when the crew returns. If another patrol spots you driving it, they give chase. They have to bring your HP to zero before you return to camp. The usual defeat losses apply and this pursuit skips the bribe.

Godot 4.7.2 passed the health, equipment, calendar, car and counter tests in the source and the exported pack. The tests covered one, two, three and four missing members, same-day Continue, stolen and parked cars, nonfatal contacts and defeat. Native captures used staged encounters. The strict Web export checked 5,208 joints. Chromium loaded the split Pages build locally, opened the map, entered the forest and wrote two save generations without console errors.

The 12 km × 12 km forest, 214.79 m Copper loop and 30-minute day are unchanged. The update uses the existing original rigs and procedural game graphics. No temporary assets were added. The remaining visual check is a playthrough on Mac Safari.

## Hotbar, ranger counters and defeat

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53294269146) of [Pages build 64b1520](https://github.com/ghalysragab-ui/Understory/commit/64b15209653419c25e7c994934185309b164cdae) from [source 3a26bc4](https://github.com/ghalysragab-ui/Understory/commit/3a26bc43ac9d9089d8e0edc041463da6ff73d827). All 13 files retrieved from the Pages branch matched the Chromium-tested ZIP byte for byte. The main and outer trail traversals passed in both directions along with the recovery, clock and weather checks. The public URL returned HTTP 403 twice from this environment. Live playback on a Mac remains unverified.

[Six slots](docs/screens/hotbar-full.jpg) · [Inventory assignment](docs/screens/hotbar-bindings.jpg) · [Patrol meter](docs/screens/park-counter.jpg) · [Uniforms](docs/screens/park-uniform.jpg)

**1–6** selects gear. Repeat a number to put it away. Choose an item in **I** and use a key or click a numbered slot to bind or clear it. **Shift+1–6** keeps the time and weather shortcuts accessible. Older walks populate slots in pack order. Custom assignments persist with the walk.

Each ranger originally had 100 HP, long sleeves, full gloves and a brief animated reaction. The current maximum is 300 HP. **Tab** during a pursuit is a non-weapon counter with any item or free hands. It costs 16% stamina and takes half a second to recharge. Each active member loses 50 HP and withdraws at zero. Firearm effects on rangers and clothing-based damage are outside this update.

A nonfatal contact leaves belongings intact. After a ranger defeat, the player returns to camp with no credits, field gear, supplies, mushroom stock or cargo. The map, vehicle and upgrades, cabin, stored trophies and progression survive Continue. The desk offers a free starter replacement.

Godot 4.7.2 checked the six bindings, the four crew members, recovery after defeat and the free replacement in a real main scene with isolated saves. Native captures use staged equipment, credits and crew. The strict Web export verified 5,208 packaged joints. A clean import of the source ZIP booted for 120 frames. Seven tests ran against the exported pack, including the hotbar, loss, payment and patrol checks.

[Chromium 156 after payment](docs/screens/bribe-browser.jpg) shows the split Pages export served locally. It resumed an isolated saved decision with 12,000 credits, 10 HP and a loaded cart, accepted one 5,000-credit payment and saved a second checkpoint with the same 7,000-credit balance and cargo. One click restored pointer lock. Audio resumed and there were no console errors. No test saves or temporary input hooks are in the export.

## Escalating ranger bribes

[First decision](docs/screens/bribe-pay.jpg) · [Loaded cart after payment](docs/screens/bribe-paid.jpg) · [Second decision](docs/screens/bribe-second.jpg)

A walk starts with a 5,000-credit offer. Each successful payment adds 2,000 to its next price. This uses the final ranger contact as the decision point, preserving the last positive HP when paid. Click **Pay bribe** or choose it with **Tab** then **Enter**. The patrol returns to its car and leaves. You keep your location and cargo. **Decline** is selected by default. Pressing **Esc**, declining or falling short of the price sends the player back to camp, leaving the empty vehicle at the encounter. The loss rules above apply.

Godot 4.7.2 passed the headless and rendered main-scene tests with a staged restricted load and in-memory saves. They covered an older walk, a 4,999-credit balance, a saved open decision, a payment from 12,000 credits, the exact second price of 7,000, insufficient funds at 8,999 and a declined third offer. The UI tests covered a stray click release and both control methods. The forest tests verified the departure and restoration of a paid patrol. UI art is original. The 12 km × 12 km forest, about 138.9 km of trails, 214.79 m Copper loop and 30-minute day are unchanged. The screenshot setup is confined to the tests. There are no placeholder assets.

## Ranger patrols in Ituri

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53291549549) of [Pages build f7f89bf](https://github.com/ghalysragab-ui/Understory/commit/f7f89bf30041e117e93959320c68abf8d8df8ea4) from [source cfee2bc](https://github.com/ghalysragab-ui/Understory/commit/cfee2bcc4a69425a9080651b025a5eaba7bd6567). All 13 files fetched from the Pages branch matched the tested browser ZIP byte for byte. Both public URL checks from this cloud environment returned HTTP 403. Direct playback on a Mac remains unverified.

[Day shift](docs/screens/park-vehicle.jpg) · [Night shift](docs/screens/park-vehicle-night.jpg) · [Four crew members](docs/screens/park-crew.jpg) · [Uniform](docs/screens/park-uniform.jpg) · [Trail](docs/screens/park-trail.jpg) · [Pulse effect](docs/screens/park-pulse.jpg)

[Nearby map](docs/screens/park-map.jpg) · [Desk selection](docs/screens/park-choice.jpg) · [Shortwing](docs/screens/park-shortwing.jpg) · [Browser view](docs/screens/park-browser.jpg)

Eight four-person crews work by day, six by night. I used 06:00 and 19:00 on the existing clock for shift changes. The reserve cars have directional motors, working night lamps, four riders and a shield on each map view within 200 m. Use **M** for the full map. The investigation covers roughly 100 m around the reported spot. Crews drive, park, spread out on foot, search together and return to the car. A search can continue through a save, including the last sighting. A loud event alone does not cause damage. The restricted-species list matches the desk for both forest and river wildlife, including cart and vehicle cargo.

The ranger-only visual effect is a fictional automatic pulse. Each ranger contributes 10 HP per contact before protection, up to four contacts per second. Overlapping contributions count independently. A depleted health bar returns the walk to camp. **F** at the desk opens **Weapons → Longview → Shortwing**, a reversible handgun appearance sharing the Longview slot and finishes. Existing equipment mechanics were unchanged.

The original procedural models use the player's image for colour and silhouette. Uniforms and badges are fictional. Requests for uniform photographs from the parks and Wikimedia were blocked from the cloud environment. The car uses the expedition's motor loop, wheel meshes, steering and terrain alignment. The new electronic cue is synthesized locally. There are no placeholder assets. Native captures use staged crews and equipment. The browser screenshot shows a fresh game.

The 12 km × 12 km world, roughly 138.9 km of trails, 214.79 m Copper loop and 30-minute day are unchanged. Godot 4.7.2 checked water along all eight routes, both directions of the 660.41 m western route for obstructions, and a return to the parked car on real forest terrain. Other roads may still have obstructions. The obstacle course took about a minute to search, excluding travel. Headless and rendered checks covered day and night, standing and crouching by a shrub, interrupted views, the map, cargo, ongoing searches, Continue, recovery and older saves. The first staged encounter was behind a trunk. That spot now tests the obstruction. An open trail tests encounters separately. The packaged game passed a full second of simultaneous contacts with test health replenished each frame.

Godot's strict Web export verified 5,208 joints. All eight checks run against the packaged game passed. A fresh source ZIP imported and booted for 120 frames. The local Chromium 156 playthrough at `/Understory/` passed with two vehicle markers on the minimap, two directional motor loops and zero console errors. Two browser saves retained all eight patrols, including advancing patrol time. Mouse capture, inventory, Moonbell storage and consumption, night vision and resuming play passed. Direct Mac playback is the next visual check.

## Trading, transport and the expanded cabin

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53228834615) of [Pages build d733550](https://github.com/ghalysragab-ui/Understory/commit/d73355060de82e6596a7caf201c61f0a72709165) from [source b7ab888](https://github.com/ghalysragab-ui/Understory/commit/b7ab88822b55f2a35cd30720bac1a0eed606d329). All 13 files retrieved from the Pages branch matched the browser-tested ZIP byte for byte. Both public URL checks from the cloud environment returned HTTP 403. Direct playback on a Mac remains unverified.

[Collector requests](docs/screens/deals-board.jpg) · [A matching trophy](docs/screens/deals-sale.jpg) · [Set prices](docs/screens/deals-parts.jpg) · [Cabin exterior](docs/screens/deals-cabin.jpg) · [18 displays](docs/screens/deals-gallery.jpg)

[Safari cart](docs/screens/deals-cart.jpg) · [Trail truck](docs/screens/deals-truck.jpg) · [Mushroom pouch](docs/screens/deals-pouch.jpg) · [Rushcap](docs/screens/deals-rushcap.jpg) · [Gorilla contact](docs/screens/deals-gorilla.jpg)

**F** eats a cluster. **Shift+F** packs it. Open the inventory with **I**, then press **C** for up to nine of each mushroom. Click or use arrows and **Enter**. Dark red Rushcap adds 30% speed on foot for 60 seconds unless stunned or hauling. The [guide](docs/screens/deals-guide.jpg) includes all seven. In 10,000 lowland test cells, 3,195 had a wild cluster. The weights are 32% Mosslace, 16% each Moonbell, Sunburst and Rushcap, 9% each Emberveil and Duskfold, and 2% Roseheart. Hand-placed sites are separate.

At the landing desk, **Trading** shows three requests for whole trophies and one for a signature piece. Four different buyers pay once each over two elapsed forest days. The offer includes the preservation fee and a premium based on the specific trophy. Selling a mounted trophy frees its shelf. Existing collections qualify. The Black market pays extra for 21 restricted species and their variants, with a higher preservation fee. There are 414 named collectibles including 16 additions. The [economy guide](docs/trading.md#trading) covers the offer breakdown and timing. All rates are fictional game values.

**Tools** offers four wheelbarrow upgrades, then a 5,000 kg safari cart for 9,000 credits and a 10,000 kg trail truck for 32,000 more. Previous tier 6 walks receive the cart. **Z** boards or parks, **W/S** drives or reverses, **A/D** or mouse steers and **Shift** accelerates. Inside the cabin use **F** and [Expand cabin](docs/screens/deals-expand.jpg). Buy 12 shelves for 6,500 credits, then [18 shelves](docs/screens/deals-shelves.jpg) for 21,000 more.

Adult apes now stand sooner and shorten their warning when approached quickly. A gorilla deals 62 HP and a chimpanzee 44 HP before protection. In 120 direct sprint approaches in an isolated glade, contacts rose from 1 to 91. This comparison applies only to that staged approach. Retreat, cover and interrupted approaches remain possible.

The 12 km × 12 km forest, about 138.9 km of trails, 214.79 m Copper loop and 30-minute day are unchanged. This update builds on 66d6604. New art and the motor sound are procedural and original. The images show the running game with staged equipment, encounters, credits and collections. The [vehicle views](docs/screens/deals-vehicles.jpg) show the cart and a loaded truck with the final removable cargo supports. There are no placeholder assets.

Godot 4.7.2 verified the full desk and cabin flow, repeat-sale prevention, rollover, display removal after the frame boundary, legacy saves, pack and cabinet restoration. For all 128 species and four variants at nominal mass and pristine condition on day one, every complete set outpaid the immediate whole offer. The lowest whole request paid more than the set after preservation. Both vehicles reached all three marked supply destinations with cargo. Only the smaller one fit through a 1.51 m test gate. These route tests cover the three delivery paths. A vehicle can still be blocked by obstacles elsewhere.

In a [local browser playthrough](docs/screens/deals-browser.jpg) at `/Understory/`, Chromium 156 saved one Moonbell with **Shift+F** and no active effect. **I**, **C**, then **Enter** consumed exactly one and started 90 seconds of night vision. Audio playback, pointer capture, two save generations and resuming from the pack passed without console errors. The strict Web export verified 246 figures and 5,208 packaged joints. Eight checks passed against the exported pack. A fresh source ZIP imported and booted for 120 frames. Next is visual review on a Mac.

## Luminous mushrooms and recovery after contact

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53224631272) of [Pages build 803bd83](https://github.com/ghalysragab-ui/Understory/commit/803bd83c0de97d6219f6c23f832ac2ebf0980a6f) from [source c0d319f](https://github.com/ghalysragab-ui/Understory/commit/c0d319fe4e297bd5fea17f8e64495463775258e6). All 13 files retrieved from the Pages branch matched the browser-tested ZIP byte for byte. Both public URL checks from the cloud environment returned HTTP 403. Next is a live playthrough on a Mac.

[Six night close-ups](docs/screens/caps-colonies.jpg) · [First pickup](docs/screens/caps-pick.jpg) · [Mushroom guide](docs/screens/caps-guide.jpg) · [Buffalo encounter](docs/screens/caps-stun.jpg)

From the landing, walk about four metres forward and look a little left. Press **F** near a glowing cluster to use it immediately. **/** then **Left** opens the illustrated mushroom page. The first nine colonies have fixed trail locations. Beyond them, the forest grid places stable clusters more often on damp low ground. Harvesting removes only the patch and its glow. Fireflies stay in place. Each patch returns after one forest day.

Moonbell gives 90 seconds of night vision and Emberveil gives 60 seconds of heat vision. **K** ends either and restores the previous goggles setting. For 90 seconds, Duskfold doubles available breath and lets **Shift** in focus slow the world to 20% speed. Mosslace halves footstep noise for 90 seconds. Sunburst restores stamina and suspends drain for 60 seconds. Roseheart restores 20 HP immediately and another 1 HP each second for 30 seconds.

A damaging defensive hit the player survives reduces movement to 32% and prevents sprinting for five seconds, including with a cart or Sunburst. A gentle roll fades away. **B** toggles camera motion. A warning, miss or block leaves movement alone. Crocodile escapes start the countdown when control returns. A direct elephant stomp still triggers rescue immediately. Timers use active play seconds, pause in menus and resume from a saved walk. Old saves open without any pending effects.

The update incorporates eda43aa. The forest remains 12 km × 12 km with about 138.9 km of trails, a 214.79 m Copper loop and a 30-minute day. The mushroom shapes, patterns, halos and guide icons use original procedural geometry, shaders and drawing code. No temporary art or additional third-party assets.

Godot 4.7.2 passed 17 gameplay checks and the clock test. The mushroom tests checked all six actual pickups, 201 distant clusters, one-day regrowth, stacking, expiry during focus, save validation and Continue. The contact tests covered all forest defenders, both river encounters, blocked hits, the motion toggle, cart movement and recovery. Rendered checks confirmed the HUD after a buffalo hit, the guide, powers and patterns at dusk and night. The strict Web export verified 246 figures and 5,208 packaged joints. Eight checks passed against the exported game pack, including all three new test suites. A clean copy of the source ZIP imported and ran for 120 frames.

[Chromium 156 browser captures](docs/screens/caps-browser.jpg) show the locally served Pages build at spawn, at the first prompt and after pressing **F**. The browser stored Moonbell and removed its patch in an automatic save. Pointer capture, audio output, opening the pack, returning to play and two local save generations passed with no console errors. Mac and Safari playback still need visual review.

## Four body colors and one separate yellow orb

The [updated X-ray](docs/screens/inner-zones.jpg) shows the four body colors meeting at the center. The separate yellow orb grew another 15% in radius. The main body orb and the connecting pearls retain their dimensions and positions. The yellow orb and pearls still share one ×3 result at the normal timed rate. The three schooling fish species had only a central yellow zone, so they now have four colors.

Godot 4.7.2 checked 17,256 interior points and all four sectors on 250 animated models and three shoals. Comparing two poses per model against 982a11f confirmed the separate orb grew in place and all 9,794 sampled pearl transforms stayed identical. The source and exported game pack passed the geometry, roster, input and scoring tests. River encounters, camera zoom, saves and the clean source archive also passed their checks.

Chromium 151 loaded the split Pages build locally under `/Understory/`, entered the forest and wrote two save generations without console errors. Mac and Safari playback remain unverified. The 12 km × 12 km map, 214.79 m Copper loop, WASD movement, mouse look and P to save are unchanged. The illustration uses the existing models with no new assets. Next is visual review on a Mac.

## Ituri field map and wildlife responses

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53220115751) of [Pages build efe8be6](https://github.com/ghalysragab-ui/Understory/commit/efe8be6db275857a06a88d7fd8f3113f158da90c) from [source e942503](https://github.com/ghalysragab-ui/Understory/commit/e9425038147a66990160e4429b43612b06e42315). All 13 files fetched from the Pages branch matched the browser-tested ZIP byte for byte. Two public URL checks from the cloud environment returned HTTP 403. Direct Mac playback remains unverified.

[Forest map](docs/screens/stands-forest.jpg) · [Two saved points](docs/screens/stands-pins.jpg) · [Warning display](docs/screens/stands-elephant.jpg) · [Back at the landing](docs/screens/stands-camp.jpg)

Press **M** on foot or in the pack. Select a named location or use **2** for Nearby. Drag or use the arrows, scroll to zoom and click to leave a label. **H** marks your position. **Tab** cycles through notes, **R** renames and **Delete** asks for confirmation. A walk keeps 32 notes of up to 28 characters. Earlier saves start with an empty list. **N** toggles the minimap and **F4** now mutes sound. **F1** still opens the level 65 field atlas.

Crouching lowers the visible silhouette. Each nearby animal sees a different amount of cover according to plant height and sightline. In the controlled coffee bush case the cover score was 0.93 crouching and 0.22 upright. These are sight reductions for that particular plant and angle. A footfall on boards, dry leaves or water can still carry beyond the same step on sand. Rain and wind mask footsteps. Detection also changed for fish and large river residents.

A pursued adult chimpanzee or Grauer’s gorilla can interrupt escape to warn and rush. Adults watching young prefer an unobstructed approach. Forest buffalo, giant forest hogs, red river hogs and olive baboons sometimes hold their ground. The forest elephant raises its trunk, charges along one bearing, then lifts and plants a forefoot. A landed stomp immediately returns the player to camp with 50 HP, including when wearing both protective items. Backing away, an obstructed route or clearing the planted foot can prevent contact.

The inherited growth curve drives weight and HP through adulthood for 123 forest and five river species. Health now scales below 100 g and above 3,000 kg. The elephant multiplier triples health after the existing size bonuses. One test elephant went from 263 kg and 431 HP through 1,703 kg and 684 HP to 3,311 kg and 840 HP. Old swimmer records retain their remaining fraction when their earlier maximum exceeds the new value.

The update incorporates source 6bbdf56. The 12 km × 12 km terrain, roughly 138.9 km of trails, 214.79 m Copper loop and 30-minute clock remain unchanged. All new graphics are drawn in Godot from existing assets, route data and geometry. No new third-party or temporary art.

Godot 4.7.2 verified five ages and two builds for all 128 species, the adult plateau, approach and retreat, selection between adult defenders, interruption, a blocked charge, a clean stomp, recovery and save restoration. The map tests cover pointer and keyboard controls, typed labels, deletion and slot isolation. The four linked images are staged 1280 × 720 renders of the running game. The strict Web export checked 246 figure builds and 5,208 packaged joints.

The clean source archive booted and the exported pack passed nine checks, including the map, stealth and the elephant contact sequence. Chromium 156 loaded the split Pages archive under /Understory/ on a local server. The browser saved “mist camp” at a point 39 metres away, displayed a 3,219.58 kg elephant with 832 HP, wrote two save generations and restored mouse capture after the map and pack. Audio was active and the console reported no errors. This Linux software-rendered run does not measure Mac performance. Visual review on a Mac is next.

## Adjustable game camera zoom

The ten gun designs now have [four different zoom menus](README.md#adjustable-zoom). Press **E** to focus and scroll or tap **↑ / ↓**. The [lower-right selector](docs/screens/zoom-choices.jpg) highlights the current magnification. The [desk](docs/screens/zoom-menu.jpg), pack and workshop list the available choices. Each design remembers its last setting. Older saves default to the lowest zoom for each item. Switching equipment, returning from a menu and loading a save restore the ordinary view. The field camera, bows and encounter scores remain independent.

Godot 4.7.2 measured all 24 magnifications on the ten designs, including the 2× to 8× jump. The packaged game passed the same zoom test with wheel, keyboard, per-item memory, invalid saves, Continue and photo mode. Rendered checks at 1152 × 648 covered the shop, pack, workshop and all four steps on Cloudbreak. The new designs now move the held artwork clear of the circular view. The Web export verified 5,208 joints. No new external assets. The 12 km square map and 214.79 m Copper loop remain unchanged. Mac and Safari performance checks are still open.

## Previous release · Atlas unlocks and wildlife recovery

The [12 new designs](docs/screens/atlas-unlocks.jpg) bring the roster to 18. Each has its own game stats, price, painted details, signature colors and saved upgrades. They share the original six control and animation styles. Open **I → A → Levels** to find [unlock milestones](docs/screens/atlas-progression.jpg) through level 65. Completing the Copper loop and claiming the level 2 reward makes Reedwing affordable with the starting wallet. At the trading desk, use the [Weapons pages](docs/screens/atlas-shelf.jpg), mouse wheel or Page Up and Page Down. **I → Tab** switches between two equipment pages with 24 slots in total. The separate game bag gains two more slots at each of levels 53, 58 and 63.

Both [yellow orbs](docs/screens/inner-zones.jpg) are 15% larger than in the previous build. The main body volume, pearl sizes and strand positions stay fixed. Yellow still grants a single ×3. All 128 species use their individual weight for a 10% HP increase at or below 95 kg and a 20% increase above it. The two increases never stack. Ordinary bleeding runs at half the old rate and stops after 12 simulation seconds if the animal still has HP. Another ordinary hit resets that window. Active colored effects keep their rates and durations, even after a normal hit. Older saves lack a color flag, so previously active timers finish on their saved schedule.

Godot 4.7.2 checks covered every level lock, 648 equipment configurations, 144 painted looks, both inventory pages and a full save generated by the previous release. The old pack layout, upgrades and claimed rewards survived a move to the 24-slot save. Geometry tests covered 250 rigs in two poses and 9,794 pearls. A separate comparison of 76,032 simulated timers across the roster matched the intended rates and recovery windows. The exported game passed 12 checks, including forest and river encounters, new equipment, level 65 Continue and the five hidden colors. The Web export verified 5,208 joints. A local Chromium run opened the game, browsed the desk, changed inventory pages, viewed levels and saved with no console errors.

The map remains 12 km square with 138.9 km of trails and the 214.79 m Copper loop. No new external game assets. Mac and Safari performance still need a device check.

## Previous release · Smaller orbs and lower damage

The [main body orb, yellow center, extra orb and pearls](docs/screens/inner-zones.jpg) now measure 80% of their old size along each axis. The two orb centers stay fixed relative to the model. The strand uses more pearls to keep them connected. The main shape on linked models and the three schooling fish species also uses the smaller scale.

All six weapons have 25% less power after upgrades and other settings. The trading desk and workshop show fractional values. Yellow now gives ×3 once per event. Together the two changes reduce immediate yellow damage by 43.75% for the same configuration and input. The other immediate multipliers and all timed multipliers are unchanged.

Godot 4.7.2 checks covered all 216 configurations and 3,888 before-and-after results. Geometry comparisons covered 250 models in two poses. All 9,794 pearls and their overlaps passed. The save format, controls, 214.79 m Copper loop and 12 km square map are unchanged. No new external assets.

## Previous release · Yellow orb and pearl effects

The extra yellow orb and each solid connecting pearl in the [X-ray view](docs/screens/inner-zones.jpg) now give the same ×4 immediate effect as the central yellow region. The timed rate stays at ×1. The game reports one color per event and yellow wins overlaps. The halo, empty space and passive observation give no bonus. The two views share the animated shapes with no extra meshes in the live scene. The three schooling fish species have no extra ornament and keep their previous layout.

Godot 4.7.2 tested both ages in two poses on 250 rigs. All 5,374 pearl samples passed after widening overlaps on steep arcs. The input test isolated the extra orb and a pearl separately. Both activated the yellow HUD and a single ×4 result with the usual timed rate and cooldown. The exported pack passed both yellow tests, all three original zone tests, encounters and river access. The standard Web export verified 5,208 joints. The [Pages packaging step](docs/VERIFY.md#split-the-web-export-for-github-pages) reconstructs the same game from three parts.

No changes to controls, saves, the 214.79 m Copper loop, the 12 km square map or the trail network. No new art assets. Mac and Safari performance still need a device check.

## Previous release · Hidden wildlife colors

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53197702323) of [Pages build 52525c4](https://github.com/ghalysragab-ui/Understory/commit/52525c4199f4e64d86d921bb2fae648867cabd75) from [source 9ac8a14](https://github.com/ghalysragab-ui/Understory/commit/9ac8a14ed4f2667c6e59cfe55837ac76cc3f1e39) on codex/first-walk. All 11 exported files matched the retrieved Pages branch. Two direct checks of the public URL returned HTTP 403 from this environment.

[Godot X-ray render](docs/screens/inner-zones.jpg) · [Normal view](docs/screens/natural-coat.jpg) · [Result message](docs/screens/inner-result.jpg) · [Color multipliers](README.md#hidden-wildlife-colors) · [Previous release](https://github.com/ghalysragab-ui/Understory/commit/75facb600e923315ed8926bba1aa39951e318bac)

Removed the scattered paint and per-animal layout rolls. Natural coat and scale shaders are back. Four connected regions surround a yellow center in a single hidden volume fitted to the model. A shared shape follows each animation and adapts to the slope and taper of the mesh. The normal primary action uses one multiplier on the existing result. The base value applies outside. The yellow center multiplies the immediate result by 4, red by 2.5, pink and blue by 1.25, and mint by 1.1. I chose twice the usual damage rate over time for red, pink and blue. A repeat event recalculates the rate without stacking the multiplier. Saves, progression and the roughly 138.9 km of trails across the 12 km square map are unchanged. The Copper loop plan is 214.79 m. No new external assets.

The 1800 × 1400 X-ray illustration uses the three game models with translucent materials. An early render showed the gorilla’s volume extending outside its silhouette. The game now samples the mesh profile and caches the fit. A string of small yellow orbs joins the two shapes in the illustration. The chain and the separate light are decorative. Only the middle of the main volume gets the yellow bonus. Normal play has no X-ray overlay.

Godot 4.7.2 checked 17,256 interior samples for five connected colors, with 480 in the center. All five registered on 250 animated rigs across two ages and on three shoals at two swimming phases. A separate walk test used the normal input on a gorilla and all five river species. The staged 1152 × 648 renders above show the natural materials and result message. The Web export verified 5,208 joints. The packaged game passed the zone, roster, encounter, controls and river checks. The stronger timed effect changed one recovery fixture, so the test now starts with a smaller event and checks both recovery and delayed completion. A fresh source import booted. Chromium 156 on Linux ran the local Web ZIP under the repository path, showed an okapi with natural markings, played audio, wrote two save generations and released and recaptured the mouse with no console errors. Safari and Mac performance remain untested. Next up is visual review on Mac.

## Breaking free at the river

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53177754384) of [Pages build 67406d7](https://github.com/ghalysragab-ui/Understory/commit/67406d7d692a9d8af1ce106388ee4a99ffa5b7f4) from [source d64842b](https://github.com/ghalysragab-ui/Understory/commit/d64842b6a239e64cf007b1721d75a8d0e37ce966). All 11 files fetched from the Pages branch matched the tested ZIP byte for byte. Two direct checks from the cloud environment returned HTTP 403. The browser run used the locally served export.

[Struggle](docs/screens/escape-struggle.jpg) · [Back on the bank](docs/screens/escape-bank.jpg) · [Twelve large loads](docs/screens/escape-loads.jpg) · [River health](docs/screens/escape-hp.jpg)

An unblocked crocodile grab takes up to 30 HP. Protective clothing still helps. **Tap X eight times in four seconds** to escape. The countdown pauses when the game loses focus and ignores key repeat. A success returns the player to the original position with their remaining health, even at 1 HP. A timeout pulls the player under and sends them to camp with 50 HP. A save made after the last tap preserves the escape even if the tab closes during the release animation. Earlier interrupted struggles use the camp checkpoint.

The five river species now use the same mass curve, variable encounter score and timed health updates as the forest animals. The revised guide lists no HP or endurance ratings for those species. The game uses the midpoint of the normalized endurance scale for missing entries. Existing saves retain the previous HP loss and recovery dates. Streamed-out animals cannot award a catch remotely. The workbook and plant values did not change.

Twelve large mammals join the Nile crocodile with articulated loads. Heads and limbs respond to the wheel and settle when the cart stops. Young animals that fit the tray stay inside. Oversized or stacked loads still scale down for visibility. Collision boundaries and weight limits stay unchanged. The 12 km square forest, about 138.9 km of trails and 214.79 m Copper loop plan are unchanged. No new third-party assets.

Godot 4.7.2 checks covered both age classes of all 128 cargo models, suspended parts on twelve new species, all five river species across saves and trades, forest encounters, the live lunge, quick taps, key repeat, last-tick escapes, protection, timeout and interrupted saves. The stills above are staged Godot renders. The strict Web export verified 5,208 joints. The exported pack passed controls, cargo, both river scenes, river ecology and forest encounters. The source ZIP booted after a clean import. The Web ZIP ran under the repository path in Chromium 156 on Linux with audio, mouse capture, cart sprint, two save generations and opening and closing the pack. The browser reported zero console errors. Safari and Mac frame rates remain untested.

## Along the water’s edge

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/53107836308) of [Pages build cfe08cd](https://github.com/ghalysragab-ui/Understory/commit/cfe08cda135481dd16f9c2b609d9793808102ea7) from [source 471c4c0](https://github.com/ghalysragab-ui/Understory/commit/471c4c0d8a9389daee3a9a1ec4cc09c82281329e). All 11 files on the fetched Pages branch matched the Web ZIP byte for byte. The public URL returned HTTP 403 from the cloud network on two attempts. Browser verification used a local server with the same exported files.

[Loaded cart](docs/screens/current-cargo.jpg) · [Sprint meter](docs/screens/current-sprint.jpg) · [Deep water](docs/screens/current-water.jpg) · [River HP](docs/screens/current-hp.jpg) · [Crocodile grab](docs/screens/current-river.jpg) · [Round glass](docs/screens/current-glass.jpg)

Press **Z** near the wheelbarrow, then hold **Shift** as you move. The sprint meter below HP refills faster at rest. The loaded barrow test measured 4.65 m/s empty and 4.18 m/s with 138 kg, below the 6.3 m/s foot sprint. Taking the Storm gap supply route with Shift cut the simulated trip from 50.3 to 36.5 seconds, including exhaustion and recovery.

The staged adult Nile crocodile kept its saved size, spanning 3.2 m across the cart with its tail bent. The head and tail sway independently and settle when parked. Very large or stacked loads still scale down to keep the route visible. Overhangs are visual. The collision footprint stays the same. Small cargo rides on a raised liner.

This earlier release introduced size-based HP and a 36-point river event. The later [escape update](#breaking-free-at-the-river) replaced that fixed score and the automatic camp rescue on contact.

The new water treatment fades into the original reflections by 14 m. Three existing focus styles now have circular painted glass on **E**. This change is cosmetic. The 12 km × 12 km forest, about 138.9 km of trails and the 214.79 m Copper loop plan are unchanged. No new third-party assets.

Godot 4.7.2 ran both directions of the Copper and outer trails, all three supply runs at both paces, the five river encounters, the interrupted rescue and the field camera assignments. The Web pack passed the controls, endurance, cart motion, cargo clearance for both age classes of all 128 species, HP, rescue and lens tests. The strict export verified 5,208 joints. The source ZIP booted from a clean import. The six pictures above are staged renders from the game. In local Chromium 156 the unpacked Web ZIP reached the landing, moved the barrow with Shift, wrote two save generations, released and restored mouse capture around the pack and produced audio. No console errors. This software-rendered Linux test does not measure Mac frame rate or cover Safari.

## Field atlas and six wheelbarrow tiers

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/52958348413) of [Pages build 3b7fbf7](https://github.com/ghalysragab-ui/Understory/commit/3b7fbf7d4a3f239a2ca4650c83629b0812ca936c) from [source 36c67e1](https://github.com/ghalysragab-ui/Understory/commit/36c67e1829667e1b3cc558e6e0f01e1ffd14d702). All 11 remote Web files matched the tested ZIP. The public URL returned HTTP 403 twice from the cloud environment. Browser verification used the matching package served locally.

Start at the landing with **I → A** or **F1**. The [field atlas](docs/screens/atlas-trails.jpg) has eight walks and 26 observations on the existing 12 km square map. The first three [Copper loop markers](docs/screens/atlas-walk.jpg) cover about 35 m from camp in straight lines. The final Crown traverse extends about 3.1 km via Amber Gorge. Each observation saves separately. Pause or switch routes to come back later. A delivery takes precedence until the crate reaches the post. Night, dawn and shower observations use the shared clock and the weather at the player.

Completing a route adds an enamel medal [above the cabin trophies](docs/screens/atlas-medals.jpg). Repeat walks on later dates pay 40%. All three posts now accept one order a day with a rotating resupply bonus. Six [Folio assignments and four-species Light sets](docs/screens/atlas-lights.jpg) extend the album. Only the original six Walk prints appear on the cabin cabinet. Each new set reuses four frames. Save favourite JPEGs before replacing them.

The [level book](docs/screens/atlas-levels.jpg) runs to 50 with ten titles and a one-time credit grant per level above the first. Existing XP qualifies. Carry and drag limits still peak at level 31. Later ranks add up to twelve more slots. The [workshop](docs/screens/atlas-workshop.jpg) adds five unlockable finishes for all six gear styles. The changes to these items are cosmetic. Equipment performance and health values are unchanged.

The [Tools counter](docs/screens/atlas-cart.jpg) sells five successive upgrades. Loads are capped at 150, 300, 600, 1,200, 2,200 and 5,000 kg across four places. A prior unrestricted cart receives the final tier. An existing excess load may be delivered, but that exception cannot be refilled. In a migration test a moving 9,000 kg cart saved by b6125b3 retained its three items and 790 credits. Unloading reduced the exception and finally closed it. See the [field guide](docs/trading.md#field-atlas) for costs and controls.

Godot 4.7.2 checked the reward curve, route gates and resets, terrain heights, 12 delivery payments, repeated photography sets, paint thresholds and save recovery. The exported pack [streamed all 26 locations](tests/test_atlas_sites.gd) with the real player grounded, every checkpoint recorded and eight medals in the final save. A separate main-scene test staged the three Copper loop stops and verified contact, crouching, a medal, one claim and Continue. The delivery test drove the first three supply runs and staged a repeat order. The cabin image shows all eight medals staged alongside furniture and trophies. The release Web ZIP was served at the Pages subpath in Chromium 156 on Linux with software WebGL 2. The browser test started a walk, ran while crouched, saved both generations, opened the pack and atlas, switched to Levels, started a trail and recaptured the mouse after F1. The audio meter recorded output and the console reported no errors. A fresh source archive imported and booted. The Web pack also loaded the old moving barrow save.

Safari on macOS and the complete outer walk still need a continuous human playthrough. Next, compare time spent on the long routes with what a player can earn on foot near camp.

## Observe and hunt every species

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/52951728111) of [Pages build c90518c](https://github.com/ghalysragab-ui/Understory/commit/c90518c9785a6fc62d8727ac9f3f81b29a19ef37) from [source b6125b3](https://github.com/ghalysragab-ui/Understory/commit/b6125b36532e181324f36c7c21bfb1c125626c43) on `codex/first-walk`. The 11 retrieved branch files matched the tested Web archive byte for byte. Two direct requests to the public address returned HTTP 403 from the cloud environment. The browser check used those files served locally at the Pages path.

Open **O** and search all 128 species together. Each page now says **Observe & hunt**. An uninterrupted look reveals the notes for zero XP. A completed hunt adds the species to **Hunted** and keeps it in **Seen**. The six **Preview** species still need developer placement. Both actions work once they are present.

[The complete journal](docs/screens/journal-every-species.jpg) · [Hunted river entries](docs/screens/river-journal-hunted.jpg) · [River hunt in progress](docs/screens/river-pursuit.jpg) · [Five cabin miniatures](docs/screens/river-specimens.jpg)

The research file previously assigned 119 species to observation and three to contracts. It now lists both actions for each of its original 122 entries. All 123 forest species, including the later gorilla, already supported both in play. The separate [river population](docs/river-life.md#river-log) now supports both too. **R** in the journal still opens its five entries and retains the day and position of each first sighting, including on older walks.

This release introduced a timed interaction for the Congo tetra, African tigerfish, Peters’ elephantnose, hippopotamus and Nile crocodile. Individual HP has since replaced the timer. After a catch, follow the gold diamond to your bank and press **F**. The same size, capacity and pricing rules apply. Heavy loads above 150 kg need the upgraded wheelbarrow. A catch stays out of the live group across travel and Continue until the population refills. The five species add 17 collectible designs. The 12 km × 12 km map and about 138.9 km of trails are unchanged. No new third-party assets were used.

Godot 4.7.2 verified the combined catalogue and journal filters, both age groups for the new field and cabin figures, the river families, trade and save compatibility. The [main-scene test](tests/test_river_access.gd) stages the camera and river animals, checks cancellation and loss of sight, then follows each species through collection and delivery. It also checks first and repeat XP, Continue and population recovery. The first pass exposed a blocked pickup at the waterline. Bank placement now checks for room beside trees and rocks. The rendered controls guide also exposed a footer overlap which is fixed.

A separate check found that the rescue flag could outlast its four-second message. River interactions now resume as soon as the message expires. The final Web pack passed the rescue, river, controls, journal, specimen, encounter and market tests. The strict export checked 5,208 joints. A clean source archive matched 890 tracked game files and booted successfully. All 11 Web files matched the export. Chromium played the locally served Web archive, saved two generations and opened the journal, searched for Nile crocodile, switched to the river log and returned to play with pointer capture and sound. No console errors were reported. Mac Safari and all possible free-roaming encounters remain untested.

## Animated trail marks

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/52856281341) of [Pages build 76b01be](https://github.com/ghalysragab-ui/Understory/commit/76b01bec9b21a860052c11455186a03b0a40b5f7) from [source 2093c62](https://github.com/ghalysragab-ui/Understory/commit/2093c62) on `codex/first-walk`. All 11 files fetched from the published branch matched the tested Web ZIP byte for byte. Two requests to the public URL returned HTTP 403 from the cloud environment. The browser test used the same files served locally under the Pages path.

A small red mark stays on the moving coat, scales with the figure and follows it into a resting pose. A folded wing carries the colour until it opens again. Nearby drops fall from that spot and leave a stain on landing. The canopy, perched wildlife and the drop source now use the same wind phase. Existing trail lifetimes and the encounter score, health and recovery rules are unchanged.

[Watch a red river hog walk past the landing](docs/screens/animated-trail.webp). This staged clip uses the exported meshes in Godot’s Compatibility renderer. The camera follows the animal to make it easier to see when each drop separates.

The current trail stores one spot per animal. A later mark replaces it. If the centre of the view falls into a gap in an already selected silhouette, the colour goes on a nearby visible piece. Older saves without a stored location keep their trails and use a central fallback. Recovery clears the coat but leaves each ground mark to age independently.

The [automated visual checks](docs/VERIFY.md#check-animated-trail-marks) cover all 123 species in the forest encounter system at both ages. The separate river residents and background shoals do not participate in this system. The tests compare two rendered frames per model, move each figure and check its drop path, save data, independent copy, fall and resting mesh. All 50 bird and bat figures also fold and reopen their wings. A separate test stages a red-tailed monkey and a red river hog in the main forest scene and continues an in-memory save. These checks sample poses and views. They cannot cover every combination of motion, vegetation and lighting.

The submerged-root test also exposed a swimmer repeatedly reversing a turn in the previous release. Swimmers now remember the obstacle while turning. The original test passes without changing its threshold. The 12 km × 12 km map, about 138.9 km of trails, controls and assets are unchanged. No new third-party content is needed.

Godot 4.7.2 Compatibility passed the 246 clean and marked framebuffer comparisons on the source and again on the packed Web meshes. The packaged scene passed the trail, save, fall, recovery and submerged-root tests. The strict export verified 5,208 joints. The 884 tracked source files and all 11 Web files matched the packages. A clean source extraction imported and booted. Chromium on Linux started the Web ZIP under `/Understory/`, entered the forest, captured the pointer, played audio, moved and saved two generations with no console errors. Mac and Safari playtesting remains open.

## Fieldwork and the first supply routes

[Play this update](https://ghalysragab-ui.github.io/Understory/). [GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/52765106433) of [Pages build 23e3c68](https://github.com/ghalysragab-ui/Understory/commit/23e3c688751c6b515c725bfce231da78b4137539) from [source 7e0023f](https://github.com/ghalysragab-ui/Understory/commit/7e0023fe5c375de806afa9f391422ff0e9acdde7). All 11 files retrieved from the Pages branch matched the tested Web ZIP. The cloud network returned HTTP 403 twice for the public URL. Chromium opened a clean copy of the published files served locally at the same `/Understory/` path. It started a new walk with keyboard input, captured the mouse, ran in a crouch and wrote both save generations with no console errors. A Web Audio meter measured output at the landing and during movement.

### On this walk

Each new or existing walk gets a free **150 kg, four-place wheelbarrow**. Earlier purchases retain the reinforced cart, its position and its load. Press **Z** to take the handles or park. Walk at 2.55 m/s, hold **C** for a quieter 0.88 m/s crouch or add **Shift** for a low 2.05 m/s run. An upright sprint remains 6.30 m/s. All four gaits affect footfalls and wildlife hearing.

The forest still covers 12 km × 12 km with about 138.9 km of trails. The copper path now goes around the cabin’s south wall. It measures 214.79 m in plan. In a controller run on the terrain it took 84.52 s forward and 84.53 s in reverse. The outer loop measured 730.4–730.6 m on foot. The 1.45 km circuit and 30-minute calendar remain available.

* Choose **Runs** at the desk for three [supply deliveries](docs/screens/supply-run.jpg). Move the cart to each lantern and press **F**. The routes carry 45, 92 and 138 kg and award a total of 140 credits. A stocked post gives one free bandage per forest day. The local map shows whether a refill is ready. The desk can recall an empty cart.
* Follow the gold camera to Mbau Hall. **Enter** raises the camera, the wheel and arrow keys control zoom and a click takes the picture. Press **F** with the camera raised to see your last print. Put it away with **Enter**. **I then F** opens the [album](docs/screens/fieldwork.jpg). Press **F** at the trading desk to file prints.
* [Six permanent assignments](docs/screens/photo-safari.jpg) pay 335 credits in total and fill the [cabin cabinet](docs/screens/field-cabinet.jpg). Filing the third print unlocks 4.5× magnification and the sixth unlocks 6×. A daily walk rotates among eight destinations. One additional free frame holds the latest unassigned photo. Each save keeps up to eight 480 × 270 JPGs capped at 40 KiB each. Click a print in a Web browser to download it. Only the shutter reads the framebuffer. Photos do not award journal XP.
* The [wildlife portraits](docs/appearance.md#eyes-and-faces) show new eyes, lids, highlights, ear contours, muzzles and bill markings. The pass covers adult and young models of 123 species and the two large river species. No new external assets or placeholder art were added.

See [the controls](docs/screens/field-guide.jpg) or press **/** in the game. [The fieldwork guide](docs/trading.md#fieldwork-at-the-landing) lists fees, the two types of assignments and the rules for parking and restocking.

### Verification

Godot 4.7.2 Compatibility passed the [fieldwork and supply route checks](docs/VERIFY.md#fieldwork-and-supply-routes). The controller pushed loaded carts from the landing in 11.4, 31.1 and 58.7 simulated seconds. Tests checked pickup and delivery distances, cancellation, a mid-route save, daily supplies, backup saves, the cabin entrance and return path, old purchases and a full new album. The route was adjusted around a rocky shoulder on Ginger Trail. The headless walk completed both loops in both directions, including the clock and weather checks.

Rendered tests used the actual game cameras. Staged portraits and supply stops show the artwork. The separate driving test uses movement and collisions. The photo test uses a staged gorilla and hornbill, the resident Reed Pool pod, two location views and local rain. The two new camera lenses, all six payments and the full cabinet persisted on Continue. The wildlife pose fingerprint matched across 31,488 poses and 666,624 joint samples. Across both age stages together, vertex count fell 3.7% and triangle count fell 6.2%. Some individual models gained geometry. These counts measure model complexity. Frame rates depend on the device.

The release export checked 246 forest figures and all 5,208 packaged joints. A clean extraction of the source ZIP imported and booted. Its 882 tracked game files and the 11 Web ZIP files matched the working game and tested export. Chromium 156 with WebGL 2 opened a copied three-slot save at 640 × 360. Slot three took a photo and downloaded a 480 × 270 JPG while both earlier slots remained byte-identical. With zero credits, the player loaded a free 45 kg crate through the Runs tab. [After restarting the browser](docs/screens/fieldwork-browser.jpg) the job, route and crate returned. The downloaded photo matched the original bytes and neither session reported console errors.

A separate recovery test against the clean source ZIP filled all eight album entries in three walks and kept two generations per walk. The six encoded records used 2,155,808 characters in this test. Truncating the newest record in the middle slot restored its previous balance, delivery and unpaid pictures. Actual storage needs depend on the player's collection and world state.

A continuous headless walk during development traversed 4,011 m in one 1,800-second forest day, using all four gaits. It registered 5,152 steps, 405 water contacts, 12 visits to fieldwork and 126 in-memory saves with no stalls or errors. This run used the corrected cabin route and preceded the final delivery and portrait edits. The final release data passed seven checks run directly against the packaged `index.pck`, including all three delivery routes, six photo assignments, starter cart and slot recovery.

### Review

The Linux cloud renderer cannot establish Mac frame rate or Safari compatibility. The next review is the existing save in the player’s usual Mac browser, with attention to crouch movement, route markers, portraits and the first delivery. The source branch is `codex/first-walk`. No merge to `main` is included.

## Web rendering

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/52754121276) of [Pages build 6b2cc7f](https://github.com/ghalysragab-ui/Understory/commit/6b2cc7fbc9ff42497c488064b3f3b850c31d6bc7) from [source ee3a6fe](https://github.com/ghalysragab-ui/Understory/commit/ee3a6fea3b75cbe9e738bfb7e504366b54e98eff). All 11 files fetched from the Pages branch matched the tested Web ZIP byte for byte. Direct requests to the public URL from this cloud environment returned HTTP 403, so browser playtesting used the local export.

The Web build skips a separate depth pass over opaque objects. The main pass still tests depth, and native builds retain their original settings. The minimap draws only marks that can reach the scrolling window and transforms the local section of the river. The full atlas is unchanged. The landing, trading desk and rain now share identical vertices within each mesh.

The 12 km × 12 km forest, 212 m inner walk, 1.45 km core circuit and 138.9 km of expedition trails remain intact. The update keeps the same resolution, antialiasing, shadows, lighting, vegetation, weather, animal simulation, save format and controls. No new assets or dependencies were added.

### Browser comparison

Two pairs of instrumented Godot 4.7.2 Web builds ran the same [six trail views](docs/screens/rendering-web.jpg) at dusk. Each fresh Chromium 156 session ran one warm-up lap and three timed laps at 960 × 540 on High with seed 61283. The first pair started with [the previous version](https://github.com/ghalysragab-ui/Understory/commit/c483fcdf65a1a4ab3f639a038a540df1e7173ef0). The second reversed the order. Each measurement waited for a one-pixel readback after drawing. Full screenshots were taken outside the timed laps.

| Across 36 frames per build | Previous | Updated | Change |
|---|---:|---:|---:|
| Median WebGL draw calls | 1,607.5 | 1,083 | −32.6% |
| Median frame time | 2,758.65 ms | 2,089.45 ms | −24.3% |
| 95th percentile frame time | 3,788.0 ms | 3,179.6 ms | −16.1% |
| FPS from median frame time | 0.362 | 0.479 | +32.0% |

The cloud host used Mesa llvmpipe on Linux, rendering on the CPU. Host load varied. Median frame time improved in five views and rose 3% on the sunlit trail, with only six measurements per view per build. The browser's draw counts include passes that Godot's counter can omit. These timings measure a sequence of camera poses. Mac GPU performance and continuous play still need a separate check. Press **H** while walking on High to see FPS and Godot's draw count.

### Release checks

The six WebGL images matched pixel for pixel. All 36 pairs of timed frames had identical visible and shadow primitive counts. [Mesh and capture checks](docs/VERIFY.md#compare-rendered-frames) confirmed the landing, desk and rain still have the same triangle data. Headless checks passed for the minimap, glow, clock, foliage interaction, wind, climate, surface lighting, title screen, weather edits and lodge. The export verified 5,208 joints. The source ZIP matched all 862 tracked game files and started from a clean import.

Godot's desktop Compatibility renderer also compared the exported game packs with the Web depth setting applied to the updated build. All 15 comparisons matched pixel for pixel, including the six route views, dawn, noon, dusk, night, wind, bending leaves, river, heavy rain and Low. In the local browser the unmodified release resumed slot 3, locked the pointer, displayed the FPS overlay and saved again without changing either other slot or logging browser errors.

## Wildlife performance

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/52637396376) of [Pages build 48e743f](https://github.com/ghalysragab-ui/Understory/commit/48e743fbb7f5c5e800e9d1c899a93af34ee78881) at the play link above. All 11 files fetched from the Pages branch matched the tested Web ZIP. Direct requests to the public URL from this cloud environment returned HTTP 403, so the browser checks used the local export.

This update stays in Godot 4.7.2 and GDScript. Short animals can rule out blocked routes earlier. Every accepted path still clears the original body and foot checks. A search reuses each candidate’s priority until its cost changes, and animals share the fixed endpoints of a tree’s branches. The rigs reuse wingbeat calculations and skip unused swing calculations for planted feet. Territory searches keep an ordered list of nearby sites, checking exact distances each time and accounting for returning groups, newly registered sites and the map boundary.

The 12 km × 12 km forest, routes, graphics settings, controls and save format are unchanged. No new assets or runtime dependencies were added. The simulation keeps the same update rates, decisions, population limits and activation distances.

### Browser measurements

Eight paired Chromium 156 runs compared [the previous source](https://github.com/ghalysragab-ui/Understory/commit/d06ec481206be27ec45c57d20c75e9c255e7cdda) with [the GDScript changes](https://github.com/ghalysragab-ui/Understory/commit/231d6edec749cea8aa1f1b47003e591ce6c73173). The Web builds repeated the same animal movements and reactions. On the sprint, mean elapsed time improved in seven pairs. At the landing it improved in all eight. For each column the table gives the median of the eight results per build, in milliseconds per wildlife update.

| Replay section | Mean elapsed | 95th percentile elapsed | Mean renderer thread CPU |
|---|---:|---:|---:|
| At the landing | 8.99 → 7.43 | 37.60 → 31.00 | 8.68 → 6.92 |
| Sprinting | 12.76 → 10.47 | 39.60 → 34.40 | 12.10 → 10.37 |

Each pair ran concurrently with alternating CPU assignments. The clock included the wildlife controller and sprint footfalls. It excluded the first update of each section, rendering, terrain streaming and replay checks. Machine load varied between pairs. Individual updates can still run long, and the frame rate on Mac needs a separate playtest.

In three separate profiling runs per build, both versions made 14,420 pose updates during the timed part of the sprint. Full-body sweeps fell from 26,229 to 24,334 as ray checks rose from 38,864 to 40,622. The table shows the median of the three run averages in elapsed milliseconds per wildlife update. The terrain, rendering and time to create and place animals are outside these measurements.

| Work during the sprint | Before | After | Time saved |
|---|---:|---:|---:|
| Body sweeps, overlaps and rays | 2.505 ms | 2.311 ms | 7.7% |
| Animal poses | 1.932 ms | 1.570 ms | 18.8% |
| Filtering nearby territories | 0.147 ms | 0.037 ms | 75.0% |

### Verification

The [performance replay and comparison tests](docs/VERIFY.md#verify-wildlife-optimizations) use the previous release as a reference. The native packs matched on active animals’ identities, positions, destinations, behaviour states and random sequences over 1,200 updates. The 30-second sprint averaged 40.8 active animals with 89 territory updates. A separate native test alternating the order of both path checks agreed on all 7,875 short-animal routes and took 6.08 seconds in the previous version and 3.48 seconds in the new one.

Adult and young rigs for 123 species matched across 31,488 sampled poses, covering 666,624 joint transforms and visibility checks. All [15 staged animal portraits](docs/screens/wildlife-performance-poses.jpg) rendered from the two packs matched pixel for pixel before JPEG compression. All 86 comparisons with full territory scans passed. Other checks covered low branches, leaps, herd cohesion, breeding, alarm persistence, loading saves, river groups and fleeing around obstacles. The range test now picks a solitary ground animal by the residents at its home, since an independent animal can have an empty social group.

Local Chromium 156 with software WebGL 2 resumed slot 3 from a previous version, captured the pointer and [saved back to slot 3](docs/screens/wildlife-performance-web.jpg). Slots 1 and 2 stayed byte-for-byte identical and no browser errors appeared. The source ZIP imported and booted in a fresh directory. The export verified all 5,208 packaged joints.

The full headless walk on the release pack passed the split-root detour, the 212 m inner loop and the 730 m outer route in both directions, recovery, clock and weather checks. All 162 water steps produced matching ripples. Next, check frame pacing and sound during a longer walk on Mac, especially around crowded riverbanks.

## Generations and ground trails

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51873160032) of [Pages build b7ebe4a](https://github.com/ghalysragab-ui/Understory/commit/b7ebe4a4624490b54351f78414fe6690d1d06243) from [source e4595bb](https://github.com/ghalysragab-ui/Understory/commit/e4595bb05e7458ad4b96a91ff720715b240d1451). All 11 files fetched from the published branch matched the tested Web ZIP. The cloud network returned HTTP 403 on both direct public URL checks, so browser testing used a local server.

A [wild family](docs/life.md) can now have young while you explore. The initial species depends on local habitat and rarity. Each youngster shares its parents’ species and gets individual traits. Parent size influences adult build within a narrow range. Each animal reaches its own peak weight at adulthood, so a large adolescent can already outweigh a smaller adult. Continue keeps the same parents, expected offspring, build and markings.

**To see a birth sooner**, open **I → Dev tools**, go to page **25/25**, select **Grauer’s gorilla** and click **Family**. Press **J** to advance these temporary groups a day at a time. Watch the [counter](docs/screens/generations-panel.jpg) and close with **I** to see the [youngster](docs/screens/generations-gorilla.jpg). Timing varies. **T** resumes a held world calendar during the walk. The preview does not advance wild families.

[Breeding profiles](docs/breeding-profiles.md) cover all 123 forest species. Eligibility, season, delays, recovery, known relatives and available room matter. The [five river species](docs/river-life.md#river-families) use a lighter model with successive broods. Times are compressed and population sizes are bounded for play. A site supports at most seven forest residents. Only the last 32 days of potential new pairings are checked on a long return. Existing growth covers all elapsed time.

[Ground marks](docs/trading.md#on-the-trail) age separately and wash away faster in local rain. In dry weather, prints last four to six minutes and [drops](docs/screens/generations-drops.jpg) last six. Continue retains the drops. Animals can recover or collapse along their route. Health and the XP bonus depend on individual weight. There is no separate age penalty. Species scarcity, coat and first versus repeat success still matter.

The forest remains 12 km × 12 km with the 212 m inner walk, 1.45 km core circuit and 138.9 km of mapped expedition trails. The terrain and routes are unchanged. No temporary art was added.

### Evidence and next review

Godot 4.7.2 tests produced offspring for all 123 forest species, checked 48 egg layers and exercised five river lineages. The larger animal at 95% maturity outweighed the smaller adult in controlled comparisons for every forest species. A wild gorilla troop grew from four to five on day 30.51 and produced the same young after a pregnancy save and reload. A separate placed family had a birth on preview day six. The screenshots linked above are staged native Godot renders.

Individual drops expired at 210 seconds under local rain and 360 and 390 seconds on dry ground in a staggered test. A herd left 1,054 prints that survived a 270 m detour. Regression checks covered active trails through Continue, recovery, falls, ageing bodies, weight, XP, family movement, river encounters, the field book, trade and save migration. The source package matched all 862 tracked game files and booted after a clean import. The Web archive matched all 11 browser files.

Local Chromium 156 with software WebGL 2 resumed slot 3 from the previous build, placed a [gorilla family](docs/screens/generations-web.jpg), advanced that preview nine days, recaptured the pointer and saved again. Both other slots matched byte for byte. The game logged no console errors. Visual checks used staged groups. The next review is a longer wild walk on Mac, including a return to a family after several days. Safari and hardware frame rates were unavailable here.

## Along the Ituri

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51870022778) of [Pages build 4867f79](https://github.com/ghalysragab-ui/Understory/commit/4867f79fb4e07590783f7b1f74bacac3036107f5) from [game revision 5cb54f5](https://github.com/ghalysragab-ui/Understory/commit/5cb54f5a2da1d03d6360efc0a08a9a4d0efe45de). All 11 files retrieved from the Pages branch matched the tested Web ZIP. The cloud network returned HTTP 403 twice on the public URL, so browser testing used the local export. The river update is on `codex/first-walk` for review. It has yet to be merged into `main`.

**To find the first herd**, walk south about 325 m with the river on your left. Or press **I**, click **Dev tools**, press **H**, then close the inventory with **I**. Look across [Reed Pool at dusk](docs/screens/confluence-reed.jpg) with **3**, switch to [night](docs/screens/confluence-night.jpg) with **4** and press **T** to resume the day. **O** then **R** opens the river log. **R** on foot returns to camp.

The forest now covers **12 km × 12 km**, four times the previous area. The 212 m inner walk and 1.45 km core circuit remain. The [expedition map](docs/expansion.md) spans 138.9 km of mapped trails, 16 viewpoints, 61 ponds and ten outer fords. The [wider river](docs/screens/confluence-bend.jpg) ranges from about 16 to 80 m across outside the landing area. Reeds, exposed sand, sky reflections and layers of distant trees follow the bends. Small patches of turquoise and blue brighten the leaf veins, bark and fungi after dark.

Reed, Fig, Sunbird and Mist pools have separate groups of 12, 15, 11 and 14 hippos. Calves follow adults. Adults can warn and charge together. [Nile crocodiles](docs/screens/confluence-nile.jpg) are solitary. Each 400 m stretch has an independent 39% chance of a resident each day, roughly one crocodile per kilometre on average. Nearby residents stay through midnight until the player leaves. Hippos do more damage on contact. Both animals can break off a rush. Their grunts and hisses are original synthesized sounds.

A hungry crocodile can take a fish or ambush a visitor to the bank. Wading birds and other fishers can scatter a shoal. Tigerfish pursue tetras. Seventeen mammals seek out water, dip their heads or reach with a trunk, and respond to nearby danger. Group members can take turns watching. Heat, exertion, rain and species activity affect when they visit. The [field notes](docs/river-life.md) separate observed patterns from game choices. The camera data come from South African savanna waterholes and give only broad clues about timing in the Ituri.

The five river species have observation entries alongside the 123 forest species. An old save can record its first sighting day and approximate location for each. The additions have no trophy or sale prices. The day, population seed, home pools and sighting records persist. Individual fish and momentary reactions are local to the active scene.

### Evidence and next review

Godot 4.7.2 headless tests covered the expanded terrain, ten fords, four home pools, crocodile placement across all 30 reaches, escapes, predation, player health, calendar, maps, travel, saves and journal. The shoal test checked 452 positions against water depth. All 17 drinking poses reached water level. In a controlled [buffalo visit](docs/screens/confluence-buffalo.jpg), two drank over seven bouts while another watched. The test also interrupted a drink with a threat.

The walking test returned to the landing in both directions on the inner loop (212.46 and 212.57 m) and the longer route (730.42 and 730.59 m). Each direction registered 26 water steps on the inner loop and 48 on the longer route, each with a matching ripple. The outer expansion checks sampled the trail network and visited each travel destination. They did not walk every trail.

The source package matched all 848 tracked game files and started after a clean import. All 11 files in the Web archive matched the export. In local Chromium 156 with software WebGL 2, an existing third slot resumed at the landing. Travel to [Reed Pool in the browser](docs/screens/confluence-web.jpg), the river log, night mode and saving worked without console errors. Slots one and two were unchanged. At night a hippo warned the stationary player and reduced health from 100 to 21. The fast travel point is within reach of the herd.

The [six-second silent clip](docs/screens/confluence-pod.mp4) moves from the bank into the group. Native scene captures use staged cameras, time of day and encounters. The fish close-ups are underwater views for review. The player sees them through the surface. Some fish are enlarged to stay visible. No temporary art remains. Natural visit frequency, audio balance and performance on Mac Safari still need playtesting. Long-distance travel can pause while terrain loads.

## Previous release · Ituri after dark

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51854180901) of [Pages build 443ba88](https://github.com/ghalysragab-ui/Understory/commit/443ba88d8efc277e8a0a17d79dd3882ad85335bb) from [game revision 5d63a52](https://github.com/ghalysragab-ui/Understory/commit/5d63a52e7713ef75a788797bc8965d7ba364a7fa) on `codex/first-walk`. All 11 files retrieved from `gh-pages` matched the Web archive. The cloud proxy returned HTTP 403 twice when checking the public URL. Browser playback was verified on a local server. The game changes remain on the source branch for review and `main` is unchanged.

The 6 km × 6 km walk and its 1.45 km core circuit retain the existing layout and clock. [Dusk at the landing](docs/screens/opal-landing.jpg) shows a new brass and enamel lantern, layered mist, river reflections and ferns growing in the split trunk. [Broad leaves](docs/screens/opal-leaves.jpg) have curled edges and branching veins. A middle level of detail keeps the finer curves local. [Night](docs/screens/opal-night.jpg) brings firefly glints and small fluted mushrooms with luminous gills. They live in seeded patches in the terrain. The nearer river has [curved bands of reflected light](docs/screens/opal-shore.jpg) and the [falls](docs/screens/opal-falls.jpg) catch a cooler light.

Press **3** for dusk, **4** for night or **T** to resume the day. **Q** switches between full resolution with 4× 3D multisampling and a lighter mode. The HUD stays separate. All 123 species use the revised lighting and eye treatment. Look for [a blue sheen on the gorilla’s fur](docs/screens/opal-gorilla.jpg), [opal leopard rosettes](docs/screens/opal-leopard.jpg) and [different patterns on the hog, guineafowl and bongo](docs/screens/opal-nightlife.jpg). The fictional markings follow the underlying coats. They fade in daylight and at distance. [Matched views](docs/screens/opal-comparison.jpg) place the previous build on the left.

**Slice Back** is a non-damaging defensive response. The charging resident recoils, steps back within the available space, alerts its group and flees. A fan of loose leaves follows the movement. This branch contains no new offensive or stealth hunting move. The controls remain in **/** and the supply pouch is in **I** then **V**.

### Evidence and next review

Godot 4.7.2 headless tests covered grid stability, quality switching, climate, water, movement, foliage, stepping, animal appearance, eye masks for both ages, family behaviour, trophies, defence, health, supplies and help. All 2,443 foliage contact samples matched the previous build. Native captures use staged poses and lighting. The [silent encounter](docs/screens/opal-encounter.mp4) stages a single gorilla in the main scene at night with the player stationary. The health tests compare 100 HP after a successful defence with 58 HP after unguarded contact. A separate test placed a wall behind the animal. The new surfaces, geometry and effects are original. No temporary assets remain.

The export verified 5,208 joints in 246 models. All 824 tracked game files matched the source archive, which imported and started in an empty folder. All 11 browser files matched the Web archive. The game data package grew from 30,169,280 to 30,582,664 bytes.

Local Chromium 156 with software WebGL 2 resumed a previous walk in slot 3 at 960 × 540. The test opened Supplies, switched to the lighter setting and back, selected night, checked the defensive pose and [saved at the landing](docs/screens/opal-web.jpg). The first two walks remained byte-identical. Two initial asset requests were cancelled on navigation. Both files loaded from the local server and the test completed with zero console errors. The comparison viewer loaded all 16 native frames and its divider worked by keyboard. Mac performance, Safari and audio playback remain untested. Next review is the look and motion of the forest on the target Mac.

## Earlier release · Iridescent light, animal coats and survival supplies

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51810591772) of [Pages build 159671c](https://github.com/ghalysragab-ui/Understory/commit/159671cb7a1870ad0431bd34447d9f9e5dbef48b) from [game revision 8ad8bd3](https://github.com/ghalysragab-ui/Understory/commit/8ad8bd3b94b35f87d4f6bc5bc800fefc39137de1) on `codex/first-walk`. All 11 files retrieved from `gh-pages` match the tested Web archive. The cloud proxy returned HTTP 403 on two public URL checks, so playback was verified on a local server only. The game changes remain on the source branch for review. `main` is unchanged.

At [dusk on the landing](docs/screens/prism-dusk.jpg) there are bands of blue and lilac mist, gold and pink reflections and fine colour shifts along the leaf veins. Look for patterned bark and ripples in the [turquoise water](docs/screens/prism-cascade.jpg). The effect follows the surface, viewing angle, weather and existing clock. The 6 km × 6 km map and its 1.45 km core circuit are unchanged.

[Earlier and current renders](docs/screens/prism-comparison.jpg) show the change in silhouette, fur and feather colour. All 123 species use smoother lighting on tapered forms and more rounded large body parts. Chimpanzees and [Grauer’s gorillas](docs/screens/prism-family.jpg) have additional layers of fur, including the [silverback’s mantle](docs/screens/prism-mantle.jpg). The face, chest and hands retain exposed skin. The models remain stylized. One adult of each species now totals 611,445 vertices, up 11.9% in the model census. Fur shares the animated meshes. All new geometry, materials and icons are original. There are no temporary assets.

Press **F** at the landing desk and choose [Survival](docs/screens/prism-supplies.jpg). **I** then **V** opens [Supplies](docs/screens/prism-pack.jpg). The bracket keys use [a bandage or a first aid kit](docs/screens/prism-medicine.jpg). Wear the [vest and bracers](docs/screens/prism-vest.jpg) independently or together for 40% protection. **Tab** or **right-click** activates the Briar guard. The game gives it a single block, a 2.4-second window and a seven-second recharge. It leaves the animal unharmed. [Prices, limits and controls](docs/trading.md#survival) are in the trading guide. **/** opens help.

### Checks and next review

Godot 4.7.2 headless tests covered the coat geometry, juvenile and adult poses, wildlife responses, health, medicine, hand animation, hauling, equipment, trading, menus, older saves and continued walks. Forest checks covered surface lighting, weather, brush and environment edits. The export verified 246 figures and 5,208 joints. Native Godot captures use staged positions, lighting or purchases. The [4.4-second silent capture](docs/screens/prism-encounter.mp4) uses a stationary player, a staged gorilla and the real warning, contact and retreat logic. HP stayed at 100. The same unguarded encounter left 58 HP. A separate 42-point contact with both protective items worn cost 25 HP.

Local Chromium 156 at 960 × 540 with software WebGL 2 loaded a profile containing two older walks. A new walk in slot 3 bought a bandage, hide bracers and Briar with the starting 100 credits. After restarting Chromium, Continue recovered all three purchases. Removing the bracers took protection from 15% to zero and Tab displayed the guard. Both other slots were byte-for-byte unchanged. The browser check revealed missing arrow glyphs in the pouch footer, which now uses labeled keycaps.

After that label correction, the final Web build reopened a previous-release walk in slot 1. A bandage cost 10 credits and [using it at full health](docs/screens/prism-web.jpg) left one in the pouch. The player saved and the two other slots stayed intact. Both Chromium checks finished with zero console errors. All 816 tracked game files matched the source ZIP, which imported and started from a clean directory. The Web ZIP matched all 11 exported files. Safari, hardware frame times on a Mac and audio playback were not evaluated. The next review is a walk on the target Mac.

## Earlier release · Defensive wildlife, health and sporting artwork

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51801836785) of [Web build 56f61e9](https://github.com/ghalysragab-ui/Understory/commit/56f61e9a396b836f65104b80863a0e94fcb5327f) from [source f8f84b2](https://github.com/ghalysragab-ui/Understory/commit/f8f84b2d55a1977e5540350225ec2c6084f19009). All 11 files on the retrieved Pages branch matched the tested export. The cloud proxy returned HTTP 403 twice for the public site. Browser playback was verified locally only.

[Longview](docs/screens/guard-longview.jpg) and [Nightjar](docs/screens/guard-nightjar.jpg) have new sporting rifle silhouettes. [Lowland](docs/screens/guard-lowland.jpg) is the new field shotgun design and [Copperwood](docs/screens/guard-copperwood.jpg) is a carved bow. The [trading desk](docs/screens/guard-shop.jpg), inventory and walking display share the new names. First-person art uses the existing camera-space relief system, a second support-hand pose and original wood and metal finishes. Saved equipment IDs, upgrades, prices and encounter rules for the gear stay intact.

[Grauer’s gorillas](docs/screens/guard-family.jpg) live in family groups with young. The eastern DRC species joins this fictional forest as its 123rd resident species. The original research catalogue still contains 122. Its two calls are synthetic. The updated [illustrated guide](docs/landing-collection.pdf) shows all 381 collectible pieces.

Wildlife prefers to leave. Adult gorillas and chimpanzees can interrupt an escape and [warn the player](docs/screens/guard-warning.jpg) when crowded or guarding a youngster. Eight other species sometimes take a stand. Only one resident responds at a time. Backing away can end the warning. A short rush can miss or be blocked. Contact ends the rush. The player is excluded from the food and prey system. See [behaviour and species notes](docs/decisions.md#warnings-and-retreat).

The [health bar](docs/screens/guard-health.jpg) shows the current walk’s HP. After 12 quiet seconds on foot, 2 HP return each second. Camp restores 10 HP per second. At zero, the player [returns to camp](docs/screens/guard-return.jpg) with 50 HP, keeping the inventory, credits and progress. A cart or dragged load stays in the field. The landing, lodge, menus and developer flight are safe. Old saves load at full health and receive gorilla sites without losing earlier populations.

### Checks and next review

The 6 km × 6 km map and its 1.45 km core circuit are unchanged. Use **I** to view the map, **O** for the journal and **/** for controls. No additional keys or temporary game assets were introduced.

Godot 4.7.2 headless checks covered warning and retreat, obstructions, juveniles, contact, cooldowns, health, save compatibility, inventory, developer placement, journal, animation, equipment art, trading and trophies. The two sets of native captures came from the real game with staged positions or purchases. In the [staged contact test](docs/screens/guard-encounter.mp4), one warning preceded a single drop from 100 to 58 HP. The 4.4-second clip uses the actual gorilla and player controller signals, a fixed player position and a staged initial disturbance. It has no audio. The recovery check simulated further hits and verified the return to camp. All 810 tracked game files matched the source ZIP. It imported and started in a clean folder. All 11 Web files matched their archive.

Local Chromium 156 on software WebGL 2 loaded a profile with two existing walks. Slot 1 resumed with 100 HP and saved. After a browser restart, the test created slot 3, visited the shop, bought night goggles, enabled them and saved. Both older slots remained byte-for-byte unchanged during that new walk. The browser logged no console errors.

Next, review the held silhouettes, how much time the warning leaves to move and the pace of recovery on the Mac. These tests used Linux and software rendering. Safari performance and audio balance still need a device check.

## Earlier release · The landing collection, field kit and forest movement

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51799287195) of [Web build 0d950d6](https://github.com/ghalysragab-ui/Understory/commit/0d950d6ba673f34fc85ebe2186804b8a9c889430) from [source 7d02c0b](https://github.com/ghalysragab-ui/Understory/commit/7d02c0b833577e981140d19ecac6a3db0172e29d). All 11 files retrieved from the Pages branch matched the tested export. The cloud proxy returned HTTP 403 on two requests to the public site. Browser playback was verified locally only.

[Three save slots](docs/screens/field-slots.jpg) share a title screen. Each walk keeps its own equipment, credits, progress and backup. The previous game loads in the first slot. Use the same browser profile and site to resume. Carry capacity starts at 70 kg and reaches 110 kg at level 31. With a dragged animal the combined allowance is 80 to 120 kg.

The [field kit](docs/trading.md#field-kit) adds eight purchases to the desk. Press **I then K** for the [kit roll](docs/screens/field-roll.jpg). **K** in the forest cycles between owned [night](docs/screens/field-night.jpg) and [thermal](docs/screens/field-thermal.jpg) goggles and normal sight. [Copperwing](docs/screens/field-copperwing.jpg) and [Nightjar](docs/screens/field-nightjar.jpg) are two original fictional equipment designs with distinct silhouettes and artwork.

[Parts at the desk](docs/screens/field-parts.jpg) shows a characteristic field mark and a signature piece for each species. The [illustrated guide](docs/landing-collection.pdf) covers all 378 pieces for 122 species. Six species remain previews accessible through developer placement. Pieces kept for the cabin have [relief artwork](docs/screens/field-shelf.jpg) and [matching captions](docs/screens/field-shelf2.jpg). The designs use characteristic markings and may differ from a particular animal’s coat. See [art and measurement sources](docs/specimens.md).

Walking now eases into a stride and follows low edges around roots. The step limit is 38 cm standing and 22 cm crouching. Taller obstacles still need a jump or a detour. The [forest](docs/screens/field-forest.jpg) has shifting light, stronger contact bends and timed rustles. [River light](docs/screens/field-river.jpg) and [spray](docs/screens/field-splash.jpg) respond to the surface and movement. Animals ease into turns and flight, with [faint markings](docs/screens/field-coat.jpg) visible after dusk. The 6 km × 6 km forest and its routes are unchanged.

### Checks and review

Godot 4.7.2 headless tests covered slots, recovery, progression, purchases, individual pieces, shelves, inventory, controls, equipment artwork, animals, brush, water, weather and clock. A comparison on 200 planted root approaches increased crossings from 173 to 194. The remaining six allowed retreat. All 64 stone approaches passed. The controller finished both directions of the 212 m and 730 m routes plus the 37 m detour. Every one of the 162 water contacts produced a matching ring. These samples cannot guarantee a clear path between every pair of trees.

Godot desktop captures show staged views at 1280 × 720. Chromium with software WebGL 2 resumed an earlier browser save, opened the bag and saved it. After restarting the browser, the test started a second walk, bought night goggles at the desk, activated them and saved. The first slot was byte-for-byte unchanged and the console reported no errors. The exported archive matched all 11 Web files. All 800 tracked game files matched the source archive, which also imported and started in a clean folder. No new external art or temporary game assets were needed.

Next, review movement around roots, low-light effects and cabinet readability on the Mac. The cloud tests cannot verify Safari performance or how loud the rustles sound on that device.

## Earlier release · Wildlife movement, trails and decomposition

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51794296702) of [Web build c96e7c6](https://github.com/ghalysragab-ui/Understory/commit/c96e7c61f42a6936a90118ed4a781421a236664f) from [source a75da61](https://github.com/ghalysragab-ui/Understory/commit/a75da61a79682811793e7f6d94a822dd9a9984ca). All 11 files retrieved from the Pages branch matched the tested export. The cloud proxy returned HTTP 403 twice for the public URL, so live playback remains unverified.

[Red-tailed monkey](docs/screens/fall-canopy.webp) · [Black-and-white-casqued hornbill](docs/screens/fall-hornbill.webp) · [Red river hog](docs/screens/fall-hog.webp)

These are staged sequences rendered in Godot. A fall starts from the current joint positions, including branch motion and flight. Wings lift and fold, legs buckle and an animal rolls onto its side. Gravity and forward motion carry the body to the ground, where it settles on the slope. The marker and pickup become available together after landing. Predators also leave a moving body during their short feeding sequence. The animation uses scripted joints and a landing sample. It can pass through foliage along the way. Saving during the motion restores the settled pose at its landing point.

A bleeding animal stays active outside the usual viewing range. Follow [falling drops and red marks](docs/screens/forest-trail.jpg). Small injuries leave thinner marks and rain washes away old trails. A completed encounter starts a [five-day clock](docs/trading.md#decomposition) for the unpreserved body. The first day keeps full value. The discount grows to nearly 85% before expiry and applies to either buyer and individual parts. Aged bodies darken, including those in the cart. Transferring them never resets the timer. Preserved trophies are permanent. Earlier stock starts fresh.

Both bows now show a [gloved hand](docs/screens/held-gear.jpg) that moves with the grip and sleeve. With E active, hold Shift for 40% speed. The level 1 reserve is three real seconds, increasing to 7.5 at level 31. The 6 km × 6 km map and 1.45 km main circuit are unchanged.

**Verification.** All 25 game suites passed on Godot 4.7.2. They covered 244 age and species transitions, including inclined landings and the restored pose. The field check exercised a 4.55 m drop from a live branch, contact, expiry and a saved active trail. The range test took a living resident out to 165 m. Headless checks covered hunting, controls, progression, hauling, trade and storage. Native captures covered ground falls, both flying and perched poses, the first-person hand, weathering and [market discounts](docs/screens/decay-market.jpg). The source ZIP imported and booted in a clean directory. Chromium 156 ran the exported Web build locally with an earlier save, focus, the game bag and a new save with no console errors. No Safari or Mac session was available.

**Next.** Review the timing of falls and the visibility of the red marks in the forest. The source branch is `codex/first-walk`. No merge into `main` is part of this release.

## Earlier release · Wildlife journal, progression and bringing animals back

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51790419649) of [Web build 4a95549](https://github.com/ghalysragab-ui/Understory/commit/4a9554939dab6cce4ccef3a99d7a78a0b8190e39) from [source bfd1516](https://github.com/ghalysragab-ui/Understory/commit/bfd1516) on `codex/first-walk`. All 11 retrieved Pages files matched the Web archive. Chromium ran the final export locally, including inventory, developer status, journal and save, with no console errors. The cloud network returned HTTP 403 when connecting to the public Pages URL, including on retry, so live playback could not be checked here.

Use **O** to open the [animal journal](docs/trading.md#animal-journal). The 122 species are searchable by common or scientific name. A clear view near the centre for 0.65 seconds unlocks [Seen](docs/screens/journal-seen.jpg) and an individual 3D portrait. Looking and escapes earn zero XP. A first successful hunt changes the entry to [Hunted · 1](docs/screens/journal-hunted.jpg) before collection. The book counts further successes and keeps the first hunted portrait. Repeat awards are lower, with bonuses for harder-to-find species and rarer variants. The six Preview species are labelled separately.

The [game bag](docs/screens/haul-bag.jpg) starts at 12 slots and 40 kg. The field bag doubles slots. Level 2 starts at 150 XP and each further level costs another 40 XP above the last increment. At level 31 capacity reaches 70 kg and timed focus grows from four to 8.5 seconds. A [dragged animal](docs/screens/haul-drag.jpg) may take the combined load up to 10 kg over the current limit, never above 80 kg. The [wheelbarrow](docs/screens/haul-delivery.jpg) lives in the forest, carries four and requires a trip back to the landing. Returning with R releases the handles or sling. The camp desk accepts delivered items. A gold diamond indicates a loose animal, a turquoise marker the parked barrow and a small hut the landing.

The [controls card](docs/screens/haul-controls.jpg) is available with **/** and from the inventory. The four arcade profiles have distinct centre emblems. E toggles focus. Shift steadies the view and slows the world to 68% while focused. Time is restored on release, menu entry, lost window focus or exhaustion. The clock and weather still share a single simulation.

Continue reads the earlier cabin save, places stock at the landing and reconstructs the journal from remaining records without awarding retroactive XP. Earlier sales without a record cannot be recovered. See [transport and saves](docs/trading.md#bringing-animals-back).

### Verification and review

The [verification procedure](docs/VERIFY.md#check-encounters-trails-trade-and-the-cabin) uses staged wildlife for repeatable comparisons. The journal screenshots show the same 68.73 kg red river hog before and after a successful encounter. The delivery test stages the loaded approach on the path and uses normal movement to push onto the landing. The physical drag test restores the same animal in a second session. The barrow uses scaled models to fit all four positions, so the relative sizes inside the cart are illustrative.

All 21 relevant headless suites passed in Godot 4.7.2, including all species and rarity tiers, save corruption, upgrades from both older formats, field collection, bag space and keyboard isolation. Full-session native renders passed with V-Sync control unavailable on the virtual display. A separate test loaded all 122 journal models and checked that dismissing the book releases its viewport. All 782 game files matched the source ZIP, which imported and booted in a new directory. The Web export verified 5,164 packaged joints. The separate HTML contained the same PCK, WASM, worklets and credits. It passed package checks only. The 6 km × 6 km terrain, approximately 69 km trail network and 212 m opening walk are unchanged. No temporary art was added.

A local Chromium 156 run at 960 × 540 with WebGL 2 tested a new walk and Continue across a browser restart. A separate saved walk from the cabin release retained its equipment, location and 40-credit balance. Browser review caught a lingering HUD over the inventory. The next export hides it immediately. A native review moved the developer-mode label to a separate line. The desktop and Web builds share one project. A Mac and Safari were unavailable. Next review the feel of pulling and parking on rough ground, especially on a Mac trackpad.

## Earlier release · Tracking, trade and the trophy cabin

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51785224779) of [Web commit 3824295](https://github.com/ghalysragab-ui/Understory/commit/382429513dcd0e869bd67542f36caade3d2191b6) from [source 48ff1cb](https://github.com/ghalysragab-ui/Understory/commit/48ff1cb6f142a8b28babfd0ae8338b9dc2a8b26b). All 11 retrieved Pages files matched the tested archive. The fresh and migrated Chromium profiles both opened each market and logged zero console errors locally. Two requests to the public page from this cloud environment returned HTTP 403, so live playback on Mac remains unverified. Source stays on `codex/first-walk`. The release leaves `main` unchanged.

A new walk starts with a [trail bow](docs/screens/trail-bow.jpg), 100 credits and a 12-record pack. **X** cycles gear and free hands. With mouse look active, click to play the ring challenge. The HUD shows species, coat, rarity, weight and missing carrying equipment. The game scores a single abstract marker. Three fictional ammo choices, three profiles, three paid ranks and three finishes per item change the equipment. See the [desk and trophy guide](docs/trading.md). All game stats and the species embargo are fictional. The intended publisher lookups returned HTTP 403. No real ammunition or organ-specific modelling was used.

A partial encounter can start an extended dash to cover and alert a group. Small [red traces](docs/screens/traces.jpg) fade, and some individuals favour one foot for up to 14 elapsed game days. The 30-minute clock drives recovery. Fast escapes press different tracks into sand and soil. Local wetness deepens them, and local rain washes them out. Ground contact, speed and stride must agree. One instanced batch caps the marks at 240. They can hide under leaves. Active encounter trails and recovery are saved. Ordinary footprints and developer placements are temporary. A successful encounter removes one individual from its family. A gold marker after a chase means **E** can collect the record there.

The [desk and walk-in cabin](docs/screens/cabin-porch.jpg) share the landing. **R** returns you to the desk. **E** opens the local counter. A whole sale, preservation and taking individual collectibles are mutually exclusive once the first choice is made. There are 378 species and item combinations across the 122 species. Each has three or four options among 16 collectible types. The fictional Black market handles the landing’s restricted species. Walk to the cabin along the pier and press **E** inside to place six [miniatures or keepsake medals](docs/screens/keepsakes.jpg) and buy four furniture designs. The forest remains 6 km × 6 km, with its 212 m core walk open.

**Continue** upgrades previous walk data without restarting. The old folio becomes the wheelbarrow, Echo Bloom and Sunvine become the two bow styles, and unsold imprints pay out once. **P** saves now. **I → Save & title** returns to the menu. Use the same site, device and browser profile. Clearing site data can erase the walk.

### Verification

Headless checks covered the main session, market and migration, encounter scoring, cooldown, collection and occlusion, escape, sprint prints, recovery, both ages of all species, trophy geometry, family losses, furniture, cabin collisions, inventory, controls, terrain, travel, wildlife behaviour and the clock. A rendered 1280 × 720 walk exercised real UI clicks on both counters, gear customization and furniture, one staged herd, a partial collection, a remote save, Continue and a sale. The furnished gallery and close-up tracks use staged animals. A close check led to softer edges for the red pigment and a delay before the limp changes sprint speed. The headless scene and trail tests were rerun. The pack uses equipment unlocks for carrying capacity. The wheelbarrow is a capacity upgrade.

A local Chromium 156 WebGL test at 960 × 540 started with an empty profile, bought an upgrade and switched finish, took a short walk and saved. Restarting the browser restored 40 credits, the view and the Jade finish. A separate profile bought Echo Bloom in the previous Web build and reopened in the final export. Continue kept 60 credits and the view, converted the equipment to a trail bow and wrote the upgraded save. These checks used Mesa llvmpipe. Mac frame rate, Safari audio and play on a real trackpad remain for review.

The Godot 4.7.2 strict Web export verified 5,164 joints. The source ZIP booted after extraction. All 760 tracked game files matched the source ZIP, and all 11 Web ZIP entries matched the tested export. Checks covered the Web ZIP, source ZIP and embedded credits in the offline HTML. Use the [release checklist](docs/VERIFY.md) to reproduce the checks. Review tracking visibility and the cabin on Mac next.

## Earlier release · Saved expeditions and the landing desk

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51779379237) of [Web commit da5c84c](https://github.com/ghalysragab-ui/Understory/commit/da5c84cf995e02af5dfe78e91b33b806c9f7c903) from [source ac0e721](https://github.com/ghalysragab-ui/Understory/commit/ac0e721c6beb658402058e69fe396934c565e8f5). All 11 files matched the tested Web archive on the retrieved `gh-pages` branch. Both direct checks of the live URL from this cloud environment returned HTTP 403. The source stays on `codex/first-walk` and `main` is unchanged.

**Continue** restores the most recent valid local walk. **P** saves manually, **I → Save & title** returns to the menu, and New Game asks before replacing a walk. [View the returning player’s menu](docs/screens/continue.jpg). Browser saves use the same site's local storage in the same browser profile. The Godot desktop version uses its own user folder. Each keeps two alternating generations. The game autosaves after stopping, after purchases, sales and collecting imprints, and every 15 seconds. Leaving the page also requests a save.

Turn right at the river landing and press **E** by the [physical trading desk](docs/screens/trading-desk.jpg). Only this counter opens the Shop and Market. Each walk starts with 100 credits. Echo Bloom costs 40 and collects one imprint. Sunvine costs 240 and can reach three animals. X cycles equipped items, clicking casts a spell, and R returns to the counter from anywhere in the 6 km × 6 km forest. The 212 m core route stays open. The [trading guide](docs/trading.md) covers the folio, daily offers, [variant colours](docs/screens/morphs.jpg) and individual weights. Imprints can be sold once. Animals can flee and warn their groups. No real-world equipment or animal parts are involved.

Tests covered a fresh walk, a purchase, an imprint from a staged herd, a remote save and Continue, sale at the quoted price, duplicate rejection, an unreadable newest record and a damaged backup. An isolated desktop test reopened a saved walk 5.5 m from the original position with zero measured drift, then confirmed replacement. The physical counter moved 30 cm after it caught a returning walker. The 37.67 m split-root detour and the sidestep then passed. All 122 weights matched the catalogue. In 100,000 deterministic rolls there were 74,118 Natural, 18,920 Copper, 5,949 Shadow and 1,013 Moonlit animals. A separate wildlife round trip preserved family IDs, maturity, losses, hunger and alarm memory at the landing and checked for duplicate sites after remote travel.

In Chromium 156 at 960 × 540, a new browser profile bought Echo Bloom, walked away, saved, closed the browser and restarted. The first automation run tried to capture the pointer from an unfocused tab. Testing in the foreground also revealed a late pointer lock when switching quickly between the inventory and desk. Both panels now release late captures. The final foreground run restored the view, spell weapon and 60 credits, then opened the inventory, Shop and Market with a free cursor. The local WebGL 2 build logged zero console errors. Mesa llvmpipe cannot establish Mac frame rates.

The source ZIP booted after clean extraction and matched all 744 game files. The strict Web export verified 5,164 joints. Developer-placed animals, exact paths and perches, puddles and leaf displacement are temporary. Storage can be lost when clearing site data or using a private window. There is no sync between devices. Review the desk and the daily prices on Mac next.

## Start screen and walking pace

[GitHub confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51774579223) of [Web commit 1afa3af](https://github.com/ghalysragab-ui/Understory/commit/1afa3af06f4cbd92e7e05f0b06193a991a382ac4) from [source 5155385](https://github.com/ghalysragab-ui/Understory/commit/515538502942a9c0223664b3bd7acc652bc60359). All 11 Web files matched the retrieved `gh-pages` branch. All 724 tracked game files matched the source ZIP. Two direct requests for the public site returned HTTP 403 from the cloud environment. Live Mac playback remains for review. The source is on `codex/first-walk` and `main` is unchanged.

The [title screen](docs/screens/start-title.jpg) opens over the 3D river landing. Select **New Game** and choose [**Congo Jungle** in **Africa**](docs/screens/start-map.jpg), the only map. The marker locates Ituri in northeastern DR Congo. Return or Space activates the focused button. Back and Esc return to the title from map selection. The player, clock and wildlife wait for confirmation. The same landing becomes playable at 18:15 on 1 January, Year 1. R returns to the landing during play.

The walker covers **23 m in ten seconds** at 2.30 m/s, up from 1.65 m/s. The stride now gives about 2.8 footfalls per second and leaf movement uses the new walking speed as its reference. Crouching stays at 0.75 m/s and sprinting at 6.30 m/s. In the [speed test](tests/test_speeds.gd), 99 of 122 standard adult profiles can outpace a walk on clear ground.

Godot 4.7.2 passed [mouse and keyboard entry](tests/test_start.gd), including the single map, return to title, clock hold, sound activation, walking, inventory and recovery. The two menu captures use the 1280 × 720 Compatibility renderer. The controller walked the short loop in 92.30 s forward and 92.35 s back. The 730 m loop took 317.37 s forward and 317.43 s back. Tests covered stepping, root crossings, hearing, sound, planted feet, brush and 20,739 loose leaves. Adjusting the step impulse fixed excess leaf lift at the higher speed.

The strict Web export verified 5,164 joints. The unpacked source booted, and all three packages include the font license and audio credits. In Chromium 156 at 960 × 540 the local export accepted New Game, Back, Return, Esc and the map click. Audio was silent in the menu, then audible on arrival. Mouse capture, inventory, walking, sprinting, release and recapture worked with zero browser console errors. At 1152 × 720 pressing Return twice also entered the forest with sound and mouse capture. The cloud renderer uses Mesa llvmpipe and cannot establish Mac performance.

## Wildlife behaviour

GitHub [confirmed the Pages deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51740454812) of [Web build 3b7e349](https://github.com/ghalysragab-ui/Understory/commit/3b7e349d0d169e63baaa9ade15c9afd397c68d28) from [source 059eb5d](https://github.com/ghalysragab-ui/Understory/commit/059eb5d341fe17831b72c65f51066ead193ca34f) on `codex/first-walk`. Every Web archive entry matched the retrieved `gh-pages` branch byte for byte. Two direct requests to the live URL returned HTTP 403 from this cloud environment. The Chromium test used the local export.

[Watch a chimpanzee family regroup](docs/screens/reunion.webp). On the Mbau trail, the guide checks behind it and an adult walks back to meet a youngster. The capture uses a fixed observer camera and staged starting positions. The animals choose their own routes. [How the animals decide](docs/decisions.md) explains what to watch for and how to try it in developer mode.

All 122 species use the new response to uncertain sights, footsteps and scent where applicable. Animals can pause and look without alerting the whole group. A closing approach, a sprint or corroborating evidence can trigger an escape. Prey can look back for a visible pursuer. Ground foragers avoid recent loops and remember when a meal might be available again. [Family check-ins](docs/parties.md), [predator tactics](docs/hunting.md) and [canopy and river behaviour](docs/river-new.md) depend on species, circumstances and age. The forest, player controls, animal sizes and 30-minute day remain unchanged.

The clock and 23 headless wildlife and developer tests passed during this update. They include all 122 placements, movement and recovery for the full roster, 147 animals across 39 social species on forest terrain and all 18 live hunting profiles. In the controlled chase fixture there were six moving catches and fourteen escapes. Those outcomes do not estimate wild success rates. A test found that the extra visual range from movement could make a departing visitor trigger an immediate escape. Capping the close approach threshold fixed the test. The same animal now distinguishes approach from retreat under the tested conditions.

Godot 4.7.2 verified 244 Web figures and 5,164 packaged joints. The extracted source booted. Source, Web and offline package contents passed. Chromium 156 at 960 × 540 on Mesa llvmpipe loaded the local Web export, placed two adult chimpanzees and a youngster, advanced growth, resumed movement, crouched, sprinted, released and recaptured the pointer and produced audio after clicking. The console recorded zero errors. The native software driver could not change V-Sync. This environment cannot establish Mac frame rates.

The [fixed-route wildlife profile](tests/performance_wildlife.gd) compared the previous commit with this version, each running headless for 300 stationary and 900 sprint ticks. On the sprint route the mean active population changed from 41.0 to 40.8. The median wildlife update took 3.67 ms before and 3.89 ms after, with the 95th percentile at 18.25 and 19.03 ms respectively. The prior version also had a 488 ms outlier. Measurements varied on the shared machine and exclude rendering.

The next playtest should compare quietly observing families with a close approach, especially when vegetation breaks contact. Perched raptors inspect visible targets but do not perform live aerial captures. The darter still strikes from the bank. Reaction thresholds, roles and timings are game approximations.

## Larger animals at eye level

[Compare the same chimpanzee family from the same spot](docs/screens/chimp-scale.jpg). Both frames use the player’s 1.65 m eye height and 67° field of view. Chimpanzees are now **65% larger** throughout their lives. Nine other primates gained 20–38%. The two cats, two hogs and yellow-backed duiker gained 12–22%. All other animals keep their previous sizes. See [the settings by species](docs/appearance.md). Clearance, reach, contact shadows and strides follow the new bodies. The changes preserve the animals’ speeds and calls.

Try **I → Enable developer mode → page 8 → Chimpanzee → Family**. Close the panel with **I**. Reopen it to try **Grow +25%**. For the next visual review, compare an adult walking beside the youngster on a clear path and in dense foliage.

The clock and 19 headless wildlife and developer checks passed, including all 122 placements, all 39 social groups and a new growth test for scale, shoulder clearance, shadow and sprint speed. Godot 4.7.2 exported 244 Web figures and verified 5,164 joints in the package. The extracted source booted and the packages passed their contents checks. Chromium 156 at 960 × 540 on Mesa llvmpipe loaded the local export, spawned two adult chimpanzees and one youngster, advanced the youngster from 20% to 45%, resumed walking, released and recaptured the pointer and played audio after clicking. No console errors appeared. The software renderer was slow. Mac performance remains unverified.

GitHub [confirmed deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51737338106) of [Web build 11fa215](https://github.com/ghalysragab-ui/Understory/commit/11fa21517d1d0932872a55f9160c76160ce6f177) from [source fafa1f8](https://github.com/ghalysragab-ui/Understory/commit/fafa1f8a7aaebba592a60f2298c134ba3b171385) on `codex/first-walk`. The retrieved HTML, PCK, WebAssembly, JavaScript, worklets and credits matched the tested files byte for byte. Two direct requests to the public URL returned HTTP 403 from this environment. The live page still needs a check on the player’s Mac.

## Previous forest release

GitHub [reported a successful deployment](https://github.com/ghalysragab-ui/Understory/actions/runs/51735555445) of [Web build bf84782](https://github.com/ghalysragab-ui/Understory/commit/bf8478264b7744f00652b796293bf487d43f6c20) from [source 145bc7d](https://github.com/ghalysragab-ui/Understory/commit/145bc7d3cf285b566e3338617c8f82f8fe402941). The retrieved Pages branch matched the tested HTML, PCK, WebAssembly, JavaScript, audio worklets and credits byte for byte. Direct requests to the public site returned HTTP 403 from the cloud environment, including a second network check. Browser testing used the local export.

## The 6 km × 6 km forest

The new map covers 36 km², nine times the previous area. It has 35 mapped ponds, twelve named destinations and 69,275.59 m of expedition trails. The original three walks are still present, including the 211.62 m forest circuit from the landing. [Explore the outer habitats](docs/expansion.md) or see [four landscape views](docs/screens/outer-basin.jpg).

**I → Enable developer mode → Places → Travel** goes to the chosen viewpoint. The [travel panel](docs/screens/travel.png) retains the previous wildlife selection. Use **Landing** to return to the river. **N** switches the local map. The 30-minute day and 1 January start are unchanged.

![Amber Gorge in the browser](docs/screens/amber-gorge.png)

## Wildlife and decisions

There are 122 selectable species with both adult and juvenile models. The 82 additions include 42 mammals, 11 birds, 12 reptiles, 13 frogs and four fish. Of the full roster, 116 are eligible for natural encounters, including 49 provisional regional records and seven species that need broad water. The six marked Preview are held for local occurrence review. The reference catalogue remains outside the game. The walk is observation-only.

- [How animals choose](docs/decisions.md) covers sources, decision rules, uncertainty and encounters. Hunger competes with thirst, crowding, heat, fatigue and rain. Animals can interrupt a meal to watch a fleeing neighbour. A predator rushing at them can take priority over a closer animal. Visible feeding companions can lead a troop to a productive crown.
- There are 39 social species. Try **Family** for a mantled guereza on page 9 at Mbau Cathedral or a [shoal of barbs](docs/screens/barbs.png) on page 25 at the landing. Fish coordinate direction and spacing and probe the bed and banks. Vipers wait within striking distance. Four fishing birds can miss moving fish mid-strike.
- [Rendered portraits](docs/screens/river-wildlife.jpg) show staged animals in the game forest. The camera distance varies by subject. See the [new mammal](docs/mammals-new.md) and [river animal](docs/river-new.md) measurement notes. Measurements outside the documented references, behaviour rates, growth, population probabilities and the additional 164 synthesized cues are approximations.

## Verification and remaining work

Godot 4.7.2 stable, Compatibility and the existing single-thread Web preset. The project and wildlife checks passed. The catalogue validator still reports missing optional research fields. Runtime tuning is in GDScript. The strict export verified 244 figure variants and 5,164 packaged joints. The source ZIP booted after extraction. Package checks covered the 246 wildlife WAVs, recording credits, Web files and offline HTML.

Controlled tests covered all 122 species, distinct rates, alarms, cover and recovery, all 39 social groups, route selection, life stages and sight. The new decision tests cover a drink at a real bank profile, basking, crowding, priority between predators, ambush, an interrupted fishing attempt and shoal boundaries. Testing found two reed frogs could end a sweep overlapping geometry. A final overlap check for the smallest capsules fixed both.

The terrain tests sampled 278,920 trail grades and checked junctions. The maximum angle along these samples was 40.7°. Tests included the named destinations, four outer corners, both new fords and the original paths. The long network was sampled geometrically with selected sections physically traversed. The 200-year simulated landing gauge averaged 150.12 wet days and 1,686 mm per year. Wetness reconstruction for long-absent locations retains the last 1,024 updates.

A fixed-seed headless profile compared the previous revision with a development build after spreading the new sites out and narrowing initial activation distances for small newcomers. Both used pre-baked figures. At the landing, mean wildlife time fell from 3.20 to 2.41 ms per 30 Hz tick. During a sprint the average active population rose from 31.7 to 41.0 and mean wildlife time rose from 3.55 to 3.99 ms. The 99th percentile rose from 23.26 to 24.88 ms. These are single CPU runs on a shared machine, excluding rendering. The 84 m encounter and 120 m retention distances are unchanged.

All 35 headless test scripts passed during development. The expanded storm boundary changed the 2 January arrival time, so the calendar editing test now uses the same 02:50 landing storm as the climate test. The original circuit and ridge extension completed in both directions. The 1.45 km branch and both distant crossings also passed their controller checks.

Chromium 156 at 960 × 540 on Mesa llvmpipe loaded the WebGL 2 build. The test captured and released the pointer, opened inventory, placed and aged a family of barbs, travelled to Amber Gorge and Mbau Cathedral, placed a guereza troop, flew, landed, disabled the tools and exercised walk, crouch and sprint. The audio meter showed zero signal before clicking and while muted, with nonzero output after clicking and unmuting. Both the Web build and standalone HTML opened with zero console errors. The software renderer was slow. This run cannot establish Mac performance. Native portrait capture reported that the software driver could not change V-Sync.

The next review should check browser frame pacing in dense groups, long jumps between landmarks and how easily the smallest residents can be seen in water and foliage. Source stays on `codex/first-walk` pending merge. Only the exported Web files go to `gh-pages`.

## Earlier release history


[Play UNDERSTORY on GitHub Pages](https://ghalysragab-ui.github.io/Understory/). GitHub [deployed](https://github.com/ghalysragab-ui/Understory/actions/runs/51722201037) Web revision [`ea8d192`](https://github.com/ghalysragab-ui/Understory/commit/ea8d1925990415d348bb0625a50852fe075d391e) from [`49d550f`](https://github.com/ghalysragab-ui/Understory/commit/49d550f629d0ebc058f40eef75afc461f315a2df) on `codex/first-walk`. Only the Web export goes to `gh-pages`.

## Following a fleeing animal

A renewed approach can flush an animal from cover and extend its escape. During a [controlled pursuit](docs/navigation.md#controlled-observations), a Peters’ duiker moved 44 m after a single disturbance. Pursued by a runner at 6.3 m/s for 25 seconds, it finished 213.5 m from home. It resumed rest after 35.9 seconds of quiet. Dense forest and turns can shorten those distances.

The [encounter range](docs/WILDLIFE.md#following-an-animal) extends to 84 m on loaded terrain. The wild party stays in memory until the nearest member exceeds 120 m. The range test followed an individual into the dormant band and beyond unloading. Returning promptly restored its alarm. Staying away long enough let it recover.

### Frame timing and quality

The resolution, shadow settings, mesh detail, lighting and weather grid resolution are unchanged. The original and optimized forest shaders produced identical pixels in a fixed 960 × 540 landing view with wildlife and player hidden. The Web export checks all 1,816 joint meshes across 80 variants. It adds about 7 MB to the game data to avoid building those meshes while walking. A native first build of all variants took 770 ms procedurally and 268 ms loading from the exported package.

The terrain builder prepares distant rows in batches. Foot placement and path searches reuse the tile's original height samples. The walk spreads difficult detours across simulation ticks. The wetness map skips dry regions and uniform weather can update by filling the same full-resolution buffers.

The [fixed-route CPU check](docs/VERIFY.md#check-pursuit-and-pauses-during-a-sprint) ran on the previous and current Web data files in native headless Godot 4.7.2. Each row reports a separate measurement from one run on shared cloud hardware. The 99th percentile marks the threshold for the slowest 1% of updates.

| Measurement | Earlier release | This release |
| --- | ---: | ---: |
| First wildlife update | 209.64 ms | 109.23 ms |
| Wildlife at the landing, 99th percentile | 43.32 ms | 14.84 ms |
| Terrain on the sprint, 99th percentile | 27.95 ms | 10.47 ms |
| Wildlife on the sprint, 99th percentile | 36.25 ms | 18.32 ms |
| Wildlife on the sprint, 95th percentile | 7.39 ms | 9.08 ms |
| Wildlife on the sprint, mean | 2.40 ms | 2.83 ms |
| Mean active residents on the sprint | 23.0 | 31.7 |

The largest pauses shortened in this test. Tracking more animals also increased ordinary wildlife work during a sprint. Browser frame rate and the feel of movement on a Mac still need review.

### Rendered comparison and publication

Both exported packages ran in native Godot Compatibility on the same Mesa llvmpipe software renderer at 960 × 540 on High. Each run used seed 61283, the same 16 camera positions at dusk, one warm-up lap and three measured laps. These samples move the camera in large jumps. The driver could not change VSync.

| Web data | Median FPS | Median frame | 95th percentile frame | Median draws | Static / render memory on final lap |
| --- | ---: | ---: | ---: | ---: | ---: |
| Previous | 1.98 | 505.89 ms | 893.31 ms | 743.0 | 373.81 / 45.54 MiB |
| Current | 1.87 | 533.39 ms | 815.89 ms | 905.0 | 383.89 / 45.55 MiB |

Software rendering remained well below the frame rate target. The controlled CPU tests above measure specific work that can interrupt movement. They cannot predict the GPU load in Safari on a Mac.

The controller completed the 212 m and 730 m routes both ways during development. The final checks covered alarm persistence, navigation, escape behaviour, jumps, hunting, travelling groups, growth, appearance, voices, weather, wind and the developer calendar. A fresh source ZIP import and launch passed. Chromium 156 loaded the WebGL 2 export, captured the mouse, placed three adult chimpanzees and a youngster, advanced growth, flew, landed, walked, crouched, sprinted and toggled audio. The Web export and separately served single-file build logged zero console errors.

GitHub confirmed the deployment above. The retrieved branch matched the tested HTML, PCK, scripts, audio worklets, WebAssembly and credits. Both requests to the public address returned HTTP 403 from the cloud network. Browser checks used a local HTTP copy. Next, review sustained chases near the riverbank on the target Mac and press **H** to check frame rate while moving.

## Hunting, growth and chimpanzee families

Open **I → Enable developer mode → page 8 → Chimpanzee → Family**. Turn flight on and press **I** to watch the troop without disturbing it. The youngster has a pale face and a shorter stride. Use **Grow young +25%** to advance placed youngsters without changing the weather or the wild population.

![Adult and young chimpanzees, monkeys, guineafowl, bongos and leopards rendered in Godot](docs/screens/growth.jpg)

- [All 40 species](docs/WILDLIFE.md) have individual markings, sex and a [juvenile form](docs/life.md). Growth takes half a game day to twelve days depending on species. During a walk, residents keep their identities and continue to age even while out of view. A restart creates a new population. Births and mating are outside this update.
- [Chimpanzees](docs/appearance.md) have longer arms, high shoulders, a pronounced brow and a knuckle walk. They remember productive trees and danger, learn about food by watching one another and check on their young. [18 species](docs/parties.md) arrive in groups or pairs and the other 22 start singly. Groups can scatter or lose members.
- [Six adult hunters](docs/hunting.md) need enough hunger and a clear view of suitable prey. A leopard can stalk a duiker. A genet prefers small rodents and shrews. Chimpanzees only occasionally pursue small prey with a companion. A failed chase costs recovery time. A successful hunter eats at the catch and can be interrupted. The player remains an observer.
- [Obstacle checks](docs/navigation.md) account for growth, body clearance, low branches, takeoff and wings. A short route search can lead an animal back out of a dead end. Long barriers can still defeat it, and decorative twigs may clip an animation.

### Earlier checks for hunting and growth

Godot 4.7.2 passed the [headless checks](docs/VERIFY.md) for age, individual traits, feeding, social behaviour, navigation, escape, movement, streaming, controls and sound. The forest test observed 60 animals across all 18 social species and recorded six kinds of food. The controller completed both directions of the walk, including recovery, clock and weather checks. In 20 seeded close-range trials there were 14 moving catches and six escapes. These staged encounters test both outcomes. The proportions do not estimate wild hunting success. The [pursuit and meal](docs/hunting.md) and the portraits above are staged native Godot renders.

Chromium 156 on Mesa llvmpipe at 960 × 540 loaded the WebGL 2 export. A browser test enabled sound, changed the weather controls, placed [four adult chimpanzees and one youngster](docs/screens/troop.png), advanced the youngster to 45% maturity, flew, landed, cleared the group, walked, crouched and sprinted. Muting brought the output to zero and unmuting restored it. The exported site and single-file version reported zero console errors. The source ZIP matched the scripts, shaders, audio and scenes, and a fresh import and launch succeeded.

GitHub confirmed the earlier hunting release. The retrieved branch matched the tested HTML, PCK, JavaScript, WebAssembly and credits byte for byte. Direct requests to the public address from this cloud environment returned HTTP 403, so the browser check used the local HTTP export. The next review is on Mac hardware, particularly the size and gait of the chimpanzees, group movement through dense growth and frame pacing.

## The 2 km × 2 km basin

Turn around at the landing, walk south to the end of the deck and take the west fork towards the palms. A 139 m trail curves around a lily pond. For a longer walk, head through the flooded grove towards the mineral clearing, then follow a new branch out to the western ponds. The inventory map shows the entire network. The top-right map follows you at a local scale.

![Lily pond, open glades, fruiting understory, fig forest and palms in Godot](docs/screens/regions.jpg)

The game adds nine ponds and nine glades. Moving between riverbank forest, palms, fig groves, copper-tipped crowns, mbau, grass and ridge woodland changes the mix of trees, shrubs, ferns and grasses. The paths and terrain stay fixed. Each fresh game chooses new wildlife sites and rolls their occupancy. **R** returns you to the landing in the same game.

- The [previous ten mammals](docs/screens/third-wildlife.jpg) remain in the forest. See the [species guide](docs/WILDLIFE.md), [escape speeds and evidence](docs/speeds.md) and [food preferences](docs/diets.md). Speeds are estimates. Eight new species await confirmation in this part of the DRC. The twenty new audio cues are edits of CC0 stand-ins.
- **Shift** sprints at 6.30 m/s. **C** crouches at 0.75 m/s. Walking is 2.30 m/s. Short bursts let 52 of 122 species outpace a sprint at standard size on clear ground. Weather and surface affect the reach of footsteps. Look down to see your [field clothes, boots and working watch](docs/screens/hunter.jpg).
- Starting wildlife ranges vary from 29 to 58 m. Encounters extend beyond those starting ranges. Ground positions, hunger, alarm and recent meals are remembered for the same day.
- Outer terrain, collisions, branches, understory and loose leaves load in 24 m squares. A separate unload boundary reduces repeated work while turning. The first 12 m around the landing are clear of wildlife on arrival.

### Earlier rendering cost with hunts and growth

Godot 4.7.2 native Compatibility on Mesa llvmpipe at 960 × 540, seed 61283. After one warm-up, the renderer sampled 16 camera positions on each of three laps. The software driver could not change VSync. Both quality settings missed the target on this machine. This test does not measure a Mac GPU.

| Quality | Median FPS | 95th percentile frame | Median draws | Godot static / render memory, all three laps |
| --- | ---: | ---: | ---: | ---: |
| High | 1.92 | 811.57 ms | 743.0 | 375.53 / 45.54 MiB |
| Low | 1.84 | 907.94 ms | 631.0 | 375.53 / 47.32 MiB |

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

Open **I → Enable developer mode**. Pick a species on any of eight pages. Choose **Adults** or **Family** for social species and **Adult** or **Young** for solitary ones. Press **I** to return to the forest. The camera faces the new arrival. Placement searches for a gap between plants and solid obstacles. If the view is too crowded, move a few steps and try again. The panel pauses animals you placed while the rest of the forest keeps running.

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
| Continue, P, I | Resume a local game, save now, or open the pack to save and return to the title. |
| O, / | Open the animal journal or the controls. In the journal, slash starts a search. |
| F, Tab | Collect, load, deliver or open the local desk or cabin. Tab changes sections. |
| Z, U | Drag or release, push or park the barrow. U unloads one body. |
| I then B | Check weight, slots, level and XP. Select a packed item to drop it. |
| E, Shift | Toggle focus with gear equipped. Hold Shift during focus for temporary slow motion. |
| X, click | Cycle gear or free hands. The bow styles respond to holding and releasing. Other styles use a click. |
| New Game, Congo Jungle | Choose the sole map in Africa. Back or Esc returns to the title from map selection. |
| Mouse, Esc | Selecting the map enables sound and mouse look. Press Esc to release the pointer and click to resume. |
| WASD, Shift, C, Space | Walk, sprint, crouch, jump. R returns to the landing. |
| I | Open or close the inventory. Drag the map or use arrows and Enter. |
| Enable developer mode or F2 in the inventory | Open tools for flight, time, temperature, month and animals. Use Tab, arrows and Enter or the mouse. |
| F3 in developer mode | Toggle flight. Aim and use WASD, Space to rise, C to descend and Shift to accelerate. |
| N, B, M | Toggle the map, the small footstep dip and mute respectively. |
| 1, 2, 3, 4 | Blend to dawn, midday, dusk or night over three seconds, then hold. T pauses or resumes the day cycle. |
| Y | Go to the first day of the next month at the same hour and restore seasonal weather. |
| V, J, G | Toggle automatic weather, start a passing shower or cycle wind strength. |
| 5, 6, 7, 8, 9, 0 | Review clear sky, overcast, light rain, heavy rain, storm or clearing mist. L enables optional flashes. |
| Q, H | Switch between High and Low quality, toggle statistics. |

The [daylight cycle](docs/screens/daylight.jpg) runs from 18:15 on 1 January, Year 1. A full day takes 30 minutes. The calendar handles month boundaries and leap years. The north-up map shows your heading, trails, river, weather, date and local time. Choose Continue to resume the saved walk.

## Where to walk

The 120 × 120 m core, ridge loop and 400 m forest all sit inside the larger landscape. The current map extends 3 km from the centre in each direction. Slopes, trees and rocks affect which routes can be walked.

Start on the [timber landing](docs/screens/arrival.jpg). Walk under the arch and follow copper leaves into Mbau Hall.

- **River loop** · Keep right for a 212 m walk through mixed forest and the windthrow gap. Look for the lantern on the return across the ford.
- **Flooded grove and ridge** · Turn left by the pink ginger. Walk past two root islands, the cascade, the upstream ford, the ridge and finally umbrella trees before the southern ford. The extension is 677 m in plan. The full walk from the landing takes about 5 minutes 17 seconds at 2.30 m/s.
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
| Controller and body | 16.500 m in ten seconds on level ground at the original walking speed. Foot placement, visible feet and hands, six gaits, stopping, jump, head clearance, focus loss, return, camera motion and B passed. |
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

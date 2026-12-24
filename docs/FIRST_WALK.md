# First Walk • the playable brief

Make the forest worth exploring before adding anything else. Build in game/ with Godot 4, GDScript, Compatibility and metric scale. The first demo is a continuous **120 × 120 m** core. After visual review, the first stage of [the expansion plan](../future/ROADMAP.md) extends the same forest to 250 × 250 m. Keep the original walk intact. Build the core in the following order. A missing browser tool must not stop work on the playable source.

## 1 · Open on the bend

![River concept](art/River.png)

Place the first-person camera on a low timber landing. Give control immediately. Move the pictured lantern onto a fixed post at the left edge. Replace the duiker's focal point with a patch of amber-lit bark, ochre earth and curled leaves. Keep the warm trail on the left, a split indigo buttress near centre, and flowing teal water on the right. Frame a sliver of coral sky beyond the bend. Keep dark space between light sources.

Author the view by hand. Use three-dimensional branching forms, bold curved leaves, two or three bands of colour, a few sharp navy edges and short painted marks that follow the surface. Keep bark strokes anchored when turning. Use cool receding crowns for distance and broad foreground leaves for parallax. No billboard forest, background PNGs, crawling screen-space dots, excessive bloom or noisy photo textures.

**First check** — Walk ten metres, turn back and circle the nearest root. The lantern stays on the post, the trunk has a back, and the river continues around the bend. Try the first Web export before filling the rest of the world.

## 2 · Compose one memorable loop

![Habitats in reading order, shaded mbau stand, mixed forest, storm gap and river](art/Habitats.png)

Build a winding 180–220 m route. A 198 m route takes two minutes at 1.65 m/s on level ground. Keep lateral space to explore. Place landmarks in this core independently of the archived map coordinates.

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

## 3 · Direct the light

Instantiate [forest_clock.gd](../game/environment/forest_clock.gd) once. Call advance(delta) with real seconds each frame. Read hour as decimal hours and lighting_interval() for the two neighbouring key times and blend weight. Use select_preset(1–4) on a fresh press and toggle_cycle() on T. Start held at **18:15**. Presets blend for three seconds and hold. T toggles a **30-minute** real-time day. Keep water, wind, rain and sound running when time is held.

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

Drive sky cover, rain, wind, wetness and visibility from one weather controller independent of the clock. Use deterministic presets for repeatable review. Blend conditions gradually. Do not replace a scene or reset the player. First finish a full clear → shower → drip sequence, then complete these variations.

- 5 clear, 6 overcast, 7 light rain, 8 heavy rain, 9 storm, 0 post-rain mist. Interpolate partly cloudy light between clear and overcast. Combine morning mist with dawn and local low ground.
- Use one low-frequency travelling gust field for crowns, branches, tips, lianas and water. Offset phase by position. Hold roots still. Bend nearby soft leaves aside and let them recover smoothly. A fern moves faster than a broad leaf. Long vines stay attached.
- Start with canopy rustle, then leaf movement and sparse drops. Put splashes on surfaces. Keep rain out of solid cover. Give the storm stronger gusts and delayed thunder. Leave lightning off by default and provide an opt-in key L with restrained flashes.
- Store wetness separately. Water gathers in depressions and shallow prints. Bark and soil darken, waxy leaves get a narrow broken highlight, and the canopy keeps dripping after rain stops. Dry sunlit patches first.
- Animate broken horizontal turquoise strokes over a darker river. Keep the shallows translucent, split the pattern around stones, add contact rings at actual footfalls and preserve current direction in changing wind.
- Use spatial river and drip loops, nearby rustle and footsteps on boards, soil, litter and water. Blend these during the walk. Check actual browser audio playback. Use original or licensed assets and document their source.

## 5 · Controls and limits

WASD move, mouse look, Shift brisk pace, C crouch, Space small grounded jump, R recover to landing. Eye heights 1.65 m and 1.05 m. Speeds 1.65, 4.2 and 0.85 m/s for walk, brisk and crouch. Normalise diagonals and check head clearance. After visual review, add a slight vertical dip on foot contact. B toggles it off or on. Keep the horizon level. First click captures the pointer and enables sound, Esc releases, click resumes. Clear input on focus loss. Use browser-safe keys H for optional statistics, G for wind intensity, Q for quality and M for mute. Keep overlays off by default.

The first walk contains no creatures, animal calls, visible hands, carried equipment, economy, missions, saves, permanent HUD or menu. The images describe the look only. Finish the [verification checklist](VERIFY.md) before expansion.

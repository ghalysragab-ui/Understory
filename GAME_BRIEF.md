# First Walk · The Ituri forest

**Game revision `93f33c0` on `codex/first-walk`.** This is the version for visual and sound review. The separate GitHub Pages deployment still contains the earlier build. Merging into `main` and updating the public site are pending. Wildlife, missions and progression remain outside this milestone.

## Play

Open `game/project.godot` with Godot 4.7.2 stable and press F5. On the command line use `godot --headless --path game --import` once, then `godot --path game`. If configured in this cloud, source `/workspace/.understory-godot/env.sh` first.

| Controls | Effect |
|---|---|
| Click, mouse, Esc | Enable sound and mouse look, turn, release the pointer. Click again to resume. |
| WASD, Shift, C, Space | Walk, move briskly, crouch, jump. R returns to the landing. |
| N, B, M | Toggle the map, the small footstep dip and mute respectively. |
| 1, 2, 3, 4 | Blend to dawn, midday, dusk or night over three seconds, then hold. T pauses or resumes the day cycle. |
| Y | Go to the first day of the next month at the same hour and restore seasonal weather. |
| V, J, G | Toggle automatic weather, start a passing shower or cycle wind strength. |
| 5, 6, 7, 8, 9, 0 | Review clear sky, overcast, light rain, heavy rain, storm or clearing mist. L enables optional flashes. |
| Q, H | Switch between High and Low quality, toggle statistics. |

The [daylight cycle](docs/screens/daylight.jpg) runs from 18:15 on 1 January, Year 1. A full day takes 30 minutes. The calendar handles month boundaries and leap years. The north-up map shows your heading, trails, river, weather, date and local time. Restarting the game resets the walk.

## Where to walk

The 120 × 120 m core and the first 250 × 250 m expansion now sit inside roughly **400 × 400 m** of forest. Irregular slopes, trees and rocks limit the precise walkable area. Terrain extends to ±216 m in 24 m tiles that load with their collision.

Start on the [timber landing](docs/screens/arrival.jpg). Walk under the arch and follow copper leaves into Mbau Hall.

- **River loop** · Keep right for a 212 m walk through mixed forest and the windthrow gap. Look for the lantern on the return across the ford.
- **Flooded grove and ridge** · Turn left by the pink ginger. Walk past two root islands, the cascade, the upstream ford, the ridge and finally umbrella trees before the southern ford. The extension is 677 m in plan. The full walk from the landing takes about 7 minutes 22 seconds at normal pace.
- **Outermost trail** · Follow the western branch at the flooded grove. The new 1.45 km trail joins the grove at two points. From the northern fork it runs through a muddy mineral clearing, over a granite summit, through a dense broadleaf tunnel, down a vine-hung ravine and into a raffia swamp. Look for two more river crossings along the way.

![Clearing, outcrop, broadleaf tunnel, ravine, raffia swamp and a step in Mbau Hall](docs/screens/forest.jpg)

The [field notes](docs/FIELD_NOTES.md) describe the Congo Basin influences and regional climate data. The trees, plants, body, map and shaders are original. The [river and pools](docs/screens/river.jpg) have broken reflections, visible shallows and footfall rings. Painted strokes follow the current. Intermittent gusts carry white strokes along the direction of the moving foliage. The [active design](docs/FIRST_WALK.md) still governs the art direction.

## Physical contact and sound

Look down to see the plain black body. The visible sole landing on the floor determines which surface sounds, where ripples start and which fallen leaves move. Up to four blades under the foot can tip and slide a short way, settling on the local terrain. Damp leaves move less. The planted foot stays in place during a stride. The camera dips up to 11 mm at a walk, 5 mm crouched or 16 mm moving briskly. B switches off camera motion independently.

Hands, torso and legs press nearby foliage aside. Flexible growth springs back around a fixed base. Moving through a plant can trigger a rustle at most once every 1.6 seconds. The canopy, river, waterfall and pools fade with location. Footsteps respond to boards, soil, sand, dry litter, wet litter and water. Three [CC0 recordings](game/CREDITS.md) supply wind, stream and leaf sounds.

## Verification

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

## Performance and remaining review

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

Generated builds and video stay outside Git. The next step is review of the movement, local sounds, water and new habitats on the target device.

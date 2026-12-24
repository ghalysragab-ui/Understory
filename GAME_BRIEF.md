# First Walk · The longer Ituri trail

**Implementation `e5a0589` on `codex/first-walk`, following the reviewed build `d855608`.** Merge into `main` is pending. The public demo is retired. This revision stays unpublished while the expanded route, movement and sound await review. Wildlife, missions and progression remain out of scope.

## Play

Use Godot 4.7.2 stable, Compatibility. Run `godot --headless --path game --import` on a clean checkout, then `godot --path game`. If configured in this cloud, source `/workspace/.understory-godot/env.sh` before Godot commands. The source ZIP opens directly at project.godot.

- Click for sound and mouse look. Esc releases the pointer. Click again to resume.
- WASD to walk, hold Shift for brisk pace or C to crouch, Space for a grounded jump, R to return to the landing. B toggles step motion without changing movement, leaf response or sound.
- 1 dawn, 2 midday, 3 dusk, 4 night. Presets blend for three seconds then hold. T toggles the 30-minute cycle. The original clock starts held at 18:15.
- 5 clear, 6 overcast, 7 light rain, 8 heavy rain, 9 storm, 0 post-rain mist. L opts into storm flashes. G cycles natural, lighter and stronger wind.
- Q toggles High and Low. H toggles statistics. M toggles mute.

## Two walks from one landing

The 120 × 120 m core now sits inside a continuous **250 × 250 m** forest. Terrain extends to ±144 m. Steep, irregular slopes around ±125 m, water, rocks and trees limit the precise walkable area. Ground and its matching collision load in 24 m tiles as the player walks. The plants and trees use seeded, distance-culled groups.

Start on the [timber landing](docs/screens/landing.png). Go under the arch and follow the copper litter into Mbau Hall. At the fork take either path.

- **Short loop** · Keep right through the mixed stand and the windthrow gap. Cross the original ford and return across the river by the lantern. The original centreline measures 211.62 m in plan.
- **Long loop** · Bear left beside the pink and white flowers. The 677.33 m extension crosses the edge of a flooded grove with two root islands. Look across the river for the two-tier cascade before crossing upstream. Climb the ridge and look west across the canopy. The trail descends through an opening of umbrella trees and crosses the southern ford. Including the shared approach and return, a walk takes about 7 minutes 22 seconds at normal pace.

![Ginger at the fork, flooded grove, cascade and ridge](docs/screens/ituri.jpg)

The new plant forms draw on Congo Basin habitats. Spiral ginger (*Costus afer*) blooms along brighter paths. Juvenile *Raphia laurentii* palms grow on wet ground, with papyrus (*Cyperus papyrus*) in the shallows. Mbau dominance, *Cynometra* buttresses, *Julbernardia* crowns, *Musanga* pioneers, broad Marantaceae and divided ferns remain. The wetland uses stylised reflections of the root islands and sky. See [asset credits](game/CREDITS.md) and the [active design](docs/FIRST_WALK.md).

## Footfalls

Look down and walk through the copper litter. Each foot disturbs up to seven nearby leaves. They roll, turn and settle over the terrain triangles and can be kicked again. Their positions last for the current walk. Twigs, roots and pods stay put. A small vertical camera movement starts on contact and settles in 0.22 seconds. Its peak is 11 mm at a walk, 5 mm crouched and 16 mm at a brisk pace. There is no roll or change to the player's collision shape.

The four footstep surfaces share a gain of −12.5 dB, down 8 dB. The two alternating emitters follow the feet. A separate step-triggered brush sample had become very loud at close range. It now uses a one-metre reference distance and a −17 dB cap. The environmental loops and thunder retain their previous levels.

## Verification

The [acceptance procedure](docs/VERIFY.md) passed brief integrity, the standalone clock with 1,440 lighting samples, import, 120-frame headless launch and strict single-thread Web export. The packaged source imported and launched from a clean unpack. The clock and Web preset are unchanged.

| Check | Result |
|---|---|
| Short loop | Forward 212.24 m in 128.58 s and reverse 212.25 m in 128.57 s of simulated time. All 28 water contacts per lap produced rings. The 37.12 m split-root detour passed. |
| Long loop | Forward 729.81 m in 442.15 s and reverse 729.94 m in 442.28 s. All 53 water contacts per lap produced rings. Both laps returned to the landing using real player physics. |
| Litter | `tests/test_litter.gd` accounted for 10,996 leaves before and after contact. Of the sampled strides on land, 221 of 260 on the core and 707 of 789 on the outer trail moved nearby leaves. Both sets passed travel, lift, settlement and ground checks. |
| Controller | 16.500 m in ten seconds on level ground. Diagonal, brisk, crouch, head clearance, grounded jump, focus loss, sidestep, recovery, step dip and B passed. |
| Weather and time | Held dusk, interrupted blend, midnight wrap, pause, weather transitions, wetting, drying, after-drips, wind control, lightning opt-in and mute passed. |
| Rendered views | Godot 4.7.2, 1280 × 720, seed 61283, 67° vertical field of view. Compare the [original route poses](docs/screens/poses.txt) and [expanded views](docs/screens/outer-poses.txt). Reviewed four times of day, rain, clearing mist, High and Low, both sides of the wetland, cascade, foliage and ridge. |
| Footfall recording | Five-second Godot movie at a fixed 30 FPS with a peak of 11 leaves airborne across overlapping steps. In the same Mbau Hall walk, the stereo mix peak dropped from −0.1 to −13.7 dBFS after the close brush fix. This is a capture of the whole mix. |
| [Browser log](docs/screens/browser.txt) | Chromium 156, 960 × 540 WebGL 2, ANGLE Mesa llvmpipe. The Web export loaded over local HTTP. Click capture, mouse turn, walking, Esc, recapture and sound passed. The audio meter rose after click, fell to zero on mute and recovered. No console errors. |

### Performance and limits

Mesa llvmpipe software rendering, 960 × 540. One warm-up lap followed by three measured laps at 48 camera samples per lap of the original route. This measures frame cost while sampling positions. Walking speed is tested separately. Run `godot --path game --disable-vsync --resolution 960x540 --script ../tests/performance.gd -- --samples=48`, adding `--low` for Low.

| Quality | Median FPS | p95 frame | Median draws | Static / render memory at lap boundaries |
|---|---:|---:|---:|---:|
| High | 3.02 | 623.51 ms | 230.5 | 171.11 / 23.74 MiB |
| Low | 4.15 | 405.72 ms | 210.5 | 171.11 / 25.51 MiB |

The cloud renderer missed both speed targets and reported unsupported VSync changes. Hardware GPU and Mac performance, a continuous human playthrough and perceived sound balance still need review. Large roots and trunks use approximate collision. Distant changes of detail and fine clipping may remain. Kew and GBIF were inaccessible from this environment. The planting is a regional interpretation and exact occurrence at an Ituri survey site remains unverified.

## Artifacts

Run `python3 tools/check_web.py --strict --export` with matching standard Web templates, then `python3 tools/package_walk.py`. This produces `build/UNDERSTORY-Source.zip`, `build/UNDERSTORY-Web.zip` and `build/UNDERSTORY-First-Walk.html`. Keep the Web ZIP contents together and serve over HTTP. The single HTML requires a modern WebGL 2 browser with gzip decompression support. This revision's browser test covered the multi-file Web export. Generated builds and video stay outside Git.

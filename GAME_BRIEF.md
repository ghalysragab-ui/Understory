# First Walk · Visual review

**Playable core on branch `work`, implementation commit `375a928` based on `d009467`.** Merge pending. Hold here for visual review. The next work is feedback on the forest and performance on the intended device. No wildlife, HUD by default, missions or progression.

## Play

Use Godot 4.7.2 stable, Compatibility. Run `godot --headless --path game --import` on a clean checkout, then `godot --path game`. If configured in this cloud, source `/workspace/.understory-godot/env.sh` before Godot commands. The source ZIP opens directly at project.godot.

- Click for sound and mouse look. Esc releases the pointer. Click again to resume.
- WASD to walk, hold Shift for brisk pace or C to crouch, Space for a grounded jump, R to recover.
- 1 dawn, 2 midday, 3 dusk, 4 night. Presets blend for three seconds then hold. T toggles the 30-minute cycle. The original clock starts held at 18:15.
- 5 clear, 6 overcast, 7 light rain, 8 heavy rain, 9 storm, 0 post-rain mist. L opts into storm flashes. G cycles natural, lighter and stronger wind.
- Q toggles High and Low. H toggles statistics. M toggles mute.

## Route and look

The 120 × 120 m core is centred on the origin. Terrain extends to ±72 m for the outer landscape. Irregular steep slopes near ±60 m, water, trees and rocks limit the exact walkable footprint. The path measures 211.62 m in plan. Start on the [timber landing](docs/screens/landing.png), go under the arch, follow the copper litter through Mbau Hall and the mixed stand, pass the windthrow in the pioneer gap, cross the northern ford and follow the opposite bank back to the lantern.

The forest uses seeded local meshes, instanced plant groups, painted bark and soil, a shadow-casting sun and distance haze. The same scene runs in the browser. Wind, rain, residual drips, spatial sounds, wetness, and river current continue when the clock is held. The supplied paintings directed silhouette and color. See [asset credits](game/CREDITS.md) and the [active design](docs/FIRST_WALK.md).

## Verification

The [acceptance procedure](docs/VERIFY.md) passed brief integrity, the standalone clock including 1,440 lighting samples, import, 120-frame headless launch, and strict single-thread Web export. The packaged source also imported and launched from a clean unpack. The clock and Web preset were unchanged.

| Check | Result |
|---|---|
| `godot --headless --path game --fixed-fps 60 --script ../tests/test_walk.gd` | Forward 212.24 m in 128.58 s and reverse 212.25 m in 128.57 s of simulated time. Each lap produced 39 water contacts with matched ripple positions. The 37.12 m detour circled the root through deeper water and climbed back onto the landing. |
| Controller | 16.500 m in ten seconds on level ground. Diagonal, brisk, crouch, head clearance, grounded jump, focus loss, sidestep and recovery passed. |
| Weather and time | Held dusk, interrupted blend, midnight wrap, pause, weather transitions, wetting and drying, after-drips, wind control, lightning opt-in and mute passed. |
| Rendered review | 13 native 1280 × 720 captures with seed 61283 and 67° vertical field of view. Compared dawn, midday, dusk, night, High and Low, the reverse approach, grove, mixed stand, gap, ford in three conditions and return. See [camera records](docs/screens/poses.txt). Reproduce on a display with `godot --path game --script ../tests/capture.gd`. |
| [Browser results](docs/screens/browser.txt) | Chromium 156, 960 × 540 WebGL 2, ANGLE Mesa llvmpipe. Single-file HTTP load, click capture, mouse turn, walking, Esc, recapture and sound passed. The audio meter started at zero, rose after click, fell to zero on mute and recovered. No console errors. Cloud policy blocked direct file URLs. |

### Performance and limits

Mesa llvmpipe software rendering, 960 × 540. One warm-up lap followed by three measured laps at 48 camera samples per lap, without real-time walking. Measured before the final water, soil, bank and collision refinements. Run `godot --path game --disable-vsync --resolution 960x540 --script ../tests/performance.gd -- --samples=48`, adding `--low` for Low.

| Quality | Median FPS | p95 frame | Median draws | Static / render memory at lap boundaries |
|---|---:|---:|---:|---:|
| High | 3.84 | 405.02 ms | 216 | 109.61 / 18.98 MiB, stable |
| Low | 4.02 | 409.65 ms | 195.5 | 109.61 / 20.75 MiB, stable |

Both missed the speed targets. The cloud display reported unsupported VSync changes. Software Chromium was also slow, especially SwiftShader, where the initial browser test stalled during screenshots. The successful run used ANGLE with llvmpipe. Hardware GPU, Mac, mobile, perceptual audio quality and a continuous human playthrough remain untested. Plant contact and gust response are shader-driven and have no isolated motion measurement. Large roots and trunks use approximate collision. Fine clipping and distant changes of detail may remain. The two linked botanical references returned HTTP 403, so the plant forms follow the supplied studies without independent botanical verification.

## Artifacts

Run `python3 tools/check_web.py --strict --export` with matching standard Web templates, then `python3 tools/package_walk.py`. This produces `build/UNDERSTORY-Source.zip`, `build/UNDERSTORY-Web.zip` and `build/UNDERSTORY-First-Walk.html`. The Web ZIP needs HTTP serving with its files together. The single HTML embeds those assets and requires a modern WebGL 2 browser with gzip decompression support. Generated packages and all captures accompany the handoff outside Git.

# First Walk • evidence for handoff

Run from the repository root. Report failed, blocked and unrun checks separately. Never count a generated illustration or a successful import as a playtest.

## Before building

```sh
python3 tools/check_brief.py
python3 tools/check_web.py
godot --headless --script tests/test_clock.gd
```

The first check validates the active brief, links, four times, reference integrity and folder boundaries. The second reports the editor, standard templates and project status. Its default mode permits preparatory work. Missing game/project.godot is expected on first checkout. The clock test needs no project. The separate deferred catalogue check is `python3 tools/check_wildlife.py`.

Use the installed Godot 4 build with Web support (4.3 or newer). Use GDScript, gl_compatibility and the committed single-threaded Web preset. For the official Godot 4.8 stable standard editor, if templates are missing and the environment allows downloads, run this once in the cloud environment setup. Prefer an existing package via `--archive /path/to/file.tpz` if available.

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
python3 tools/check_web.py --strict --export
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

Read the logs for script, shader and resource errors. Open the served index.html from a browser on the same host or use the environment's supported preview. A remote loopback address will not open on a different Mac. Keep all export companions together. Do not publish to a public website automatically. A source ZIP should have project.godot at its root, include all runtime files and exclude .godot caches, reference art and credentials.

## Review one scene under controlled changes

Save the seed, transform, field of view, resolution, weather, quality and engine version. Use an identical viewpoint for each comparison. Provide the actual images when rendering works. Otherwise mark visual review pending.

| Test | Acceptance |
|---|---|
| Landing at 06:15, 12:30, 18:15 and 22:00 | Same framing. Shadows change direction and length. The path stays visible at night. At sunset a warm left path and bright river marks on the right lead around a dark buttress. |
| Walk away and return | Visible parallax, no backdrop tricks, crawling texture, detached shadow, obvious disappearing plant or flat rear of a root. |
| Ford before, during and after rain | Current moves downstream at every time. Rings occur at contact. Drips and wet patches persist after the rain. |
| Wind and canopy | A gust reaches the crown and undergrowth at different times. Root bases remain fixed. Touch a fern and wait for it to settle. |
| Movement | Traverse the loop both ways, leave the trail and recover to the landing. No stuck keys after focus loss. No snag on soft plants, sinking through rocks or standing into a low branch. Ten seconds of steady walking on level ground covers 16.5 m within 2%. |
| Clock | Hold sunset for an entire walk. Change time during a blend, cross midnight, then pause. Confirm rain and water motion continue. |
| Browser | In a WebGL 2 browser verify loading, click capture, mouse movement, click-enabled sound, Esc release and recapture. Record browser, resolution, device or software renderer and any console errors. |
| Performance | After warm-up, walk the same loop three times. Record median FPS, 95th percentile frame time, draw calls and memory trend. Aim for 60 FPS, with 30 on Low as a fallback. Give actual measurements. Never infer Mac performance from a cloud renderer. |

Compare Low and High at the same pose. Retain the silhouettes, paths and palette on Low. Reduce distant motion, shadow distance and extra light effects before thinning the nearby forest. Recheck the worst visible problem after fixing it.

## Completion report

Record the route length, traversable dimensions, controls, tests with evidence, temporary assets and known defects in GAME_BRIEF.md. Provide the source artifact and a working browser preview or export when possible. Identify the commit and changes that still need merging. Stop at the core for review.

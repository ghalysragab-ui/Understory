# First Walk · Implementation status

**Active milestone** — Build the first playable 120 × 120 m forest. The repository currently contains a tested standalone clock, a Web export preset, environment checks and visual references. It does not yet contain a playable Godot scene.

## Baseline checks

The clock passed preset switching, interruption and 1,440 time samples on Godot 4.8 stable. The preset produced a Web export with the clock in a disposable validation scene. No forest was rendered. The cloud environment still needs its own template check. The catalogue check covers IDs and structure, not biological accuracy.

## Next work

1. Check the environment. Create game/project.godot, main scene and the first-person controller. Demonstrate the river bend at the approved viewpoint. Test a minimal Web export early.
2. Complete the grove, gap, ford and return walk. Connect the existing clock to the sun, sky, water, lantern and fog.
3. Add the wind, rain, wetness and audio pass. Verify the same scene in motion in both directions.
4. Run [the acceptance checks](docs/VERIFY.md), attach evidence and replace this checklist with actual status. Hold for visual review.

## Handoff

Record engine version, current branch, launch command, exact controls, measured loop length, actual play area, known defects, untested items, and next task. Link the source ZIP and browser test results when they exist. A headless check cannot establish the quality of the visuals.

The active brief is [First Walk](docs/FIRST_WALK.md). Continue from the code in this repository. Historical stage numbers do not determine what to do next.

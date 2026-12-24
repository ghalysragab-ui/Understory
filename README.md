# UNDERSTORY
### First Walk · Ituri, Democratic Republic of the Congo

A first-person walk along a rainforest river. The player enters at dusk and follows the light from a timber landing to a shaded grove and a shallow ford.

![Rendered dusk on the landing](docs/screens/landing.png)

*Godot 4.7.2 viewport capture. The [river painting](docs/art/River.png) guided the composition.*

## Play First Walk

Open `game/project.godot` in Godot 4.7.2 and press F5, or run the following commands at the repository root.

```sh
godot --headless --path game --import
godot --path game
```

Click for sound and mouse look, then follow the trail with WASD. Shift moves faster, C crouches, Space jumps and R returns to the landing. See [the handoff](GAME_BRIEF.md) for all controls, measured performance and Web packaging.

## Where to look

| Path | Purpose |
|---|---|
| [Current status](GAME_BRIEF.md) | What exists and what still needs building |
| [First Walk](docs/FIRST_WALK.md) | Active design, controls, art and completion criteria |
| [Verification](docs/VERIFY.md) | Godot tests, export and camera comparisons |
| [Runtime](game/) | Godot project location, clock and Web preset |
| [Expansion plan](future/ROADMAP.md) | Larger world and future systems |
| [Wildlife](future/wildlife/) | Deferred catalogue and movement notes |
| [Original documents](archive/) | Preserved for historical reference only |

The cloud environment provides tools. A published environment alone does not publish a game. Check the status file for build availability.

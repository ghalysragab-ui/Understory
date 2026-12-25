# UNDERSTORY
### First Walk · Ituri, Democratic Republic of the Congo

Begin on a timber landing at dusk on 1 January, Year 1. Walk under the arch and follow the copper leaves to Mbau Hall. Keep right for the 212 m walk, or turn left at the ginger flowers for the flooded grove. The outermost trail adds 1.45 km through a mineral clearing, granite summit, broadleaf thicket, ravine and raffia swamp.

![Rendered dusk on the landing](docs/screens/wildlife-landing.jpg)

*WebGL 2 capture of the Godot 4.7.2 build. The [river painting](docs/art/River.png) guided the composition.*

## Wildlife

Ten [forest residents](docs/WILDLIFE.md) now forage, rest and react to the walker. A shrew may be common and still disappear before you reach it. Approach slowly with C to hear foraging sounds. A startled guineafowl can call out to its flock. Watch for the group to take cover, look around and return. The new walk randomises which habitats are occupied.

## Play First Walk

Open `game/project.godot` in Godot 4.7.2 and press F5, or run the following commands at the repository root.

```sh
godot --headless --path game --import
godot --path game
```

Click for sound and mouse look, then follow the trail with WASD. Shift moves faster, C crouches, Space jumps and R returns to the landing. Look down to see your hands and feet. Brush past a fern or step into the litter to see the leaves move. N hides the map, B toggles the camera dip and Y advances to the next month. See [the handoff](GAME_BRIEF.md) for all controls, measured performance and Web packaging.

## Where to look

| Path | Purpose |
|---|---|
| [Current status](GAME_BRIEF.md) | What exists and what still needs building |
| [First Walk](docs/FIRST_WALK.md) | Active design, controls, art and completion criteria |
| [New forest views](docs/screens/forest.jpg) | Five habitats and a close look at a footfall |
| [Field notes](docs/FIELD_NOTES.md) | Congo Basin habitats, climate and sources |
| [Verification](docs/VERIFY.md) | Godot tests, export and camera comparisons |
| [Runtime](game/) | Godot project location, clock and Web preset |
| [Expansion plan](future/ROADMAP.md) | Larger world and future systems |
| [Wildlife](docs/WILDLIFE.md) | Current species, habitat rates and behaviour |
| [Research catalogue](future/wildlife/) | Full roster and design references |
| [Original documents](archive/) | Preserved for historical reference only |

The cloud environment provides tools. A published environment alone does not publish a game. Check the status file for build availability.

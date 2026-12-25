# Moving through the forest

## Ground routes

Each animal sizes a collision capsule from its current height, width and growth. A sweep checks the space between two positions, including a thin obstacle that both endpoints clear. A low ray checks the toes. Nearby companions need clearance along that same segment. Companions that start too close can separate. Tall animals also check the local tree index at neck height for low boughs beyond the player colliders.

An animal approaching food, prey or home looks up to 0.9–1.8 m beyond its intended step, bounded by the goal. A root can still be crossed with a species-sized jump when its arc and landing are clear. If the route closes, a short weighted A* search can find a path that initially leads away from the goal. An animal fleeing into a pocket can also back out, with a buffer around the threat.

- A search expands at most 64 cells. Grid spacing varies from 0.46 to 1.38 m with body size. Edges must pass the normal slope, water and clearance checks.
- A route lasts at most 18 seconds. Changing activity, a goal shift over 0.6 m or a blocked leg discards it. Each leg is checked again before use. Failed searches for the same goal have a 1.4 second retry delay.
- Movement rechecks the ground at intervals of at most 10 cm. A newly arrived companion or a streamed obstacle can interrupt a route.

This is local planning. Long barriers and openings narrower than grid spacing can defeat the search. In that case ordinary heading choices and later attempts remain available. Animals never teleport across a barrier.

## Branches and flight

Before takeoff the animal checks its curved trajectory against ground, solid obstacles and indexed wood. The body sweeps between arc samples. Wing probes spread during takeoff and fold near the landing. The tree index supplies leaning trunk segments and branches above the physical trunk colliders. Tests use approximate timber thickness and allow contact with the departure and arrival limbs. Individual leaves and twigs outside this index can still intersect the animation.

A companion already flying to a perch reserves space around its destination. When no safe flight is available, a bird or squirrel can shift along the current limb to seek another launch point. A blocked shift leaves the animal in place. Bank departures try alternate angles and landing distances.

## Headless checks

From the repository root with Godot 4 on the path, run

```sh
godot --headless --path game --fixed-fps 60 --script ../tests/test_navigation.gd
```

The fixtures require a porcupine to back out of a U-shaped barrier and reach home. They also cover thin obstacles, body growth at a narrow gap, separation from companions, overhead and indexed wood, an off-centre wing strike and a second launch point on a lone branch. The companion tests in `test_crossings.gd`, `test_retreat.gd`, `test_herds.gd` and `test_roaming.gd` exercise jumps, escapes and landings in motion.

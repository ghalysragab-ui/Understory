# After the first walk

These are later milestones. Start them when requested and preserve the accepted river view, world scale, time controls and walking route.

## Extend the same forest

After the first visual review, extend the playable square to 250 m, then to the 500 m goal. Do not replace the existing 120 m area. A 500 m square has about 17.4 times its area. Reuse authored assets, stream cells with a margin, and budget shadows and foliage per cell. Keep one coordinate system, consistent river height and stable landmark IDs.

The initial walk covers the landing, mixed ancient forest, Mbau Hall, storm clearing and ford. Add a waterlogged depression with exposed roots and reflective pools, a short cascade over a low ledge and a modest ridge with a canopy window. Connect all eight places in both directions. Keep natural boundaries concealed. Repeat the same [verification route](../docs/VERIFY.md) and compare against the original images and frame times after every expansion.

## Wildlife when approved

The canonical [catalogue](wildlife/Understory-Wildlife.json) contains 122 entries. Schema 3 lists both `observe` and `hunt` in each species’ `actions` array. The `occurrence` field governs where an animal may appear. Optional economy values are independent of these actions. The design values mix milligrams for gameMassMg and grams for adultRangeG. Keep units explicit. Read [scale and behaviour](wildlife/Behaviour.md) before adding actors. Validate IDs with `python3 tools/check_wildlife.py`. A valid row does not prove locality, physical dimensions or the availability of a model.

Start with one ground mammal and one large bird after local checks. Reuse the existing clock, wind and weather signals. Keep art portraits out of the game build. Verify each rig, scale, animation and behaviour independently. Never populate the forest from the complete catalogue automatically.

## Gameplay later

Revise the older design stage by stage against the working Godot project. Begin with exploration and observation. Plan the optional gameplay and economy separately. Add regression tests only for implemented systems. Do not reintroduce superseded start commands, maps, older clocks or retired species.

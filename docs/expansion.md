# The outer Ituri forest

The landing sits near the centre of a continuous **12 km × 12 km** landscape. The old footpaths stay in place. The longer expedition routes now total about 138.9 km of mapped centreline, including the original pond loop and cross-country paths. The original three walks add another 2.3 km. Some trails share junctions or short approaches.

Press **N** to show the north-up local map. The pale trail lines, turquoise water and 50 m scale stay at the same magnification as you walk. The nearest named point appears with its distance within 120 m. Press **I** for the map of the whole forest. To visit an area directly, open **Developer mode → Places**, choose a destination and press **Travel**. **R** returns to the landing.

## Where to look

Coordinates are metres east and south of the map origin. A negative number means west or north. The two named fords and four hippo overlooks face east on arrival. The other viewpoints face north.

| Destination | East | South | What to look for |
|---|---:|---:|---|
| Crown Rock | −2130 | −2220 | A break between lichen-streaked stone towers overlooks the treetops. |
| Amber Gorge | −1470 | −1420 | Ferns, exposed red rock and hanging vines line a narrow cut. |
| Lily Reach | −2320 | 180 | Lily pads, sedges and broken standing timber ring a broad pool. |
| Pioneer Fall | −1670 | 1640 | A torn root plate and fallen bole mark a gap filled with grass and new growth. |
| Palm Islands | −2270 | 2400 | Three raised knolls support palms in the shallows. |
| Canopy Gate | 1820 | 2110 | Two living arches cross the path among figs and broadleaf plants. |
| Orchid Shelf | 2320 | 1020 | Cream-and-rose flower spikes follow the fern-lined banks. |
| Elephant Glade | 1780 | −570 | A shallow run of water crosses exposed ochre clay. |
| Mbau Cathedral | 1620 | −1670 | Tall buttressed trees shade a sparse seedling layer. |
| Granite Steps | 2420 | −2470 | Low stone shelves lead down the crest of a high ridge. |
| North Ford | 10 | −2380 | A rocky shallow links trails on opposite banks. |
| South Ford | 10 | 2460 | The outer circuit crosses the river again near the southern floodplain. |

[Follow the river](river-life.md) to the new pools. The figures below locate the western overlooks. Each group moves around its bend.

| Destination | East | South | Residents |
|---|---:|---:|---|
| Reed Pool | −33 | 355 | 12 hippos |
| Fig Pool | −73 | −1640 | 15 hippos |
| Sunbird Pool | −47 | 3670 | 11 hippos |
| Mist Pool | −32 | −5320 | 14 hippos |

The place names and terrain are fictional. [ForestGEO's Ituri plots](https://forestgeo.si.edu/node/10436), [regional plant records](https://jambo.africa.kyoto-u.ac.jp/kiroku/asm_normal/abstracts/pdf/24-12/ichikawa_terashima2003.pdf) and the [field notes](FIELD_NOTES.md) guide the contrast between mbau-dominated forest, mixed crowns, wet margins and open ground. Flower colours, plant groupings and the distances between habitats are artistic choices.

## Terrain, water and weather

- A 64 m spatial index narrows searches for paths, ponds, clearings and landmarks. Seeded terrain and plant groups regenerate at the same coordinates when revisited. Terrain tiles are 24 m wide with 0.5 m samples. Outer vegetation, collision, litter and water leave memory with those tiles. Long-distance travel may pause briefly to load footing at the destination.
- Ten shallow fords cross the outer channel. The map traces 61 pond outlines. The local view follows both riverbanks. Minor wet patches can be smaller than a map pixel. Water depth, step rings and shore colour follow the submerged terrain.
- Natural fronts travel far enough to cover the full diagonal. The same [monthly model](FIELD_NOTES.md#seasons) governs the landing gauge. A repeatable 200-year run averaged 149.84 wet days and 1,688 mm per year there. Individual storms, tracks and their timing are simulated.
- Rain and evaporation still use a 16 m grid at up to four updates per second. The renderer refreshes nearby samples and wildlife can query individual points farther away. Returning to an unloaded area replays up to 1,024 weather samples, at least 256 seconds of active weather. A prolonged absence can therefore lose older residual moisture. The wetness field covers all 144 km² without increasing the number of raindrops around the camera.

## Checks

From the repository root, run the following commands with Godot 4 on PATH.

```sh
godot --headless --path game --fixed-fps 60 --script ../tests/test_expansion.gd
godot --headless --path game --script ../tests/test_climate.gd
godot --path game --audio-driver Dummy --resolution 1152x648 --fixed-fps 60 --script ../tests/test_expansion.gd -- --capture
```

The first check samples trail grades outside the original square, checks water at the pond centres, lands and sprints at all sixteen destinations, checks the four corners and returns to the landing. It does not physically traverse every metre. The final command needs a rendering display. It saves the sixteen landscape views and both map scales under `build/shots/outer/` with wildlife hidden for terrain review.

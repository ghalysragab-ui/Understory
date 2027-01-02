# The landing collection

[Browse the original illustrated field guide (PDF)](landing-collection.pdf) · The 123 forest species in alphabetical order with their scientific names, field marks and collectible pieces.

Each of the 123 forest species has one signature piece. In **Parts**, the gold caption identifies it. The short note under the species name points out a field mark, such as the bongo’s narrow flank stripes. Keep one piece and you can arrange it on any cabin shelf. The label, colours and cut-paper illustration carry over from the desk. Keeping the entire animal still gives you its individual miniature.

There are **414 pieces**. The original PDF covers 381 forest collectibles. The new [collector requests](trading.md#trading) update adds 16 forest pieces, including elephant tusks, a charcoal chimp pelt, gorilla ridge bone, a crowned eagle crest and a python mosaic skin. Chimpanzee teeth are now a signature piece. The five [river species](river-life.md#river-log) add 17 pieces. Look for the tetra’s opal ribbon scales, the tigerfish’s scarlet forked fin, the elephantnose’s ivory double band, the hippo’s rose-dappled hide and the crocodile’s olive ridge scutes.

![Five river miniatures rendered with their cabin bases](screens/river-specimens.jpg)

## Design and references

The [research catalogue](../future/wildlife/Understory-Wildlife.json) supplied the original 122 species and the descriptions of outward appearance. The notes in [small mammals](small.md), [other mammals](mammals-new.md), [ungulates](ungulates.md), [herbivores](herbivores.md), [birds](birds.md) and [river species](river-new.md) help match those descriptions to the animals in this forest. The skin patterns and fin colours also follow the existing frog, fish and small mammal models. The names, field captions, illustrations and relief meshes are original to the game.

Grauer’s gorilla adds three pieces based on the new game model, including a silverback mantle. Two additional sources informed proportions.

* Tobias et al., [AVONET, Ecology Letters (2022)](https://doi.org/10.1111/ele.13898), [species means consulted](https://raw.githubusercontent.com/gbravo1/dry_diagonal_traits_birds/992b94b55769d76e7fbaba3458d9a863f3f2ee6b/AVONET_EcoData.csv). Bill depth divided by culmen length informs the height of the bill in each hornbill silhouette. The raised ridge and carved accents are artistic interpretations.
* Jones et al., [PanTHERIA, Ecology (2009)](https://doi.org/10.1890/08-1494.1), [body measurements consulted](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Jones_etal_2009/PanTHERIA_1-0_WR05_Aug2008.txt). The adult head and body length column gives approximately 2.27 m for the bongo and 0.69 m for the blue duiker. The cabinet exaggerates the difference between the spiral sweep of a bongo horn and the short duiker points while keeping both legible on the same shelf.

| Hornbill | Scientific name | Culmen (mm) | Depth (mm) |
|---|---|---:|---:|
| Black-and-white-casqued | *Bycanistes subcylindricus* | 132.7 | 74.6 |
| Black-casqued | *Ceratogymna atrata* | 155.8 | 43.0 |
| White-thighed | *Bycanistes albotibialis* | 132.8 | 78.6 |
| Trumpeter | *Bycanistes bucinator* | 113.7 | 64.8 |

The cabinet presents stylised studies at display scale. A swatch can show a characteristic adult or male pattern even when a particular individual looks different. Food appears as a sealed parcel. No outside dataset or imagery ships in the game.

The accompanying PDF uses the game’s Cinzel typeface and [DejaVu Sans and Serif](https://dejavu-fonts.github.io/License.html). It is separate from the Web export.

## Economy and compatibility

The [catalogue](../game/fauna/yields.gd) assigns each piece a share of the individual’s current quote. Mass, variant, condition, age of the offer and daily market modifiers still matter. The signature share is the largest. Three-piece sets total 119% before rounding, and four-piece sets include an additional share. These prices and the availability of the pieces are fictional game rules.

The original part numbers and their order remain stable. Older records, partially collected sets and shelf assignments resolve to the new labels and art on load. No second copy of the catalogue is stored in the save.

Run `godot --headless --path game --script ../tests/test_specimens.gd` to check the 397 forest cards and engravings, price proportions and the saved species and part pairs. With a graphical display, replace `--headless` with `--resolution 1280x720` and append `-- --capture` for two cabinet views, the desk and the shelf selector in `build/field/`.

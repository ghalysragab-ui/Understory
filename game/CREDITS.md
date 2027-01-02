# UNDERSTORY · First Walk

Open project.godot with Godot 4.7.2 stable and press F5. Choose one of three save slots. Select New Game, then Congo Jungle in Africa to start with mouse look and sound. Use WASD, Shift to sprint, C to crouch, Space to jump and R to return. Esc releases the pointer. I opens or closes the inventory. Move the trail map by dragging or with the arrow keys and Enter. Use 1–6 to select or put away equipment. In the inventory, select a held item and press its shortcut to assign it or press its current number to clear it. Use Shift+1–4 for light, T for time cycling, Shift+5 or Shift+6 and 7–9 or 0 for weather, L for optional lightning, G for wind, Q for quality, H for statistics, N for the map, V for automatic weather, J for a passing shower, Y for the next month, B to toggle the slight camera movement with each footstep M for the full map and F4 for mute.

Press / for controls and O for the journal. Watch an animal briefly to unlock its page as Seen. Only a successful hunt marks it Hunted and awards hunt XP. First hunts earn a larger reward than repeats. Rarer individuals give more XP. Level up to improve carrying capacity and timed focus.

X cycles equipment. E toggles arcade focus. During focus, hold Shift for 40% game speed. The initial allowance is three real seconds. The three bow styles use hold and release. Other styles use a click. Walk up to collect with F. Use Z to drag or let go. Bring the wheelbarrow for large loads, Z to push or park, F to load and U to unload one. F delivers at the landing. Open the bag with I then B to drop an item. R leaves the cart and any dragged body where you let go.

Unpreserved bodies keep their full value for one forest day. They gradually lose value, then disappear after five elapsed forest days. Preserved exhibits last indefinitely.

Carry up to 70 kg at level 1 and 110 kg at level 31. Dragging adds 10 kg to the combined allowance. Buy accessories at the landing and review them with I then K. Outside the inventory, K cycles goggles, comma places a map flag or removes one nearby, and period toggles instrument readings.

Use F at the trading desk for equipment and both markets. Choose Keep to preserve an exhibit. Press F in the cabin across the pier to arrange exhibits and buy furniture. P saves the walk. Select Continue in the same browser profile to resume.

The original trophy illustrations and cabinet reliefs draw on the wildlife catalogue and published morphology data from AVONET (Tobias et al., 2022, doi.org/10.1111/ele.13898) and PanTHERIA (Jones et al., 2009, doi.org/10.1890/08-1494.1). The markings, optical filters and collectible values are artistic interpretations.

The journal illustrations, wheelbarrow, arm and hand poses, animal falls, trail droplets, desk, cabin, props, trophy miniatures, tracks, icons and synthesized percussion were made for UNDERSTORY. Game weights derive from the project's 122-entry wildlife catalogue, with 35 provisional values. Equipment points, encounters, recovery, collectible sets, colour tiers, trade restrictions and prices are fictional.

With inventory open, click Dev tools or use F2. Adjust the month, hour and temperature or choose any of 123 forest species. Select Places, then Travel to visit a named part of the forest. Six species marked Preview are available only by explicit placement. For aquatic species, stand near water. The Family or Young button includes a youngster. Grow +25% advances the animals you placed by 25% of their growth span. Close with I. Use F3 to fly or land, WASD to move, Shift for speed, Space to rise and C to descend. Disabling developer mode lands you and clears the animals you spawned.

The river log opens with O then R. Its three fish, Nile crocodile and hippopotamus have original models, animation and field portraits. The grunts, snorts and hisses use original synthesized audio. The far river canopy and night glints are procedural. In Dev tools, H visits Reed Pool. On foot, R returns to camp.

All runtime geometry, materials and shaders are original to this project, including the articulated walker in forest field gear, map, wind strokes and water reflections. The trees, ferns, broad leaves, roots, seeds, fallen leaves, stone shapes, lantern and boards are built in GDScript. The supplied River, Habitats and Plants illustrations guided the design. They are not included in the runtime.

The expanded walk adds original models inspired by raffia palm (*Raphia laurentii*), papyrus (*Cyperus papyrus*) and African spiral ginger (*Costus afer*). Their distribution and growth forms are an artistic interpretation of Congo Basin habitats. The cascade, mist, backwater, ridge, footstep motion and individual leaf animation also use locally authored geometry and code.

The 12 km × 12 km landscape adds oil palms, strangler figs, copper-coloured new growth, umbrella crowns, coffee, blue-fruited Pollia, strap ferns, Ensete, plume grass and flowering water lilies. The layout of the forest and the ponds is fictional.

The ink mask was built with the repository's tools/brush.py using Pillow. The source includes the finished mask and sounds. No network service or Python installation is needed to play.

## Start screen

The fern and Africa locator were drawn for UNDERSTORY. [Cinzel](https://github.com/google/fonts/tree/main/ofl/cinzel) is copyright 2020 The Cinzel Project Authors, licensed under the [SIL Open Font License 1.1](ui/OFL.txt).

## Sound recordings

The three environmental field recordings are [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). These are sound design sources. The game makes no claim about the recordings’ geographic origin.

- [Stream by gluckose](https://freesound.org/people/gluckose/sounds/333987/) supplies the river and the splash in the wading step.
- [Wind by Félix Blume](https://freesound.org/people/felix.blume/sounds/217506/), edited for Blanket by Porrumentzio, supplies the breeze under the canopy.
- [20 Rustles of dry leaves by qubodup](https://opengameart.org/content/20-rustles-dry-leaves) supplies the crunch, damp leaf and brush contacts.

To rebuild the 12 mono WAVs, install FFmpeg, NumPy and SciPy. Put wind.ogg and stream.ogg from data/resources/sounds in [Blanket 0.8.0](https://deb.debian.org/debian/pool/main/b/blanket/blanket_0.8.0.orig.tar.gz) beside [rustle08.flac](https://github.com/zuujis-cc0/opengameart-sound-effect-12/blob/d599dc24f1c1be92bf43dd92205bcab18a6b9e3d/20-rustles-dry-leaves/qubodup-rustle/rustle/rustle08.flac). From the project directory, run `python3 environment/audio/synthesize.py /path/to/recordings`. The script checks the source hashes, trims and filters the recordings, crossfades the loops and combines them with original synthesis at 22,050 Hz.

Powered by [Godot Engine](https://godotengine.org/license/) under the MIT license. Third-party notices are available from [Godot's copyright file](https://github.com/godotengine/godot/blob/4.7.2-stable/COPYRIGHT.txt).

## Wildlife

All 123 species use original procedural geometry, vertex colours and articulated animation. Grauer’s gorilla is an eastern DRC addition to this fictional forest. The original catalogue supplied the species names, markings, habitat and behaviour cues. Body proportions draw on [PanTHERIA](https://doi.org/10.1890/08-1494.1), [AVONET](https://doi.org/10.1111/ele.13898) and Walker’s Mammals of the World (Nowak, 1999). Some dimensions are estimates. Individual markings, juvenile proportions, growth time, movement, hunting probabilities and occurrence rates are design choices. There are no imported animal models or wildlife sound loops.


### Park patrols

During a ranger pursuit, Tab uses a stamina counter. Each ranger has a separate 300 HP bar. At the end of a stop, payment starts at 5,000 credits and increases by 2,000 after each payment. Declining or falling short returns you to camp with no credits or carried items. Cargo is lost. You retain your vehicle, cabin, stored trophies, field map and progression. Reclaim the free starter at the trading desk.

The ranger figures, fictional park crest, uniforms, four-seat vehicle, signal props, pulse effects and Shortwing are original procedural models and illustrations. The motor loop and pulse tones are synthesized in Godot. The signal prop uses the player-supplied cartoon image as a colour and shape reference. No real park insignia or imported ranger assets appear in the game.

### Animal sounds

The sound library has two cues per species and separate answering calls for the hog and guineafowl. The original forty species use recordings and foley. The additional 83 use original synthesized cues from tools/basin_sounds.py. These stylised cues suggest contact calls, alarm notes, disturbed litter and ripples in water. They are unsuitable for identifying species by ear. [Bird credits](https://github.com/ghalysragab-ui/Understory/blob/codex/first-walk/docs/bird-audio.md) and [mammal credits](https://github.com/ghalysragab-ui/Understory/blob/codex/first-walk/docs/mammal-audio.md) list recording authors, source URLs, licenses and edits. [Download the individual edited WAVs](https://github.com/ghalysragab-ui/Understory/tree/codex/first-walk/game/fauna/audio).

The four clips adapted from Frank shirima’s hadada ibis and the four clips adapted from Chris Vynbos’s trumpeter hornbill carry [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). The Indian peafowl adaptations by way of Perlscrypt use [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). Excerpts of the British Library great blue turaco, Ian Rainbow’s powerful owl, Hersson Ramírez’s bare-throated tiger heron, Roland McVicker’s yellow baboon (British Library), the chimpanzee pant-hoot by Paweł Fedurek and colleagues and the jaguar call by About Zoos use [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Other animal clips use CC0 material. Playback varies slightly with each animal’s size, position and role in a group.

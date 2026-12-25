# Mammal sound credits

The [47 mammal cues](../game/fauna/audio/mammals/) use recordings and effects released under [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/). Each animal has a quiet cue named after its catalogue ID and a separate startle cue ending in `_alarm.wav`. Red river hogs also have a short `_reply.wav` for another member of the group.

**All 23 species use stand-ins.** The recordings could not be verified as these exact Ituri species. The calm and alarm roles are sound design choices. They describe when the game plays each clip. They do not establish what the recorded animal was communicating.

## Quiet encounters for the first seven mammals

| Cue | Sound in the scene | Recording and credit |
|---|---|---|
| `cephalophus_callipygus.wav` | Peters’ duiker crops vegetation | A sheep grazing in [sheep chewing gras](https://freesound.org/people/krnd/sounds/319782/) by krnd. |
| `potamochoerus_porcus.wav` | Red river hog snuffles | [Pig – Snort 9 – 96kHz](https://freesound.org/people/JarredGibb/sounds/233158/) by JarredGibb. |
| `atherurus_africanus.wav` | African brush-tailed porcupine gnaws | A slower cut of [hamster eating](https://freesound.org/people/Yuval/sounds/204762/) by Yuval. |
| `crocidura_olivieri.wav` | African giant shrew nudges a leaf | One gentle movement from [20 Rustles of dry leaves](https://opengameart.org/content/20-rustles-dry-leaves) by qubodup. |
| `praomys_jacksoni.wav` | Jackson’s soft-furred mouse nibbles | A pet mouse eating in [Mouse eating cracker](https://freesound.org/people/Jon285/sounds/75166/) by Jon285. |
| `cricetomys_emini.wav` | Forest giant pouched rat shuffles and gives a quiet squeak | A mouse moving in [mouse](https://freesound.org/people/jimmyfisher/sounds/415230/) by jimmyfisher, followed by one quiet note from [ratSqueak](https://freesound.org/people/Zabuhailo/sounds/143125/) by Zabuhailo. |
| `paraxerus_boehmi.wav` | Böhm’s bush squirrel cracks a nut | [ckracking a hazelnut stereo](https://freesound.org/people/rolle%20Andersson/sounds/371544/) by rolle Andersson, with a bite from [hamster eating](https://freesound.org/people/Yuval/sounds/204762/) by Yuval. |

## Startle and response for the first seven mammals

| Cue | Sound in the scene | Recording and credit |
|---|---|---|
| `cephalophus_callipygus_alarm.wav` | Peters’ duiker gives a warning blow | Deer snort in [Hot summer woods hawk Deer snort Little Grassy RTR Trail July 2 2025](https://freesound.org/people/kvgarlic/sounds/816601/) by kvgarlic. A deer stands in for the forest antelope. |
| `potamochoerus_porcus_alarm.wav` | Red river hog grunts | [Pig – Grunt 3 – 96kHz](https://freesound.org/people/JarredGibb/sounds/233171/) by JarredGibb. The source identifies a pig. |
| `atherurus_africanus_alarm.wav` | African brush-tailed porcupine puffs and rattles | [S27-31 Porcupine puffing grunting & rattling quills](https://freesound.org/people/craigsmith/sounds/675452/) by craigsmith. The porcupine species is unspecified. |
| `crocidura_olivieri_alarm.wav` | African giant shrew scurries | Four cuts from [20 Rustles of dry leaves](https://opengameart.org/content/20-rustles-dry-leaves) by qubodup. This is leaf foley without a vocalization. |
| `praomys_jacksoni_alarm.wav` | Jackson’s soft-furred mouse squeaks | [Mouse Squeaks](https://freesound.org/people/shyguy014/sounds/463789/) by shyguy014, edited as [Rat](https://freesound.org/people/egomassive/sounds/536753/) by egomassive. The original rodent's identity is uncertain. |
| `cricetomys_emini_alarm.wav` | Forest giant pouched rat gives two short calls | A pet rat in [ratSqueak](https://freesound.org/people/Zabuhailo/sounds/143125/) by Zabuhailo. |
| `paraxerus_boehmi_alarm.wav` | Böhm’s bush squirrel chatters | A red squirrel in [Red_Squirrel_chatter](https://freesound.org/people/philberts/sounds/111393/) by philberts. Only the second call sequence was sampled. |
| `potamochoerus_porcus_reply.wav` | Another hog answers | A separate, shorter grunt from [Pig – Grunt and Squeal 4 – 96kHz](https://freesound.org/people/JarredGibb/sounds/233177/) by JarredGibb. |

## Editions and licence checks

The clips came from public mirrors of the recordings. Direct access to the Freesound pages was unavailable during preparation. CC0 status was checked against the mirrors' licence records, file metadata and credits linked below. Times in seconds refer to the mirrored files. Each edit includes a band-pass filter, short fades on both ends and level adjustment. Exports are mono 16-bit PCM at 22,050 Hz. They play once and carry no loop markers.

### Quiet cuts and hog reply

| Animal | Mirror and credit record | Cut and playback rate |
|---|---|---|
| Duiker | [Grazing source and original cut points](https://github.com/alejandrosml/mouflon-code/blob/232178a83d7d200cc4ff11b141d46cda48eab6c1/tools/audio/voix.py), [CC0 listing](https://github.com/alejandrosml/mouflon-code/blob/232178a83d7d200cc4ff11b141d46cda48eab6c1/CREDITS.md) | `pets/awassi/sons/broute-1.mp3` 0.370–1.242 at 103% |
| Hog | [Snort, grunt and credits](https://github.com/ucdev-io/merrys-big-escape/tree/9db5285a4b98bba7ac7cddfc91f934b4e83f0afc/public/sfx) | `oink-4.mp3` 0.005–0.315 at 87% for quiet snuffling. `squeal-1.mp3` 0.009–0.381 at 96% for the reply. |
| Porcupine | [Rodent excerpts and SHA-256 records][rodents] | `chew-03.wav` 0.012–0.630 at 79% |
| Shrew | [Leaf recordings and checksums][leaves] | `rustle01.flac` 0.430–1.270 at 103% |
| Mouse | [Rodent excerpts and SHA-256 records][rodents] | `cracker-02.wav` 0.005–0.497 at 97% |
| Rat | [Rodent excerpts][rodents] and the rat source listed below | `crawl-01.wav` 0.046–0.540 at 88%, with `143125__zabuhailo__ratsqueak.wav` 6.339–6.579 at 95% |
| Squirrel | [Hazelnut source][nut] and [rodent excerpts][rodents] | `squirrel.wav` 2.500–3.250 at 101%, with `chew-01.wav` 0.001–0.548 at 104% |

[rodents]: https://github.com/Kitenite/little-mouse/blob/3ddcf3ee8408c5b042abde45694ca2ceef31d7f7/little-mouse/public/assets/audio/ATTRIBUTION.json
[leaves]: https://github.com/zuujis-cc0/opengameart-sound-effect-12/tree/d599dc24f1c1be92bf43dd92205bcab18a6b9e3d
[nut]: https://github.com/indexable-inc/blaze/blob/6cb7e7a409d3251f7ef01cf484a9bd75eb261b6c/packages/site-web/static/sound/squirrel-LICENSE.txt

### Startle cuts

| Animal | Mirror and credit record | Cut and playback rate |
|---|---|---|
| Duiker | [Snort file and CC0 notice](https://github.com/spencerlepine/z-day/tree/891a409826b5cb637a3a99e4b025ad05af3cf410/content/audio/sfx/voice/deer) | `snort.ogg` 0.007–0.591 at 104% |
| Hog | [Pig file and credits](https://github.com/juggernautjake/juggernautjake.github.io/tree/ae1f07717c98c5072363fb7c954803c0e56f1301/pip/sounds/library), [Freesound dataset licence list](https://github.com/xavierfav/Freesound-data-set/blob/cfdeba3e5771a95cd3ce4b6b3aa7a539f76231c6/kaggle/licenses_dev.txt) | `farm_pig_grunt.mp3` 0.196–1.159 at 96% |
| Porcupine | [Recording, Freesound metadata and credits](https://github.com/orkuneyb/animal_sounds_flutter/tree/ca2a371d1b3e4336a7ad94b39454f5e941bc7dca/animal-sound-research) | `processed/porcupine.mp3` 0.155–1.208 at 100% |
| Shrew | [FLAC files and SHA-256 manifest](https://github.com/zuujis-cc0/opengameart-sound-effect-12/tree/d599dc24f1c1be92bf43dd92205bcab18a6b9e3d) | `rustle12` 0.015–0.190 at 105%, `rustle02` 0.032–0.221 at 99%, `rustle07` 0.151–0.327 at 108%, `rustle12` 0.231–0.519 at 100% |
| Mouse | [Freesound source files](https://github.com/RSheepDV/brackeys2025-2/tree/9eee39c6beb407d2cccfd1930be1fa93dcaccc0e/Audio/Sources), [original credits](https://github.com/Kitenite/little-mouse/blob/3ddcf3ee8408c5b042abde45694ca2ceef31d7f7/little-mouse/public/assets/audio/CREDITS.md), [edit credits](https://github.com/choganhq/chogan/blob/9a7cb26f29cf4f5a4f5f5f6f31680d09d281ce8c/www/games/petgame/audio/SOURCES.md) | `536753__egomassive__rat.ogg` 0.061–0.473 at 93% |
| Rat | [Freesound source files](https://github.com/RSheepDV/brackeys2025-2/tree/9eee39c6beb407d2cccfd1930be1fa93dcaccc0e/Audio/Sources), [CC0 listing](https://github.com/cryus-2000/squeak-for-you/blob/556629a07f61ffe00a66860ff1a71ba8021e7f35/audio/CREDITS.md) | `143125__zabuhailo__ratsqueak.wav` 7.314–8.104 at 100% |
| Squirrel | [Chatter file and source details](https://github.com/indexable-inc/blaze/tree/6cb7e7a409d3251f7ef01cf484a9bd75eb261b6c/packages/site-web/static/sound) | `squirrel.wav` 1.596–2.124 at 87% |

## Six more mammals

These additional pairs follow the same CC0 licence, file format and filtering process. Calm clips have a lower average level than their alarm counterparts. Source times below refer to each mirrored excerpt before editing. A second layer starts at the indicated delay, measured from the beginning of the new cue.

| Cue | Source and sound design | Cut and playback rate |
|---|---|---|
| `colomys_goslingi.wav` | Gosling’s water rat touches the water. [Tiny Splash](https://freesound.org/people/dslrguide/sounds/321490/) by dslrguide. | [water_splash_tiny.mp3][field] 0.045–0.630 at 104% |
| `colomys_goslingi_alarm.wav` | A pet rat squeak fades into a wet scramble. [ratSqueak](https://freesound.org/people/Zabuhailo/sounds/143125/) by Zabuhailo and [Small Puddle Splash](https://freesound.org/people/Robo9418/sounds/841834/) by Robo9418. | [143125__zabuhailo__ratsqueak.wav][rat-file] 9.728–10.014 at 104%. [water_puddle_step.mp3][field] 0.002–0.400 at 126% after 0.131 s. |
| `lemniscomys_striatus.wav` | A striped grass mouse shifts in the grass and takes a bite. [Rustling Grass 1](https://freesound.org/people/morganpurkis/sounds/396014/) by morganpurkis and [Mouse eating cracker](https://freesound.org/people/Jon285/sounds/75166/) by Jon285. | [nature_grass_rustle.mp3][field] 0.021–0.592 at 108%. [cracker-04.wav][rodents] 0.126–0.511 at 111% after 0.254 s. |
| `lemniscomys_striatus_alarm.wav` | Two short chirps from [Mouse squeak](https://freesound.org/people/Alexepoch_YT/sounds/435708/) by Alexepoch_YT. | [mouse1.mp3][squeak] 0.028–0.804 at 98% |
| `cephalophus_silvicultor.wav` | Yellow-backed duiker feeding, from a sheep grazing in [sheep chewing gras](https://freesound.org/people/krnd/sounds/319782/) by krnd. | [broute-3.mp3][graze] 0.262–1.488 at 95% |
| `cephalophus_silvicultor_alarm.wav` | Two blackbuck warning blows from [Snort, Single](https://freesound.org/people/TheKingOfGeeks360/sounds/850008/) and [Two Snorts](https://freesound.org/people/TheKingOfGeeks360/sounds/839917/) by TheKingOfGeeks360. | [antelope_alarm_1.ogg][wild] 0–0.132 at 86%. [antelope_alarm_3.ogg][wild] 0–0.229 at 92% after 0.246 s. |
| `tragelaphus_eurycerus.wav` | A bongo pulls vegetation and exhales. [sheep chewing gras](https://freesound.org/people/krnd/sounds/319782/) by krnd and [Four Horse Snorts](https://freesound.org/people/craigsmith/sounds/437111/) by craigsmith. | [broute-2.mp3][graze] 0.883–1.942 at 93%. [horse_idle_1.ogg][wild] 0.003–0.767 at 88% after 0.210 s. |
| `tragelaphus_eurycerus_alarm.wav` | A single lowered bark from [Deer barking](https://freesound.org/people/Spamanator/sounds/569926/) by Spamanator. | [deer_alarm_2.ogg][wild] 0.003–0.661 at 79% |
| `syncerus_caffer_nanus.wav` | The forest buffalo snuffles, using a [water buffalo snort](https://freesound.org/people/TheKingOfGeeks360/sounds/844327/) by TheKingOfGeeks360. | [buffalo.ogg][buffalo] 0.106–0.850 at 96% |
| `syncerus_caffer_nanus_alarm.wav` | A low bellow from [Bison bellowing – Yellowstone National Park](https://freesound.org/people/Nivatius/sounds/519594/) by Nivatius. | [519594__nivatius__bison-bellowing-yellowstone-national-park.mp3][bison] 6.084–7.444 at 101% |
| `okapia_johnstoni.wav` | The okapi pulls leaves from a twig. [20 Rustles of dry leaves](https://opengameart.org/content/20-rustles-dry-leaves) by qubodup and [branch breaking forest twig snap crunch](https://freesound.org/people/kyles/sounds/452570/) by kyles. | [rustle07.flac][leaves] 1.106–2.080 at 86%. [nature_branch_snap.mp3][field] 0.005–0.250 at 91% after 0.576 s. |
| `okapia_johnstoni_alarm.wav` | A forceful breath from a separate part of [Four Horse Snorts](https://freesound.org/people/craigsmith/sounds/437111/) by craigsmith. | [horse_idle_3.ogg][wild] 0.003–0.573 at 102% |

[field]: https://github.com/juggernautjake/juggernautjake.github.io/blob/ae1f07717c98c5072363fb7c954803c0e56f1301/pip/sounds/library/CREDITS.md
[rat-file]: https://github.com/RSheepDV/brackeys2025-2/tree/9eee39c6beb407d2cccfd1930be1fa93dcaccc0e/Audio/Sources
[squeak]: https://github.com/choganhq/chogan/blob/9a7cb26f29cf4f5a4f5f5f6f31680d09d281ce8c/www/games/petgame/audio/SOURCES.md
[graze]: https://github.com/alejandrosml/mouflon-code/blob/232178a83d7d200cc4ff11b141d46cda48eab6c1/tools/audio/voix.py
[wild]: https://github.com/boobser1488/Primitive/blob/bc7783b7d45fb6f992e8efe90b8039b4c62e3e48/assets/sounds/SOURCES.md
[buffalo]: https://github.com/vivekg7/talekit/blob/3b341bedd474773a8330445679b49fbffb868f3d/sounds/CREDITS.md
[bison]: https://github.com/storystage/backstage-assets/blob/7549942d41c1911a1fc4ea7ddfe0320a5cf7c99e/shelf/freesound.json

## Ten additional mammals

These 20 edits reuse the credited CC0 cues above. Each source name refers to the existing WAV in the same folder. The times select a portion **before** changing playback speed. The delay places a second layer at the given relative gain. Both layers receive a band-pass filter, fades and peak normalization before mixing, then soft limiting and level adjustment. The clips use the same mono PCM format as above. The elephant uses slowed breath, wood and bison textures. None of these sounds is an authenticated species recording.

| File | Intended effect | First layer | Second layer |
|---|---|---|---|
| `philantomba_monticola.wav` | Plucks a young leaf | `cephalophus_callipygus` 0.09–0.62 s at 128% | `crocidura_olivieri` 0.1–0.53 s at 108% after 0.14 s × 0.53 |
| `philantomba_monticola_alarm.wav` | Light barking blow | `cephalophus_silvicultor_alarm` 0.208–0.495 s at 132% | `cephalophus_callipygus_alarm` 0–0.49 s at 121% after 0.162 s × 0.71 |
| `hyemoschus_aquaticus.wav` | Fruit in damp cover | `colomys_goslingi` 0.03–0.45 s at 85% | `atherurus_africanus` 0.14–0.68 s at 89% after 0.2 s × 0.85 |
| `hyemoschus_aquaticus_alarm.wav` | Feet splash into the shallows | `colomys_goslingi` 0–0.56 s at 56% | `crocidura_olivieri_alarm` 0.04–0.6 s at 89% after 0.07 s × 0.76 |
| `tragelaphus_spekii.wav` | Reeds part above water | `colomys_goslingi` 0.01–0.48 s at 61% | `cephalophus_silvicultor` 0.57–1.28 s at 88% after 0.252 s × 0.83 |
| `tragelaphus_spekii_alarm.wav` | Short warning bark | `tragelaphus_eurycerus_alarm` 0.04–0.74 s at 117% | `okapia_johnstoni_alarm` 0.021–0.419 s at 108% after 0.387 s × 0.46 |
| `hylochoerus_meinertzhageni.wav` | Snout in grass | `lemniscomys_striatus` 0.014–0.59 s at 62% | `potamochoerus_porcus` 0.005–0.35 s at 78% after 0.21 s × 0.94 |
| `hylochoerus_meinertzhageni_alarm.wav` | Two deep grunts | `potamochoerus_porcus_reply` 0.019–0.38 s at 74% | `potamochoerus_porcus_alarm` 0.17–0.99 s at 80% after 0.335 s × 0.92 |
| `civettictis_civetta.wav` | Investigates fallen food | `crocidura_olivieri` 0.23–0.79 s at 94% | `praomys_jacksoni` 0.02–0.447 s at 59% after 0.163 s × 0.94 |
| `civettictis_civetta_alarm.wav` | Sharp breath and retreat | `okapia_johnstoni_alarm` 0.06–0.453 s at 138% | `crocidura_olivieri_alarm` 0.058–0.59 s at 71% after 0.147 s × 0.84 |
| `genetta_servalina.wav` | Faint stalk in litter | `crocidura_olivieri` 0.01–0.49 s at 88% | `lemniscomys_striatus` 0.1–0.38 s at 91% after 0.346 s × 0.66 |
| `genetta_servalina_alarm.wav` | Hiss with a departing scrabble | `cephalophus_callipygus_alarm` 0.082–0.468 s at 136% | `crocidura_olivieri_alarm` 0–0.594 s at 99% after 0.153 s × 0.74 |
| `atilax_paludinosus.wav` | Probes the muddy bank | `colomys_goslingi` 0.07–0.39 s at 81% | `crocidura_olivieri` 0.211–0.722 s at 82% after 0.202 s × 0.82 |
| `atilax_paludinosus_alarm.wav` | Brief squeal over a splash | `cricetomys_emini_alarm` 0.17–0.772 s at 64% | `colomys_goslingi` 0–0.49 s at 79% after 0.139 s × 0.82 |
| `caracal_aurata.wav` | Quiet tread in grass | `lemniscomys_striatus` 0.005–0.293 s at 67% | `crocidura_olivieri` 0.3–0.813 s at 69% after 0.352 s × 0.71 |
| `caracal_aurata_alarm.wav` | Low rasp and forceful exhale | `syncerus_caffer_nanus_alarm` 0.541–1.248 s at 150% | `okapia_johnstoni_alarm` 0.012–0.49 s at 84% after 0.194 s × 0.74 |
| `smutsia_gigantea.wav` | Claws scraping wood | `okapia_johnstoni` 0.43–0.857 s at 95% | `atherurus_africanus` 0.074–0.78 s at 66% after 0.177 s × 0.83 |
| `smutsia_gigantea_alarm.wav` | Scales and leaf litter scrape | `crocidura_olivieri_alarm` 0.04–0.575 s at 53% | `okapia_johnstoni` 0.046–0.65 s at 73% after 0.145 s × 0.74 |
| `loxodonta_cyclotis.wav` | Breaks a branch and breathes | `okapia_johnstoni` 0.17–1.13 s at 61% | `syncerus_caffer_nanus` 0.085–0.74 s at 65% after 0.531 s × 0.91 |
| `loxodonta_cyclotis_alarm.wav` | Deep rumbling exhale | `syncerus_caffer_nanus_alarm` 0.15–1.345 s at 71% | `okapia_johnstoni_alarm` 0–0.522 s at 58% after 0.609 s × 0.69 |

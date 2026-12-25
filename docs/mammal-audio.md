# Mammal sound credits

The [15 mammal cues](../game/fauna/audio/mammals/) use recordings and effects released under [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/). Each animal has a quiet cue named after its catalogue ID and a separate startle cue ending in `_alarm.wav`. Red river hogs also have a short `_reply.wav` for another member of the group.

**All seven species use stand-ins.** The recordings could not be verified as these exact Ituri species. The calm and alarm roles are sound design choices. They describe when the game plays each clip. They do not establish what the recorded animal was communicating.

## Quiet encounters

| Cue | Sound in the scene | Recording and credit |
|---|---|---|
| `cephalophus_callipygus.wav` | Peters’ duiker crops vegetation | A sheep grazing in [sheep chewing gras](https://freesound.org/people/krnd/sounds/319782/) by krnd. |
| `potamochoerus_porcus.wav` | Red river hog snuffles | [Pig – Snort 9 – 96kHz](https://freesound.org/people/JarredGibb/sounds/233158/) by JarredGibb. |
| `atherurus_africanus.wav` | African brush-tailed porcupine gnaws | A slower cut of [hamster eating](https://freesound.org/people/Yuval/sounds/204762/) by Yuval. |
| `crocidura_olivieri.wav` | African giant shrew nudges a leaf | One gentle movement from [20 Rustles of dry leaves](https://opengameart.org/content/20-rustles-dry-leaves) by qubodup. |
| `praomys_jacksoni.wav` | Jackson’s soft-furred mouse nibbles | A pet mouse eating in [Mouse eating cracker](https://freesound.org/people/Jon285/sounds/75166/) by Jon285. |
| `cricetomys_emini.wav` | Forest giant pouched rat shuffles and gives a quiet squeak | A mouse moving in [mouse](https://freesound.org/people/jimmyfisher/sounds/415230/) by jimmyfisher, followed by one quiet note from [ratSqueak](https://freesound.org/people/Zabuhailo/sounds/143125/) by Zabuhailo. |
| `paraxerus_boehmi.wav` | Böhm’s bush squirrel cracks a nut | [ckracking a hazelnut stereo](https://freesound.org/people/rolle%20Andersson/sounds/371544/) by rolle Andersson, with a bite from [hamster eating](https://freesound.org/people/Yuval/sounds/204762/) by Yuval. |

## Startle and response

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

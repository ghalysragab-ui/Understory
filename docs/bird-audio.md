# Bird recording credits

The filenames in `game/fauna/audio/birds/` identify the animals in UNDERSTORY. The ibis recording matches the species. The guineafowl and hornbill use field recordings of relatives as stand-ins. “Calm”, “alarm” and “reply” describe how the game uses each clip. The birds' emotional states at the time of recording are unknown.

Times below refer to the linked source excerpts. Each calm call comes from a different section of its recording than the corresponding alarm.

## Hadada ibis

Frank shirima recorded the hadada ibis (*Bostrychia hagedash*) in [Xeno-canto XC1163454](https://xeno-canto.org/1163454). The original and both UNDERSTORY adaptations are licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

Source excerpt from [ZilpZalp, hagedasch.m4a](https://github.com/schnaq/zilpzalp/blob/edb441d4693ec8d692ad2e5ce66f7b8079847a05/data/packs/afrika/audio/hagedasch.m4a).

| File | Source interval | Treatment |
| --- | --- | --- |
| `bostrychia_hagedash.wav` | 0.454–1.558 s | Single call |
| `bostrychia_hagedash_alarm.wav` | 5.043–5.993 s | A different call edited into three quick cries with varied lengths, pauses and playback rates |

## Black guineafowl

Kileo Jumah recorded a helmeted guineafowl (*Numida meleagris*) in [Xeno-canto XC1149015](https://xeno-canto.org/1149015) and released it under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). It stands in for *Agelastes niger*.

Source excerpt from [ZilpZalp, helmperlhuhn.m4a](https://github.com/schnaq/zilpzalp/blob/edb441d4693ec8d692ad2e5ce66f7b8079847a05/data/packs/afrika/audio/helmperlhuhn.m4a).

| File | Source interval | Treatment |
| --- | --- | --- |
| `agelastes_niger.wav` | 2.255–3.195 s | Short chattering clucks |
| `agelastes_niger_alarm.wav` | 1.180–2.245 s | Sustained sharp cry |
| `agelastes_niger_reply.wav` | 3.664–5.384 s | A separate, longer cry ending in clucks for a second group member |

## Black-and-white-casqued hornbill

Chris Vynbos recorded [Trumpeter Hornbill, iNaturalist sound 49902](https://www.inaturalist.org/observations/35369117). The trumpeter hornbill (*Bycanistes bucinator*) stands in for *Bycanistes subcylindricus*. The original, the Birdclock excerpt and both UNDERSTORY adaptations are licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

[Birdclock's trumpeter-hornbill.mp3](https://github.com/Ben-Keller/birdclock/blob/4b858e48d892ef58818f590446e460ec59859dbb/assets/calls/trumpeter-hornbill.mp3) was trimmed, normalized, faded and converted to mono MP3. UNDERSTORY also reduced steady background noise.

| File | Source interval | Treatment |
| --- | --- | --- |
| `bycanistes_subcylindricus.wav` | 5.864–6.822 s | One short nasal call |
| `bycanistes_subcylindricus_alarm.wav` | 3.135–4.915 s | Several quick rasping calls in succession |

## Processing and source checks

All seven clips were trimmed, frequency filtered, converted to mono 22,050 Hz 16-bit PCM WAV, faded, normalized and peak limited. Keep these credits with distributions of the clips. Share adaptations of the ibis and hornbill recordings under CC BY-SA 4.0.

The two Xeno-canto excerpts were verified against the SHA-256 hashes and license entries in the [ZilpZalp Africa pack manifest](https://github.com/schnaq/zilpzalp/blob/edb441d4693ec8d692ad2e5ce66f7b8079847a05/data/packs/afrika/manifest.json). The hornbill recording's embedded credit and license match [Birdclock's audio sources](https://github.com/Ben-Keller/birdclock/blob/4b858e48d892ef58818f590446e460ec59859dbb/assets/bird-audio-sources.json). The original archive pages were inaccessible from the build environment.

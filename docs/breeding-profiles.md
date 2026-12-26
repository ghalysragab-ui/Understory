# How often families grow

The [breeding profiles](../game/fauna/breeding.gd) cover the 123 species in the [forest roster](../game/fauna/habitats.gd). A forest day takes 30 minutes while the calendar is running. A successful pairing starts a wait until birth or hatching. Afterward the mother has a minimum rest period tied to her species’ [growth time](../game/fauna/life.gd). Chimpanzees can be raising one youngster for much longer than mice take to raise several litters.

| Species | Base daily chance per eligible pair | Wait in forest days | Rest in forest days | Mobile young | Preference |
|---|---:|---:|---:|---:|---|
| Jackson’s mouse | 49% | 0.25 | 0.25 | 1–3 | Wetter |
| Red river hog | 32% | 0.85 | 1.66 | 1–3 | Wetter |
| Leopard | 15% | 0.80 | 3.36 | 1–2 | Year-round |
| Okapi | 16% | 2.95 | 2.18 | 1 | Year-round |
| Chimpanzee | 10% | 1.70 | 9.00 | 1 | Year-round |
| Grauer’s gorilla | 9% | 1.85 | 9.35 | 1 | Year-round |
| Forest elephant | 7.5% | 4.50 | 10.20 | 1 | Year-round |
| Plumed guineafowl | 39% | 0.30 | 0.68 | 2–3 | Wetter |
| African fish eagle | 18% | 0.72 | 3.01 | 1 | Drier |
| Gaboon viper | 14% | 1.30 | 1.18 | 1–3 | Wetter |
| Four-lined banana frog | 44% | 0.16 | 0.24 | 1–3 | Wetter |
| Epulu barb | 42% | 0.12 | 0.54 | 2–3 | Wetter |

Young counts represent up to three survivors reaching the mobile stage. Many egg layers produce much larger clutches. The game skips nests, tadpoles and other early stages. All birds, frogs and barbs have hatching profiles. Among reptiles the Gaboon viper and striped skink have live young.

## Evidence and limits

[PanTHERIA](https://doi.org/10.1890/08-1494.1) provides broad comparisons for mammals. In the [MSW05 table](https://raw.githubusercontent.com/AleAliSousa/Evo-Trait-Data/HEAD/Jones_etal_2009/PanTHERIA_1-0_WR05_Aug2008.txt), fields 9-1, 14-1 and 15-1 give gestation, interbirth intervals and litter size where available. Jackson’s mouse has about 35 days of gestation and a mean litter of 3.67. The chimpanzee entry has about 231 days of gestation, 1,825 days between births and a mean litter of 1.05. The game preserves broad differences while compressing the timescale considerably.

The exact delays, survivor limits, breeding probabilities and seasonal preferences are gameplay estimates. Related species share settings where observations are sparse. Seasons favour different periods of the [Epulu rainfall cycle](../game/environment/climate.gd). Local birth calendars and population changes cannot be inferred from these settings.

Run `godot --headless --path game --script ../tests/test_breeding_profiles.gd` to check roster coverage, birth mode, limits and profile consistency.

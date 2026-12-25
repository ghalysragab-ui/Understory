# Small mammals

These four observation models are original procedural meshes. The species keys, facial and coat cues, and habitat notes follow the [wildlife catalogue](../future/wildlife/Understory-Wildlife.json). Each figure has a body, a turning head, two independent ear joints, four legs and two tail sections. The sizes below are nominal adult builds without sex differentiation. The game measures head and body together from the nose to the rump, excluding the tail. The length follows the model's longitudinal axis in its reference pose.

| Catalogue ID | Head and body | Shoulder joint above ground | Model cues |
|---|---:|---:|---|
| `crocidura_olivieri` | 108.11 mm | 23.8 mm | African giant shrew with deep chest, tiny ears, long mobile snout and low, sweeping sniff |
| `cricetomys_emini` | 335 mm | 80.4 mm | Forest giant pouched rat with rounded cheek pouches, pale underside and cream distal tail |
| `praomys_jacksoni` | 105 mm | 27.3 mm | Jackson’s soft-furred mouse with grey-brown coat, rounded ears and large dark eyes |
| `paraxerus_boehmi` | 125.62 mm | 37.7 mm | Böhm’s bush squirrel with narrow muzzle, paired dark and cream stripes and a raised tail that flicks |

## Evidence and limits

[Jones et al. 2009, PanTHERIA](https://doi.org/10.1890/08-1494.1) gives the shrew and squirrel measurements in the adult head-and-body column `13-1_AdultHeadBodyLen_mm` of the [WR05 data](https://github.com/AleAliSousa/Evo-Trait-Data/blob/HEAD/Jones_etal_2009/PanTHERIA_1-0_WR05_Aug2008.txt). Both are species summaries without separate male and female values. The mouse and rat have no head-and-body measurement there.

The mouse and rat remain **provisional**. [Nowak 1999, Walker’s Mammals of the World, Rodentia data transcription](https://github.com/AleAliSousa/Evo-Trait-Data/blob/HEAD/Nowak__1999/Rodentia/Nowak_1999_Rodentia.csv) reports 89–140 mm for *Praomys* (p. 1578) and 240–450 mm for *Cricetomys* (p. 1495). Both ranges cover whole genera with unspecified age and sex. They provide a check on the chosen lengths. Species-level adult measurements still need confirmation.

All four shoulder joint heights are rig estimates. Published shoulder heights, local sex and age differences, specific tail proportions, gait timing and responses to alarm remain unverified. No length was extrapolated from mass. Sniffing, alternating ear turns, a lifted head in alarm, diagonal footfalls for the shrew and rat and paired bounds for the mouse and squirrel are artistic animation choices.

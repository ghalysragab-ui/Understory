# Forest references

This is an imagined walk in Ituri. Several environments found across the Congo Basin sit within walking distance of one another here. The arrangement, exact plant locations and rock formations are artistic choices.

## Ground and plants

The [ForestGEO Ituri plots](https://forestgeo.si.edu/node/10436) inform the change from a dense mbau stand to mixed forest. The [plant studies](art/Plants.png) guide the crown and leaf silhouettes.

The [CongoPeat habitat classifications](https://github.com/CongoPeat/Peatland-mapping) and [Crezee and colleagues](https://doi.org/10.1038/s41561-022-00966-7) distinguish palm and hardwood swamp, seasonally flooded forest and dry ground. The [plant diversity study](https://doi.org/10.1098/rstb.2024.0479) and [accompanying code](https://github.com/CongoPeat/Plant_Diversity) describe raffia communities. Those differences guided the blackwater grove with raised islands, open raffia swamp, rushes in the muddy clearing and drier, exposed outcrop. The game does not model peat deposits.

The larger basin uses patches of gallery forest beside the river, mbau stands, fig groves with aerial roots, palms around ponds, copper-coloured young crowns, dry ridges and grassy clearings. Coffee, *Pollia*, *Ensete*, strap ferns and plume grasses grow in different proportions under those canopies. The water lilies are a stylised interpretation of tropical African *Nymphaea*. The ponds and glades are fictional places. The [Kew plant database](https://powo.science.kew.org/) is a useful guide to the wider distributions of these genera.

## Seasons

The weather uses monthly averages for the grid cell near Epulu, about 1.40° N, 28.58° E. [ForestGEO's site table](https://github.com/forestgeo/Site-Data/blob/master/basic%20site%20data/ForestGEO_site_data.csv) lists 1,682 mm per year for Ituri.

- [WorldClim 2.1](https://doi.org/10.1002/joc.5086) supplies monthly precipitation for 1970–2000, totalling 1,687 mm per year in the [10 arc-minute grids](https://github.com/JGCRISummer2024/Global-Scale-Birch-Effect/tree/71d091b5cddde59809d4e0ed4a411ab565581127/worldclim_data/climate/wc2.1_10m).
- [CRU CL 2.0](https://doi.org/10.3354/cr021001) supplies wet days and 10 m wind speeds for 1961–1990 from the [monthly grids](https://github.com/dondealban/getcrucldata/tree/8b1b9eb1342015f0c45955fbb242fdb7bc9575d1/tif%20files).
- January is relatively dry. Conditions generally get wetter in March–May and again later in the year. These are local seasonal tendencies. The wider DRC has several climates.

The [model](../game/environment/climate.gd) uses these historical averages to generate fictional years. Its gusts, short runs of similar days, storm paths, shapes and timing are approximations. The source grids cannot resolve individual trees or the 6 km game map. The [gauge test](../tests/test_climate.gd) checks the long-run simulation at the landing.

See the [credits](../game/CREDITS.md) for the field recordings and audio licenses.

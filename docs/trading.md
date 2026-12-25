# A visit to the landing

![Wooden trading desk on the right of the landing](screens/trading-desk.jpg)

Turn right at spawn and press **E**. You can reach this desk again with **R**. **Shop** and **Market** are tabs on the same counter. Press Tab to switch, use the arrows and Enter, or click a button. E closes the desk and returns to the walk.

## The first trade

You start with **100 credits**. Buy Echo Bloom for 40. It equips immediately. With mouse look active, centre an animal in the circle, check its name and click. The spell records a magical imprint. The animal stays in the world and may alarm its group. Each individual can give one imprint per game day. Sell the previous copy before recording that individual again.

| Shop item | Credits | Effect |
|---|---:|---|
| Echo Bloom | 40 | One visible resident within 24 m. Recharges in 0.8 s. |
| Sunvine | 240 | One resident within 36 m and up to two visible neighbours within 5 m of it. Recharges in 1.6 s. |
| Field folio | 120 | Expands storage from 12 to 36 imprints. |

![Sunvine collecting imprints from three red river hogs](screens/sunvine.jpg)

*Staged group on the trail, rendered with the first-person camera.*

**X** cycles between owned weapons and free hands. **I** opens the inventory. Select a charm there to equip or stow it. The imprints travel in a separate folio. The counter opens on Market when you have something to sell. Each row lists the individual, its weight and today's offer. Selling adds the credits to your balance immediately. There is no remote trading.

## What sets the offer

![One red river hog pose with four different colour variants](screens/morphs.jpg)

*Top row shows Natural and Copper. Bottom row shows Shadow and Moonlit. The pose and lighting are fixed for comparison.*

| Colour variant | Tier | Share of individual rolls | Value multiplier |
|---|---|---:|---:|
| Natural | Common | 74% | 1× |
| Copper | Uncommon | 19% | 1.45× |
| Shadow | Rare | 6% | 2.65× |
| Moonlit | Legendary | 1% | 5× |

The [variant](../game/fauna/appearance.gd) is stable through growth, streaming and Continue. These fictional colour rolls are independent of the species' existing habitat and occurrence rates. The [nominal masses](../game/fauna/habitats.gd) use the catalogue's milligrams. Of 122 entries, 35 are provisional. Build, condition and maturity affect weight. Extra display scale for large characters does not affect it.

[Base value](../game/fauna/valuation.gd) rises with nominal mass, species scarcity, relative weight and colour tier. Market demand for each species sets a daily offer of 90%, 100%, 110% or 125% of that base. The price rounds to whole credits. You can hold an imprint for another day.

For example, the 68.73 kg red river hog below has a base value of 217 credits. This market offers 195 at 90% demand. At 110% demand the same imprint earns 239.

![Offer for a red river hog imprint](screens/offers.jpg)

## Saving

Press **P** to save, or open **I** and choose **Save** or **Save & title**. Autosaves run after trades and captures, shortly after you stop moving, every 15 seconds, and when the window loses focus. The browser also attempts a final save when leaving the page. Wait for **Game saved** before closing if you want to be sure.

[Continue](screens/continue.jpg) restores your place, view, clock, weather settings, inventory layout, equipment, credits, imprints and wildlife population. Family membership, growth, losses and nearby animals' needs and alarms carry over. Animals check safe ground and perches again. Exact movement paths, developer placements, wind gusts, puddles and loose leaf positions are temporary.

One local walk is available per browser profile and site, with a backup generation for recovery. Return in the same browser on the same device. Private browsing, blocked storage or clearing site data can prevent recovery. The native Godot version uses its own local user data folder. Starting a new walk asks for confirmation if a save exists.

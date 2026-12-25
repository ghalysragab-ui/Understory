# Hunting, trade and the trophy cabin

![Trading desk and the covered entrance to the trophy cabin](screens/cabin-porch.jpg)

**R** returns you to the landing. Press **E** at the wooden counter for Weapons, Tools, Market and Black market. **Tab** changes sections. Click the controls or use the arrows and Enter. **E** closes the counter.

## On the trail

Start with a trail bow, arrows and 100 credits. **X** cycles through the equipment you own and free hands. **I** opens the pack. Click with mouse look active to play the ring challenge. The outer arc shows the current placement score. All species share one non-anatomical scoring ring. A trunk or rock can hide a resident. The scoring, equipment points and recovery periods are fictional.

![Trail bow on the landing](screens/trail-bow.jpg)

A completed encounter adds one record to the pack. A partial score can start a chase. A fleeing animal reacts to the disturbance, alerts companions and uses its existing routes through cover. One encounter can take several attempts, with extra wear each time. If a gold marker appears, walk to it and press **E** to collect. If the animal escapes, its short red trail fades. Some ground animals favour one foot until they recover. Recovery lasts up to 14 elapsed game days. **T** resumes the calendar if you have held the time of day.

![Close view of paired impressions on the forest floor](screens/paw-prints.jpg)

*Staged sprint on Ituri soil, rendered in Godot.* A sprint on sand or soil can leave faint hoof, paw, round, toe, hand or small-animal impressions. The contact depends on stride, actual movement, ground angle and moisture. Leaves can cover prints and local rain washes them away. Water, boards, flight, jumps and walking leave no prints. Marks are temporary, with a maximum of 240 impressions in one draw batch.

## Equipment

![Desk customization with the Jade finish selected](screens/workshop.jpg)

| Gear | Credits | Unlock |
|---|---:|---|
| Trail bow | Included | Starter equipment |
| Ridge bow | 240 | Second bow style |
| Longview | 650 | Long-range profile |
| Stormdrum | 980 | High power and wear |
| Field bag | 65 | Up to 24 records, medium game included |
| Wheelbarrow | 210 | Up to 36 records, all sizes |
| Skinning kit | 35 | Pelt, skin, scales, shell or pattern |
| Shears | 40 | Fur, plume, bristle, quill or fin |
| Pliers | 50 | Tooth, claw, horn or casque |

**Customize** on an owned item opens three paid upgrade ranks. The profile, fictional ammunition and finish can be changed freely. Each item remembers its own settings. Stability widens the scoring ring, power contributes to encounter progress, and wear reduces the condition of a trophy. Reach trades power for range. Steady increases stability and reduces range. Standard, Silk and Tempest each give a different balance between progress and wear. Choose Timber, Jade or Amber for the finish.

The starting pack can hold 12 records up to 20 kg each. The bag raises the individual limit to 95 kg. The wheelbarrow covers every weight. These are inventory unlocks. The HUD identifies missing equipment before the encounter starts.

## Sell, preserve or separate

![Daily quote for a red river hog](screens/daily-trade.jpg)

The desk opens on the appropriate buyer for the latest collection. The local Market and Black market never accept the same species. The landing imposes a fictional embargo on species with a game occurrence rate of 0.12 or lower. This flag has no legal meaning outside the game.

* **Sell** accepts the displayed offer in credits.
* **Keep** preserves a whole animal for 15 credits. Its miniature carries the individual’s markings, colour and age class.
* **Parts** shows three or four collectibles specific to that species. Sell each separately or pay 5 credits to keep one as a display medallion. The first part taken ends the whole offer. You can come back for the others after buying more tools. Meat and standard feathers need no special unlock. Collectibles share their original animal’s rarity and condition.

## Decorate the cabin

Follow the pier behind and to the right of the landing. Stand inside and press **E**. Choose a shelf from left to right and place or move a preserved trophy. Replacing an exhibit returns it to storage. The furniture tab has four positions. Unlock the potted palm for 25 credits, cane chair for 30, travel trunk for 45 or lantern table for 75. Reuse a design at any spot. Step clear before moving furniture into place.

![Six staged specimens in the lit trophy cabin](screens/trophy-cabin.jpg)

[View the furniture panel](screens/cabin-furniture.jpg) or [a shelf with a miniature and collectible medal](screens/cabin-save.jpg). These are actual rendered views from test walks with staged animals.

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

[Base value](../game/fauna/valuation.gd) rises with nominal mass, species scarcity, relative weight and colour tier. Market demand for each species sets a daily offer of 90%, 100%, 110% or 125% of that base. The price rounds to whole credits. The condition multiplier is 0.48 for Worn, 0.84 for Fine and 1.25 for Pristine. Each collectible has a separate share. Completing a set can pay more than selling whole.

## Saving

Press **P** to save, or open **I** and choose **Save** or **Save & title**. Autosaves run after trades and captures, shortly after you stop moving, every 15 seconds, and when the window loses focus. The browser also attempts a final save when leaving the page. Wait for **Game saved** before closing if you want to be sure.

[Continue](screens/continue.jpg) restores your place, view, clock, weather settings, inventory layout, equipment, credits, unsold items, active trails, trophy storage, cabin layout and wildlife population. Family membership, growth, losses and nearby animals' needs and alarms carry over. Animals check safe ground and perches again. Exact movement paths, footprints, developer placements, wind gusts, puddles and loose leaf positions are temporary.

One local walk is available per browser profile and site, with a backup generation for recovery. Return in the same browser on the same device. Private browsing, blocked storage or clearing site data can prevent recovery. The native Godot version uses its own local user data folder. Starting a new walk asks for confirmation if a save exists.

When opening a walk from the imprint release, the game keeps the wallet and converts old equipment to the new gear. Echo Bloom becomes the starter bow and Sunvine becomes the Ridge bow. The folio becomes a wheelbarrow to keep all 36 spaces. Unsold imprints are credited once at the old ledger’s last recorded daily rate. The original animals remain alive.

# Hunting, trade and the trophy cabin

![Trading desk and the covered entrance to the trophy cabin](screens/cabin-porch.jpg)

**R** returns you to the landing. Press **F** at the wooden counter for Weapons, Tools, Market, Black market, Trading, Survival, Field kit and Runs. **Tab** changes sections. Click the controls or use the arrows and Enter. **F** closes the counter.

## Animal journal

Hold an animal in the centre of the view for about two thirds of a second. A clear view with empty hands works. Press **O** to search by common or scientific name, turn the animal with the mouse and read about its food, activity, habitat and companions. The main book lists [all 128 species](screens/journal-every-species.jpg). **Seen** includes every species you have recorded, including the ones in **Hunted**. Press **R** in the book to narrow the list to the five [river species](river-life.md#river-log). The six marked Preview are available through developer placement. **/** opens the controls in the forest or searches inside the journal.

| Journal entry | What changes | Hunt XP |
|---|---|---:|
| Undiscovered | The book lists the name | 0 |
| [Seen](screens/journal-seen.jpg) | The first sighting reveals the animal and its notes | 0 |
| [Hunted · 1](screens/journal-hunted.jpg) | The first success records that individual and starts a count | First award |
| Hunted · 2 and later | Each additional success increments the count | Repeat award |

An escape never increases the count. The high award is once per species. Each award uses the animal’s own weight and colour variant. Forest pages keep the first successfully hunted animal as the portrait and quote rates for that individual. River pages keep the day and location of the first sighting alongside the hunt count.

| Variant | First hunt | Repeat |
|---|---:|---:|
| Natural · Common | 100 | 18 |
| Copper · Uncommon | 145 | 30 |
| Shadow · Rare | 210 | 48 |
| Moonlit · Legendary | 340 | 78 |

These are base XP amounts. The [habitat rates](../game/fauna/habitats.gd) below 50%, below 25% and at or below 12% add 15, 40 or 75 XP on a first hunt and 4, 9 or 18 on repeats. Use the single highest applicable bonus. A [weight bonus](../game/trade.gd) increases gradually above 1 kg. Repeat hunts earn 28% of that bonus, rounded to whole points. A natural red river hog weighing 65 kg earns 240 XP the first time and 57 on repeats. A Jackson’s mouse with a natural coat earns 100 and 18. A young animal earns the same as an adult of the same species, weight and colour tier under the same conditions. Health increases with weight too. Returning to a body does not repeat the award.

After a hunt, each individual can also earn 5 XP for packing, 8 for pulling it along, 10 for loading, 15 for delivering, 10 for a sale and 18 for preservation. Each action pays once for that animal, even if you take several parts or unload and reload it.

Level 2 starts at 150 total XP. Each further level costs 40 XP more than the previous one. Through level 31 each level adds 1 kg of carrying capacity and 0.15 seconds of steady focus. Every third increase adds a further kilogram. At level 31 you reach 110 kg and 7.5 seconds. Check your progress in **I → Game bag**. The original [progression curve](../game/trade.gd) draws on outcome-based rewards in [The Battle for Wesnoth](https://github.com/wesnoth/wesnoth/blob/master/doc/manual/manual.txt#L755) and the graduated [experience tables in Pokémon Emerald](https://github.com/pret/pokeemerald/blob/master/src/data/pokemon/experience_tables.h).

## Field atlas

Press **I** to open the inventory and **A** to open the atlas. You can also use **F1** while walking. Use the arrows to pick a route. **Enter** tracks it. Close the inventory with **I**. The next stop appears as a coral triangle on the map. **N** brings back a hidden map. Stand still on foot near the marker and follow the prompt below the map. Hold **C** to crouch, press **J** for a passing shower, **4** for night or **1** for dawn. A listening stop takes three seconds. Each completed stop saves immediately.

| Walk | Different walks needed | Destination | First XP | Credits |
| --- | ---: | --- | ---: | ---: |
| Copper loop | 0 | Mbau Hall | 150 | 45 |
| Rain on stone | 0 | Sunbreak | 200 | 60 |
| Night lilies | 1 | Lily pond | 265 | 85 |
| The high ledge | 1 | North cascade | 330 | 105 |
| Raffia marsh | 2 | Vine ravine | 425 | 130 |
| Reed passage | 3 | Reed Pool | 565 | 165 |
| Western basin | 4 | Granite dome | 725 | 220 |
| Crown traverse | 5 | Crown Rock | 1,650 | 480 |

Each route adds one enamel medal to the [cabin rail](screens/atlas-medals.jpg). You can repeat a completed walk once on each later forest day for 40% of the original credits and XP. Pausing a route keeps every finished stop. Tracking a different photo job pauses the walk. A supply run temporarily takes priority over both.

**Tab** opens [Levels](screens/atlas-progression.jpg). Collect outstanding credits with **Enter**, including those from earlier saves. Each grant pays once. Titles change at levels 3, 6, 10, 15, 21, 28, 35, 42, 50, 55, 60 and 65. Level 50 takes 54,390 XP and level 65 takes 90,240 XP. You get two permanent bag slots at levels 32, 36, 40, 44, 48, 50, 53, 58 and 63, up to 50 with both bag upgrades. The weight limits stay at 110 kg in the bag and 120 kg including a dragged animal.

## On the trail

Start with a trail bow, arrows and 100 credits. **X** cycles through the equipment you own and free hands. **I** opens the pack. Use **E** to toggle focus while equipped. Hold **Shift** during focus for up to three real seconds at level 1. Time slows to 40% and the view steadies. Let go to recover. The bow designs use hold and release. The other designs use a click. Each of the six control styles has its own arcade emblem. The outer arc shows the current placement score. All species share one non-anatomical scoring ring. A trunk or rock can hide a resident. The scoring, equipment points and recovery periods are fictional.

![Trail bow on the landing](screens/held-gear.jpg)

Ground animals [fold and roll onto their side](screens/fall-hog.webp). [Flying birds](screens/fall-hornbill.webp) and [monkeys in trees](screens/fall-canopy.webp) fall from their current height. Wait for the body to settle before collecting it. A save during the fall restores the body at its landing point.

The game calculates maximum HP from individual weight, including growth. Animals up to 95 kg gain 10% over the previous HP curve. Above 95 kg the increase is 20% total. Both the forest and river use the same rule.

An ordinary hit outside all colored zones causes half the previous bleeding rate for up to 12 seconds of simulation time. Another ordinary hit restarts that window. Animals with HP left when it ends recover and survive. The five colors retain their existing rates and durations. An ordinary hit during an active colored effect applies immediate damage without weakening, extending or stacking that timer. Timers saved before this update finish on their original schedule.

A bleeding animal stays active beyond normal viewing distance. A partial score can start a chase. The animal alerts companions and flees through cover. Remaining health, weight, the species’ endurance and the encounter score influence whether it recovers or collapses farther along the route. A light injury leaves smaller marks farther apart. Drops can continue while the animal pauses. Follow the trail to the last position. If a gold marker appears, walk to it and press **F** to collect or load the body.

![Marks behind a moving red river hog in a staged Godot scene](screens/generations-drops.jpg)

The latest mark follows the coat as the animal moves. Look for a drop leaving the same spot each time, even when the animal turns. Nearby drops land before their ground stains appear. The mark on the animal clears on recovery. Older saves without a recorded spot retain their previous ground trail.

Every drop has its own six-minute lifetime during play. Sustained heavy rain at that spot cuts it to three minutes. Only the final quarter fades. Recovery, collapse and collection leave existing marks in place. Continue restores each drop and its remaining time. The oldest marks eventually make room for new ones at 4,096 drops.

Some ground animals favour one foot until they recover. Recovery lasts up to 14 elapsed game days. **T** resumes the calendar if you have held the time of day.

![Close view of paired impressions on the forest floor](screens/paw-prints.jpg)

*Staged sprint on Ituri soil, rendered in Godot.* A sprint on sand or soil can leave faint hoof, paw, round, toe, hand or small-animal impressions. The contact depends on stride, actual movement, ground angle and moisture. Leaves can cover prints and local rain washes them away. Water, boards, flight, jumps and walking leave no prints. Each print lasts four to six minutes in dry weather, or half as long in sustained heavy rain. Prints fade over the final 40% of their own lifetime. You can turn back within 320 m to pick up a trail again. Heavy traffic thins the trail once there are 3,072 prints. Footprints last only for the current play session.

## Decomposition

A body keeps its full value for the first 24 hours of forest time. Over the next four days fresh stock loses value gradually. At three days it has lost 42.5% of its value before rounding. The discount approaches 85% as the fifth day ends. At five full days the body and its unsold parts disappear. [Both markets](screens/decay-market.jpg) and the game bag show the remaining time and price loss. Preserving a trophy makes it permanent.

A day takes 30 minutes at normal speed. Age follows the running forest clock. Holding the clock, closing the game and previewing a different month or hour add no time. Picking up, dragging, loading, delivering or saving a body keeps its original timestamp. Existing stock from older saves starts fresh.

## Equipment

The [desk](screens/guard-shop.jpg) uses original game designs. Stormdrum is now called Lowland and Copperwing is now Copperwood. Names, icons and held art changed. Existing gear, prices, upgrades and finishes persist.

![Desk customization with the Jade finish selected](screens/workshop.jpg)

| Gear | Credits | Unlock |
|---|---:|---|
| Trail bow | Included | Starter equipment |
| Ridge bow | 240 | Second bow style |
| [Longview](screens/guard-longview.jpg) | 650 | Dark walnut sporting rifle |
| [Lowland](screens/guard-lowland.jpg) | 980 | Brown oak field shotgun |
| [Copperwood](screens/guard-copperwood.jpg) | 420 | Carved wooden bow |
| [Nightjar](screens/guard-nightjar.jpg) | 800 | Chestnut hunting rifle |
| Field bag | 65 | 12 extra slots |
| Wheelbarrow | Included | Four places, 150 kg in total |
| Barrow upgrades | 210–950 per step | Four manual upgrades, four places |
| Safari cart | 9,000 | Motorized cart with a tight turning circle |
| Trail truck | 32,000 | Extra speed and capacity, wider body |
| Skinning kit | 35 | Pelt, skin, scales, shell, bone or pattern |
| Shears | 40 | Fur, plume, bristle, quill or fin |
| Pliers | 50 | Tooth, tusk, claw, horn or casque |

### Choosing a zoom level

See the [zoom list](screens/zoom-menu.jpg) below each name at the desk or in the workshop and pack. **E** opens the circular view. Scroll or press **↑** or **↓** to move one step at a time through that design’s [available settings](../README.md#adjustable-zoom). The highlighted number at the bottom right follows each change. Scroll stops at either end of the list. Each design starts on its lowest value and remembers your last choice in that save slot. Switch gear or leave focus to return to the ordinary view. Photo mode has its own lens progression.

### New equipment

Browse [all 12 new designs](screens/atlas-unlocks.jpg) on pages 3–6 of the [Weapons tab](screens/atlas-shelf.jpg). Use the page buttons, the wheel or Page Up and Page Down. Reaching a level makes its design available to purchase. The first Copper loop earns 45 credits and 150 XP. Claim 15 credits for level 2 in the atlas to reach 160 with the initial 100. Reedwing costs 150.

| Level | Design | Credits |
|---:|---|---:|
| 2 | Reedwing | 150 |
| 5 | Mistfall | 320 |
| 9 | Rainlily | 480 |
| 14 | Hearth | 640 |
| 20 | Kingfisher | 880 |
| 27 | Wild fig | 1,050 |
| 34 | Cloudbreak | 1,300 |
| 41 | Tamarind | 1,500 |
| 49 | Moonvine | 1,750 |
| 55 | Malachite | 2,000 |
| 60 | Suncrest | 2,300 |
| 65 | Crownstar | 2,600 |

The 24 equipment slots include space for the map, all 18 weapons and five tools. To move an item between pages, pick it up with **Enter**, press **Tab**, then choose a destination and press **Enter** again. The game bag and field kit keep their own capacities.

**Customize** on an owned item opens three paid upgrade ranks. The profile, fictional ammunition and finish can be changed freely. Each item remembers its own settings. Stability widens the scoring ring, power contributes to encounter progress, and wear reduces the condition of a trophy. Reach trades power for range. Steady increases stability and reduces range. Standard, Silk and Tempest each give a different balance between progress and wear. The [paint swatches](screens/atlas-workshop.jpg) start with Timber (Signature on a new design), Jade and Amber. Water Lily opens at level 3, Sunbird at 8, Moonpool at 16, Orchid at 28 and Starfall at 45. Changing colours is free. The paint affects appearance only.

## Survival

Choose [Survival at the desk](screens/prism-supplies.jpg) to fill a separate pouch. Press **I** then **V** for [Supplies](screens/prism-pack.jpg). Click a row or use the arrows and Enter. Your supplies take up no gear or game bag slots. Each walk keeps its own stock, worn items and guard recharge time. Earlier saves start with an empty pouch.

| Purchase | Credits | Limit | Effect | On foot |
| --- | ---: | ---: | --- | --- |
| Bandage | 10 | 6 | Restores up to 25 HP | `[` |
| First aid kit | 24 | 3 | Restores up to 60 HP | `]` |
| Hide bracers | 35 | 1 | Reduces contact damage by 15% | Worn on purchase |
| Padded vest | 85 | 1 | Reduces contact damage by 25% | Worn on purchase |
| Briar knife | 55 | 1 | Slice Back turns away one charge | Tab or right-click |

[Medicine](screens/prism-medicine.jpg) stops at 100 HP. At full health you keep the item. You can wear the [vest and bracers](screens/prism-vest.jpg) together for 40% protection. Removing one in Supplies keeps it in the pouch. The strip over the health bar shows both medicine counts, the protection you have on and the guard timer.

[Slice Back](screens/opal-encounter.mp4) lasts up to 2.4 seconds and recharges seven seconds after activation. One contact is enough to startle the charging animal. It backs up as far as the terrain allows, then runs to cover. The animal stays unharmed and the other residents are free to move away. The hands return to the previous item automatically. Put down a load before using medicine or guarding. Opening a menu ends the guard, and reloading a walk keeps any remaining recharge time. Inside the shop, Tab still changes sections.

## Field kit

![Equipment roll with all eight purchases](screens/field-roll.jpg)

Buy accessories on the two [Field kit pages at the landing](screens/field-desk.jpg). They have their own storage. View the roll with **I then K**. In the forest **K** cycles through the goggles you own and normal vision. Period turns the information display on or off.

| Item | Credits | Effect |
|---|---:|---|
| Night goggles | 80 | Lift the shadows in [green](screens/field-night.jpg). |
| Thermal goggles | 280 | Highlight visible wildlife against a [violet forest](screens/field-thermal.jpg). |
| Pocket compass | 30 | Show your heading and the direction and distance to camp. |
| Weather meter | 40 | Read temperature, local rainfall and gusts. |
| Trail flag | 25 | Use comma to place a flag on both maps. Within three metres, the same key removes it. Elsewhere the key moves it. |
| Field loupe | 60 | Halve the observation time needed to identify a species. |
| Pack frame | 120 | Add eight slots. With the field bag you have 32 slots. |
| Price guide | 95 | Show today’s pristine estimate for an animal in view and the buyer who accepts it. |

## Fieldwork at the landing

The [field guide](screens/field-guide.jpg) opens with **/**. Select **Fieldwork** for camera, album and delivery controls. Both activities use the existing credits and save slots.

### Photograph the forest

Press **Enter** to raise the camera with your hands free. Use the wheel or the up and down arrows to zoom. Click once when the top of the frame reads **Ready**. A photo can fill one assignment. If several qualify, the pinned assignment takes priority. The latest unassigned shot replaces your free frame.

**F** opens the [album](screens/fieldwork.jpg) with the camera raised. You can also use **I then F**. Browse with the arrows. Press **F** on a job to pin or unpin it. In a browser, click a saved print to download its 480 × 270 JPEG. None of your photos are uploaded.

| Commission | What to photograph | Credits |
| --- | --- | ---: |
| Copper path | The forest at Mbau Hall, beyond the split root | 30 |
| Eye level | A forest animal while crouching | 45 |
| Breaking rain | Rain falling locally in Storm Gap | 50 |
| Above the leaves | A bird, including a perched one | 65 |
| Moon water | The pond southwest of camp from 20:00 until 05:00 | 55 |
| A pod surfaces | A hippo at any pool. Look towards Reed Pool to start | 90 |
| Daily walk | The marked stop, rotating through eight locations | 45 |

Put the camera away with **Enter**. Back at camp, **F** at the desk files all waiting prints and awards the credits and XP. The first six Walk commissions fill the [cabinet](screens/field-cabinet.jpg) and earn 310 XP together. Filing 3, 6, 9 and 12 permanent prints unlocks 4.5×, 6×, 8× and 10×. The daily walk pays 45 credits and 25 XP. A waiting photo stays safe across midnight.

After three permanent prints, use the left and right arrows to open **Folio**. Each of the six additional assignments pays once.

| Folio | Brief | Credits | XP |
| --- | --- | ---: | ---: |
| First light | East ridge at dawn, 1× | 65 | 55 |
| Silver shoal | A living fish | 90 | 85 |
| Family tree | A monkey or ape at 3.5× or closer | 110 | 100 |
| Raincoat | Wildlife in a local shower | 85 | 75 |
| Small wonders | Small wildlife at 4.5× or closer | 120 | 110 |
| Night watch | Crouching portrait at night | 105 | 95 |

Six permanent prints open [Light sets](screens/atlas-lights.jpg). Photograph four different species, one at each light. Dawn runs from 05:00 to 08:00, high sun from 10:00 to 15:00, dusk from 17:00 to 20:00 and night from 20:00 to 05:00. Presets **1–4** line up with these periods. Each print pays 35 credits and 20 XP. Finishing the set adds 80 credits and 50 XP. The next set replaces the four frames, so download any favourites first.

### Supply runs

At the desk choose **Runs**. Park an empty wheelbarrow on the landing or use **Recall empty cart**. Select **Load** and follow the green line to the [lantern marker](screens/supply-run.jpg). Each crate needs the whole cart. You can park and resume a delivery or cancel at the desk without payment. Only an empty cart can return remotely.

| Route | Cargo | Mass | Credits |
| --- | --- | ---: | ---: |
| Split root | Dressings and linen | 45 kg | 25 |
| Ginger trail | Canvas and rope | 92 kg | 45 |
| Storm gap | Roofing and tools | 138 kg | 70 |

Bring the wheelbarrow to the marker and press **F**. The post opens and pays 45, 70 or 110 XP respectively, plus the listed credits. Each post accepts one delivery per forest day. Each day one route offers 25 extra credits and 40 extra XP for resupply. The delivery date determines the bonus. To collect a bandage, park with **Z**, walk over to the shelter and press **F**. A green cross on the local map means the daily refill is available. A muted cross means the post will restock at midnight.

## Bringing animals back

Every walk starts with a free **150 kg wheelbarrow** on the landing just behind you. Its four places and weight allowance are separate from your bag. The gold diamond marks a body awaiting collection. Your [game bag](screens/haul-bag.jpg) starts at 12 slots and 70 kg total. The field bag adds 12 slots. You still need the capacity for the weight. Animals up to 1, 5, 15 and 30 kg cost 1, 2, 3 and 5 slots respectively. Anything larger takes 8. Use **I then B** to select a packed animal and drop it on nearby ground.

* Stand close and use **F** to pack a body. Take it to the desk and press **F** to transfer your bag into camp stock and start trading.
* Press **Z** to take hold and back up to [drag](screens/haul-drag.jpg). Press **Z** again to release it. Your bag and the dragged animal together may exceed the usual weight limit by up to 10 kg, starting at 80 kg and reaching 120 kg at level 31. At level 1, 77 kg plus a 2 kg bag works. An 80 kg animal requires an empty bag.
* Take the handles with **Z** and press **Z** again to park. Hold **Shift** while moving to [sprint with the barrow](screens/current-sprint.jpg). The meter under HP recovers as you walk or rest. If you keep Shift down after tiring, the faster pace returns at 35%. A heavier load shortens each sprint and slows the cart.
* Small animals sit on a raised liner. The [Nile crocodile](screens/current-cargo.jpg) and [twelve large mammals](screens/escape-loads.jpg) drape over the rails when they outgrow the tray. Their loose limbs, heads or tails respond to bumps and settle when parked. The largest or most crowded loads shrink for visibility. The weight on your ticket and the space you need to steer stay the same.
* Bring the barrow alongside a body and press **F** to load it. **U** takes one out. Two 75 kg loads fill the starter even with two places open. Push the loaded [wheelbarrow](screens/haul-delivery.jpg) onto the landing and press **F** to deliver. Deliver a dragged body there the same way.
* Visit **Tools** to upgrade your transport. Every tier has four places. The price buys the next tier. A 280 kg load and a 25 kg load together need at least tier 3. The cart stays where you parked it.
* **R** returns you and your packed items to the landing. The barrow and any body you were pulling stay behind. Look for the turquoise wheelbarrow and gold camp hut on your map. Arrows at the edge point to them when they are far away.

After four manual upgrades, the [safari cart](screens/deals-cart.jpg) adds a steering wheel and motor. The [trail truck](screens/deals-truck.jpg) carries more, accelerates to a higher speed and needs a wider path. Press **Z** to board or park, **W/S** to drive or reverse and **A/D** or the mouse to steer. **Shift** increases speed without using stamina. All three supply runs are reachable in both vehicles. If a narrow gap blocks you, reverse and take the wider route.

| Tier | Total capacity | Upgrade price | Total spent |
| --- | ---: | ---: | ---: |
| 1 | 150 kg | Included | 0 cr |
| 2 | 300 kg | 210 cr | 210 cr |
| 3 | 600 kg | 370 cr | 580 cr |
| 4 | 1,200 kg | 620 cr | 1,200 cr |
| 5 | 2,200 kg | 950 cr | 2,150 cr |
| 6 · Safari cart | 5,000 kg | 9,000 cr | 11,150 cr |
| 7 · Trail truck | 10,000 kg | 32,000 cr | 43,150 cr |

## Sell, preserve or separate

![Whole and total offers below four elephant collectibles](screens/deals-parts.jpg)

See [the landing collection](specimens.md) for how the 414 pieces were designed and valued.

The desk opens on the appropriate buyer for the latest collection. The local Market and Black market never accept the same species. The landing imposes a fictional embargo on species with a game occurrence rate of 0.12 or lower. This flag has no legal meaning outside the game.

* **Sell** accepts the displayed offer in credits.
* **Keep** preserves a whole animal for 15 credits on the local Market. The Black market charges a species and variant premium. Both tabs show the full fee before you commit. Its miniature carries the individual’s markings, colour and age class.
* **Parts** shows three or four collectibles specific to that species. Compare the total with the whole offer at the bottom. Sell each separately or preserve it as a medallion. Keeping a piece costs 5 credits locally and more on the Black market. The first part taken ends the whole offer. You can come back for the others after buying more tools. Meat and standard feathers need no special unlock. Collectibles share their original animal’s rarity and condition.

## Trading

Press **F** at the landing and open [Trading](screens/deals-board.jpg). Every two elapsed forest days, four new collectors ask for three whole trophies and one specific preserved piece. One whole request always features a gorilla, chimpanzee or elephant. The countdown shows forest hours remaining in the current round. The forest clock must be running for offers to rotate. Continuing a walk keeps the same buyers and completed deals.

1. Open a request to see exactly what the buyer wants. Your existing collection counts, including mounted trophies.
2. For new stock, use **Keep** at the indicated market. Preserving a piece only satisfies a request for that exact piece. A request for a whole trophy needs an intact specimen.
3. When ready, choose the trophy using the arrows. Check its weight, variant, condition, location and [final price](screens/deals-sale.jpg). Each buyer pays once. A sale clears that exhibit, leaving the others in place. When time expires, the unsold trophy stays yours.

Collectors offer 2.2–3 times the specimen or piece value before daily fluctuations, plus its preservation fee. The rate stays fixed for the round. The usual order from lowest to highest return is selling whole, selling all parts, then fulfilling a whole-trophy request. Individual quotes vary with rounding and condition.

## Decorate the cabin

Follow the pier behind and to the right of the landing. Stand inside and press **F**. Choose a shelf from left to right and place or move a preserved trophy. Replacing an exhibit returns it to storage. The furniture tab has four positions. Unlock the potted palm for 25 credits, cane chair for 30, travel trunk for 45 or lantern table for 75. Reuse a design at any spot. Step clear before moving furniture into place.

Choose [Expand cabin](screens/deals-expand.jpg) and confirm the price. The first upgrade adds six shelves for 6,500 credits. The second adds another six for 21,000 credits. Existing displays follow their numbered positions. Dots indicate occupied shelves.

![Staged 18-place gallery in the upgraded cabin](screens/deals-gallery.jpg)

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

The [variant](../game/fauna/appearance.gd) is stable through growth, streaming and Continue. These fictional colour rolls are independent of the species' existing habitat and occurrence rates. The [nominal masses](../game/fauna/habitats.gd) use the catalogue's milligrams. Of the original 122 entries, 35 are provisional. The additional gorilla uses an estimated game weight. An [inherited adult build](life.md), condition and maturity affect weight. Extra display scale for large characters does not affect it.

[Base value](../game/fauna/valuation.gd) rises with nominal mass, species scarcity, relative weight and colour tier. Market demand for each species sets a daily offer of 90%, 100%, 110% or 125% of that base. The price rounds to whole credits. The condition multiplier is 0.48 for Worn, 0.84 for Fine and 1.25 for Pristine. The 21 Black market species also receive a demand premium. Their Copper, Shadow and Moonlit variants earn another 8%, 24% and 45% respectively on top of the usual variant multiplier. Each collectible has a separate share. Completing a set can pay more than selling whole.

## Saving

Press **P** to save, or open **I** and choose **Save** or **Save & title**. Autosaves run after trades and captures, shortly after you stop moving, every 15 seconds, and when the window loses focus. The browser also attempts a final save when leaving the page. Wait for **Game saved** before closing if you want to be sure.

[Continue](screens/continue.jpg) restores your place, view, clock, weather settings, inventory layout, equipment, journal, XP, credits, bag contents, loose bodies, wheelbarrow position and loads, unsold items, active trails, trophy storage, cabin layout and wildlife population. Family membership, parentage, expected offspring, growth, losses, individual blood drops and nearby animals’ needs and alarms carry over. Animals check safe ground and perches again. Exact movement paths, footprints, developer placements, wind gusts, puddles and loose leaf positions are temporary.

Choose one of [three local walks](screens/field-slots.jpg), each with two alternating generations for recovery. The most recently saved walk is selected when you return. Existing single-save games use slot 1. Return in the same browser on the same device. Private browsing, blocked storage or clearing site data can prevent recovery. The native Godot version uses its own local user data folder. Starting a new walk asks for confirmation if the selected slot contains a save. Other slots remain intact.

Walks saved before the free wheelbarrow update receive the starter at camp. Previous tier 6 and formerly unrestricted barrows move to the 5,000 kg safari cart with their position and cargo intact. An existing overweight load may finish its trip. Each unloaded item loses its exception.

When opening a walk from the cabin release, unsold animals move to camp. Previous trophies, stock and ready bodies count as Hunted without retroactive XP. A pending chase counts as Seen. Sold animals that left no saved record cannot be reconstructed.

When opening a walk from the imprint release, the game keeps the wallet and converts old equipment to the new gear. Echo Bloom becomes the starter bow and Sunvine becomes the Ridge bow. The folio becomes a reinforced wheelbarrow parked on the landing. Unsold imprints are credited once at the old ledger’s last recorded daily rate. The original animals remain alive.

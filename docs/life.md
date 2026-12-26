# Growing up in the forest

**I → Enable developer mode → page 8 → Chimpanzee → Family** places a small troop. Turn on flight and close the inventory to watch them without alarming them. Look for a juvenile with large ears, a pale face and a short stride. Open the panel again and use **Grow young +25%** to advance the growth of placed youngsters. The button leaves the wild population and the calendar alone.

![Two adults and one younger individual each of five species](screens/growth.jpg)

These are [controlled portraits](appearance.md) of a chimpanzee, L’Hoest’s monkey, plumed guineafowl, bongo and leopard. Each row has its own fixed camera. The first two columns are adults with distinct traits. The third shows juvenile proportions and markings.

## What changes with age

Each resident has a stable identity, sex, individual markings, adult build and maturity. Young animals start mobile. On the forest floor their smaller bodies fit through narrower gaps, have shorter strides and clear smaller roots. Nesting birds are shown as mobile fledglings. The body and shadow grow together. At maturity, the adult model replaces the juvenile features, retaining the same individual variation. Young animals cannot initiate a hunt.

The [growth table](../game/fauna/life.gd) uses the existing 30-minute clock. A complete growth span takes half a game day for a shrew, four for a bongo or leopard, ten for a chimpanzee and twelve for a forest elephant. Youngsters you encounter are already partway through that span. For instance, a chimpanzee placed at 20% develops over eight game days, or four hours of continuous cycling. Pausing the calendar pauses natural growth. Selecting a lighting preset, a different hour or another month does not jump an animal's age.

These time spans are compressed for play. [PanTHERIA](https://doi.org/10.1890/08-1494.1) provides a basis for broad differences in development. Field 23-1 reports sexual maturity around 74 days for Jackson’s mouse, 887 for bongo and 3,898 for chimpanzee. The game's transition models a change in appearance and behaviour. Exact growth curves, initial sizes and the bird timings are estimates.

## From one generation to the next

A new walk draws a new population from local habitat and encounter rates. Each offspring shares its parents’ species. Its own identity determines sex, coat variant, markings and a small variation in build. A pair of large parents tends to produce larger offspring. Siblings can differ. An individual reaches its own maximum weight at adulthood. A nearly grown large individual can already outweigh a smaller adult of the same species.

The [growth model](../game/fauna/life.gd) keeps the inherited adult frame within 4% of the species scale. Weight follows the cube of natural size with up to 2% extra variation for body condition. The [valuation code](../game/fauna/valuation.gd) applies any species weight bounds before growth. The larger display size used to make some animals easier to see has no effect on weight. In a controlled comparison a large Grauer’s gorilla at 95% maturity weighed 151 kg and a smaller adult weighed 123 kg.

The [123 forest profiles](breeding-profiles.md) set the daily chance of pairing, preferred season, gestation or hatching delay, brood size and recovery time. Each occupied territory can have one pending brood. Healthy adults can pair in the wild. A family rules out pairings between known parents and offspring or between siblings with a known shared parent. A visiting male can father young in a solitary female’s range or in a matriarchal elephant herd. Up to three young join a group at the mobile stage. Space is limited by the species and a maximum of seven living residents per site. A full site needs a vacancy before it can produce more young.

Continue keeps family links, pending births, growth, recovery and losses. When a site returns after a long absence, its residents age for the full elapsed time. New pairing attempts cover at most the last 32 game days to keep a long return trip smooth. **T** resumes a held calendar. See [river families](river-life.md#river-families) for the five observation species.

## Preview a birth

![The developer panel after a birth on day six of a staged preview](screens/generations-panel.jpg)

Open **I → Dev tools**, choose **Grauer’s gorilla** on page 25 and click **Family**. Press **J** or click **+1 day for placed families** until the new young counter changes. The timing varies. To start with adults only use **Adults**. These previews leave the wild calendar and saved families alone. Disabling developer mode clears the temporary group.

## Chimpanzee decisions

A witness within sight of a feeding neighbour can learn a food type, location and estimated time until the next crop. A younger animal pays extra attention to the food it just saw. An adult can return to a productive tree from beyond its current view. The tree might already be empty. A chimp avoids competing for the exact spot its neighbour is approaching.

A mother checks the position of a young follower before moving on. Individuals remember a dangerous spot longer than the immediate alarm reaction. A hungry adult can occasionally recruit a companion for a [short pursuit](hunting.md). Each needs its own clear view of the prey.

The spatial memory design was inspired by Janmaat, Ban and Boesch (2013), *Chimpanzees use long-term spatial memory to monitor large fruit trees and remember feeding experiences across seasons*, Animal Behaviour 86, 1183–1205. The game uses seven recent feeding locations per observer and simplified learning and renewal rules.

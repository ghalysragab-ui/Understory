# Growing up in the forest

**I → Enable developer mode → page 8 → Chimpanzee → Family** places a small troop. Turn on flight and close the inventory to watch them without alarming them. Look for a juvenile with large ears, a pale face and a short stride. Open the panel again and use **Grow young +25%** to advance the growth of placed youngsters. The button leaves the wild population and the calendar alone.

![Two adults and one younger individual each of five species](screens/growth.jpg)

These are [controlled portraits](appearance.md) of a chimpanzee, L’Hoest’s monkey, plumed guineafowl, bongo and leopard. Each row has its own fixed camera. The first two columns are adults with distinct traits. The third shows juvenile proportions and markings.

## What changes with age

Each resident has a stable identity, sex, individual markings, adult build and maturity. Young animals start mobile. On the forest floor their smaller bodies fit through narrower gaps, have shorter strides and clear smaller roots. Nesting birds are shown as mobile fledglings. The body and shadow grow together. At maturity, the adult model replaces the juvenile features, retaining the same individual variation. Young animals cannot initiate a hunt.

The [growth table](../game/fauna/life.gd) uses the existing 30-minute clock. A complete growth span takes half a game day for a shrew, four for a bongo or leopard, ten for a chimpanzee and twelve for a forest elephant. Youngsters you encounter are already partway through that span. For instance, a chimpanzee placed at 20% develops over eight game days, or four hours of continuous cycling. Pausing the calendar pauses natural growth. Selecting a lighting preset, a different hour or another month does not jump an animal's age.

These time spans are compressed for play. [PanTHERIA](https://doi.org/10.1890/08-1494.1) provides a basis for broad differences in development. Field 23-1 reports sexual maturity around 74 days for Jackson’s mouse, 887 for bongo and 3,898 for chimpanzee. The game's transition models a change in appearance and behaviour. Exact growth curves, initial sizes and the bird timings are estimates.

A new walk draws a new population. During that walk each visited site keeps its roster. The date can change which sites are occupied. Returning to an occupied site keeps the same individuals, including their growth during time away. An eaten animal stays gone. A surviving companion can take over the group. No mating, births, old age or cross-session saves are simulated.

## Chimpanzee decisions

A witness within sight of a feeding neighbour can learn a food type, location and estimated time until the next crop. A younger animal pays extra attention to the food it just saw. An adult can return to a productive tree from beyond its current view. The tree might already be empty. A chimp avoids competing for the exact spot its neighbour is approaching.

A mother checks the position of a young follower before moving on. Individuals remember a dangerous spot longer than the immediate alarm reaction. A hungry adult can occasionally recruit a companion for a [short pursuit](hunting.md). Each needs its own clear view of the prey.

The spatial memory design was inspired by Janmaat, Ban and Boesch (2013), *Chimpanzees use long-term spatial memory to monitor large fruit trees and remember feeding experiences across seasons*, Animal Behaviour 86, 1183–1205. The game uses seven recent feeding locations per observer and simplified learning and renewal rules.

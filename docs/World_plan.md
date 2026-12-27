# The first map: village, forest, arena

## How Elden Ring does it

FromSoftware's talk at CEDEC+KYUSHU 2022 (Atsushi Miyauchi, Teppei Morita). Report: https://www.4gamer.net/games/463/G046388/20221115054/ .
English summary, working from a machine translation: https://jcrcomicarts.wordpress.com/2022/12/06/elden-ring-developer-details-interesting-world-and-enemy-design-secretes/

- **A few pieces, changed by scale and rotation.** Some rock walls are made of only two pieces.
- **One theme colour per area.**
- **Small breaks:** debris changes the outline of the ground, plants differ from place to place.
- **Landmarks lead the player, not arrows,** in three sizes: large, medium, small.

Our own additions, from common practice, not from the talk:

1. **Sink it.** A third to a half of every rock is under the ground, so each copy shows a different part.
2. **Turn it on every axis,** not only around.
3. **Paint by the world, not by the rock.** Moss, dust and brush strokes come from which way a surface faces and where it stands. Turn the rock and the moss moves to the new top.
4. **Ink lines keep the same thickness at any size.**
5. Lights beside the path as the small landmarks.

The world gets its **own** paint and ink shaders. The shaders the ronin and Ganzo wear are not touched.

## The pieces

**4 master rocks.** No master is ever used at more than about 3 times its smallest size, so its cracks never grow into giveaways.

| Master | Shape | Longest side | Jobs |
|---|---|---|---|
| Slab | long, two flat faces | 2.5 to 7 m | cliffs, path banks, steps, paving |
| Block | chunky, blunt corners | 0.8 to 2.4 m | wall stones, footings, boulders |
| Split | tall, cracked through | 1.5 to 4.5 m | standing stones at bends, behind the arena |
| Cluster | several small stones | 0.4 to 1.2 m | debris, foot of every big rock, path edge |

**2 house masters:** a thatched farmhouse and a board-roofed house with stones on the roof. Six houses, three of each. On every copy these change: side room, veranda side, mirrored or not, facing, roof weathering, door cloth, and the props around it.
**12 tree shapes:** four cedars, one great cedar, two pines, two maples, two bare trees, a bamboo clump. Each also has a light version for far away. Changed by turn, height, lean and colour. Plus bushes, ferns, grass, fallen leaves.
**Free assets:** animals only, by Quaternius (CC0, animated), and only if they pass beside the ronin. Free trees, rocks and fences looked like toys. Free Japanese sets: Mini Japan states no licence, WizP's is fantasy style, others are paid.

## The areas

| | Village | Forest | Arena |
|---|---|---|---|
| Theme colour | straw and dry earth | moss green, going grey-blue | ash grey with rust red |
| Ground | packed earth, dry grass | dark soil, needles, moss | ash, broken paving |
| Plants | pine, one maple, reeds, vegetable rows | cedars, ferns, bamboo at the first bend | bare trunks, maples on the rim |
| Light | open and warm | dim, thin shafts, mist low down | open sky, cold, smoke |
| Debris | firewood, straw, jars | fallen trunks, stumps, roots | broken weapons, snapped beams, torn banners |

## The map (metres; x east, z south; heights above the arena floor)

Path, as built (`tools/world_builder/land.py`): start (0,128), (1,112), (0,100), shrine gate (0,92), (4,84), (17,75), first bend (25,63), (17,50), (-3,45), (-16,41), second bend (-20,35), along the outside of the rim (-11,31), (0,29), down the last stairs (3,23), arena (0,14).

- **Length:** about 175 m. He walks at 1.7 m/s (102 seconds) and runs at 5 m/s (36 seconds), slower on stairs (1.5 and 3.7). Duel speed unchanged. The first plan said 3.2 m/s; with real steps that looked like hurrying.
- **Heights:** village 1.0. Ground climbs by stone steps to 2.6 at the gate, 3.4 at the first bend, 2.4 at the second, then steps down to **0 in the arena, flat out to 18 m**. Rims round the arena rise to 5 or 6 m at 24 m out. So the arena is a hollow you walk down into.
- **Stairs:** two, 8 and 11 steps (`STAIRS` in `land.py`). Every tread is 0.78 m deep, one walking step, and each stone reaches 17 cm under the next one, so no gap can show. `stairs.json` holds the straight line that body and camera follow.
- **Sight, start to gate:** open. The street is 7 m wide, the well stands east of it at (6,113). The red shrine gate is 6 m tall, on a rise: about 100 of 720 pixels from the start. Behind it stands the great cedar, 24 m, a sacred rope round its trunk: about 280 pixels. That is the large landmark.
- **Sight, forest to arena:** blocked by a bank at both bends, 3 m of earth with rocks and trunks on it. The arena's floor shows for the first time at metre 156, from the top of the last stairs.
- **Small landmarks:** a lit stone lantern at the gate and at each turn. Medium: small roadside shrine at the first bend.

**Where the rocks work**
- Slab: the outer bank of both bends; the cliff behind the arena from west through north to east, 5 to 6 m; every step; the edges of the map behind the village.
- Block: house footings, the broken fort wall in the arena, boulders in the forest.
- Split: a pair at the last turn, like a doorway into the arena; two on the cliff.
- Cluster: where any big rock or wall meets the ground.

## The arena (built in step 5, its pieces in step 3)

The yard of a small mountain fort that Ganzo broke and now lives in.
- **Floor:** flat, 11 m, trampled ash and earth with sunken paving. Nothing above knee height between 11 and 18 m, because the fight camera reaches 17.5 m.
- **What closes it in:** cliff to the west, north and east; the smashed fort wall in front of it; the rocks at the last turn to the south.
- **Ganzo lives here:** his fire, sake jars, a rack of clubs, the beaten men's swords stuck in the ground, torn banners.
- The old columns, sand disc and ball hills are removed.

## Walking and the duel

- `game/journey/` holds the walk: its own gait, camera and texts. The duel's files are the same as in v3.
- The duel begins wherever he crosses the 11 m circle. Both keep their places, the camera glides over, and nobody moves until the player presses Enter or strikes. "Duel again" restarts in the arena.
- He stays in the village, within 9 m of the path, and in the yard. Where no rock or bank stops him there, an invisible limit does.

## What the numbers became

- 442 rock copies from the 4 masters, 6 houses from 2 kinds, 12 tree shapes, 1,110 pieces on the map
- 700 to 1,700 draw calls and 3 to 5 million triangles in one picture, since every piece has light versions for far away (`tools/world_builder/lighten.gd`, run between `bake.gd` and `build_map.gd`). `docs/Speed_plan.md`

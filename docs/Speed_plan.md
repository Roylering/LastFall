# Speed plan

Goal: 120 frames per second or more at 1920 x 1080 on Ömer's laptop (RTX 4060, i7-14700HX), never under 90 in a duel, no hitches, and playable on much weaker computers. The look may not change.

**No graphics card was available while this was made.** Everything below was counted or timed on two slow processor cores that also had to draw. Counts carry over to any computer, times only roughly. The real answer is Ömer's F4 table.

## What he measured in version 7 (editor, window 1342 x 614)

| Place | Frames per second | Slowest picture | Draw calls | Triangles |
| --- | --- | --- | --- | --- |
| Village, Road Clothes | 113 | 13.7 ms | 1104 | 5.1 M |
| Forest, Paper Names | 98 | 12.7 ms | 1491 | 7.4 M |
| Gate, Thorn | 87 | 11.9 ms | 1690 | 8.5 M |
| Duel, Paper Names | 59 | 21.3 ms | 1598 | 7.2 M |
| Duel, Thorn | 57 | 18.5 ms | 1914 | 9.6 M |
| Duel, Temple Bell | 44 | 23.3 ms | 2042 | 9.7 M |
| Duel, Red Maple | 42 | 27.7 ms | 2126 | 9.9 M |

On the road the time grew with the triangles (about 0.8 ms per million). The duel lost 5 to 11 ms more than that: the processor, working out two bodies and drawing the bars.

## Before and after

**Godot's own counter**, the same seven spots, 1342 x 614, quality High:

| Place | Draw calls before | after | Triangles before | after |
| --- | --- | --- | --- | --- |
| Village | 2455 | 1676 | 9.92 M | 4.88 M |
| Forest | 1951 | 1003 | 8.41 M | 4.75 M |
| Gate | 2013 | 1406 | 8.74 M | 5.13 M |
| Duel, Paper Names | 1752 | 705 | 6.64 M | 2.84 M |
| Duel, Thorn | 1872 | 923 | 9.12 M | 3.98 M |
| Duel, Temple Bell | 2146 | 1404 | 9.75 M | 4.49 M |
| Duel, Red Maple | 2005 | 1301 | 10.21 M | 4.64 M |

**What really reaches the driver.** Godot does not count the extra round in which it first drew everything for depth only:

| Place | Triangles before | after | Vertex shader before | after | Pixel shader before | after |
| --- | --- | --- | --- | --- | --- | --- |
| Village | 16.56 M | 4.88 M | 23.66 M | 6.94 M | 15.16 M | 5.58 M |
| Forest | 12.17 M | 4.75 M | 16.85 M | 6.59 M | 31.06 M | 5.50 M |
| Duel, Red Maple | 17.06 M | 4.63 M | 19.47 M | 5.83 M | 16.17 M | 7.05 M |

**Scripts**, one picture, on the slow test machine (a laptop core is roughly two to three times quicker):

| | Before | After |
| --- | --- | --- |
| Duel, Red Maple | 8.5 ms | 1.7 ms |
| Duel, Temple Bell | 8.6 ms | 1.7 ms |
| Walking on the road | 4.0 ms | 1.8 ms |

Expected on his laptop: 120 to 200 frames per second at 1920 x 1080, a guess with wide margins. A gaming laptop on battery or in a quiet mode can give half of that. Running from the editor costs some frames too.

**What it costs**

| | Before | After |
| --- | --- | --- |
| Folder `game` | 121 MB | 251 MB, since version 9 about 190 MB |
| The same, zipped | 80 MB | about 207 MB, since version 9 about 139 MB |
| Video memory | 122 MB | about 230 MB |
| Getting the world ready, test machine | 0.37 s | 0.65 s |
| First time an armor is put on without a warning | 16 to 25 ms | 55 to 83 ms |
| The same in the wardrobe, where the neighbours are loaded ahead | | 18 ms |

## What was done

1. **Bodies** (`ronin_body.gd`, `ganzo_body.gd`): the same sums in packed lists, with far solids skipped. Compared over 33,000 poses, all outfits: at most 0.09 mm apart.
2. **Cloth** (`ronin_model.gd`): one small picture tells all clothes where his arms are, instead of 80 materials told one by one.
3. **Bars and signs** (`hud.gd`, `brush.gd`, `guide.gd`): drawn again only when something on them changes. 460 to 485 draw calls became 48 to 53.
4. **One body, one mesh** (`tools/armor_builder/whole.gd`, `whole_body.gd`): 40 parts with their ink became one body and one outline, with three versions for distance and a light one for the shadow. In the wardrobe, and closer than 2 m, the single parts are drawn exactly as they were made.
5. **The world far away** (`tools/world_builder/lighten.gd`, `crowd.gd`): every piece has versions that leave out what is smaller than about half a pixel there. Leaves thin out in the shader, a few at a time, so nothing jumps.
6. **Shadows** come from plain shapes of their own.
7. **No depth round first** (`project.godot`): everything visible was drawn twice for it. It now costs 7 % more pixel work and saves far more.
8. **A fault in version 7:** trees beyond 44 m were drawn in two kinds on top of each other until he had been near them.
9. **People and Ganzo rest** while nobody can see them.
10. **Fewer hitches:** effects and shaders are used once under the title (`warmup.gd`), the wardrobe loads the neighbouring armors ahead, splinters share their meshes. *Whether this removes every hitch could not be measured without a graphics card.*
11. **Graphics settings** in the pause menu (Q quality, V vsync, L frame limit; or click): High is the approved look. Medium: lighter edges and shadows. Low: also 80 % resolution inside and simpler things sooner. Village and Red Maple duel in millions of triangles: High 4.9 and 4.6, Medium 4.1 and 3.8, Low 3.0 and 3.2.
12. **F4, the speed test:** eight places, about a minute, a table on the screen, in the clipboard and in `user://benchmark.txt`.

## What looks different, honestly

- **Trees beyond 44 m.** Version 7 showed large plain dabs there, or both kinds at once, and jumped between them while he walked. Now they are the same trees everywhere: a little finer, and that strip of the picture 2 to 5 % darker in the village and the yard.
- **Shadows of near trees.** Some never fell in version 7 (it measured to the crown's middle), so patches of light came and went. They now fall always: one rock in the forest is darker for it.
- The Heron's crest at 14 m is a touch whiter. No camera in the game stands that far behind him.

## Keep it fast

- Changed a character or armor model, after Godot has imported it: `python tools/bodies.py --godot <godot> red_maple` (without a name: all of them, about ten minutes). Forgotten? The game says so and draws the single parts: right, but slower.
- Changed a piece of the world: `bake.gd`, then `godot --headless --path game -s ../tools/world_builder/lighten.gd`, then `build_map.gd`.
- Count: `godot --path game res://tests/speed_census.tscn -- table` shows who draws what. `parts`: single parts instead of whole bodies. `outfits shots=<folder>`: every armor both ways, side by side
- Scripts: `res://tests/speed_cpu.tscn`. Same poses: `same_pose.tscn -- out=<file>` before and after, then `compare=<a>,<b>`. Nothing jumps: `speed_pops.tscn`. The F4 test without a player: `benchmark.tscn`

## Tried and thrown away

- Godot's automatic simpler versions: they switch the whole tree at once, and tear clothes at the seams.
- One simplification by distance error alone: thin straps, cords and sunken paving vanished or showed their backs. Three rules were added (`tools/lighter.gd`): a version keeps at least 85 % of its surface, a body part may not turn its surface to another side, and drawn crests are never coarser than 0.9 mm.
- Choosing a body's version by metres alone: a long lens brings him nearer, so the lens counts now.
- The whole body in the wardrobe: good, but there he is looked at closely and speed is no question.
- An outline as fine as the body: 4 times the triangles for something hidden behind him.

## What is left, largest first

1. Ömer's F4 table. It decides whether any of this is needed.
2. Far trees: 1.1 to 1.5 M triangles and about 500 draw calls. One mesh per square of the map would take most of the calls.
3. Rocks, then the near trees at the gate and in the forest.
4. Villagers: 243 draw calls. The same step as for his body.
5. The size on disk: the versions of the bodies are 91 MB, those of the world 53 MB with the originals.
6. An exported game instead of the editor: a little quicker, and it starts without importing.

## Measured by Ömer (December 27, version 8, RTX 4060 laptop, inside the editor, while recording)

Red Maple duel: 102 to 154 frames per second, 127 on average (version 7: 42). Village and forest: 97 to 147. Wardrobe: 83 to 93.

## Smaller files (version 9)

- All looks of an outfit are packed together in one file (`game/scripts/whole_set.gd`): 95 MB became 36 MB. Compared corner by corner: at most 0.013 mm apart, everything else the same.
- The character models are rounded to 0.008 mm (`tools/round_glb.py`): 40 MB zipped became 30.
- Godot's own compact mesh format was tried and thrown away: it turned some surface directions by up to 75 degrees, which shows in flat light.
- The pieces of the world stay as they are: the same steps would save only 8 percent there.
- The Heron's window and the Thorn's dark fields now keep their full detail in the whole bodies (`INLAID` in `whole.gd`); in version 8 the coat covered some petals.

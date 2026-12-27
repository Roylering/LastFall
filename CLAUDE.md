# Last Fall

A PC action RPG for Steam, built around one-on-one duels. Ömer Faruk directs and writes the design. Claude does the coding, design and art.
Full design: "Last Fall: game design document" in Claude Docs, https://claude.ai/artifact/4nqKu8RunH3BZ7xEDSwfh8. If it disagrees with this file, the document wins.

## The game

- **Story:** a soldier fell in battle, vanished and was forgotten. Now a ronin, he fights duels to win back his title.
- **Combat:** real time, with a full-stop pause to queue moves. Parry is a core mechanic. References: Final Fantasy VII Remake's tactical mode, pushed toward duels.
- **Look:** 3D that looks hand-drawn. Anime-like, flat light, brushed shadow edges, brush-pen ink lines, muted worn colours.
- **Engine:** Godot 4 (built on 4.4.1), GDScript, Compatibility renderer. The project is in `game/`.

## Approved: do not change without being asked

- His nose and his clothes. Ömer said he likes both.
- His hair and beard length, from the drawing he picked: long, half tied, short beard.
- Who he is: Japanese, 35 to 40, 175 cm, muscled but lean, wise rather than grim.

## Waiting for Ömer's verdict

- The latest face: stronger jaw and age lines, after he said it looked 25 and too soft. Before that, sharp cheekbones made him too serious. Stay between the two.
- The rebuilt animations.
- The facial expressions: 30 of them, one or more per move. He asked for a different face for each move, and faces he can use in the story. The calm face stays the default.
- The crest on his back, invented by Claude: a crescent and a bar in a ring, slashed through.
- All balance numbers.
- Ganzo, the first opponent: his look, his name, his two skills (Earthbreaker, Iron Storm), and the idea that he wears the ronin's crest unbroken on his front. All of it is Claude's proposal. Ömer asked for one opponent, taller and stronger than the ronin, in the same style, with expressions and 1 or 2 unique skills.
- The six armors and his bare body (December 25): Night Tide, Temple Bell, Heron / Thorn, Red Maple, Moon Bear, Paper Names. He asked for: 1 barely better than now, with dark blue ink; 2 heavy, slow, strong; 3 hooded, white assassin-like or black with sigils, between goth and ninja, still a ronin; 4 his samurai armor from his brightest days, with real stats; 5 and 6 Claude's choice; different fits; weight slows him, lightness quickens him; a body in underwear with war marks and the build of a legend. Names, stories, Paper's dead, the maple as the source of the game's name: Claude's proposals.
- Special rules per armor (docs/Armor_plan.md): written down, **switched off**. Combat is on hold; wait for his yes.
- The closer camera over the ronin's shoulder.
- The new movement (also December 25): walking at 1.7 m/s, running at 5, turning, stairs, the right arm. He had said: the pace is bad, his legs look separate from his body with A, S, D, he falls into a void between stairs, the right arm is stiff.
- The first world (December 25): village, forest, ruined fort yard; the four villagers, the shiba and the deer; the wait before the duel; the brush lettering of the title; the banner crest turned a quarter. All Claude's proposals. Ömer asked for a small Japanese village, a forest behind it, the arena inside the forest, a walk between them, and a few people who cannot be spoken to.

## Rules from Ömer

- Nothing may ever cut into anything: hands, clothes, sword, scabbard, hair, floor.
- Both hands stay on the sword unless one clearly lets go for a reason.
- He gives direct feedback. Fix exactly what he names, keep what he likes, and show him the result.
- Opponents have clearly different heights. Ganzo is 198 cm.
- Combat mechanics are on hold (December 24): he wants the art style and the world further along first.
- Build the world the way Elden Ring does: few rocks, reused by turning, scaling and sinking them.
- Things from the internet must be free.
- Movement must feel smooth. His left hand on the scabbard is fine; the right arm moves like a real one.
- Armor changes the way you play. Road Clothes are the zero line: look and numbers stay.
- The checker agent reviews every step, and the next step waits for its yes.

## Before you send him a build

1. `godot --headless --path game res://tests/tests.tscn`: duel rules and simulated duels
2. `godot --headless --path game res://tests/animation_check.tscn`: must say 0 problems. Run it again with `-- --who=ganzo`
3. Look at film strips of whatever changed: add `-- --pictures=<folder> --only=<move>` and drop `--headless`
4. `godot --headless --path game res://tests/journey_test.tscn`: the whole road. `res://tests/journey_pictures.tscn -- <folder> <strip>` films it
5. `godot --headless --path game res://tests/flow_test.tscn`: how he moves (even and uneven frames). Every number that is printed is judged. Film it with `flow_pictures.tscn`: the first world passed all tests of its day and still walked badly
6. After a change to the villagers: `res://tests/world_pictures.tscn -- <folder> inside`, then `python3 tools/world_builder/inside.py <folder>`
7. Run 1, 2, 4 and 5 in the newest Godot too; Ömer uses 4.8
8. After a change to clothes or armor: 2 and 5 with `wear=<armor>`, the cutting test on real surfaces (README, Check the armor), and pictures in the village: `flow_pictures.tscn -- <folder> looks looks=heron:0,red_maple`. Clothes look different there than in the practice arena
9. For anything visual, use the `duel-reviewer` agent in `.claude/agents/`. Trust eyes over numbers.
10. After a change to a mesh: `godot --headless --path game -s ../tools/armor_builder/whole.gd -- <outfit or ganzo>` for characters and armor (import first), `-s ../tools/world_builder/lighten.gd` for the world (after `bake.gd`, before `build_map.gd`). They make the versions that are really drawn. Then `speed_census.tscn` for the counts: `docs/Speed_plan.md`

## Where things are

- `game/last_fall.tscn`: the whole game. It holds `world/world.tscn` and `main.tscn` (the duel, untouched since v3)
- `game/journey/`: `journey.gd` (walking, stages, hand-over), `wayfarer.gd` (his gait on the road; in the duel he moves as `ronin_model.gd` says), `follow_camera.gd`, `guide.gd`. On the road he is always moved first and posed afterwards, in the same frame. `docs/Movement_plan.md` explains the gait
- `game/world/world.gd`: `height()` for the feet, `slope()` for body and camera (a straight line over stairs), walls, light per area. `crowd.gd`: draws many copies together. `villager.gd`, `animal.gd`
- `tools/world_builder/`: `rocks.py` (the 4 master rocks), `village.py`, `props.py`, `forest.py`, `villagers.py`, `animals.py`, `maps.py`, `layout.py` (where everything stands), then in Godot `bake.gd`, `lighten.gd` (headless, light versions) and `build_map.gd`; the first and last not headless. `docs/World_plan.md` explains the method
- `game/scripts/whole_body.gd`: draws a fighter in one piece; `graphics.gd`: Low, Medium, High. `game/characters/whole/` and `*_t*`, `*_shade` in `world/kit/` are made by tools, never by hand
- `game/scripts/settings.gd`: every number in the duel
- `game/scripts/armory.gd`: every number of his armor, hitboxes included. `ronin_outfit.gd` puts it on him
- `tools/armor_builder/`: one script per armor. `tailor.py` holds the shared cutting, dyeing and lacing; `body.py` and `bare.py` his body and its marks. `python3 heron.py` writes `game/characters/armor/heron.glb`, then import. Part names matter: `soft…` cloth gives way to arms and scabbard, `sleeve…` gives way to his arms, everything else is stiff, `name@helmet` can be taken off
- `game/scripts/ronin_moves.gd`: every pose and its timing
- `game/scripts/ronin_faces.gd`: every expression, and which move wears which. Story: `player.model.express("grief")`
- `game/scripts/ronin_body.gd`: arm and leg solving, hitboxes
- `game/scripts/fighter.gd`, `player.gd`, `rival.gd`, `duel.gd`: rules, input, rival behaviour, match flow
- `game/scripts/ganzo_*.gd`: Ganzo's body, moves, faces. A new opponent is made the same way: a builder in `tools/`, then these four small scripts
- `game/scripts/fighter_model.gd`: what every character model shares
- `tools/ronin_builder/build.py`: the ronin's shape and colours. `faces.py` beside it: the shapes his face can make. Change either, then run `tools/rebuild.py ronin`
- `tools/ganzo_builder/build.py`: Ganzo. Sculpted at the ronin's 175 cm on the same skeleton, scaled up in the game. `tools/rebuild.py ganzo`
- `tools/viewer/`: source of the "Ronin 3D model" page, https://claude.ai/artifact/XLATAM1FmWCtdcnykbNx3g
- `tools/viewer_ganzo/`: source of the "Ganzo 3D model" page, https://claude.ai/artifact/A91xsubtFGUc1qy8kfygSi

## Next

1. Ömer tries the armors (C) and says what to change; then the road: movement, pace, mood, speed on his laptop. Then the special rules, if he wants them
2. Sound for the village, the forest and the yard
3. People who can be spoken to, and the story between them and the forgotten soldier
4. When he returns to combat: timing, difficulty, and a reason to pause (in simulated duels a good player wins almost as often without it)
5. A second opponent of another height

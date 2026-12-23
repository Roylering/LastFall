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
- The closer camera over the ronin's shoulder.

## Rules from Ömer

- Nothing may ever cut into anything: hands, clothes, sword, scabbard, hair, floor.
- Both hands stay on the sword unless one clearly lets go for a reason.
- He gives direct feedback. Fix exactly what he names, keep what he likes, and show him the result.
- Opponents have clearly different heights. Ganzo is 198 cm.

## Before you send him a build

1. `godot --headless --path game res://tests/tests.tscn`: duel rules and simulated duels
2. `godot --headless --path game res://tests/animation_check.tscn`: must say 0 problems. Run it again with `-- --who=ganzo`
3. Look at film strips of whatever changed: add `-- --pictures=<folder> --only=<move>` and drop `--headless`
4. For anything visual, use the `duel-reviewer` agent in `.claude/agents/`. Trust eyes over numbers.

## Where things are

- `game/scripts/settings.gd`: every number in the duel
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

1. Ömer fights Ganzo and says what feels wrong: timing, difficulty, look, camera
2. Make pausing matter: in simulated duels a good player wins just as often without it
3. The first real arena and its sound
4. A second opponent of another height, and the story between the two duels

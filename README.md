# Last Fall

A fallen soldier, forgotten after vanishing in battle, fights duels to win back his title. Right now it is one duel, start to finish: the forgotten soldier against Ganzo, a giant with an iron club. The arena and sounds are placeholders.

## Play it

1. Download Godot 4.4 or newer (Standard version, free) from https://godotengine.org/download and unzip it.
2. Unzip this project into a normal folder.
3. Open Godot, press **Import**, and choose `project.godot` inside the `game` folder.
4. Press **F5**.

If a newer Godot asks to convert the project, accept.

## Controls

| Action | Keyboard and mouse | Gamepad |
| --- | --- | --- |
| Move | W A S D | Left stick |
| Light attack (3-hit combo) | Left click or J | X / Square |
| Guard (hold), parry (tap just before a hit) | Right click or K | LB / L1 |
| Dodge | Space | B / Circle |
| Freeze time, then release the queue | Tab | RB / R1 |
| Queue Heavy Cut, Dash Strike, Potion | 1, 2, 3 or click | X, Y, A |
| Undo the last queued move | Q or Backspace | B |
| Start | Enter | Start |
| Duel again | R | Back or Start |

## How the duel works

- **Gold flash:** the attack can be guarded or parried. **Red flash:** it can only be dodged.
- **Parry:** press Guard within 0.20 s before the hit. You take no damage, gain 60 gauge, and throw the rival open. Your next hit within 1.3 s is a riposte (x1.75 damage).
- Pressing Guard again within 0.45 s only guards, so mashing does not parry.
- **Gauge:** three segments. Each queued move costs one.
- **Interrupted queue:** the remaining moves are lost, but their gauge is kept.
- **Stagger:** a full meter means 3 seconds stunned and x1.5 damage taken. This applies to you too.
- Ganzo can also parry light attacks, and he learns to guard if you mash.

## Fighting Ganzo

| His move | Flash | What to do |
| --- | --- | --- |
| Club Swing, Return Swing, Ram, Overhead Smash | Gold | Parry or guard. Each is slow and easy to read |
| Stomp Kick | Red | Dodge. He uses it when you stand too close |
| **Earthbreaker** (skill) | Red | Dodge as he lands, or back off and dodge *through* the ring when it reaches you |
| **Iron Storm** (skill) | Gold, three times | Parry each blow. The first two only deflect him, the third throws him open |

His skills cost him one gauge segment, like yours do.

## Tune it

Every number is in `game/scripts/settings.gd`. Good ones to try first:

| Setting | Effect |
| --- | --- |
| `PARRY_WINDOW` | Higher makes parrying easier (0.20 now) |
| `RIVAL_HP` | Longer or shorter duels |
| `RIVAL_WAIT` | How long the rival waits between attacks |
| `PAUSE_TIME_SCALE` | 0 is a full stop; 0.05 is slow motion |

## Files

- `CLAUDE.md`: what Claude must know before working on the game
- `docs/`: the first build plan
- `tools/rebuild.py`: rebuilds a character from code (`tools/ronin_builder/build.py` and `tools/ganzo_builder/build.py` hold their bodies, faces and clothes; the shared tools are in `ronin_builder`)
- `tools/viewer/`, `tools/viewer_ganzo/`: the pages that show them in a browser

- `game/scripts/settings.gd`: all numbers and moves
- `game/scripts/controls.gd`: key bindings
- `game/scripts/fighter.gd`: rules shared by both fighters
- `game/scripts/player.gd`, `game/scripts/rival.gd`: input, and the rival's decisions
- `game/scripts/duel.gd`: match flow, freeze and queue
- `game/characters/ronin.glb`: the ronin's 3D model with its skeleton
- `game/scripts/ronin_moves.gd`: **how he moves**: every pose and its timing, in plain numbers
- `game/scripts/ronin_faces.gd`: **his facial expressions**: what each one is made of, and which move uses which
- `game/scripts/ronin_body.gd`: works out his arms and legs, and holds the hitboxes nothing may enter
- `game/scripts/ronin_model.gd`: decides which move he is doing
- `game/shaders/make_room.gdshaderinc`: keeps his clothing from cutting into his arms
- `game/scripts/ganzo_moves.gd`, `ganzo_faces.gd`, `ganzo_body.gd`, `ganzo_model.gd`: the same four things for Ganzo
- `game/scripts/fighter_model.gd`: what every character model shares
- `game/scripts/hud.gd`, `arena.gd`, `duel_camera.gd`, `effects.gd`, `sounds.gd`: presentation
- `game/tests/tests.tscn`: rule checks and simulated duels

## His facial expressions

He has 30 expressions. Each move wears its own, he blinks by himself, and he breathes through his mouth when he is badly hurt.

- **See them:** open the "Ronin 3D model" page and pick one under Face. It combines with any move.
- **Change one, or give a move another face:** edit the numbers and names in `game/scripts/ronin_faces.gd`.
- **Use one in the story:** `player.model.express("grief")` keeps it on until `player.model.express("")`. `player.model.express("surprised", 1.5)` shows it for 1.5 seconds.

## Check the animations

`game/tests/animation_check.tscn` plays every move at 120 frames per second, also cut off halfway, and lists anything touching his body, clothes or the floor.

- Numbers: `godot --headless --path game res://tests/animation_check.tscn` (add `-- --quick` to skip the interrupted moves)
- Film strips: `godot --path game res://tests/animation_check.tscn -- --pictures=C:/some/folder --only=heavy_cut`
- Close-ups of his face: add `--faces` to the film strip command
- Ganzo instead of the ronin: add `--who=ganzo`

## The reviewer agent

`.claude/agents/duel-reviewer.md` is an agent that judges the game the way its director would. In Claude Code, open this folder and say: *Use the duel-reviewer agent on the latest build.*
To change its taste, edit the lists in that file in plain words.

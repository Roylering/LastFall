# Last Fall

A fallen soldier, forgotten after vanishing in battle, fights duels to win back his title. This build has its first small world: you start in a village, walk through the forest behind it, and meet Ganzo, a giant with an iron club, in the ruined fort yard among the trees. He can wear six armors, each with its own fit, weight, footwear and way of fighting, and take three of twelve skills into the duel.

## Play it

1. Download Godot 4.4 or newer (Standard version, free) from https://godotengine.org/download and unzip it.
2. Unzip this project into a normal folder.
3. Open Godot, press **Import**, and choose `project.godot` inside the `game` folder.
4. Press **F5**.

If a newer Godot asks to convert the project, accept. The first opening takes a minute or two while Godot prepares the files.

Only the duel, in the old practice arena with the columns: open `main.tscn` and press **F6**. The new yard is in the normal game.

## Controls

| Action | Keyboard and mouse | Gamepad |
| --- | --- | --- |
| Walk | W A S D | Left stick |
| Run (on the road), as long as his breath lasts | Hold Shift | Press the left stick |
| Look around (on the road) | Mouse | Right stick |
| Change armor (on the road and before the duel) | C; A and D choose, X changes the style, mouse turns him, Enter closes | |
| Choose three skills (on the road and before the duel) | T; mouse or A D W S and Space, Enter closes | D-pad down |
| Pause, list of keys | Esc or H | |
| Frame counter on or off | F3 | |
| Speed test, about a minute | F4 | |
| Graphics: quality, vsync, frame limit | Esc, then Q, V, L or the mouse | |
| Light blows, in a row | Left click or J | X / Square |
| Guard (hold), parry (tap just before a hit) | Right click or K | LB / L1 |
| Dodge | Space | B / Circle |
| His three skills | 1, 2, 3 | Hold RB / R1 and press X, Y, A |
| Drink from the gourd | 4 | Hold RB / R1 and press B |
| Calm look: time crawls, skills explain themselves | Tab | Tap RB / R1 |
| Start | Enter | Start |
| Duel again | R | Back or Start |

The gamepad on the road has not been tested with a real one.

## Armor

Press **C** in the village. For now he may wear everything, so you can try it all. Later the story and finds along the way unlock it: set `TRY_ALL` in `game/scripts/armory.gd` to `false`, and call `Armory.unlock("red_maple")` where he finds it.

| | Weight | Speed | Stops cut / thrust / crush | Gets through his guard |
| --- | --- | --- | --- | --- |
| Bare | 0.5 kg | 108 % | -25 / -25 / -25 % | 35 % |
| Road Clothes, as before | 4 kg | 100 % | 0 | 25 % |
| 1 Night Tide | 5.5 kg | 98 % | 5 / 3 / 4 % | 24 % |
| 2 Temple Bell (hat on or off) | 31 kg | 72 % | 45 / 42 / 30 % | 12 % |
| 3 Heron, or Thorn | 8.5 kg | 95 % | 16 / 12 / 10 % | 22 % |
| 4 Red Maple (helmet on or off) | 19.5 kg | 84 % | 40 / 24 / 25 % | 16 % |
| 5 Moon Bear | 13 kg | 91 % | 14 / 16 / 20 % | 22 % |
| 6 Paper Names | 1.5 kg | 108 % | -15 / -15 / -15 % | 32 % |

- Weight changes walking, running, stairs, turning, the length of a dodge and how fast he recovers. It never changes how long his blows take to start.
- Every number is in `game/scripts/armory.gd`. Why they are what they are: `docs/Armor_plan.md`.

## The road

- He can run about 70 metres in his road clothes, then he jogs until his breath is back. A stroke of ink beside him shows it. Every armor breathes differently: see the wardrobe.
- About 175 metres: 102 seconds walking (1.7 m/s), 36 running (5 m/s).
- On stairs he takes one step at a time walking and two when running.
- The duel begins where you step onto the duelling ground, 11 metres from its middle. Both men wait until you press Enter or strike.
- After the duel, R fights again in the yard. Esc, then "Back to the village" starts the walk again.
- The people do not talk yet. They look up when you pass, and go back to work.

### Please judge

1. **The six armors:** look, fit, and whether slower and quicker feel right. Press C
2. **His bare body** and the marks of war on it
3. **The movement:** walking, running, quick turns, stairs, the right arm. We judged it from still pictures and numbers; only you can feel it in the hand
4. **The pace:** `WALK`, `RUN` and `TURN` at the top of `game/journey/journey.gd`
5. **The village, the forest and the yard,** the villagers, Ganzo's entrance, the title lettering

### Speed on your computer

Press **F4** and wait about a minute. The game walks through eight places by itself, shows a table, and puts it in the clipboard: paste it to Claude. Plug the laptop in first. Too slow? Esc, then Q: Medium or Low. High is the look you approved. What was done and measured: `docs/Speed_plan.md`.

## How the duel works

- **Gold flash:** the attack can be guarded or parried. **Red flash:** it can only be dodged.
- **Parry:** press Guard within 0.20 s before the hit. You take no damage, gain 60 gauge, and throw the rival open. Your next hit within 1.3 s is a riposte (x1.75 damage).
- Pressing Guard again within 0.45 s only guards, so mashing does not parry.
- **Gauge:** three segments. Hits, parries and clean dodges fill it; skills cost one, two or three.
- **Skills** start at once, in real time. Before the duel you pick three of twelve (T). They are Open, Break or Close. A skill that follows a lower beat in time is *linked*: quicker, with an extra. Its slot glows gold. Open, Break, Close in a row: the Close costs one less. The end of a light string, a parry and a clean dodge count as an Open.
- **Calm look (Tab):** time runs on at 6 %, for six seconds at most.
- **Every armor has its own way of fighting.** Its name and hint are in the wardrobe and on the screen when the duel begins. All of it, with the reasons: `docs/Combat_design.md`.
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
| `PAUSE_TIME_SCALE` | How fast the duel runs on during the calm look (0.06) |

## Files

- `CLAUDE.md`: what Claude must know before working on the game
- `docs/`: the first build plan, `Armor_plan.md`: the armors, where they come from and their numbers, `World_plan.md`: how the world is made and why, and `Movement_plan.md`: how he walks, runs, turns and climbs, and what we learned from other games
- `game/last_fall.tscn`: the game from start to finish; `game/main.tscn`: only the duel
- `game/journey/`: walking, the camera on the road, the hand-over to the duel, the texts on the screen
- `game/world/world.tscn`: **the map**. Open it in Godot to move houses, trees, rocks and people by hand; walls and drawing follow by themselves
- `game/world/villager.gd`, `animal.gd`: what the people and animals do
- `game/world/look/`: how the world is painted
- `tools/world_builder/`: builds every piece and the map from code. It overwrites changes made by hand in `world.tscn`
- **After changing a mesh:** a character or armor: `godot --headless --path game -s ../tools/armor_builder/whole.gd -- red_maple`; a piece of the world: `godot --headless --path game -s ../tools/world_builder/lighten.gd`. They make the light versions that keep the game fast
- `tools/rebuild.py`: rebuilds a character from code (`tools/ronin_builder/build.py` and `tools/ganzo_builder/build.py` hold their bodies, faces and clothes; the shared tools are in `ronin_builder`)
- `tools/viewer/`, `tools/viewer_ganzo/`: the pages that show them in a browser. Use the online page for the armors: their models are left out of the zip here, and `tools/viewer/armor.py` puts them back

- `game/scripts/settings.gd`: all numbers and moves
- `game/scripts/armory.gd`: **every number of his armor**, what is unlocked, its story
- `game/journey/wardrobe.gd`: the page where he changes
- `game/journey/breath.gd`: how long he can run (numbers: `armory.gd`, `breath_of`)
- `game/scripts/skills.gd`: **his twelve skills**; `game/scripts/loadout.gd`: the tree where he picks three
- `game/scripts/brush.gd`: brush strokes, paper and seals for everything on the screen; `skill_sign.gd`: how one skill is drawn
- `game/characters/armor/`: one 3D model per armor; `tools/armor_builder/` builds them from code, one file each
- `game/scripts/controls.gd`: key bindings; `graphics.gd`: Low, Medium, High
- `game/journey/benchmark.gd`: the speed test (F4); `warmup.gd`: shows every effect once under the title, so nothing stutters later
- `game/scripts/fighter.gd`: rules shared by both fighters
- `game/scripts/player.gd`: input, skills, the chain, what his armor's style changes. `game/scripts/rival.gd`: the rival's decisions and memory
- `game/scripts/duel.gd`: match flow, the calm look, everything that flies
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
- `game/tests/skill_test.tscn`: every rule of skills, chain, flying things, calm look and armor styles; `breath_test.tscn`: his breath; `keys_test.tscn`: real key presses; `ui_pictures.tscn -- <folder>`: pictures of all screens (needs a screen)

## His facial expressions

He has 30 expressions. Each move wears its own, he blinks by himself, and he breathes through his mouth when he is badly hurt.

- **See them:** open the "Ronin 3D model" page and pick one under Face. It combines with any move.
- **Change one, or give a move another face:** edit the numbers and names in `game/scripts/ronin_faces.gd`.
- **Use one in the story:** `player.model.express("grief")` keeps it on until `player.model.express("")`. `player.model.express("surprised", 1.5)` shows it for 1.5 seconds.

## Check the road

`godot --headless --path game res://tests/journey_test.tscn` walks the whole road by itself: feet, clothes, camera, walls, hand-over. Add `-- feet` or another name for only one part; `walls` and `pushes` take a few minutes.

`godot --headless --path game res://tests/flow_test.tscn` measures how he moves: pace, quick turns, stairs, the right arm, running into houses. `res://tests/flow_pictures.tscn -- <folder> walk run turn_s up1` films it.

## Check the animations

`game/tests/animation_check.tscn` plays every move at 120 frames per second, also cut off halfway, and lists anything touching his body, clothes or the floor.

- Numbers: `godot --headless --path game res://tests/animation_check.tscn` (add `-- --quick` to skip the interrupted moves)
- Film strips: `godot --path game res://tests/animation_check.tscn -- --pictures=C:/some/folder --only=falling_bell`
- Close-ups of his face: add `--faces` to the film strip command
- Ganzo instead of the ronin: add `--who=ganzo`

## Check the armor

- Any test above in an armor: add `wear=red_maple`, or `wear=heron:1` for the second style
- `res://tests/armor_test.tscn`: protection, weight and simulated duels in every armor
- Pictures: `res://tests/armor_pictures.tscn -- <folder> wear=moon_bear`, through the fight camera: `res://tests/duel_pictures.tscn -- <folder> wear=moon_bear`
- Does anything cut on the real surfaces? `animation_check.tscn -- wear=heron record=moves.bin every=12`, then `python3 tools/armor_builder/cut_test.py moves.bin heron`

## The reviewer agent

`.claude/agents/duel-reviewer.md` is an agent that judges the game the way its director would. In Claude Code, open this folder and say: *Use the duel-reviewer agent on the latest build.*
To change its taste, edit the lists in that file in plain words.

## Made by others

- The dog and the deer: Quaternius, CC0 (free for any use). We rounded and repainted them. `game/world/animals/LICENCE.txt`
- The title font, the signs in the wardrobe and the names on the paper coat: Yuji Boku by the Yuji Project Authors, SIL Open Font License. `game/journey/font/LICENSE.txt`

Everything else was made for this game.

## Sound credits

Every recording in the game is CC0 (public domain): no credit is owed. Thirteen packs are marked "mirror only" in the credits (11, 15, 17, 18, 20, 21, 29, 30, 41, 46, 47, 50, 51): a mirror calls them CC0, but their own page could not be read by machine. **Open those thirteen pages once before the game is sold.** We thank the people who gave them all the same, first of all Brandon Song (the voice of Ganzo), Lasse Bührmann (the ronin's groans), Ben Jaszczak and Brian Nelson of Still North Media (the katana), Versilian Studios (drums, bells, woods), qubodup, OwlishMedia, Kenney, Brandon Morris, artisticdude, Vehicle, rubberduck, AntumDeluge, Thimras, syncopika, isaiah658. The full list with links: `game/audio/CREDITS.md` and `docs/Sound_plan.md`.

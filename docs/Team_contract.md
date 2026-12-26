# Team contract, version 7 of the build

The director is Claude in the main conversation ("main"). Ömer's own words are quoted; they outrank everything else here.
Read `CLAUDE.md` first (rules, approved things, tools), then your part.

## Ömer's order (December 26, 2026), word for word

> He is not putting his left hand on his katana when he's moving or running. The hand shouldn't float above the blade, it should be on it since his posture is allready alligned to that stance.
> While running, i want him to slightly bend forward so that it looks like he's rushing when using sprint.
> Add a stamina mechanic for when he's on foot outside of the battle. Different armors also affect his stamina bar differently. But a crucial step here is to find a balance on speed and stamina usage, an armor that slows the character a lot and also uses a lot of stamina is just unplayable. Write your own dynamic in order to achieve that sweet spot.
> rework the two ninja-ish armors. they look too assasin's creed like, whereas I want it to be a stealth gothic ninja, use more motifs on the armor (espacially around the chest and the back of the design)
> Give his different armors different boots or footwear accordingly to the armor, right now he wears the same shitty one for all of them other than the bear one. Keep the bear's footwear and night stripe the same, but add all other a pair of approppiate footwear.
> add each armor a fighting style accordingly, when fighting the effects of armors seems like nothing has changed. I want them to affect how player takes a fight
> Red marple is the intended armor yes, make his style mainly around it.
> Add 3 different skill sets that a player can use. (total 12 skills that you will learn using all your tools and search what skills FF7 rebirth for example mostly uses.) Allow player to create a spell tree of 3 spells to use before the battle. Also in battle, this skill use mechanic shouldn't stop the time completely. Understand how FF7 rebirth balances skill use and how they add combos in fighting and create your battling language over the skills that you've learned at that point. Some skills should cost way more and have stuff like the character throwing lights or waves like in FF7 rebirth. Do not copy FF7 rebirth, but use their knowledge and infos in order to achieve a playable format.
> Start creating quality sfx for environment, character movements, damage, npc's.

## Decided by the director

1. **Skills:** 3 ways of 4 skills = 12. Before a duel the player fills 3 slots from the 12 on a tree screen. In the duel the slots are on **1, 2, 3** (pad: hold right shoulder + X, Y, A) and can be cast **at once, in real time**. **Tab** (pad: tap right shoulder) opens the calm look: time runs on at a crawl (never 0), it shows costs and names, a number key casts. The drink of the gourd is an item, not a skill: key **4**, and does not take a slot.
2. **Cost** is paid in the gauge that hits, parries and clean dodges fill (3 segments). Cheap skills 1, strong 2, the grandest 3. At least four of the twelve send something flying or running along the ground: waves, light, leaves.
3. **Our language, not theirs:** no Final Fantasy names, icons, colours or move copies. Ink, leaves, wind, bell, moonlight, snow, paper. It must fit a wise, worn ronin. One way grows out of **Red Maple**, his own armor and the reason for the game's name; it is the main one.
4. **Combos:** light blows flow into skills and skills into one another. The order must matter, and it must be readable.
5. **Armor fighting styles:** each armor changes what the player *does*, not only the numbers. A player must notice it within the first ten seconds of a duel. Road Clothes stay the zero line. Looks alone (Heron or Thorn) do not change numbers, but one shared style is fine.
6. **Stamina** exists only on the road (sprinting). Nothing in the duel uses it. Sweet spot: no armor may be bad at both; being slow must buy something. Running dry is never a punishment that feels like a bug: he falls back to a jog, not to a crawl.
7. **Footwear:** Night Tide and Moon Bear keep theirs. Road Clothes keep theirs (approved look). Bare stays barefoot. New: Temple Bell, Heron, Thorn, Red Maple, Paper Names. Ankle height, sole height and foot length stay as they are, because his gait stands on them.
8. Everything is free to use on Steam: own work, CC0, or CC-BY with a line in README credits. Never NC, never "for personal use".

## Who owns which files (nobody edits another's files; ask the owner with SendMessage)

| Head | Name | Files |
|---|---|---|
| Combat Design | `combat` | `docs/Combat_design.md`, `game/scripts/skills.gd` (new: data only), `game/scripts/settings.gd`, `game/scripts/ronin_moves.gd`, `game/scripts/ronin_faces.gd`, `game/tests/tests.gd` (rules and simulated duels); in `armory.gd` the fields `style`, `stamina` and the old combat numbers |
| Coder | `coder` | `wayfarer.gd`, `journey.gd`, `follow_camera.gd`, `guide.gd`, `wardrobe.gd`, new tree screen `game/scripts/loadout.gd`, `fighter*.gd`, `player.gd`, `rival.gd`, `duel.gd`, `duel_camera.gd`, `hud.gd`, `controls.gd`, `ronin_body.gd`, `ronin_model.gd`, all other tests |
| Art Design / Visual Supervisor | `art` | `tools/armor_builder/`, `tools/ronin_builder/`, `game/characters/`, `game/shaders/`, `effects.gd`, `ronin_outfit.gd`, picture tests, skill icons in `game/art/`; in `armory.gd` the fields `files, keeps, hides, hair, fit, style_*`, looks and stories |
| SFX | `sfx` | `game/audio/`, `sounds.gd`, `game/journey/soundscape.gd`, `tools/sound_builder/`, `docs/Sound_plan.md` |

## Connections that are already in the code

- `sounds.play(id, at = null, loud = 1.0)`, `sounds.event(kind, who, info)` gets every event of the duel (see `duel.gd`, `on_event`; new kinds: `skill`, `skill_hit`, `chain`, `style`).
- `effects.cast(id, who, stage, info)`, `effects.flying(kind, at, dir, info) -> Node3D` or null, `effects.fly(node, at, life)`, `effects.fly_ends(node, hit)`.
- `wayfarer.gd` has the signal `stepped(foot, at, run, on_stairs)`. `soundscape.gd` is made by `journey.gd` and may read anything in `game`.
- `skills.gd`: `const WAYS` (3), `const ALL` (12; id -> name, kanji, way, cost, hint, story, `moves`: one or more move dictionaries in the same format as `settings.gd` MOVES, plus `flying` where something flies), `static var chosen: Array` (3 ids), saved like `armory.gd` does. The combat head publishes the exact shape first, so that the others can start.

## How you work

- You have your own copy (a git clone). Work only there. Never touch `/home/claude/LastFall`. Commit often, in small steps, with clear messages, and `git push origin HEAD:<your name>`. To take over what others finished: `git fetch && git merge origin/main`.
- Godot 4.4.1: `/home/claude/engine/Godot_v4.4.1-stable_linux.x86_64`; 4.8 (what Ömer uses): `/tmp/g48/Godot_v4.8-stable_linux.x86_64`. Import once after cloning: `/tmp/imp.sh <copy>/game`. Pictures: `/tmp/gd.sh <copy>/game <scene> [args]` (software rendering, slow; env T = seconds, L = lines). `/tmp/looks.sh` and `/tmp/ft.sh` point at the main folder: copy them and change the path. Write temporary files under `/tmp/<your name>/` only, because the helpers of others use the same names.
- **The machine has two processor cores for five of us.** One heavy job at a time each, always with a time limit, headless whenever no picture is needed, few and small pictures.
- Look at pictures with your own eyes (Read the jpg). A test that passes is not a look that works.
- Nothing may cut into anything. Smooth above all. Fix what he named, keep what he liked.
- Do not start agents of your own. Do not ask Ömer anything; ask `main` with SendMessage only if truly blocked, otherwise decide, and write the decision down.
- No accounts, no payments, no publishing, nothing on Ömer's computer.
- Finish each big step with: commit, push, then stop and report to main (your last message): what is done, how you checked it, what you are not happy with, what others need from you. Plain and short. The checker looks at it next.

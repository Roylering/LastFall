# Sound

No beeps any more. Every sound starts from real recordings, all free for a paid game, cut, cleaned and layered. What nobody has recorded for us (the singing blade, the temple bell, bronze plates, the hollow wind) is built from physics.

## How it hangs together

- `game/scripts/sounds.gd`: the engine. `play(id, where, loud)`, `event(kind, who, info)` for everything the duel reports, `step()` for a foot, `rustle()` for clothes, `calm(on)`.
- `game/journey/soundscape.gd`: the road. Weather, beasts, villagers, his steps, the change of stages.
- `game/audio/bank.gd`: which sounds exist, how loud, how far they carry. Written by the workshop; do not edit it by hand.
- `tools/sound_builder/`: the workshop. `build.py` holds one recipe per sound, `dsp.py` the tools, `synth.py` what is built, `check.py` the measuring, `fetch.py` brings the recordings back, `pages.py` writes the tables below and the listening page.

## Rules it follows

1. **Never the same twice.** Four to eight variations of whatever is heard often, never the same one twice in a row, a little higher or lower, louder or softer each time.
2. **The parry is the best sound in the game.** It is the loudest thing he can cause, nature steps back 10 dB for it, and parries in a row climb one scale (E flat, G flat, A flat, B flat).
3. **A blow speaks by the fighter's own clock.** The swing is tied to his time, not to the wall clock. So it is right in the hit-stop and in slow time without any extra work.
4. **You hear what he wears.** Three layers to each step: ground, sole, clothes. A blow on him answers with bronze, lacquer, straw or paper.
5. **People keep to their work, and you hear the stroke you see.** Broom, hoe and pipe follow the villagers' own movement.
6. **One wind for the whole map.** When it rises, leaves, cloth and bamboo answer. In the duel the world keeps still: no birds, no crows, only wind, fire, banners.
7. **The calm look:** everything goes deep and soft within a third of a second, one low held sound lies under it.
8. **Three ways, three materials.** The Falling Leaf is dry leaves and wind, the Still Moon glass, water and air, the Temple Bell bronze, rope and ground. What gathers before a blow is full exactly when the blow falls.
9. **The chain can be heard.** Open, Break, Close: three small strokes, one step higher each.
10. **His breath tells how much is left.** Quicker and louder the emptier he is; empty, he pants; then it comes back.

## For the menus (coder)

- `sounds.GROUPS`: the six sliders and their names. `sounds.volume("World")` reads one (0 to 1), `sounds.set_volume("World", 0.6)` sets and remembers it (`user://sound.cfg`).
- Menu sounds: `sounds.play("select")`, `confirm`, `back`, `open`, `close`, `page`, `brush`, `dress`. They also sound while the game is paused.
- `sounds.play("refuse")` when something cannot be paid. The duel's event `refused` already plays it, so `duel.gd` need not play "select" as well.
- The calm look needs nothing: the engine sees `Phase.CALM`. Waves and light need nothing either: it reads `duel.waves` and lets their sound travel along.
- Swings and steps in the duel hang on `fighter.t`, `move_id`, `move.windup`, `model.walk` and `model.pace`; breath on `breath.winded()`, `dry`, `gift`, `running`. Please keep these names.

## How it is checked, without ears

- `python3 tools/sound_builder/check.py -v` measures every file: no peak over -1 dB, no click at start or end, no offset, all variations equally loud, blows that strike within 16 ms, loops without a seam, no engine hum in the wind.
- `godot --headless --path game res://tests/sound_test.tscn` walks the whole road and fights five duels, and judges the diary of all sounds: each step is heard, nothing repeats, never too much at once, Ganzo does not shout all the time.
- The engine's own mix can be recorded without a screen: `godot --headless --write-movie out.avi --fixed-fps 30 --path game res://tests/sound_test.tscn -- sound=on scene=duel seconds=30` (scenes: `walk`, `run`, `wood`, `duel`, `skills`).
- What this cannot tell: whether it is beautiful. That is Ömer's to say.

## Left out on purpose

- The woman does not hum and the child does not laugh: no free recording fits, and a false voice is worse than none.
- "Storm Arwen 2022" was used at first. A mirror called it CC0, its own page says CC-BY 4.0. It is out; the wind is built now.

<!-- made by tools/sound_builder/pages.py -->

## Every sound

Level: dB in the game, loudest tenth of a second (what never stops: loudest three seconds). "Built" means made in `synth.py`; most sounds are recordings with a built part.

### The duel

| Id | What | Files | Bus | Level | Made from |
|---|---|---|---|---|---|
| `parry` | Parry: real katana blows, an anvil and a small gong; the singing blade is built | 4 | Fight | -8.5 | 36, 48 |
| `deflect` | Deflect: he turned the blow, but Ganzo keeps coming | 4 | Fight | -12 | 27, 36 |
| `guard` | Guard: the club lands on the flat of his blade | 6 | Fight | -15.5 | 10, 32, 36 |
| `guard_iron` | Ganzo guards: the blade glances off iron | 5 | Fight | -16 | 36, 48 |
| `swing_light` | Light swing | 6 | Fight | -23 | 37, 45 |
| `swing_heavy` | Heavy swing | 5 | Fight | -20 | 37 |
| `swing_club` | Ganzo's club through the air | 5 | Fight | -17.5 | 44 |
| `swing_foot` | Kick, ram | 3 | Fight | -22 | 41 |
| `hit` | Blade hits | 6 | Fight | -17 | 10, 11, 14, 32, 37 |
| `hit_heavy` | Heavy hit, riposte | 5 | Fight | -13 | 3, 10, 11, 21, 32 |
| `crush` | The club hits him: all weight, no edge | 5 | Fight | -14 | 10, 32, 36 |
| `club_ground` | The club misses and hits the earth | 4 | Fight | -13 | 2, 10, 17, 32, 36 |
| `quake` | Earthbreaker | 2 | Fight | -9.5 | 9, 10, 25, 32, 36, 48 |
| `quake_run` | The shock running along the ground | 2 | Fight | -17 | 25 |
| `red_warning` | A red blow is coming: iron scraped once | 2 | Fight | -21 | 48 |
| `ready` | Grip before a heavy cut | 4 | Fight | -27 | 27 |
| `dodge` | Dodge | 4 | Fight | -24 | 14, 28 |
| `clean_dodge` | Clean dodge: the air closes, one soft bell | 3 | Fight | -17 | 48 |
| `stagger` | Stance broken | 3 | Fight | -12 | 7, 9, 48 |
| `fall` | Fall | 3 | Fight | -16 | 3, 10, 32, 41 |
| `ko` | The end: one drum, one far bell | 1 | Fight | -10 | 48 |
| `draw` | Draw: a real katana | 3 | Fight | -18 | 37 |
| `sheathe` | Sheathe: a real katana | 3 | Fight | -20 | 37, 48 |
| `begin` | The duel begins: clappers and a drum | 1 | Fight | -13 | 48 |
| `heal` | The gourd: cork, two swallows, breath | 3 | Fight | -21 | 26, 34, 43 |

### The twelve skills

| Id | What | Files | Bus | Level | Made from |
|---|---|---|---|---|---|
| `leaf_gather` | Leaves gather: before Red Gust and Last Fall | 3 | Fight | -23 | 5 |
| `leaf_cut` | A cut that takes leaves along: First Leaf, Scattering Wind | 4 | Fight | -20 | 5 |
| `leaf_gust` | Red Gust | 3 | Fight | -14.5 | 5 |
| `leaf_storm` | Last Fall: every leaf comes down | 2 | Fight | -14 | 5 |
| `leaf_touch` | Small leaf cuts | 6 | Fight | -20 | 5, 14 |
| `moon_draw` | Light gathers on the blade: Moonlit Edge, Full Moon | 2 | Fight | -23 | built |
| `moon_still` | Moon in Water: he waits | 2 | Fight | -22 | built |
| `moon_answer` | Moon in Water: he answers | 2 | Fight | -12.5 | 11 |
| `crescent` | Crescent | 3 | Fight | -16.5 | built |
| `sliver` | A sliver of light: each light blow of Moonlit Edge | 5 | Fight | -23 | built |
| `moonlight` | Full Moon: the light comes down the line | 2 | Fight | -10.5 | 48 |
| `moon_hit` | Light meets him | 4 | Fight | -15 | 10, 32, 36 |
| `bell_rope` | The beam is drawn back: before every bell skill | 3 | Fight | -24 | 27 |
| `toll` | First Toll | 3 | Fight | -14.5 | 48 |
| `bell_fall` | Falling Bell | 2 | Fight | -11.5 | 10, 32, 36, 48 |
| `ground_echo` | Long Echo: runs along the ground | 2 | Fight | -14 | 25 |
| `bell_ring` | The 108th Bell: three strokes, each larger | 3 | Fight | -11.5 | 48 |
| `bell_hit` | The ring meets him | 3 | Fight | -14.5 | 10, 32 |
| `mark` | Open, Break, Close: three small strokes, one step higher each | 3 | Fight | -25 | 48 |
| `refuse` | Not enough gauge | 2 | Menu | -26 | 48 |

### The fighting styles

| Id | What | Files | Bus | Level | Made from |
|---|---|---|---|---|---|
| `leaf_count` | Red Maple: one leaf more: five, rising | 5 | Fight | -25 | 5 |
| `full_red` | Red Maple: full red | 1 | Fight | -17 | 5 |
| `blind` | Heron: gone from sight | 2 | Fight | -20 | 33 |
| `grudge` | Moon Bear: wins back what is his | 3 | Fight | -21 | 43 |
| `blood` | Bare: pays with himself | 2 | Fight | -18 | 37 |
| `tide` | Night Tide: draws back | 2 | Fight | -20 | 48 |

### What the blow meets on him

| Id | What | Files | Bus | Level | Made from |
|---|---|---|---|---|---|
| `on_lacquer` | Lacquered plates: Red Maple; quietly also his one shoulder guard | 5 | Fight | -17 | 6, 32, 41, 49 |
| `on_bronze` | Bronze: Temple Bell | 5 | Fight | -14 | 8 |
| `on_straw` | Straw and fur: Moon Bear | 4 | Fight | -19 | 5, 32 |
| `on_paper` | Paper: Paper Names | 4 | Fight | -18 | 47 |

### His steps

| Id | What | Files | Bus | Level | Made from |
|---|---|---|---|---|---|
| `step_earth` | Earth: village, path | 7 | Steps | -25 | 28, 32, 43 |
| `step_leaves` | Leaves: over the earth | 8 | Steps | -26 | 5 |
| `step_stone` | Stone: stairs, paving | 6 | Steps | -24 | 28, 43 |
| `step_yard` | Ash and gravel: the yard | 7 | Steps | -24.5 | 13, 28, 43 |
| `step_wood` | Wood: not used on this map yet | 5 | Steps | -24 | 2, 32 |
| `sole_straw` | Straw sandals | 8 | Steps | -31 | 43 |
| `sole_boot` | Straw boots: Moon Bear | 5 | Steps | -29 | 12, 32 |
| `sole_iron` | Heavy armor: the ground takes the weight | 5 | Steps | -25 | 31, 32 |
| `sole_bare` | Bare, soft socks | 5 | Steps | -31 | 10, 32 |
| `step_ganzo` | Ganzo's step | 5 | Steps | -20 | 13, 32 |

### What he wears

| Id | What | Files | Bus | Level | Made from |
|---|---|---|---|---|---|
| `wear_cloth` | Cloth | 9 | Steps | -33 | 14, 41, 43 |
| `wear_lacquer` | Lacquered plates: Red Maple | 6 | Steps | -31 | 1, 41 |
| `wear_bronze` | Bronze plates: Temple Bell | 6 | Steps | -29 | 38 |
| `wear_straw` | Straw and fur: Moon Bear | 6 | Steps | -32 | 5 |
| `wear_paper` | Paper coat: Paper Names | 7 | Steps | -31 | 43, 47 |
| `rattle` | Sword in its scabbard | 5 | Steps | -36 | 27, 48 |
| `gourd` | The gourd | 5 | Steps | -35 | 34 |

### Voices

| Id | What | Files | Bus | Level | Made from |
|---|---|---|---|---|---|
| `ronin_effort` | Ronin, light effort: through closed teeth | 6 | Voices | -25 | 4 |
| `ronin_strong` | Ronin, heavy effort | 4 | Voices | -21 | 35 |
| `ronin_hurt` | Ronin is hit | 6 | Voices | -20 | 4 |
| `ronin_down` | Ronin falls | 2 | Voices | -20 | 35 |
| `breath_run` | Breath, sprinting: quicker and louder the emptier he is | 7 | Voices | -31 | 43 |
| `breath_dry` | Out of breath | 3 | Voices | -26 | 43 |
| `breath_back` | It comes back | 3 | Voices | -31 | 43 |
| `second_wind` | Second wind: Red Maple | 1 | Voices | -24 | 5, 43 |
| `ganzo_effort` | Ganzo, effort | 5 | Voices | -21 | 41 |
| `ganzo_strong` | Ganzo, great effort | 4 | Voices | -19 | 35 |
| `ganzo_hurt` | Ganzo is hit | 5 | Voices | -21 | 41 |
| `ganzo_roar` | Ganzo before Earthbreaker | 2 | Voices | -15.5 | 35 |
| `ganzo_laugh` | Ganzo laughs: when they stand opposite each other | 2 | Voices | -17 | 43 |
| `ganzo_breath` | Ganzo breathes: waiting for use | 5 | Voices | -29 | 43 |
| `ganzo_down` | Ganzo falls | 2 | Voices | -14 | 35 |

### The villagers and the animals

| Id | What | Files | Bus | Level | Made from |
|---|---|---|---|---|---|
| `broom` | The woman sweeps | 5 | Voices | -27 | 5 |
| `hoe` | The farmer's hoe | 4 | Voices | -23 | 22, 32, 42 |
| `pipe` | The old man draws on his pipe | 3 | Voices | -34 | 43 |
| `old_cough` | The old man coughs | 4 | Voices | -27 | 39 |
| `dog` | A dog, far off | 4 | Voices | -27 | 23 |
| `dog_snuffle` | The shiba snuffles | 3 | Voices | -33 | 24 |
| `deer_run` | A deer flees | 2 | Voices | -23 | 5, 32 |

### The land

| Id | What | Files | Bus | Level | Made from |
|---|---|---|---|---|---|
| `bird` | Birds | 10 | World | -28 | 15, 16 |
| `crow` | Crows | 5 | World | -28 | 19, 20 |
| `bamboo` | Bamboo knocks: first bend of the path | 6 | World | -28 | 48 |
| `tree` | A cedar leans | 4 | World | -31 | 46 |
| `gust` | A gust through leaves | 5 | World | -29 | 5 |
| `flap` | Washing, door cloths, banners | 6 | World | -27 | 33, 41, 43 |
| `house` | Old timber | 6 | World | -31 | 1, 14 |
| `life` | Somebody works behind the houses | 5 | World | -29 | 1, 14, 50 |
| `far_bell` | A temple beyond the mountains: every two or three minutes | 1 | World | -33 | built |

### What never stops

| Id | What | Files | Bus | Level | Made from |
|---|---|---|---|---|---|
| `air_village` | Village | 1 | World | -40 | 40 |
| `air_forest` | Forest | 1 | World | -36 | 40 |
| `air_yard` | The ruined yard: something sings in the broken wall | 1 | World | -35 | built |
| `insects` | Crickets | 1 | World | -38 | 18 |
| `fire` | Ganzo's fire | 1 | World | -27 | 29, 30 |
| `calm` | The calm look: a held breath | 1 | Menu | -31 | 48 |

### Menus

| Id | What | Files | Bus | Level | Made from |
|---|---|---|---|---|---|
| `select` | Move | 4 | Menu | -27 | 48 |
| `confirm` | Confirm | 2 | Menu | -23 | 48 |
| `back` | Back | 2 | Menu | -28 | 48 |
| `open` | Open | 3 | Menu | -25 | 14 |
| `close` | Close | 3 | Menu | -26 | 14 |
| `page` | Turn a page | 5 | Menu | -27 | 43 |
| `brush` | Brush stroke | 4 | Menu | -27 | 43 |
| `dress` | He changes clothes | 3 | Menu | -24 | 27, 43 |
| `pause` | The calm look opens | 1 | Menu | -20 | 48 |
| `release` | Time returns | 1 | Menu | -20 | 48 |

## Sources and licences

All of them are CC0 (public domain): free for a paid game, no credit needed. We name the authors all the same. "Mirror only" means: the CC0 mirror says so, but the original page could not be read. The numbers are those of the table above.

| No. | Pack | By | Where from | Licence | Licence seen | Files used |
|---|---|---|---|---|---|---|
| 1 | 100 CC0 metal and wood SFX | rubberduck | https://opengameart.org/content/100-cc0-metal-and-wood-sfx | CC0 1.0 | at the source | 23 |
| 2 | 100 CC0 SFX #2 | rubberduck | https://opengameart.org/content/100-cc0-sfx-2 | CC0 1.0 | at the source | 7 |
| 3 | 12 wet towel hitting/falling/punching floor sounds | qubodup | https://opengameart.org/content/12-wet-towel-hittingfallingpunching-floor-sounds | CC0 1.0 | at the source | 12 |
| 4 | 15 vocal male strain/hurt/pain/jump sounds | qubodup | https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds | CC0 1.0 | at the source | 12 |
| 5 | 20 Rustles of dry leaves | qubodup | https://opengameart.org/content/20-rustles-dry-leaves | CC0 1.0 | at the source | 20 |
| 6 | 20 Sword Sound Effects (Attacks and Clashes) | StarNinjas | https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes | CC0 1.0 | at the source | 6 |
| 7 | 27 Metal Audio Samples (SFX) | blacklodgegames | https://opengameart.org/content/27-metal-audio-samples-sfx | CC0 1.0 | at the source | 4 |
| 8 | 33 metal clang sounds from cast iron pans | bart | https://opengameart.org/content/33-metal-clang-sounds-cast-iron-pans | CC0 1.0 | at the source | 33 |
| 9 | 35 wooden cracks/hits/destructions | Independent.nu, via qubodup | https://opengameart.org/content/35-wooden-crackshitsdestructions | CC0 1.0 | at the source | 29 |
| 10 | 37 hits/punches | Independent.nu, via qubodup | https://opengameart.org/content/37-hitspunches | CC0 1.0 | at the source | 37 |
| 11 | 40 wet towel club/pound/hit/attack sounds | qubodup | https://opengameart.org/content/40-wet-towel-clubpoundhitattack-sounds | CC0 1.0 | at the source | 40 |
| 12 | 41 snow shoe steps | qubodup | https://opengameart.org/content/41-snow-shoe-steps | CC0 1.0 | mirror only | 5 |
| 13 | 42 Snow and Gravel Footsteps | Corsica_S, via qubodup | https://opengameart.org/content/42-snow-and-gravel-footsteps | CC0 1.0 | at the source | 14 |
| 14 | 50 RPG sound effects | Kenney | https://opengameart.org/content/50-rpg-sound-effects | CC0 1.0 | at the source | 16 |
| 15 | Ambient Bird Sounds | isaiah658 | https://opengameart.org/content/ambient-bird-sounds | CC0 1.0 | at the source | 1 |
| 16 | Bird chirping sounds | syncopika | https://opengameart.org/content/bird-chirping-sounds | CC0 1.0 | mirror only | 1 |
| 17 | Breaking Rock | themightyglider | https://opengameart.org/content/breaking-rock | CC0 1.0 | mirror only | 1 |
| 18 | cricket sounds | syncopika | https://opengameart.org/content/cricket-sounds | CC0 1.0 | at the source | 1 |
| 19 | Crow | fvcalderan | https://opengameart.org/content/crow | CC0 1.0 | mirror only | 1 |
| 20 | Crow caw | zeroisnotnull | https://opengameart.org/content/crow-caw | CC0 1.0 | at the source | 1 |
| 21 | Deep Bone Crack/Break SFX | Zane Little Music | https://opengameart.org/content/deep-bone-crackbreak-sfx | CC0 1.0 | at the source | 4 |
| 22 | Digging Underground | Almitory | https://opengameart.org/content/digging-underground | CC0 1.0 | mirror only | 1 |
| 23 | Dog barking mono | Brandon Morris (HaelDB) | https://opengameart.org/content/dog-barking-mono | CC0 1.0 | at the source | 1 |
| 24 | Dog Grunt | qubodup | https://opengameart.org/content/dog-grunt | CC0 1.0 | at the source | 1 |
| 25 | Earthquake and Open sesame | mieki256 | https://opengameart.org/content/earthquake-and-open-sesame | CC0 1.0 | at the source | 1 |
| 26 | Fantasy Accessory SFX Library | Vehicle | https://opengameart.org/content/fantasy-accessory-sfx-library | CC0 1.0 | at the source | 3 |
| 27 | Fantasy Weapons and Apparel SFX Library | Vehicle | https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library | CC0 1.0 | at the source | 23 |
| 28 | Fantozzi's Footsteps (Grass/Sand & Stone) | Fantozzi, via qubodup | https://opengameart.org/content/fantozzis-footsteps-grasssand-stone | CC0 1.0 | at the source | 12 |
| 29 | Fire Crackling | AntumDeluge | https://opengameart.org/content/fire-crackling | CC0 1.0 | mirror only | 1 |
| 30 | Fireplace Sound loop | PagDev | https://opengameart.org/content/fireplace-sound-loop | CC0 1.0 | mirror only | 1 |
| 31 | Footsteps Leather, Cloth, Armor | HaelDB | https://opengameart.org/content/footsteps-leather-cloth-armor | CC0 1.0 | mirror only | 4 |
| 32 | Impact Sounds | Kenney | https://kenney.nl/assets/impact-sounds | CC0 1.0 | at the source | 30 |
| 33 | Large Wings Flap | AntumDeluge | https://opengameart.org/content/large-wings-flap | CC0 1.0 | at the source | 1 |
| 34 | Liquid Bottle Drink Set | qubodup | https://opengameart.org/content/liquid-bottle-drink-set | CC0 1.0 | at the source | 8 |
| 35 | Male Grunt/Yelling sounds | Brandon Morris (HaelDB) | https://opengameart.org/content/male-gruntyelling-sounds | CC0 1.0 | at the source | 14 |
| 36 | Medieval sound effects - Weapon impacts | Ben Jaszczak, Brian Nelson (Still North Media) | https://opengameart.org/content/medieval-sound-effects-weapon-impacts | CC0 1.0 | at the source | 11 |
| 37 | Medieval sound effects - Weapon Textures | Ben Jaszczak, Brian Nelson (Still North Media) | https://opengameart.org/content/medieval-sound-effects-weapon-textures | CC0 1.0 | at the source | 7 |
| 38 | Metal Impact Sounds | BMacZero | https://opengameart.org/content/metal-impact-sounds | CC0 1.0 | at the source | 5 |
| 39 | Old Man Cough | AntumDeluge | https://opengameart.org/content/old-man-cough | CC0 1.0 | at the source | 1 |
| 40 | Park ambiences | Thimras | https://opengameart.org/content/park-ambiences | CC0 1.0 | at the source | 2 |
| 41 | RPG Sound Pack | artisticdude | https://opengameart.org/content/rpg-sound-pack | CC0 1.0 | at the source | 15 |
| 42 | Shovel Sound | themightyglider | https://opengameart.org/content/shovel-sound | CC0 1.0 | mirror only | 1 |
| 43 | Sound Effects Pack | OwlishMedia | https://opengameart.org/content/sound-effects-pack | CC0 1.0 | at the source | 23 |
| 44 | Swish - bamboo stick weapon swhoshes | qubodup | https://opengameart.org/content/swish-bamboo-stick-weapon-swhoshes | CC0 1.0 | at the source | 5 |
| 45 | Swishes Sound Pack | artisticdude | https://opengameart.org/content/swishes-sound-pack | CC0 1.0 | at the source | 6 |
| 46 | Tree Creaking | AntumDeluge | https://opengameart.org/content/tree-creaking | CC0 1.0 | mirror only | 1 |
| 47 | Various Paper Sound Effects | Luckius | https://opengameart.org/content/various-paper-sound-effects | CC0 1.0 | mirror only | 10 |
| 48 | Versilian Community Sample Library | Versilian Studios and contributors | https://github.com/sgossner/VCSL | CC0 1.0 | at the source | 33 |
| 49 | Wood and Metal Sound Effects: Volume 2 | Ogrebane | https://opengameart.org/content/wood-and-metal-sound-effects-volume-2 | CC0 1.0 | mirror only | 6 |
| 50 | Woodcutting | fvcalderan | https://opengameart.org/content/woodcutting | CC0 1.0 | mirror only | 1 |

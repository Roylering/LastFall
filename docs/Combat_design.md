# Combat: skills, combos, armor styles, breath

The rules in words. The numbers are in `settings.gd` (moves, times), `skills.gd` (the twelve), `armory.gd` (`style`, `stamina`). If a number here disagrees with a file, the file wins.
All of this is a proposal until Ömer has played it.

## 1. What we learned from Final Fantasy VII Rebirth

| What they do | What it solves | What we take |
|---|---|---|
| Normal blows, blocks and parries [fill the gauge](https://game8.co/games/Final-Fantasy-VII-Rebirth/archives/445121), waiting barely does. A perfect block [takes no damage and fills it faster](https://game8.co/games/Final-Fantasy-VII-Rebirth/archives/445058) | You cannot wait for your turn, you must fight for it | The same three sources: hits, parries, clean dodges |
| Their battle director called the gauge the hardest part. Early on it filled from being hit, and fights became [hit, fill, hit back](https://www.inverse.com/gaming/final-fantasy-7-rebirth-battle-system-interview) | Skills must be earned, or they replace the fight | Being hit gives nothing. Only Moon Bear turns that round, as its price and its gift |
| Opening the menu [slows time](https://www.square-enix.com/ffvii/en-gb/games/rebirth/battle/); commands can also be put on shortcuts | Thinkers and fast hands play the same game | Tab for the calm look, 1 2 3 at any time |
| Most abilities cost one charge, [a few cost two](https://samurai-gamers.com/final-fantasy-7-rebirth/ff7reb-weapon-abilities-list) and hit far harder after a wind-up | Saving up is a decision | One, two or three segments |
| Every ability has a job: closing in, stagger, damage, counter, wave, buff, winning gauge back | No ability is just "the same with more damage" | One job per skill, table below |
| First [pressure, then stagger](https://rpgsite.net/guide/15533-final-fantasy-vii-rebirth-stagger-pressure-guide-quick-tips-for-weakening-foes-getting-them-staggered): some abilities build the opening, others use it | Order matters without a list of combos to learn | Our three beats |
| Disorder [gives gauge back when it lands](https://www.pushsquare.com/guides/final-fantasy-7-rebirth-best-character-builds-and-weapon-abilities), so it holds chains together | Chains longer than the gauge | Scattering Wind |
| After a dodge his blows [send beams](https://www.gamerguides.com/final-fantasy-vii-rebirth/guide/characters/cloud-strife/cloud-combat-guide); two modes change what guard and attack do | The same buttons, another fight | Armor styles, Moonlit Edge |
| Two heroes join for synergy attacks | A party has something to do together | Nothing: he is alone. His armor is his partner |

What they do not explain in public, and we set ourselves: exact cancel windows and exact slow-time speed.

## 2. The language: Open, Break, Close

Old Japanese theatre, music and sword schools share one rhythm: 序破急, *jo-ha-kyū*: begin slowly, break it open, end fast. Every skill is one of these beats.

- **Link.** A skill that follows a *lower* beat in time is linked: its first wind-up is a quarter shorter, it gets its own extra (written on the skill), and Ganzo reads it half as well.
- **Free Open.** The last blow of a light string, a parry that stops him, or a clean dodge counts as an Open for 1.5 s. So a good fighter needs no Open skill; the paid ones make an opening where there is none.
- **Third beat.** Open, Break, Close in a row: the Close costs one segment less. So: parry, Crescent (1), Full Moon (2 instead of 3) uses exactly a full gauge. Falling Bell as third beat is free.
- **Out of order** nothing bad happens. The skill just works as usual, and the chain starts again with that beat.
- **Broken** when time runs out (2.2 s after a skill that landed) or when he is hit. Blocking does not break it.

**What counts as landed:** a blow hits (a blocked one does not), something flying has left the blade, a stance was answered, Moonlit Edge is on.

**What the player sees:** three brush marks 序 破 急. Reached beats are inked, the last one fades as the time runs out. Slots whose skill would be linked now glow; at a third beat the price drops by one in the picture.

### When may he break off a move?

| He is in | A skill | Guard, dodge, light blow |
|---|---|---|
| a light blow | at once | as now (Night Tide: a dodge at once) |
| a skill's wind-up or active time | no: he has committed | no |
| a skill's recovery, it landed | after 10 / 20 / 40 % of it (Open / Break / Close) | after 35 / 50 / 70 % |
| a skill's recovery, it missed | after 75 % | after 35 / 50 / 70 % |
| guard | at once | – |
| dodge | when it ends | – |

A skill key is remembered for 0.35 s. Knocked out of the wind-up: half the price comes back. The price is paid when the skill starts.

### Why repeating is a bad idea

- Ganzo remembers. Each time he saw the same skill in the last 14 s, his chance to guard or step out of it grows by 30 points, from 15 up to 80 %. When he is staggered, thrown open or in the middle of a blow, he cannot use it.
- `answer` says what he does: "guard" (he blocks; every cut of a gust counts as blocked) or "dodge" (sideways). First Toll goes through a guard. Red things cannot be guarded.
- His patience stays: after three hits in a row he breaks away or swings through you. **One skill counts as one hit**, however many cuts it has.
- Light blows teach him to guard, as before.

### The calm look (Tab)

Time runs at 6 %. He can hold it for 6 real seconds; then it closes. Breath for it returns while he fights (0.6 s per second), and it opens with at least 1 s of breath. So it is a look, not a rest. A thought costs about a third of a second of the fight. It opens without any gauge, because the gourd is in it too. It does not open while he is hit, staggered or down.
A Guard pressed within 0.25 s after it closes only guards: nobody uses it to time a parry. 1 2 3 cast and close it, 4 drinks, Tab closes.

## 3. The twelve

Tree: each way has a root, two branches and a crown. Three slots, any mix. **A crown needs another skill of its own way.** That is the whole rule (`Skills.problem(list)` says it in words). He begins with First Leaf, Scattering Wind, Falling Bell: one of each beat.

| | id | Beat | Cost | Sends | Job | Linked |
|---|---|---|---|---|---|---|
| **The Falling Leaf** 落葉 | go in, never stand still | | | | | |
| First Leaf 一葉 | `first_leaf` | Open | 1 | – | closes six metres (the old Dash Strike) | damage |
| Scattering Wind 散風 | `scattering_wind` | Break | 1 | – | wins gauge back when he is open and near | a third cut, more gauge |
| Red Gust 紅風 | `red_gust` | Break | 2 | a wide wave of leaves | room: stops a charge, drives him off | wider, five cuts |
| Last Fall 終秋 | `last_fall` | Close | 3 | a storm of leaves on him | holds him still, so you can strike on | last cut × 1.5 |
| **The Still Moon** 静月 | wait, then answer | | | | | |
| Moon in Water 水月 | `moon_water` | Open | 1 | – | answers what cannot be guarded | stronger answer |
| Crescent 三日月 | `crescent` | Break | 1 | a crescent of light | cheap and far, against long wind-ups | a second one |
| Moonlit Edge 月刃 | `moonlit_edge` | Open | 2 | slivers with every light blow, 10 s | early, for a long gain | 14 s |
| Full Moon 満月 | `full_moon` | Close | 3 | moonlight down the line | the hardest blow, for a staggered man | damage |
| **The Temple Bell** 鐘声 | one heavy blow at a time | | | | | |
| First Toll 初鐘 | `first_toll` | Open | 1 | – | breaks a guard | stagger |
| Falling Bell 落鐘 | `falling_bell` | Close | 1 | – | the cheap Close (the old Heavy Cut) | stagger × 1.33 |
| Long Echo 残響 | `long_echo` | Break | 2 | a crack running along the ground | stagger from afar | stagger × 1.35 |
| 108th Bell 除夜 | `night_bell` | Close | 3 | three rings over the ground | half a stagger meter becomes a full one | quicker |

Some good builds, none of them "the" build: **Chain** First Leaf, Scattering Wind, Falling Bell. **Autumn** Scattering Wind, Red Gust, Last Fall. **Moon hunter** Moon in Water, Crescent, Full Moon. **Bell and moon** Long Echo, Crescent, Full Moon. **Guard breaker** First Toll, Scattering Wind, Falling Bell. **Lantern** Moonlit Edge, Scattering Wind, Falling Bell.

### How a skill is made (for the coder)

`ALL[id].moves` is a list of ids in `S.MOVES`, played one after the other; the recovery of all but the last is skipped (0). If linked, `linked.moves` replaces the list and `linked.times` multiplies numbers: use `Skills.linked_move(move_id, times)`. Then the first wind-up × `LINK_SWIFT`. Price: `Skills.price(id, beats)`.
New keys in a move, all explained above `MOVES`: `light`, `opens`, `back`, `guard_break`, `quiet`, `stance`, `edge`, `flying`.

### Things that fly

`flying` sits in the move that sends it, and is itself a blow: `receive(attacker, flying)` understands `damage, stagger, gauge, stun, heavy, red`.

| Key | Meaning |
|---|---|
| `kind` | what it looks and sounds like: `crescent`, `sliver`, `moonlight`, `leaves`, `leaf_gust`, `leaf_storm`, `leaf_fall`, `ground_echo`, `bell_ring` |
| `shape` | `front`: a straight front `width` metres wide, starts 0.9 m before him and moves along his facing. `ring`: a circle that grows from 0.6 m to `range`, like Ganzo's wave (0.3 m thick is enough). `storm`: stands where the opponent is when it starts, if he is within `range`; `width` is its diameter |
| `after` | seconds after the wind-up of its move. If he is knocked out before that, nothing flies |
| `speed`, `range` | metres per second, metres |
| `height` | from, to, in metres: only for the look |
| `hits`, `every` | cuts, and seconds between them (missing: 1). A `front` that has touched him bites: it stays on him until its cuts are done. A `storm` cuts only while he is inside |
| `last` | the numbers of the last cut |
| `push` | m/s he is thrown back (missing: as with any blow) |
| `red` | cannot be guarded or parried, only dodged |
| `turned`, `great` | only for the look: mirrored, larger |

Touching: a `front` reaches him when its line passes him and he is within `width` / 2 + 0.35 m sideways. A dodge in its safe time goes through it. Parrying something that flies never opens the thrower. All cuts of one skill are one hit for his patience.
Stop time (`hitstop`) only on the first and the last cut of a series, else it stutters.

### Events (sounds, effects, HUD)

| kind | who | info |
|---|---|---|
| `skill` | the ronin | `id, cost, linked, beats` when it starts |
| `skill_hit` | who was hit | `id, damage, linked, flying` (kind or "") |
| `chain` | the ronin | `beat` (1 to 3) reached, `beats` in a row, `free` (true: a string, parry or dodge opened it) |
| `style` | the ronin | `what`: `leaf` (+ `count`), `full_red`, `leaves_fall`, `ring` (bell guard), `blind` (heron), `grudge` (+ `health` won back), `blood` (+ `health` paid), `tide` (dodge broke a blow) ; `style`: armor id |

## 4. Armor styles

Shown in the wardrobe and for the first seconds of a duel: name and hint. Everything not named works as in Road Clothes.

| Armor | Style | The player... | Seen at once |
|---|---|---|---|
| Road Clothes `road` | **Old Habits** 平生 | fights as before | the zero line |
| Night Tide `night_tide` | **In and Out** 引き潮 | hits and is gone. A dodge breaks off any light blow at any moment. A blow within 0.55 s after a dodge rushes in 2.8 m. The third blow slips back 2.2 m | third blow |
| Temple Bell `temple_bell` | **The Bell Stands** 不動 | trades. Two slow blows (7 and 10) that light blows do not stop. A blocked blow rings: 14 gauge, 7 stagger and a push for the attacker | first blow, first block |
| Heron / Thorn `heron` | **Unseen** 残影 | lets blows pass. A clean dodge: 45 gauge, he sees nothing for 1.3 s, the next light blow is a 4.5 m riposte. A parry only deflects | first dodge |
| Red Maple `red_maple` | **The Year Turns** 紅葉 | varies and chains, see below | fourth blow, leaves |
| Moon Bear `moon_bear` | **The Wounded Bear** 手負い | hits back. Health lost stays warm for 2.6 s (at most 24): the third blow wins back 18 % of it, a skill 20 %, and both do half of it as extra damage. Pain fills the gauge (1.2 per health). The third blow is a leaping cut that light blows do not stop | first wound |
| Paper Names `paper_names` | **By a Sheet of Paper** 紙一重 | parries. Window 0.30 s, a whole segment, riposte × 2.4 in a blink. But a guard drops after 0.36 s and must be pressed again | first block |
| Bare `bare` | **Nothing Left** 裸一貫 | pays with himself. Begins with two segments. Missing segments cost 8 health each; never his last | first skill |

**Red Maple, the main one.** Four things that feed each other:
1. His string has a **fourth, turning blow** that throws leaves (4.5 m). The third and the fourth both count as Open, so he may leave the string early or late.
2. **Leaves**, at most five. A blow that lands and is not the same as the last one that landed: one leaf. A parry: two. A blow he takes: minus three. So mashing the string works, mixing in skills works better, and standing in blows costs the season. The HUD shows green, yellow, orange, red leaves; the lacing glows with them if the art can do it.
3. At five he is **Full Red**: the next skill that lands lets them all fall: five cuts of 2, 12 gauge back, count to zero.
4. **The year turns:** after a Close, an Open is linked again, and he has 2.8 s instead of 2.2. A chain never has to end; the gauge and Ganzo end it.

How each fits a way, not a must: Night Tide and Heron like the Moon (light reaches where they stand), Bell and Bear like the Bell, Red Maple the Falling Leaf, Paper the Closes (it has gauge), Bare anything expensive.

Rules for the coder: `string` replaces light1, 2, 3 (after the last comes the first). `after` moves count as the first blow of the string. `grudge`: warm health is a sum that starts its 5 s anew with each wound, at most 40; what is won back leaves it. `blood`: allowed only if he has more health than it costs. `blind`: the rival starts no attack, guards, parries and dodges nothing; what he has begun, he finishes.

## 5. Breath: running on the road

One bar of 100. Spent only while he runs, back while he jogs, walks or stands. Nothing in a duel uses it. With `pace` = his speed from the weight of the armor:

> run 5 × pace, jog 3.6 × pace. Running costs 7 × pace × pace per second. Back come 20 × pace per second walking or standing, 12 × pace jogging.

The sweet spot is in the square: a light man is fast and soon out of breath, a heavy man is slow and hardly stops. **Nobody is bad at both.**

- Out of breath he falls back to a **jog**, twice as fast as walking, and runs on by himself at 35 if Run is still held. Never a crawl.
- Letting go in time pays: breath returns after 0.25 s instead of 1 s.
- The bar shows only when it is not full, small, near him.
- Village to arena is about 120 m.

| Armor | Runs | Jogs | One breath | Full again (walking) | Long way | 120 m | Habit |
|---|---|---|---|---|---|---|---|
| Road Clothes | 5.0 m/s | 3.6 | 14 s, 71 m | 6.0 s | 4.4 m/s | 26 s | – |
| Night Tide | 4.9 | 3.5 | 15 s, 73 m | 5.3 s | 4.4 | 26 s | breath returns at once |
| Temple Bell | 3.6 | 2.6 | **36 s, 128 m** | 7.9 s | 3.4 | 33 s | after 3 s of running it costs a quarter less |
| Heron / Thorn | 4.8 | 3.4 | 20 s, 94 m | 6.2 s | 4.4 | 26 s | the last quarter lasts twice as long |
| Red Maple | 4.2 | 3.0 | 30 s, 127 m | 6.9 s | 3.9 | 29 s | second wind: half a bar at once, every 45 s |
| Moon Bear | 4.5 | 3.6 | 17 s, 79 m | 6.5 s | 4.3 | 27 s | jogs well, and recovers doing it |
| Paper Names | 5.4 | 3.9 | 15 s, 83 m | 5.7 s | 4.8 | 23 s | the first 3 s are free |
| Bare | 5.4 | 3.9 | 12 s, 66 m | 3.9 s | 4.8 | 24 s | recovers 1.6 × as fast |

`Armory.breath_of(id)` gives all of this ready to use. Rows are worked out, not yet played: "long way" is 600 m with Run held all the time.

## 6. What the balance must reach (step 3)

- Someone who never defends loses, in every armor and with every build.
- Each way and each armor wins about as often in the hands of the same player, by another road.
- No single order of skills is clearly the best. No skill is never the right one.
- Duels last between half a minute and two.

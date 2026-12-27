"""What each sound is, in plain words. Used by the listening page and by docs/Sound_plan.md."""
GROUPS = [
    ("The duel", "Hear the parry first: it should feel like a reward. Four of them climb one scale, each parry in a row sings one step higher. Then compare guard (short, choked) with deflect (slides away).", [
        ("parry", "Parry", "real katana blows, an anvil and a small gong; the singing blade is built"),
        ("deflect", "Deflect", "he turned the blow, but Ganzo keeps coming"),
        ("guard", "Guard", "the club lands on the flat of his blade"),
        ("guard_iron", "Ganzo guards", "the blade glances off iron"),
        ("swing_light", "Light swing", ""), ("swing_heavy", "Heavy swing", ""), ("swing_club", "Ganzo's club through the air", ""), ("swing_foot", "Kick, ram", ""),
        ("hit", "Blade hits", ""), ("hit_heavy", "Heavy hit, riposte", ""), ("crush", "The club hits him", "all weight, no edge"),
        ("club_ground", "The club misses and hits the earth", ""), ("quake", "Earthbreaker", ""), ("quake_run", "The shock running along the ground", ""),
        ("red_warning", "A red blow is coming", "iron scraped once"), ("ready", "Grip before a heavy cut", ""),
        ("dodge", "Dodge", ""), ("clean_dodge", "Clean dodge", "the air closes, one soft bell"), ("stagger", "Stance broken", ""), ("fall", "Fall", ""), ("ko", "The end", "one drum, one far bell"),
        ("draw", "Draw", "a real katana"), ("sheathe", "Sheathe", "a real katana"), ("begin", "The duel begins", "clappers and a drum"), ("heal", "The gourd", "cork, two swallows, breath")]),
    ("The twelve skills", "Three ways, three materials. Falling Leaf: dry leaves and wind. Still Moon: tiny chimes, water, steel. Temple Bell: bronze, rope, the ground.", [
        ("leaf_gather", "Leaves gather", "before Red Gust and Last Fall"), ("leaf_cut", "A cut that takes leaves along", "First Leaf, Scattering Wind"), ("leaf_gust", "Red Gust", ""), ("leaf_storm", "Last Fall", "every leaf comes down"), ("leaf_touch", "Small leaf cuts", ""),
        ("moon_draw", "Light gathers on the blade", "Moonlit Edge, Full Moon"), ("moon_still", "Moon in Water", "he waits"), ("moon_answer", "Moon in Water", "he answers"), ("crescent", "Crescent", ""), ("sliver", "A sliver of light", "each light blow of Moonlit Edge"), ("moonlight", "Full Moon", "the light comes down the line"), ("moon_hit", "Light meets him", ""),
        ("bell_rope", "The beam is drawn back", "before every bell skill"), ("toll", "First Toll", ""), ("bell_fall", "Falling Bell", ""), ("ground_echo", "Long Echo", "runs along the ground"), ("bell_ring", "The 108th Bell", "three strokes, each larger"), ("bell_hit", "The ring meets him", ""),
        ("mark", "Open, Break, Close", "three strokes on wood, one step higher each"), ("refuse", "Not enough gauge", "")]),
    ("The fighting styles", "What an armor does in the fight, in one sound.", [
        ("leaf_count", "Red Maple: one leaf more", "five, rising"), ("full_red", "Red Maple: full red", ""), ("blind", "Heron: gone from sight", ""), ("grudge", "Moon Bear: wins back what is his", ""), ("blood", "Bare: pays with himself", ""), ("tide", "Night Tide: draws back", "")]),
    ("What the blow meets on him", "Laid over the hit, so that every armor answers in its own voice.", [
        ("on_lacquer", "Lacquered plates", "Red Maple; quietly also his one shoulder guard"), ("on_bronze", "Bronze", "Temple Bell"), ("on_straw", "Straw and fur", "Moon Bear"), ("on_paper", "Paper", "Paper Names")]),
    ("His steps", "Each step is three layers: the ground, his sole, his clothes. So no two are alike.", [
        ("step_earth", "Earth", "village, path"), ("step_leaves", "Leaves", "over the earth"), ("step_stone", "Stone", "stairs, paving"), ("step_yard", "Ash and gravel", "the yard"), ("step_wood", "Wood", "not used on this map yet"),
        ("sole_straw", "Straw sandals", ""), ("sole_boot", "Straw boots", "Moon Bear"), ("sole_iron", "Heavy armor", "the ground takes the weight"), ("sole_bare", "Bare, soft socks", ""), ("step_ganzo", "Ganzo's step", "")]),
    ("What he wears", "Moves with every step, louder when he runs.", [
        ("wear_cloth", "Cloth", ""), ("wear_lacquer", "Lacquered plates", "Red Maple"), ("wear_bronze", "Bronze plates", "Temple Bell"), ("wear_straw", "Straw and fur", "Moon Bear"), ("wear_paper", "Paper coat", "Paper Names"), ("rattle", "Sword in its scabbard", ""), ("gourd", "The gourd", "")]),
    ("Voices", "Real men. Ganzo is one actor, only cut. The ronin's groans are only cut too, his efforts are lowered.", [
        ("ronin_effort", "Ronin, light effort", "through closed teeth"), ("ronin_strong", "Ronin, heavy effort", ""), ("ronin_hurt", "Ronin is hit", ""), ("ronin_down", "Ronin falls", ""),
        ("breath_run", "Breath, sprinting", "quicker and louder the emptier he is"), ("breath_dry", "Out of breath", ""), ("breath_back", "It comes back", ""), ("second_wind", "Second wind", "Red Maple"),
        ("ganzo_effort", "Ganzo, effort", ""), ("ganzo_strong", "Ganzo, great effort", ""), ("ganzo_hurt", "Ganzo is hit", ""), ("ganzo_roar", "Ganzo before Earthbreaker", ""), ("ganzo_scoff", "Ganzo breathes out", "instead of a laugh, when they stand opposite each other"), ("ganzo_down", "Ganzo falls", "")]),
    ("The villagers and the animals", "They keep to their work, and each stroke falls exactly when you see it.", [
        ("broom", "The woman sweeps", ""), ("hoe", "The farmer's hoe", ""), ("pipe", "The old man draws on his pipe", ""), ("old_cough", "The old man coughs", ""), ("dog", "A dog, far off", ""), ("dog_snuffle", "The shiba snuffles", ""), ("deer_run", "A deer flees", "")]),
    ("The land", "Single sounds, placed around him. The wind rises and falls for the whole map, and then leaves, cloth and bamboo answer.", [
        ("bird", "Birds", ""), ("crow", "Crows", ""), ("bamboo", "Bamboo knocks", "first bend of the path"), ("tree", "A cedar leans", ""), ("gust", "A gust through leaves", ""), ("flap", "Washing, door cloths, banners", ""), ("house", "Old timber", ""), ("life", "Somebody works behind the houses", ""), ("far_bell", "A temple beyond the mountains", "every two or three minutes")]),
    ("What never stops", "They fade into each other as he walks. Here you hear the first 14 seconds of each.", [
        ("air_village", "Village", ""), ("air_forest", "Forest", ""), ("air_yard", "The ruined yard", "something sings in the broken wall"), ("insects", "Crickets", ""), ("fire", "Ganzo's fire", ""), ("calm", "The calm look", "a held breath")]),
    ("Menus", "Wood, paper, brush. No beeps.", [
        ("select", "Move", ""), ("confirm", "Confirm", ""), ("back", "Back", ""), ("open", "Open", ""), ("close", "Close", ""), ("page", "Turn a page", ""), ("brush", "Brush stroke", ""), ("dress", "He changes clothes", ""), ("pause", "The calm look opens", ""), ("release", "Time returns", "")]),
]
# What he judged on December 26: changed sounds first on the page, old beside new, with his words
ROUND = [
    ("Ganzo", "You said: a giant, not a human. Now one real actor with a deep voice, only cut, no pitch change at all. Before, several different voices were pushed down.", [
        ("ganzo_effort", "ganzo_effort", "Effort"), ("ganzo_strong", "ganzo_strong", "Great effort"), ("ganzo_hurt", "ganzo_hurt", "He is hit"), ("ganzo_roar", "ganzo_roar", "Before Earthbreaker"), ("ganzo_down", "ganzo_down", "He falls"), ("ganzo_laugh", "ganzo_scoff", "Laugh: gone. He only breathes out")]),
    ("The ronin", "Your 2 and 3 are untouched: they are now 1 and 2. 3 and 4 are the same two, a hair lower. All others are gone. His pain is a real hoarse groan: 1 and 2 only cut, 3 and 4 the same two half a tone step away.", [
        ("ronin_effort", "ronin_effort", "Light effort"), ("ronin_strong", "ronin_strong", "Heavy effort"), ("ronin_hurt", "ronin_hurt", "He is hit"), ("ronin_down", "ronin_down", "He falls"),
        ("hit", "hit", "Blade on a body: only recordings now"), ("crush", "crush", "Club on a body"), ("hit_heavy", "hit_heavy", "Heavy blow on a body")]),
    ("Light", "You said: a synthesizer. Every built tone is out of this family. Now: hundreds of tiny real chimes, air on a real katana, real water.", [
        ("moon_draw", "moon_draw", "Light gathers on the blade"), ("crescent", "crescent", "Crescent"), ("sliver", "sliver", "Sliver of light"), ("moonlight", "moonlight", "Full Moon"), ("moon_still", "moon_still", "Moon in Water, he waits"), ("moon_answer", "moon_answer", "Moon in Water, he answers"), ("moon_hit", "moon_hit", "Light meets him"), ("mark", "mark", "Open, Break, Close")]),
    ("Leaves", "You said: so much more than leaves. Now only leaves: no wind noise, no rumble, no tones.", [
        ("leaf_storm", "leaf_storm", "Last Fall"), ("leaf_gust", "leaf_gust", "Red Gust"), ("leaf_gather", "leaf_gather", "Leaves gather"), ("leaf_cut", "leaf_cut", "Leaves go with the blade"), ("leaf_touch", "leaf_touch", "Leaves strike him"), ("leaf_count", "leaf_count", "Red Maple: one leaf more"), ("full_red", "full_red", "Red Maple: full red"), ("second_wind", "second_wind", "Red Maple: second wind on the road")]),
    ("Crows", "You said: a cow. It was one crow, made lower and full of echo. All of it is out, and so is the one that was a man imitating a crow. Now two real ravens and a real flock.", [("crow", "crow", "Crows")]),
    ("Bronze, and everything that is heard all the time", "You said: it bothers from the first second. Now dark, soft, quieter, and only every few steps. Judge it in the 40 second walk above, not one by one.", [
        ("wear_bronze", "wear_bronze", "Bronze plates"), ("on_bronze", "on_bronze", "A blow on bronze"), ("wear_lacquer", "wear_lacquer", "Lacquered plates"), ("sole_iron", "sole_iron", "Heavy step"), ("wear_cloth", "wear_cloth", "Cloth"), ("wear_straw", "wear_straw", "Straw and fur"), ("wear_paper", "wear_paper", "Paper"), ("rattle", "rattle", "Sword in its scabbard"), ("step_leaves", "step_leaves", "Step in leaves")]),
]
# Where I was unsure: [title, [[letter and words, in the game now?], ...]]; the files are made by alternatives.py
CHOICES = [
    ("Ronin is hit", [("A", "a real hoarse groan of another man, not processed", True), ("B", "the very man of your 2 and 3, slightly lowered like them", False)]),
    ("Instead of Ganzo's laugh", [("A", "a short breath out", True), ("B", "a low hmm", False), ("C", "a real short laugh, untouched", False)]),
    ("Light gathers on the blade", [("A", "tiny chimes and air on steel", True), ("B", "only steel and air", False), ("C", "only chimes, slower and further away", False)]),
    ("Bronze plates", [("A", "soft, a little metal", True), ("B", "darker, almost only a knock", False), ("C", "rings a little longer", False)]),
]

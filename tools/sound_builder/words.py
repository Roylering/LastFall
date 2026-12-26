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
    ("The twelve skills", "Three ways, three materials. Falling Leaf: dry leaves and wind. Still Moon: glass, water, air. Temple Bell: bronze, rope, the ground.", [
        ("leaf_gather", "Leaves gather", "before Red Gust and Last Fall"), ("leaf_cut", "A cut that takes leaves along", "First Leaf, Scattering Wind"), ("leaf_gust", "Red Gust", ""), ("leaf_storm", "Last Fall", "every leaf comes down"), ("leaf_touch", "Small leaf cuts", ""),
        ("moon_draw", "Light gathers on the blade", "Moonlit Edge, Full Moon"), ("moon_still", "Moon in Water", "he waits"), ("moon_answer", "Moon in Water", "he answers"), ("crescent", "Crescent", ""), ("sliver", "A sliver of light", "each light blow of Moonlit Edge"), ("moonlight", "Full Moon", "the light comes down the line"), ("moon_hit", "Light meets him", ""),
        ("bell_rope", "The beam is drawn back", "before every bell skill"), ("toll", "First Toll", ""), ("bell_fall", "Falling Bell", ""), ("ground_echo", "Long Echo", "runs along the ground"), ("bell_ring", "The 108th Bell", "three strokes, each larger"), ("bell_hit", "The ring meets him", ""),
        ("mark", "Open, Break, Close", "three small strokes, one step higher each"), ("refuse", "Not enough gauge", "")]),
    ("The fighting styles", "What an armor does in the fight, in one sound.", [
        ("leaf_count", "Red Maple: one leaf more", "five, rising"), ("full_red", "Red Maple: full red", ""), ("blind", "Heron: gone from sight", ""), ("grudge", "Moon Bear: wins back what is his", ""), ("blood", "Bare: pays with himself", ""), ("tide", "Night Tide: draws back", "")]),
    ("What the blow meets on him", "Laid over the hit, so that every armor answers in its own voice.", [
        ("on_lacquer", "Lacquered plates", "Red Maple; quietly also his one shoulder guard"), ("on_bronze", "Bronze", "Temple Bell"), ("on_straw", "Straw and fur", "Moon Bear"), ("on_paper", "Paper", "Paper Names")]),
    ("His steps", "Each step is three layers: the ground, his sole, his clothes. So no two are alike.", [
        ("step_earth", "Earth", "village, path"), ("step_leaves", "Leaves", "over the earth"), ("step_stone", "Stone", "stairs, paving"), ("step_yard", "Ash and gravel", "the yard"), ("step_wood", "Wood", "not used on this map yet"),
        ("sole_straw", "Straw sandals", ""), ("sole_boot", "Straw boots", "Moon Bear"), ("sole_iron", "Heavy armor", "the ground takes the weight"), ("sole_bare", "Bare, soft socks", ""), ("step_ganzo", "Ganzo's step", "")]),
    ("What he wears", "Moves with every step, louder when he runs.", [
        ("wear_cloth", "Cloth", ""), ("wear_lacquer", "Lacquered plates", "Red Maple"), ("wear_bronze", "Bronze plates", "Temple Bell"), ("wear_straw", "Straw and fur", "Moon Bear"), ("wear_paper", "Paper coat", "Paper Names"), ("rattle", "Sword in its scabbard", ""), ("gourd", "The gourd", "")]),
    ("Voices", "Real men's voices, made lower. No voice is computer speech. These need your ear most.", [
        ("ronin_effort", "Ronin, light effort", "through closed teeth"), ("ronin_strong", "Ronin, heavy effort", ""), ("ronin_hurt", "Ronin is hit", ""), ("ronin_down", "Ronin falls", ""),
        ("breath_run", "Breath, sprinting", "quicker and louder the emptier he is"), ("breath_dry", "Out of breath", ""), ("breath_back", "It comes back", ""), ("second_wind", "Second wind", "Red Maple"),
        ("ganzo_effort", "Ganzo, effort", ""), ("ganzo_strong", "Ganzo, great effort", ""), ("ganzo_hurt", "Ganzo is hit", ""), ("ganzo_roar", "Ganzo before Earthbreaker", ""), ("ganzo_laugh", "Ganzo laughs", "when they stand opposite each other"), ("ganzo_breath", "Ganzo breathes", "waiting for use"), ("ganzo_down", "Ganzo falls", "")]),
    ("The villagers and the animals", "They keep to their work, and each stroke falls exactly when you see it.", [
        ("broom", "The woman sweeps", ""), ("hoe", "The farmer's hoe", ""), ("pipe", "The old man draws on his pipe", ""), ("old_cough", "The old man coughs", ""), ("dog", "A dog, far off", ""), ("dog_snuffle", "The shiba snuffles", ""), ("deer_run", "A deer flees", "")]),
    ("The land", "Single sounds, placed around him. The wind rises and falls for the whole map, and then leaves, cloth and bamboo answer.", [
        ("bird", "Birds", ""), ("crow", "Crows", ""), ("bamboo", "Bamboo knocks", "first bend of the path"), ("tree", "A cedar leans", ""), ("gust", "A gust through leaves", ""), ("flap", "Washing, door cloths, banners", ""), ("house", "Old timber", ""), ("life", "Somebody works behind the houses", ""), ("far_bell", "A temple beyond the mountains", "every two or three minutes")]),
    ("What never stops", "They fade into each other as he walks. Here you hear the first 14 seconds of each.", [
        ("air_village", "Village", ""), ("air_forest", "Forest", ""), ("air_yard", "The ruined yard", "something sings in the broken wall"), ("insects", "Crickets", ""), ("fire", "Ganzo's fire", ""), ("calm", "The calm look", "a held breath")]),
    ("Menus", "Wood, paper, brush. No beeps.", [
        ("select", "Move", ""), ("confirm", "Confirm", ""), ("back", "Back", ""), ("open", "Open", ""), ("close", "Close", ""), ("page", "Turn a page", ""), ("brush", "Brush stroke", ""), ("dress", "He changes clothes", ""), ("pause", "The calm look opens", ""), ("release", "Time returns", "")]),
]
UNSURE = [("ganzo_strong", "Are these a giant, or a monster? They must stay human."), ("ganzo_laugh", "Does it sound like laughing at you, or like a cartoon?"), ("ronin_effort", "Does this voice fit a calm man of 38?"),
          ("ronin_hurt", ""), ("parry", "Is this a reward?"), ("moon_draw", "Built, not recorded: light, or a synthesizer?"), ("leaf_storm", "Leaves, or just noise?"), ("bird", "Recorded in the West: do they disturb you as Japanese autumn birds?"), ("crow", ""), ("wear_bronze", "Does it get on your nerves after a minute of walking?"), ("broom", "Bamboo on earth, or just noise?"), ("quake", "Heavy enough? Please use headphones.")]

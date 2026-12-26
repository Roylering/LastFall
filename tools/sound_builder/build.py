"""Builds every sound of the game. python3 build.py [id ...]
Writes game/audio/<group>/<id>_<n>.wav (short) or .ogg (long), game/audio/bank.gd and sources_used.json."""
import json, os, subprocess, sys, re
import numpy as np
import dsp
from dsp import *
from synth import temple_bell, blade, rush, thump, grains, modes

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../game/audio"))
BANK = {}
RECIPES = {}


def sound(id, group, bus, level, **more):
    """level: how loud it is in the game (dB, loudest tenth of a second). near: metres at which it has that level. reach: metres at which it is gone.
    vary: semitones up and down at random. rank: 0 = may be dropped when much is going on, 3 = always heard."""
    def deco(f):
        RECIPES[id] = f
        BANK[id] = {"group": group, "bus": bus, "level": level, **more}
        return f
    return deco


def best(files, n, gap=0.18, on=-26.0, **k):
    """The n strongest takes out of these recordings"""
    t = [y for f in files for y in takes(load(f), gap, on)]
    t.sort(key=lambda y: -loud(y))
    return [trim(y, **k) for y in t[:n]]


def every(pack, pat, **k):
    return [trim(load(f), **k) for f in src(pack, pat)]


def ring(l, i):
    return l[i % len(l)]


KEN = "kenney-impact"
OWL = "sound-effects-pack"
IMP = "medieval-sound-effects-weapon-impacts"
TEX = "medieval-sound-effects-weapon-textures"

# =============================================================== his steps
def soles():
    return [hp(x, 50) for x in every(OWL, r"^(step[1-4]|hard-footstep[134])$", on=-16, off=-45, tail=0.03, most=0.30)]


@sound("step_earth", "steps", "Steps", -25, vary=1.2, near=2.5, reach=24)
def _():
    s, g = soles(), every("fantozzis-footsteps-grasssand-stone", r"Sand", off=-45, most=0.35)
    k = every(KEN, r"footstep_carpet", off=-45, most=0.25)
    return [mix((lp(ring(s, i), 1500), 0, 0.0), (lp(ring(k, i), 2200), -3, 0.002), (bp(ring(g, i), 300, 7000), -7, 0.012)) for i in range(7)]


@sound("step_yard", "steps", "Steps", -24.5, vary=1.2, near=2.5, reach=24)
def _():        # ash, small stones, broken paving
    s, g = soles(), every("42-snow-and-gravel-footsteps", r"_(03|05|08|11|14|17|20|23)$", most=0.45)
    f = every("fantozzis-footsteps-grasssand-stone", r"Sand", on=-14, off=-45, most=0.35)
    return [mix((lp(ring(s, i + 2), 1300), 0), (bp(ring(f, i + 1), 350, 9000), -4, 0.008), (bp(ring(g, i), 700, 9000), -9, 0.015)) for i in range(7)]


@sound("step_stone", "steps", "Steps", -24, vary=1.0, near=2.5, reach=26)
def _():
    s, h = every("fantozzis-footsteps-grasssand-stone", r"Stone", off=-45, most=0.30), soles()
    return [bell(mix((ring(s, i), 0), (lp(ring(h, i), 900), -4)), 2800, -3) for i in range(6)]


@sound("step_wood", "steps", "Steps", -24, vary=1.0, near=2.5, reach=26)
def _():
    a, b = every(KEN, r"footstep_wood", off=-45, most=0.3), every("100-cc0-sfx-2", r"footstep_wood", off=-45, most=0.3)
    return [mix((ring(b, i), 0), (ring(a, i), -2)) for i in range(5)]


@sound("step_leaves", "steps", "Steps", -26, vary=1.5, near=2.5, reach=22)
def _():        # laid over the ground sound where leaves lie
    r = every("20-rustles-dry-leaves", r"(09|1[0-9]|20|0[1-3])$", on=-24, most=0.42)
    r = sorted(r, key=lambda y: len(y))[:8]
    return [hp(trim(decay(y, 0.9, 0.12), on=-10), 350) for y in r]


@sound("sole_straw", "steps", "Steps", -31, vary=1.5, near=2.0, reach=12, rank=0)
def _():        # waraji: plaited straw that gives and scuffs
    c = every(OWL, r"grassy?-footstep|gassy", on=-20, most=0.26)
    c += [trim(y, on=-20, most=0.22) for y in takes(load(src(OWL, r"^grass_footsteps$")[0]))]
    return [bp(trim(y, on=-9, most=0.18), 700, 6500) for y in c[:8]]


@sound("sole_boot", "steps", "Steps", -29, vary=1.2, near=2.0, reach=14, rank=0)
def _():        # yukigutsu: thick straw, it creaks and packs together
    c = every(KEN, r"footstep_snow", most=0.32)
    d = every("41-snow-shoe-steps", r"(04|09|15|21|27)$", most=0.4)
    return [bp(mix((ring(c, i), 0), (ring(d, i), -7, 0.02)), 150, 4200) for i in range(5)]


@sound("sole_iron", "steps", "Steps", -25, vary=0.8, near=2.5, reach=20, rank=0)
def _():        # heavy armor: the ground takes a man and thirty kilograms
    a, m = every(KEN, r"impact_soft_heavy", off=-40, most=0.35), every("footsteps-leather-cloth-armor", r"step_metal", most=0.25)
    return [mix((lp(ring(a, i), 260), 0), (bp(ring(m, i), 900, 6000), -10, 0.02)) for i in range(5)]


@sound("sole_bare", "steps", "Steps", -31, vary=1.2, near=2.0, reach=10, rank=0)
def _():
    a = every(KEN, r"footstep_carpet", most=0.16)
    b = every("37-hitspunches", r"hit(03|06|12|15|22)", on=-20, most=0.12)
    return [bp(mix((ring(a, i), 0), (ring(b, i), -9)), 200, 3200) for i in range(5)]


# =============================================================== what he wears
@sound("wear_cloth", "gear", "Steps", -33, vary=2.0, near=2.0, reach=12, rank=0)
def _():
    c = every("50-rpg-sound-effects", r"^cloth[1-4]$", most=0.45) + every("rpg-sound-pack", r"^cloth(-heavy)?$", most=0.4)
    big = load(src(OWL, r"blanket-movement-5$")[0])
    c += [trim(big[int(a * SR):int((a + 0.5) * SR)], most=0.45) for a in (1.9, 2.6, 3.4)]
    return [fade(bp(y, 250, 9000), 0.03, 0.12) for y in c]


@sound("wear_lacquer", "gear", "Steps", -31, vary=1.5, near=2.0, reach=14, rank=0)
def _():        # small lacquered plates on silk cords: dry, wooden, many
    w = every("100-cc0-metal-and-wood-sfx", r"wood_misc_0[1-8]|wood_hit_0[5-9]", most=0.22)
    a = every("rpg-sound-pack", r"^armor-light$", most=0.4) + every("rpg-sound-pack", r"^chainmail[12]$", most=0.4)
    r = np.random.default_rng(3)
    out = []
    for i in range(6):
        p = [(hp(pitch(ring(w, i * 3 + k), r.uniform(5, 10)), 900), -r.uniform(2, 11), r.uniform(0, 0.16)) for k in range(6)]
        out.append(bp(mix(*p, (hp(ring(a, i), 700), -6, 0.01)), 600, 8500))
    return out


@sound("wear_bronze", "gear", "Steps", -29, vary=1.0, near=2.5, reach=18, rank=0)
def _():        # Temple Bell: thick bronze plates knock softly, and hum a little
    k = every("metal-impact-sounds", r"bong1|clink2|clink3|thud", most=0.5)
    r = np.random.default_rng(5)
    out = []
    for i in range(6):
        f = [311, 349, 415, 466, 370, 330][i]
        hum = modes([[f, 1, .7, 3], [f * 2.02, .6, .45, 4], [f * 2.71, .5, .3, 0], [f * 4.1, .3, .16, 0], [f * 6.3, .2, .09, 0]], 0.7, 2500, i)
        out.append(mix((hum, 0), (bp(ring(k, i), 300, 5000), -5), (hum * 0.7, -9, r.uniform(0.07, 0.14))))
    return out


@sound("wear_straw", "gear", "Steps", -32, vary=2.0, near=2.0, reach=12, rank=0)
def _():        # Moon Bear: fur over straw
    r = every("20-rustles-dry-leaves", r"(04|07|09|10|1[1-9])$", most=0.5)
    return [fade(bp(decay(y, 0.8, 0.15), 250, 3800), 0.04, 0.15) for y in r[:6]]


@sound("wear_paper", "gear", "Steps", -31, vary=1.5, near=2.0, reach=14, rank=0)
def _():        # Paper Names: oiled letters
    p = every("various-paper-sound-effects", r"(?i)paper_(sound|crushed)", most=0.6) + [trim(y, most=0.4) for y in takes(load(src(OWL, r"^crumples1$")[0]), 0.1)[:3]]
    return [fade(bp(y[:int(0.42 * SR)], 500, 9000), 0.02, 0.15) for y in p[:7]]


@sound("rattle", "gear", "Steps", -36, vary=1.5, near=2.0, reach=10, rank=0)
def _():        # sword in its scabbard: the guard ticks against the wooden mouth
    k = best(src("fantasy-weapons-and-apparel-sfx-library", r"belt-buckle|sheath-squeeze-0[1-3]"), 5, most=0.16)
    c = every("vcsl", r"wood_click_pp_rr[123]", most=0.10)
    return [mix((hp(ring(k, i), 900), 0), (pitch(ring(c, i), 5 + i), -5, 0.01)) for i in range(5)]


@sound("gourd", "gear", "Steps", -35, vary=1.5, near=2.0, reach=8, rank=0)
def _():
    b = every("liquid-bottle-drink-set", r"bottle-shake-0[1-5]", most=0.5)
    return [bp(pitch(y, -4), 200, 2600) for y in b]


# =============================================================== the duel: swings
@sound("swing_light", "duel", "Fight", -23, vary=1.0, near=4, reach=40)
def _():        # a katana: narrow, high, over at once
    k = best(src(TEX, r"^Katana Swing$"), 6, on=-22, most=0.30)
    s = every("swishes-sound-pack", r"swish-(1|2|3|4|9|12)$", most=0.25)
    out = []
    for i in range(6):
        at = 0.085 + 0.004 * i
        r = rush(0.27, at, 700, 4200 + 300 * i, 20 + i, 2.6)
        a, b = hp(ring(k, i), 180), hp(ring(s, i), 250)
        out.append(mix((r, 0), (a, -2, max(at - np.argmax(env(a)) / SR, 0)), (b, -5, max(at - np.argmax(env(b)) / SR, 0))))
    return out


@sound("swing_heavy", "duel", "Fight", -20, vary=0.8, near=4, reach=45)
def _():        # both hands, whole body
    k = best(src(TEX, r"^(Spear|Axe|Sabre) Swing$"), 5, on=-22, most=0.45)
    out = []
    for i in range(5):
        r = rush(0.42, 0.15, 380, 3000 + 250 * i, 40 + i, 2.3, 0.5)
        a = hp(ring(k, i), 110)
        out.append(mix((r, 0), (a, -2, max(0.15 - np.argmax(env(a)) / SR, 0)), (hp(blade(2900 + 90 * i, 0.5, i, 0.35), 2000), -17, 0.13)))
    return out


@sound("swing_club", "duel", "Fight", -17.5, vary=0.8, near=5, reach=50)
def _():        # iron as long as a man: the air groans before it hisses
    b = every("swish-bamboo-stick-weapon-swhoshes", r"swosh-(06|12|18|36|42)$")
    out = []
    for i in range(5):
        r = rush(0.62, 0.26, 130, 900 + 80 * i, 60 + i, 1.9, 0.8)
        h = rush(0.50, 0.24, 500, 2400, 70 + i, 2.6)
        a = pitch(ring(b, i), -7)
        a = one(trim(a, on=-20, most=0.6), 0.02, 0.25)
        out.append(mix((r, 0), (h, -9, 0.02), (a, -4, max(0.26 - np.argmax(env(a)) / SR, 0))))
    return out


@sound("swing_foot", "duel", "Fight", -22, vary=1.0, near=4, reach=35)
def _():
    c = every("rpg-sound-pack", r"^cloth-heavy$", most=0.4)
    return [mix((rush(0.36, 0.14, 200, 1100, 80 + i, 2.0, 0.6), 0), (pitch(c[0], -3 + i), -4, 0.03)) for i in range(3)]


# =============================================================== the duel: blade in and out
@sound("draw", "duel", "Fight", -18, vary=0.4, near=4, reach=40, rank=2)
def _():
    d = best(src(TEX, r"^Katana Draw Fast$"), 3, on=-24, most=0.9)
    return [outside(mix((hp(y, 160), 0), (hp(blade(2650 + 120 * i, 1.5, i, 1.3), 1500), -11, np.argmax(env(y)) / SR)), -26) for i, y in enumerate(d)]


@sound("sheathe", "duel", "Fight", -20, vary=0.4, near=4, reach=30, rank=2)
def _():        # slides home, then the small wooden click of the guard
    d = best(src(TEX, r"^Katana Sheath Fast$"), 3, on=-24, most=0.8)
    c = every("vcsl", r"wood_click3_vl[12]|claves_mp", most=0.12)
    return [mix((hp(y, 160), 0), (pitch(ring(c, i), -3), -3, len(y) / SR * 0.72)) for i, y in enumerate(d)]


@sound("ready", "duel", "Fight", -27, vary=0.6, near=3, reach=25)
def _():        # the grip closes, the blade turns: before a heavy cut
    k = best(src("fantasy-weapons-and-apparel-sfx-library", r"quiver-leather-squeeze-(03|06|14)|sheath-squeeze-0[45]"), 4, most=0.3)
    return [mix((hp(y, 250), 0), (hp(blade(3300 + 100 * i, 0.5, 9 + i, 0.5), 2500), -13, 0.05)) for i, y in enumerate(k)]


# =============================================================== the duel: blows
def bodies(n, lo=60.0):
    a = every(KEN, r"impact_soft_heavy", off=-40, most=0.4)
    p = best(src("37-hitspunches", r"hit(0[1-9]|1[0-9]|28)"), 8, most=0.35)
    return [mix((ring(a, i), 0), (lp(ring(p, i), 1800), -2, 0.002), (thump(lo + 3 * i, 0.32, 1.6, i, 0.22), -2)) for i in range(n)]


@sound("hit", "duel", "Fight", -17, vary=0.8, near=5, reach=50, rank=2)
def _():        # the blade bites through cloth into the man
    w = best(src("40-wet-towel-clubpoundhitattack-sounds", r"-(0[1-9]|1[0-9]|2[0-9])$"), 7, most=0.30)
    c = best(src("50-rpg-sound-effects", r"^(knifeSlice2?|chop)$") + src(TEX, r"^Dagger Sheath Fast$"), 7, most=0.22)
    b = bodies(6)
    return [mix((hp(decay(ring(w, i), 0.35), 200), 0), (hp(ring(c, i), 1200), -4, 0.0), (b[i], -3), (rush(0.16, 0.015, 900, 5200, i, 1.2), -9, 0.0)) for i in range(6)]


@sound("hit_heavy", "duel", "Fight", -13, vary=0.6, near=6, reach=60, rank=3)
def _():
    w = best(src("12-wet-towel-hittingfallingpunching-floor-sounds", r"") + src("40-wet-towel-clubpoundhitattack-sounds", r"-(3[0-9]|40)$"), 5, most=0.45)
    k = best(src("deep-bone-crackbreak-sfx", r"Break (2|4|6|9)$"), 5, most=0.30)
    b = bodies(5, 50)
    return [outside(warm(mix((hp(ring(w, i), 120), 0), (bp(ring(k, i), 250, 6000), -7, 0.012), (b[i], 0), (rush(0.2, 0.02, 700, 4500, 7 + i, 1.2), -8)), 1.8), -24) for i in range(5)]


@sound("crush", "duel", "Fight", -14, vary=0.6, near=6, reach=60, rank=3)
def _():        # Ganzo's iron meets a body: no edge, all weight
    p = best(src("37-hitspunches", r"hit(1[0-9]|2[0-9]|3[0-7])"), 5, most=0.4)
    m = best(src(IMP, r"^Mace Spear Haft$"), 5, most=0.25)
    b = bodies(5, 46)
    return [warm(mix((lp(ring(p, i), 3500), 0), (b[i], 1), (bp(pitch(ring(m, i), -8), 200, 3500), -8), (thump(41, 0.5, 2.0, i, 0.4), -1)), 1.7) for i in range(5)]


# What the blow meets on him, laid over hit and crush
@sound("on_lacquer", "duel", "Fight", -17, vary=1.0, near=5, reach=45, rank=1)
def _():
    w = best(src("wood-and-metal-sound-effects-volume-2", r"^wood(3|5|7|9|11|13)$") + src(KEN, r"impact_plank_medium"), 6, most=0.3)
    m = best(src("20-sword-sound-effects-attacks-and-clashes", r"clash.*[1-6]$"), 5, most=0.3)
    a = every("rpg-sound-pack", r"^armor-light$", most=0.4)
    return [mix((hp(ring(w, i), 250), 0), (hp(ring(m, i), 1200), -8), (hp(pitch(a[0], i - 2), 800), -7, 0.03)) for i in range(5)]


@sound("on_bronze", "duel", "Fight", -14, vary=0.7, near=6, reach=60, rank=2)
def _():        # the bell on his chest answers
    b = best(src("33-metal-clang-sounds-cast-iron-pans", r""), 5, most=0.8)
    out = []
    for i in range(5):
        f = [196, 208, 185, 220, 175][i]
        r = modes([[f, 1, 2.2, 1.3], [f * 1.63, .7, 1.5, 2.1], [f * 2.05, .8, 1.2, 1.6], [f * 2.66, .55, .8, 3], [f * 3.4, .4, .5, 0], [f * 5.1, .3, .3, 0], [f * 7.7, .2, .15, 0]], 1.8, 1800, i)
        out.append(outside(mix((r, 0), (bp(pitch(ring(b, i), -5), 180, 5000), -5)), -24))
    return out


@sound("on_straw", "duel", "Fight", -19, vary=1.2, near=4, reach=30, rank=1)
def _():
    r, k = every("20-rustles-dry-leaves", r"(09|13|16|18|10)$", on=-20, most=0.35), every(KEN, r"impact_soft_medium", most=0.3)
    return [mix((bp(ring(r, i), 300, 5000), 0), (ring(k, i), 0)) for i in range(4)]


@sound("on_paper", "duel", "Fight", -18, vary=1.0, near=4, reach=30, rank=1)
def _():        # torn letters
    p = every("various-paper-sound-effects", r"(?i)ripped|crushed", on=-20, most=0.6)
    f = [y[:int(.4 * SR)] for y in p]
    return [hp(fade(pitch(trim(ring(f, i), on=-10), [0, -2, 2, 1][i]), 0.001, 0.12), 400) for i in range(4)]


# =============================================================== the duel: iron on steel
def steel(n, pat=r"Katana.*Blade|Blade.*Katana"):
    return [one(y) for y in best([f for f in src(IMP, pat) if "Mace" not in f and "Haft" not in f and "Hilt" not in f], n, gap=0.25, most=0.5)]


def iron(n):
    return [one(y, 0.02, 0.22) for y in best(src(IMP, r"^Mace (Katana|Norse Sword|Sabre|Seax) Blade$"), n, gap=0.25, most=0.5)]


@sound("guard", "duel", "Fight", -15.5, vary=0.7, near=5, reach=55, rank=2)
def _():        # the club lands on his flat blade: short, choked, it goes into the arms
    m, b = iron(12), bodies(6, 58)
    o = []
    for i in range(6):
        k = decay(hp(pitch(ring(m, i), -4), 250), 0.35)
        low = decay(bp(pitch(ring(m, i + 6), -14), 150, 2500), 0.3)
        o.append(warm(mix((bell(k, 5200, -5), 0), (low, -2), (b[i], -4)), 1.5))
    return o


@sound("guard_iron", "duel", "Fight", -16, vary=0.8, near=5, reach=55, rank=2)
def _():        # his blade glances off Ganzo's club
    m, d = iron(12), every("vcsl", r"BrakeDrum[12]_Hammer[123]?_v3_rr1_Mid|BrakeDrum2_Hammer1_v[23]_rr1", most=0.5)
    return [mix((hp(ring(m, i * 2), 300), 0), (decay(pitch(ring(d, i), -9 + i), 0.5), -7), (thump(70, 0.2, 1.4, i, 0.12), -8)) for i in range(5)]


PENTA = [0, 3, 5, 7]            # each parry a different step of one scale, so that several in a row never clash


@sound("parry", "duel", "Fight", -8.5, vary=0.0, near=8, reach=90, rank=3)
def _():        # the best sound in the game: a hard bright strike, then the blade sings and the yard answers
    s, m, a = steel(8), iron(6), every("vcsl", r"Anvil_Hit2_v[23]_rr1_Mid|Anvil_Hit1_v3_rr1_Mid|Anvil_Hit3_v3", most=1.4)
    g = every("vcsl", r"^gong_mf$")[0]
    out = []
    for i in range(4):
        f = 1244.5 * 2 ** (PENTA[i] / 12)          # E flat 6 and up
        sing = blade(f, 3.2, 30 + i, 3.4)
        glass = modes([[f * 2, .6, 2.6, 2.2], [f * 3, .35, 1.6, 3.1], [f * 4.02, .2, .9, 0]], 2.6, 9000, i)
        an = pitch(ring(a, i), PENTA[i] - 1)
        deep = decay(lp(pitch(g[:int(2.5 * SR)], -3 + PENTA[i]), 700), 1.6)
        y = mix((hp(ring(s, i), 500), 0), (hp(ring(s, i + 4), 1500), -3, 0.004), (bp(pitch(ring(m, i), -5), 200, 4000), -4),
                (hp(an, 900), -8), (sing, -5, 0.001), (glass, -10.5, 0.004), (thump(55, 0.40, 2.2, i, 0.30), -4), (deep, -11, 0.01), (hp(grains(0.26, 160, 5000, 14000, i, (0.4, 2), lambda t: np.exp(-t * 11)), 4000), -19, 0.01))
        out.append(outside(y, -17, "yard"))
    return out


@sound("deflect", "duel", "Fight", -12, vary=0.3, near=6, reach=70, rank=3)
def _():        # the same strike, but he keeps coming: it slides away instead of ringing out
    s, m = steel(12), iron(6)
    sc = best(src("fantasy-weapons-and-apparel-sfx-library", r"sword-thermos-scrape|sword-table-leg-scrape-0[234]"), 4, most=0.45)
    out = []
    for i in range(4):
        f = 1244.5 * 2 ** (PENTA[i] / 12)
        y = mix((hp(ring(s, i + 2), 400), 0), (bp(pitch(ring(m, i + 1), -4), 200, 5000), -3), (hp(fade(ring(sc, i), 0.01, 0.2), 900), -9, 0.03), (blade(f, 0.9, 50 + i, 0.7), -12), (thump(60, 0.25, 1.8, i, 0.18), -7))
        out.append(outside(y, -22))
    return out


# =============================================================== the duel: feet, falls, breaks
@sound("dodge", "duel", "Fight", -24, vary=1.0, near=3, reach=25, rank=1)
def _():
    c, f = every("50-rpg-sound-effects", r"^cloth[1-4]$", most=0.4), every("fantozzis-footsteps-grasssand-stone", r"Sand", most=0.35)
    return [mix((bp(ring(f, i), 250, 6000), 0), (pitch(ring(c, i), -1), -1, 0.02), (rush(0.34, 0.11, 300, 1500, 90 + i, 1.8), -4, 0.02), (f[(i + 3) % len(f)] * 0.8, -6, 0.27)) for i in range(4)]


@sound("clean_dodge", "duel", "Fight", -17, vary=0.0, near=6, reach=50, rank=3)
def _():        # the blow goes past his ear: the air closes, one soft bell in it
    g = every("vcsl", r"^HB_[13]$", most=1.4)
    return [outside(mix((rush(0.55, 0.17, 260, 2600, 100 + i, 2.0, 0.4), 0), (rush(0.5, 0.33, 900, 260, 110 + i, 1.5), -7, 0.05), (pitch(ring(g, i), -7 + 2 * i), -8, 0.16)), -20) for i in range(3)]


@sound("stagger", "duel", "Fight", -12, vary=0.3, near=6, reach=60, rank=3)
def _():        # the stance breaks: a deep drum, and iron that loses its hold
    d = every("vcsl", r"BDrumNew_hit_v[57]_rr[12]_Sum", most=1.6)
    k = every("35-wooden-crackshitsdestructions", r"crack(0[1-9]|10)", on=-20, most=0.5)
    m = best(src("27-metal-audio-samples-sfx", r"dull_metal_collision_(02|07|10|13)"), 4, most=0.6)
    return [outside(mix((d[i], 0), (hp(k[i], 250), -8, 0.01), (bp(m[i], 250, 5000), -12, 0.05)), -20) for i in range(3)]


@sound("fall", "duel", "Fight", -16, vary=0.5, near=5, reach=45, rank=2)
def _():        # knee, then the body, then what he carries
    w, b, a = every("12-wet-towel-hittingfallingpunching-floor-sounds", r"0[1-6]$", most=0.5), bodies(6, 48), every("rpg-sound-pack", r"^(armor-light|cloth-heavy|chainmail2)$", most=0.45)
    return [mix((b[i], -5), (lp(ring(w, i), 1600), -3, 0.24), (b[i + 3], 0, 0.25), (ring(a, i), -8, 0.30), (hp(ring(a, i + 1), 600), -13, 0.48)) for i in range(3)]


@sound("club_ground", "duel", "Fight", -13, vary=0.5, near=7, reach=70, rank=2)
def _():
    r = every("breaking-rock", r"") + every("100-cc0-sfx-2", r"stones_0[123]", most=0.7)
    m, b = iron(5), bodies(5, 44)
    out = []
    for i in range(4):
        out.append(outside(warm(mix((b[i], 0), (thump(38, 0.6, 2.2, i, 0.45), 0), (bp(pitch(ring(m, i), -12), 150, 2600), -8), (hp(ring(r, i), 200), -6, 0.012), (grains(0.8, 130, 700, 7000, i, (1, 6), lambda t: np.exp(-t * 5)), -14, 0.03)), 1.6), -21))
    return out


@sound("quake", "duel", "Fight", -9.5, vary=0.0, near=10, reach=100, rank=3)
def _():        # Earthbreaker: the yard itself is struck
    d = every("vcsl", r"BDrumNew_hit_v7_rr[12]_Sum", most=3.0)
    e = load(src("earthquake-and-open-sesame", r"shake")[0])
    r = every("35-wooden-crackshitsdestructions", r"impactwood(0[1-9]|1[0-9])", most=1.4)
    b, m = bodies(3, 40), iron(3)
    out = []
    for i in range(2):
        rum = lp(e[int(0.3 * SR):int(2.2 * SR)], 220)
        rum = rum * np.exp(-np.arange(len(rum)) / SR * 2.4)
        out.append(outside(warm(mix((pitch(d[i], -4), 0), (thump(34, 1.1, 2.6, i, 0.9), 0), (b[i], -2), (rum, -6, 0.03), (bp(ring(r, i * 4), 180, 5000), -8, 0.02), (bp(pitch(m[i], -12), 150, 3000), -8),
                                    (grains(1.8, 160, 500, 6500, 5 + i, (1, 9), lambda t: np.exp(-t * 2.4)), -13, 0.12)), 1.8), -18))
    return out


@sound("quake_run", "duel", "Fight", -17, vary=0.4, near=6, reach=60, rank=2)
def _():        # the ring that runs along the ground: 8 metres in one second
    e = load(src("earthquake-and-open-sesame", r"shake")[0])
    out = []
    for i in range(2):
        n = int(1.15 * SR)
        t = np.arange(n) / SR
        s = np.minimum(t / 0.12, 1) * np.clip((1.15 - t) / 0.55, 0, 1)
        out.append(mix((bp(e[int((0.5 + i) * SR):][:n], 45, 420) * s, 0), (grains(1.15, 230, 500, 5500, 15 + i, (1, 6), lambda u: min(u / 0.12, 1) * max(1 - u / 1.15, 0)), -5)))
    return out


@sound("red_warning", "duel", "Fight", -21, vary=0.0, near=8, reach=60, rank=3)
def _():        # a red blow is coming: iron scraped once, and a low breath under it
    g = trim(load(src("vcsl", r"^gong_scrape_mf$")[0]), most=1.1)
    return [mix((bp(pitch(g, -2 + i * 2), 180, 2600), 0), (thump(52, 0.7, 1.05, i, 0.7), -5)) for i in range(2)]


@sound("ko", "duel", "Fight", -10, vary=0.0, near=12, reach=120, rank=3)
def _():        # it is decided. One drum, one far bell
    d = every("vcsl", r"BDrumNew_hit_v7_rr[12]_Sum", most=4.0)
    return [outside(mix((pitch(d[0], -2), 0), (temple_bell(104, 7.5, 3), -9, 0.35)), -16, "far")]


@sound("heal", "duel", "Fight", -21, vary=0.2, near=3, reach=20, rank=2)
def _():        # cork, two swallows, breath
    u, w = every("fantasy-accessory-sfx-library", r"bottle-clay-uncork-0[123]", most=0.25), every("liquid-bottle-drink-set", r"swallow-0[1-3]", most=0.45)
    br = best(src(OWL, r"^breath-male$"), 6, most=0.7)
    return [mix((pitch(u[i], -2), 0), (lp(w[i], 3500), -2, 0.26), (lp(w[(i + 1) % 3], 3500), -4, 0.55), (bp(br[i], 250, 6000), -9, 0.95)) for i in range(3)]


@sound("begin", "duel", "Fight", -13, vary=0.0, near=12, reach=120, rank=3)
def _():        # the duel may start: two hyoshigi strokes and a drum
    c, d = every("vcsl", r"^claves_ff$", most=0.5)[0], every("vcsl", r"BDrumNew_hit_v5_rr1_Sum", most=2.2)[0]
    c = pitch(c, -5)
    return [outside(mix((d, 0, 0.30), (c, -5), (c, -3, 0.30)), -17, "yard")]


# =============================================================== menus: wood, paper, brush
@sound("select", "menu", "Menu", -27, vary=0.5)
def _():
    c = every("vcsl", r"wood_click_pp_rr[123]|wood_click_mp", most=0.12)
    return [lp(pitch(y, -4), 5000) for y in c]


@sound("confirm", "menu", "Menu", -23, vary=0.2)
def _():
    c = every("vcsl", r"wood_click3_vl[12]", most=0.25)
    return [mix((pitch(y, -5), 0), (pitch(y, -5) * 0.6, -6, 0.075)) for y in c]


@sound("back", "menu", "Menu", -28, vary=0.4)
def _():
    c = every("vcsl", r"wood_click_pp_rr[12]", most=0.12)
    return [lp(pitch(y, -9), 3500) for y in c]


@sound("open", "menu", "Menu", -25, vary=0.4)
def _():        # a scroll unrolls
    p = every("50-rpg-sound-effects", r"^book(Flip1|Flip2|Open)$", most=0.6)
    return [hp(y, 220) for y in p]


@sound("close", "menu", "Menu", -26, vary=0.4)
def _():
    p = every("50-rpg-sound-effects", r"^book(Close|Place1|Place2)$", most=0.4)
    return [hp(y, 120) for y in p]


@sound("page", "menu", "Menu", -27, vary=1.0)
def _():
    p = best(src(OWL, r"^paper-sketchbook-page-flips-[12]$"), 5, gap=0.25, most=0.5)
    return [trim(hp(y, 300), on=-16, most=0.42) for y in p]


@sound("brush", "menu", "Menu", -27, vary=0.8)
def _():        # a wet brush drawn over paper: for lines and seals that appear
    out = []
    for i in range(4):
        p = trim(load(src(OWL, r"^pencil-scratch-1$")[0], 1.2 + i * 2.1, 0.5), most=0.42)
        out.append(fade(bp(mix((lp(p, 2600), -3), (rush(0.40, 0.10, 900, 2300, 130 + i, 1.2), 0)), 500, 4200), 0.02, 0.15))
    return out


@sound("dress", "menu", "Menu", -24, vary=0.5)
def _():        # he changes his clothes
    c = [trim(load(src(OWL, r"blanket-movement-%d$" % k)[0]), most=0.9) for k in (4, 6, 3)]
    b = every("fantasy-weapons-and-apparel-sfx-library", r"sheath-(un)?buckle-01", most=0.5)
    return [mix((hp(fade(c[i], 0.03, 0.3), 160), 0), (hp(ring(b, i), 500), -9, 0.35)) for i in range(3)]


@sound("pause", "menu", "Menu", -20, vary=0.0)
def _():        # the calm look opens: one stroke on a small muffled gong, time sinks
    g = every("vcsl", r"^gong_p$", most=2.4)[0]
    return [mix((lp(g, 900), 0), (rush(0.8, 0.10, 700, 160, 5, 1.2), -8))]


@sound("release", "menu", "Menu", -20, vary=0.0)
def _():        # and time comes back
    c = every("vcsl", r"^claves_mf$", most=0.3)[0]
    return [mix((rush(0.34, 0.27, 180, 1500, 6, 1.6), -3), (pitch(c, -6), 0, 0.27))]


# =============================================================== voices: the ronin
def throats(pack, pat, n, f0, size, low=90, slow=1.0, most=0.7):
    v = [trim(load(f), on=-30, off=-38, most=1.2) for f in src(pack, pat)]
    v = [y for y in v if 0.08 < len(y) / SR]
    return [lp(hp(fade(trim(voice(y, f0, size, slow), on=-24, off=-40)[:int(most * SR)], 0.004, 0.09), low), 7500) for y in v[:n]]


@sound("ronin_effort", "voices", "Voices", -25, vary=0.8, near=3, reach=30, rank=1)
def _():        # short, through closed teeth. He does not shout
    return throats("15-vocal-male-strainhurtpainjump-sounds", r"(01|03|04|06|09|11)$", 6, 0.56, 1.12, most=0.32)


@sound("ronin_strong", "voices", "Voices", -21, vary=0.5, near=4, reach=40, rank=2)
def _():
    return throats("male-gruntyelling-sounds", r"^(1yell9|1yell16|3yell4|1yell14)$", 4, 0.62, 1.10, most=0.55)


@sound("ronin_hurt", "voices", "Voices", -20, vary=0.7, near=4, reach=40, rank=2)
def _():
    return throats("15-vocal-male-strainhurtpainjump-sounds", r"(02|05|07|10|13|15)$", 6, 0.58, 1.12, most=0.5)


@sound("ronin_down", "voices", "Voices", -20, vary=0.0, near=4, reach=40, rank=3)
def _():
    return throats("male-gruntyelling-sounds", r"^(yell3|2yell2)$", 2, 0.50, 1.12, slow=1.1, most=1.1)


# =============================================================== voices: Ganzo
@sound("ganzo_effort", "voices", "Voices", -21, vary=0.6, near=6, reach=55, rank=1)
def _():
    return throats("rpg-sound-pack", r"^ogre[1-5]$", 5, 0.95, 1.04, 60, most=0.6)


@sound("ganzo_strong", "voices", "Voices", -19, vary=0.4, near=7, reach=70, rank=2)
def _():
    return throats("male-gruntyelling-sounds", r"^(1yell7|3yell11|yell7|3yell2)$", 4, 0.46, 1.28, 60, 1.1, 1.0)


@sound("ganzo_hurt", "voices", "Voices", -21, vary=0.6, near=6, reach=55, rank=2)
def _():
    return throats("rpg-sound-pack", r"^giant[1-5]$", 5, 0.95, 1.03, 60, most=0.6)


@sound("ganzo_roar", "voices", "Voices", -15.5, vary=0.3, near=8, reach=90, rank=3)
def _():        # before the earth breaks
    r = throats("male-gruntyelling-sounds", r"^(yell5|yell11)$", 2, 0.44, 1.30, 60, 1.05, 1.5)
    return [outside(warm(y, 1.6), -20) for y in r]


@sound("ganzo_laugh", "voices", "Voices", -17, vary=0.3, near=7, reach=60, rank=2)
def _():
    y = trim(load(src(OWL, r"^laugh1$")[0]), most=1.3)
    return [outside(lp(hp(voice(y, f, s, 1.35), 60), 6000), -22) for f, s in ((0.50, 1.25), (0.44, 1.30))]


@sound("ganzo_breath", "voices", "Voices", -29, vary=0.8, near=4, reach=18, rank=0)
def _():
    b = best(src(OWL, r"^breath-male$"), 8, most=1.0)
    return [lp(pitch(y, -5), 3200) for y in b[2:7]]


@sound("ganzo_down", "voices", "Voices", -14, vary=0.0, near=8, reach=70, rank=3)
def _():
    return [outside(y, -21) for y in throats("male-gruntyelling-sounds", r"^(yell13|1yell3)$", 2, 0.45, 1.28, 60, 1.25, 1.7)]


@sound("step_ganzo", "steps", "Steps", -20, vary=0.8, near=5, reach=40, rank=1)
def _():
    a, g = every(KEN, r"impact_soft_heavy", off=-40, most=0.4), every("42-snow-and-gravel-footsteps", r"_(03|08|14|20|23)$", most=0.45)
    return [mix((lp(ring(a, i), 400), 0), (thump(48 + i, 0.25, 1.5, i, 0.18), -3), (bp(ring(g, i), 400, 6000), -8, 0.02)) for i in range(5)]


# =============================================================== the villagers and the animals
@sound("broom", "people", "Voices", -27, vary=1.0, near=2.5, reach=17, rank=0)
def _():        # bamboo twigs over packed earth: one long stroke
    out = []
    for i in range(5):
        n = int(0.95 * SR)
        t = np.arange(n) / n
        s = np.sin(np.pi * t ** 0.8) ** 1.3
        a = load(src("20-rustles-dry-leaves", r"(04|07|05|13|10)$")[i])
        a = np.tile(a, 3)[:n]
        y = mix((bp(np.random.default_rng(i).normal(size=n), 1500, 7000, 1) * s, 0), (grains(0.95, 320, 1200, 9000, i, (0.6, 3)) * s, 1), (hp(a, 500) * s, -2))
        out.append(fade(y, 0.05, 0.12))
    return out


@sound("hoe", "people", "Voices", -23, vary=1.0, near=3, reach=24, rank=0)
def _():
    d = every("shovel-sound", r"", most=0.4) + every("digging-underground", r"", most=0.4)
    k = every(KEN, r"impact_soft_medium", most=0.3)
    return [mix((ring(k, i), 0), (hp(pitch(ring(d, i), i - 2), 200), -3, 0.004), (grains(0.45, 120, 900, 7000, i, (1, 4), lambda t: np.exp(-t * 8)), -12, 0.06)) for i in range(4)]


@sound("pipe", "people", "Voices", -34, vary=1.0, near=2, reach=9, rank=0)
def _():        # draws on the pipe, lets the smoke go
    b = best(src(OWL, r"^breath-male$"), 9, most=0.9)
    return [bp(y, 500, 3500) for y in b[5:8]]


@sound("old_cough", "people", "Voices", -27, vary=0.6, near=3, reach=20, rank=0)
def _():
    x = load(src("old-man-cough", r"^old-man-cough$")[0])
    return [hp(trim(x[int(a * SR):int(b * SR)]), 90) for a, b in ((0.0, 0.72), (0.72, 1.62), (1.30, 2.05), (2.05, 3.10))]


@sound("dog", "people", "Voices", -27, vary=1.0, near=3, reach=30, rank=0)
def _():
    t = takes(load(src("dog-barking-mono", r"mono")[0]), 0.12, -14)
    return [hp(trim(pitch(t[i], s), most=0.4), 120) for i, s in ((0, 0), (3, 0.5), (0, -0.8), (3, 1.2))]


@sound("dog_snuffle", "people", "Voices", -33, vary=1.5, near=2, reach=9, rank=0)
def _():
    y = trim(load(src("dog-grunt", r"")[0]), most=0.5)
    return [bp(pitch(y, s), 200, 5000) for s in (3, 5, 1)]


@sound("deer_run", "people", "Voices", -23, vary=0.5, near=5, reach=40, rank=1)
def _():        # it starts, leaves fly, hooves on soft ground, gone
    r = every("20-rustles-dry-leaves", r"", on=-24, most=0.45)
    k = every(KEN, r"impact_soft_medium", off=-40, most=0.2)
    out = []
    for j in range(2):
        g = np.random.default_rng(j)
        p, t = [(hp(r[j + 3], 300), 0, 0.0)], 0.12
        for s in range(9):
            for q in (0, 0.075, 0.16, 0.225):
                v = -3 - s * 1.6 + g.uniform(-2, 1)
                p.append((lp(pitch(ring(k, g.integers(9)), 3 + g.uniform(-1, 1)), 900), v, t + q + g.uniform(-.01, .01)))
                if g.uniform() < 0.5:
                    p.append((hp(ring(r, g.integers(20)), 600), v - 7, t + q))
            t += 0.40
        out.append(fade(mix(*p), 0.002, 0.8))
    return out


# =============================================================== the land: single sounds
def birds():
    x = load(src("ambient-bird-sounds", r"")[0])
    y = load(src("bird-chirping-sounds", r"_0|071414")[0])
    t = [z for z in takes(hp(x, 1200), 0.35, -24, least=0.12)] + takes(hp(y, 900), 0.35, -26, least=0.12)
    t = [z for z in t if 0.15 < len(z) / SR < 3.0]
    t.sort(key=lambda z: -loud(z))
    return t


@sound("bird", "land", "World", -28, vary=1.0, near=9, reach=60, rank=0, far=True)
def _():
    return [outside(fade(clean(hp(trim(z, most=1.8), 1300), 14), 0.01, 0.1), -15, "forest", 3) for z in birds()[:10]]


@sound("crow", "land", "World", -28, vary=0.8, near=14, reach=110, rank=0, far=True)
def _():
    a = clean(hp(load(src("crow-caw", r"")[0]), 350), 14, 10)
    b = takes(clean(hp(load(src("crow", r"")[0]), 300), 14, 10), 0.03, -20)
    a, b = fade(trim(a), 0.01, 0.1), [fade(trim(z), 0.01, 0.08) for z in b[:2]]
    r = [mix((a, 0), (pitch(a, -0.4), -1.5, 0.78), (pitch(a, -0.8), -4, 1.60)), mix((b[0], 0), (b[-1], -1, 0.62)), pitch(a, -1.5), mix((pitch(b[-1], -1), 0), (pitch(b[0], -1.3), -1, 0.70), (pitch(b[-1], -1.6), -3, 1.45)), mix((pitch(a, 0.6), 0), (pitch(a, 0.2), -2, 0.85))]
    return [outside(lp(z, 6500), -9, "forest", 4) for z in r]


@sound("bamboo", "land", "World", -28, vary=1.5, near=6, reach=40, rank=0)
def _():        # culms knock against each other in the wind: hollow tubes
    s = every("vcsl", r"LogDrumHi_MedM_v[123]|LogDrumLo_MedM_v[23]", most=0.35)
    r = np.random.default_rng(11)
    out = []
    for i in range(6):
        p = []
        t = 0.0
        for k in range(r.integers(1, 5)):
            f = r.uniform(420, 900)
            tube = modes([[f, 1, .16, 0], [f * 2.9, .5, .07, 0], [f * 5.2, .25, .035, 0]], 0.25, 3500, i * 9 + k)
            p += [(tube, -k * 2.0 - r.uniform(0, 3), t), (hp(pitch(ring(s, k + i), 9), 350), -7 - k * 2.0, t)]
            t += r.uniform(0.07, 0.34)
        out.append(outside(mix(*p), -13, "forest", 5))
    return out


@sound("tree", "land", "World", -31, vary=1.5, near=7, reach=40, rank=0)
def _():        # a cedar leans
    x = load(src("tree-creaking", r"creak$")[0])
    t = [trim(z, most=2.5) for z in takes(x, 0.3, -28, least=0.2)] or [trim(x, most=3.0)]
    t += [pitch(trim(x, most=3.0), -3), pitch(trim(x, most=3.0), 2)]
    return [outside(bp(z, 120, 5000), -14, "forest", 6) for z in t[:4]]


@sound("gust", "land", "World", -29, vary=1.0, near=8, reach=60, rank=0)
def _():        # a gust goes through dry leaves
    r = [load(f) for f in src("20-rustles-dry-leaves", r"(04|07|08|05|06|01)$")]
    out = []
    for i in range(5):
        L = 3.2 + 0.4 * i
        n = int(L * SR)
        s = np.sin(np.pi * np.linspace(0, 1, n) ** 0.7) ** 2
        a = np.tile(fade(ring(r, i), 0.1, 0.1), 8)[:n]
        b = np.tile(fade(ring(r, i + 2), 0.1, 0.1), 8)[int(0.3 * SR):][:n]
        air = bp(np.random.default_rng(i).normal(size=n), 250, 2200, 1)
        out.append(fade(mix((hp(even(a, 120, 0.8), 500) * s, 0), (hp(even(b, 120, 0.8), 900) * s, -3), (air * s ** 1.4, -4)), 0.2, 0.6))
    return out


@sound("flap", "land", "World", -27, vary=1.5, near=5, reach=35, rank=0)
def _():        # washing, door cloths, the torn banners in the yard
    c = [trim(load(src(OWL, r"blanket-movement-%d$" % k)[0]), most=1.0) for k in (2, 4, 6)] + every("rpg-sound-pack", r"^cloth-heavy$", most=0.4)
    w = every("large-wings-flap", r"", most=0.8)
    return [fade(bp(mix((pitch(ring(c, i), -5 + i % 3), 0), (lp(pitch(ring(w, i), -2 - i), 1800), -4, 0.03 * i)), 90, 5000), 0.02, 0.2) for i in range(6)]


@sound("house", "land", "World", -31, vary=2.0, near=5, reach=24, rank=0)
def _():        # old timber settles
    c = every("50-rpg-sound-effects", r"^creak[123]$", most=0.8) + every("100-cc0-metal-and-wood-sfx", r"wood_(squeak|cracking)_0[12]", most=0.6)
    return [outside(lp(pitch(z, -6), 3500), -16, "yard", 7) for z in c[:6]]


@sound("life", "land", "World", -29, vary=1.0, near=20, reach=90, rank=0, far=True)
def _():        # somebody splits wood, somebody sets down a tub, behind the houses
    ch, wc = every("50-rpg-sound-effects", r"^chop$", most=0.4)[0], trim(load(src("woodcutting", r"")[0]), most=1.0)
    k = every("100-cc0-metal-and-wood-sfx", r"wood_(slam|close|hammer)_0[12]", most=0.5)
    r = [mix((pitch(ch, -4), 0), (pitch(ring(k, 0), -3), -6, 0.35)), mix((pitch(ch, -5), 0), (pitch(ch, -4.5), -2, 1.5)), pitch(wc, -3), mix((pitch(k[2], -4), 0), (pitch(k[3], -5), -4, 0.28)), mix(*[(pitch(ring(k, 5), -2 - 0.2 * j), -j * 0.7, 0.42 * j) for j in range(5)])]
    return [outside(lp(z, 2600), -7, "yard", 8) for z in r]


@sound("far_bell", "land", "World", -33, vary=0.0, near=60, reach=300, rank=0, far=True)
def _():        # a temple beyond the mountains, now and then
    return [outside(lp(temple_bell(116, 10, 5), 900), -6, "far", 9)]


# =============================================================== the land: what never stops (stereo, seamless)
def stereo_bed(pack, pat, start, length, lo, hi, cross=4.0):
    x = load(src(pack, pat)[0], start, length + cross, stereo=True)
    return loop(even(bp(x, lo, hi)), cross)


def fit(a, b):
    n = a.shape[1]
    return np.tile(b, (1, n // b.shape[1] + 1))[:, :n]


def layer(a, b, gain):
    return a / np.sqrt((a ** 2).mean()) + fit(a, b) / np.sqrt((b ** 2).mean()) * db(gain)


def noise_wind(length, lo, hi, seed, slow=0.10, howl=None):
    """Wind as the ear knows it: noise that swells and turns its pitch slowly. howl: narrow bands that sing in cracks."""
    r = np.random.default_rng(seed)
    n = int((length + 4) * SR)
    out = []
    t = np.arange(n) / SR
    sw = sum(np.sin(2 * np.pi * slow * k * t * (1 + 0.13 * k) + r.uniform(0, 7)) / k for k in (1, 2, 3, 5))
    sw = (sw - sw.min()) / (sw.max() - sw.min())
    for c in range(2):
        f, tt, Z = signal.stft(r.normal(size=n), SR, nperseg=2048, noverlap=1536)
        s = np.interp(tt, t, np.roll(sw, int(c * 0.35 * SR)))
        if howl:
            G = sum(a * np.exp(-((f[:, None] - h * (0.90 + 0.22 * s[None])) / (h * 0.045)) ** 2) for h, a in howl) * s[None] ** 2.2
        else:
            ctr = lo * (hi / lo) ** (0.25 + 0.5 * s)
            G = np.exp(-(np.log2(np.maximum(f, 15)[:, None] / ctr[None]) / 1.15) ** 2) * (0.35 + 0.65 * s[None] ** 1.5)
        out.append(signal.istft(Z * G, SR, nperseg=2048, noverlap=1536)[1][:n])
    return loop(np.stack(out), 4.0)


@sound("air_village", "beds", "World", -40, loop=True)
def _():        # light wind, birds a long way off
    # The recordings come from a park with a road behind it: everything below 900 Hz is thrown away and blown anew
    w = stereo_bed("park-ambiences", r"wind", 20, 38, 1100, 9000)
    b = stereo_bed("park-ambiences", r"birds", 30, 38, 2200, 9000)
    return [layer(layer(noise_wind(38, 170, 1100, 2, 0.08), w, -7), b, -13)]


@sound("air_forest", "beds", "World", -36, loop=True)
def _():        # wind high in the cedars
    w = noise_wind(44, 900, 3600, 13, 0.11)          # the needles hiss
    n = noise_wind(44, 220, 1300, 3, 0.07)           # the crowns roar
    p = stereo_bed("park-ambiences", r"wind", 90, 44, 1100, 8000)
    return [layer(layer(n, w, -9), p, -8)]


@sound("air_yard", "beds", "World", -35, loop=True)
def _():        # the ruin: low hollow wind, long gaps, something sings in the broken wall
    n = noise_wind(46, 90, 520, 5, 0.055)
    h = noise_wind(46, 0, 0, 6, 0.050, howl=[(262, 1.0), (391, 0.45), (524, 0.18)])
    return [layer(n, h, -8)]


@sound("insects", "beds", "World", -38, loop=True)
def _():        # one or two crickets in the autumn grass
    x = load(src("cricket-sounds", r"090613$")[0], 0, 28, stereo=True)
    return [loop(np.stack([clean(hp(c, 1700), 10) for c in x]), 3.0)]


@sound("fire", "beds", "World", -27, loop=True, near=3, reach=22)
def _():
    f = load(src("fire-crackling", r"fire-1$")[0])
    g = hp(load(src("fireplace-sound-loop", r"")[0], 5, 14), 130)
    snaps = grains(14, 9, 700, 9000, 4, (1, 9))
    y = mix((hp(np.tile(fade(f, 0.05, 0.05), 5)[:14 * SR], 300), 0), (g, 0), (snaps, -6))
    return [loop(y, 2.0)]


@sound("calm", "beds", "Menu", -31, loop=True)
def _():        # the calm look: a held breath, low and wide
    g = trim(load(src("vcsl", r"^gong_p$")[0]), most=14)
    y = noise_wind(9, 70, 260, 8, 0.12)
    m = lp(pitch(g[int(1.5 * SR):int(13.5 * SR)], -5), 420)
    m = m / np.maximum(env(m, 300), env(m, 300).max() * 0.05)
    m = loop(m[:int(13 * SR)][:y.shape[1] + 2 * SR], 2.0)
    return [layer(y, np.stack([m, np.roll(m, 900)]), 2)]


# =============================================================== the twelve skills
# Three ways, three materials. Falling Leaf: dry leaves and wind. Still Moon: glass, water, air. Temple Bell: bronze, rope, the ground.
def leafstorm(length, shape, seed, rate=260):
    """Many leaves in moving air: real rustles, laid over each other, thinned and swelled by shape(0..1)"""
    r = np.random.default_rng(seed)
    n = int(length * SR)
    s = np.array([shape(u) for u in np.linspace(0, 1, 400)])
    s = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, 400), s)
    fs = src("20-rustles-dry-leaves", r"")
    y = np.zeros(n)
    for k in range(5):
        a = pitch(load(fs[r.integers(len(fs))]), r.uniform(-3, 3))
        a = np.roll(np.tile(fade(a, 0.05, 0.05), n // len(a) + 2)[:n], r.integers(n))
        y += a / np.sqrt((a ** 2).mean() + 1e-12) * r.uniform(0.5, 1)
    y = hp(even(y, 60, 0.7), 450)
    return fade(mix((y * s, 0), (grains(length, rate, 1500, 11000, seed, (0.6, 4)) * s, -4)), 0.001, length * 0.22)


def shimmer(length, f0, seed, n=14, peak=0.3, spread=2.4):
    """Light, if it had a sound: many small glasses that wake one after another, all of one chord"""
    r = np.random.default_rng(seed)
    y = np.zeros(int(length * SR))
    chord = [1, 1.5, 2, 2.25, 3, 4, 4.5]
    for k in range(n):
        at = abs(r.normal(peak, 0.16)) * length * 0.7
        f = f0 * chord[r.integers(len(chord))] * r.uniform(0.998, 1.002)
        m = modes([[f, 1, r.uniform(.5, spread), r.uniform(1, 4)], [f * 2.76, .25, .3, 0]], max(length - at, 0.05), 7000, seed * 50 + k)
        i = int(at * SR)
        n_ = min(int(0.03 * SR), len(m))
        m[:n_] *= np.linspace(0, 1, n_)
        y[i:i + len(m)] += (m * r.uniform(0.3, 1))[:len(y) - i]
    return y


def bronze(f0, length, seed, t60=2.6, hard=1700):
    return modes([[f0, 1, t60, 1.0], [f0 * 1.63, .55, t60 * .65, 1.8], [f0 * 2.03, .7, t60 * .55, 1.4], [f0 * 2.61, .5, t60 * .4, 2.6], [f0 * 3.28, .4, t60 * .3, 3], [f0 * 4.05, .3, t60 * .2, 0], [f0 * 5.4, .22, t60 * .12, 0], [f0 * 7.2, .15, t60 * .07, 0]], length, hard, seed)


B2 = dict(near=6, reach=60)


@sound("leaf_gather", "skills", "Fight", -23, vary=0.6, rank=2, **B2)
def _():        # the leaves begin to turn round him
    return [mix((leafstorm(0.95, lambda u: u ** 1.8 * min((1 - u) * 9, 1), 10 + i), 0), (rush(0.95, 0.84, 160, 1400, i, 2.4, 0.4), -2)) for i in range(3)]


@sound("leaf_cut", "skills", "Fight", -20, vary=0.8, rank=2, **B2)
def _():        # a swing that takes leaves with it
    return [mix((leafstorm(0.60, lambda u: np.exp(-((u - 0.27) / 0.16) ** 2) + 0.25 * np.exp(-u * 4), 20 + i, 420), 0), (rush(0.40, 0.15, 500, 3600, 30 + i, 2.3), -2)) for i in range(4)]


@sound("leaf_gust", "skills", "Fight", -14.5, vary=0.5, near=7, reach=70, rank=3)
def _():        # Red Gust: a whole hillside at once
    return [outside(mix((leafstorm(1.35, lambda u: min(u / 0.07, 1) * np.exp(-u * 2.3), 40 + i, 700), 0), (rush(1.35, 0.13, 150, 1700, 50 + i, 1.5, 0.9), 1), (thump(48, 0.5, 1.8, i, 0.4), -4)), -22) for i in range(3)]


@sound("leaf_storm", "skills", "Fight", -14, vary=0.2, near=8, reach=80, rank=3)
def _():        # Last Fall: every leaf comes down, 8 cuts in 1.4 s, then the last one
    out = []
    for i in range(2):
        body = leafstorm(2.4, lambda u: min(u / 0.12, 1) * (1 - 0.35 * u) * np.clip((1 - u) * 2.6, 0, 1), 60 + i, 900)
        out.append(outside(mix((body, 0), (rush(2.4, 0.55, 110, 900, 70 + i, 0.9, 0.9), 0), (bronze(155.6, 2.4, i, 2.0, 700), -13, 0.05)), -20))
    return out


@sound("leaf_touch", "skills", "Fight", -20, vary=1.2, near=5, reach=45, rank=1)
def _():        # one of many small cuts
    c = best(src("50-rpg-sound-effects", r"^(knifeSlice2?|chop)$"), 5, most=0.14)
    return [mix((hp(ring(c, i), 1500), 0), (leafstorm(0.22, lambda u: np.exp(-u * 6), 80 + i, 900), -1), (thump(90, 0.12, 1.4, i, 0.08), -5)) for i in range(6)]


@sound("moon_draw", "skills", "Fight", -23, vary=0.2, rank=2, **B2)
def _():        # light gathers along the blade
    return [mix((shimmer(1.5, 523.25, 3 + i, 16, 0.55), 0), (rush(1.5, 1.1, 300, 5200, 5 + i, 2.6), -6)) for i in range(2)]


@sound("moon_still", "skills", "Fight", -22, vary=0.0, rank=3, **B2)
def _():        # Moon in Water: one drop, and the surface is quiet
    out = []
    for i in range(2):
        t = np.arange(int(0.12 * SR)) / SR
        drop = np.sin(2 * np.pi * np.cumsum(620 + 900 * (t / 0.12) ** 1.6 + 60 * i) / SR) * np.exp(-t * 34) * np.minimum(t / 0.002, 1)
        out.append(outside(mix((drop, 0), (drop * 0.6, -9, 0.16), (shimmer(1.6, 392, 11 + i, 6, 0.1, 2.0), -9, 0.03), (lp(modes([[98, 1, 2.2, .7], [147, .5, 1.8, .9]], 1.5, 900, i), 500), -8)), -15))
    return out


@sound("moon_answer", "skills", "Fight", -12.5, vary=0.0, near=7, reach=70, rank=3)
def _():        # and the water strikes back
    w = best(src("40-wet-towel-clubpoundhitattack-sounds", r"-(0[1-9]|1[0-9])$"), 2, most=0.3)
    return [outside(mix((rush(0.40, 0.10, 500, 5200, 8 + i, 2.2), 0), (hp(w[i], 700), -5, 0.09), (blade(1174.7 * (1 + .125 * i), 2.2, 80 + i, 2.2), -7, 0.08), (shimmer(1.6, 587.3, 21 + i, 10, 0.08), -9, 0.08), (thump(58, 0.35, 1.8, i, 0.25), -4, 0.08)), -18) for i in range(2)]


@sound("crescent", "skills", "Fight", -16.5, vary=0.3, near=6, reach=65, rank=3)
def _():        # thin as a cut, and as clean
    return [outside(mix((rush(0.70, 0.07, 900, 7000, 100 + i, 1.6), 0), (blade(1568 * [1, 1.125, 1.333][i], 1.4, 90 + i, 1.1), -6), (shimmer(0.9, 784, 31 + i, 6, 0.05, 1.0), -10)), -20) for i in range(3)]


@sound("sliver", "skills", "Fight", -23, vary=0.5, near=5, reach=45, rank=1)
def _():
    return [mix((rush(0.34, 0.04, 1800, 9000, 110 + i, 1.8), 0), (blade(2349 * [1, 1.125, 1.333, 1.5, 0.89][i], 0.6, 100 + i, 0.45), -7)) for i in range(5)]


@sound("moonlight", "skills", "Fight", -10.5, vary=0.0, near=9, reach=100, rank=3)
def _():        # Full Moon: the light comes straight down the line
    g = every("vcsl", r"^gong_f$", most=3.0)[0]
    out = []
    for i in range(2):
        y = mix((rush(1.7, 0.10, 240, 7500, 120 + i, 1.1, 0.8), 0), (shimmer(2.6, 392, 41 + i, 26, 0.08, 2.6), -4), (blade(1174.7, 2.8, 110 + i, 2.8), -9), (thump(44, 0.9, 2.4, i, 0.7), 0), (lp(pitch(g, -3), 1200), -7))
        out.append(outside(y, -15))
    return out


@sound("moon_hit", "skills", "Fight", -15, vary=0.4, near=6, reach=60, rank=2)
def _():        # light that cuts: glass without shards
    b = bodies(4, 62)
    return [outside(mix((hp(steel(8)[i], 2200), -4), (shimmer(0.9, 880 * [1, 1.125, .89, 1.333][i], 51 + i, 9, 0.03, 0.9), -3), (b[i], -2)), -22) for i in range(4)]


@sound("bell_rope", "skills", "Fight", -24, vary=0.5, rank=2, **B2)
def _():        # the beam is drawn back: rope, wood, a held breath
    k = every("fantasy-weapons-and-apparel-sfx-library", r"quiver-leather-squeeze-(03|06|14)", most=0.45)
    return [mix((pitch(k[i], -5), 0), (rush(0.7, 0.62, 80, 300, 130 + i, 2.0), 0), (bronze(98, 0.7, i, 1.4, 400), -9)) for i in range(3)]


@sound("toll", "skills", "Fight", -14.5, vary=0.3, near=6, reach=60, rank=3)
def _():        # First Toll: a knock. Listen
    c = every("vcsl", r"wood_click3_vl[12]|wood_click_f_rr1", most=0.2)
    return [outside(mix((pitch(c[i], -9), 0), (bronze([311, 294, 330][i], 1.5, i, 1.3, 2400), -2), (thump(74, 0.25, 1.5, i, 0.16), -3)), -19) for i in range(3)]


@sound("bell_fall", "skills", "Fight", -11.5, vary=0.2, near=8, reach=80, rank=3)
def _():        # Falling Bell: nobody at all to drop it
    d = every("vcsl", r"BDrumNew_hit_v7_rr[12]_Sum", most=1.8)
    return [outside(warm(mix((bronze([123.5, 116.5][i], 2.8, i, 2.8, 1500), 0), (d[i], -1), (bp(pitch(iron(2)[i], -9), 200, 4000), -7), (bodies(2, 48)[i], -3)), 1.4), -18) for i in range(2)]


@sound("ground_echo", "skills", "Fight", -14, vary=0.2, near=7, reach=75, rank=3)
def _():        # Long Echo: the ground carries it to him
    e = load(src("earthquake-and-open-sesame", r"shake")[0])
    out = []
    for i in range(2):
        n = int(1.5 * SR)
        t = np.arange(n) / SR
        s = np.minimum(t / 0.02, 1) * np.exp(-t * 1.5)
        pulse = 0.55 + 0.45 * np.sin(2 * np.pi * 9 * t - 1)
        out.append(outside(mix((bp(e[int((1 + i) * SR):][:n], 40, 520) * s * pulse, 0), (bronze([146.8, 138.6][i], 2.2, 7 + i, 2.4, 700), -3), (grains(1.5, 260, 400, 5000, 25 + i, (1, 7), lambda u: np.exp(-u * 1.6)), -8), (thump(46, 0.6, 2.0, i, 0.5), -1)), -19))
    return out


@sound("bell_ring", "skills", "Fight", -11.5, vary=0.0, near=9, reach=110, rank=3)
def _():        # The 108th Bell: three strokes, each larger
    c = every("vcsl", r"^claves_ff$", most=0.2)[0]
    out = []
    for i, f in enumerate((130.8, 110.0, 87.3)):
        out.append(outside(mix((temple_bell(f, 3.2 + i * 1.6, 9 + i, 1100 + 250 * i), 0), (lp(pitch(c, -14), 1500), -8), (thump(52 - 7 * i, 0.7, 2.0, i, 0.6), -3 + i)), -15, "yard"))
    return out


@sound("bell_hit", "skills", "Fight", -14.5, vary=0.4, near=6, reach=60, rank=2)
def _():
    b = bodies(3, 50)
    return [outside(mix((b[i], 0), (bronze([185, 174.6, 207.7][i], 1.1, 17 + i, 0.9, 1300), -3)), -22) for i in range(3)]


@sound("mark", "skills", "Fight", -25, vary=0.0, near=8, reach=40, rank=2)
def _():        # Open, Break, Close: three small strokes, one step higher each
    c = every("vcsl", r"wood_click3_vl2", most=0.15)[0]
    return [mix((pitch(c, [-7, -4, 0][i]), 0), (modes([[f, 1, .5 + .25 * i, 1.5], [f * 2.76, .3, .2, 0]], 0.9, 5000, i), -5 + 1.5 * i, 0.004)) for i, f in enumerate((622.3, 740.0, 932.3))]


@sound("refuse", "skills", "Menu", -26, vary=0.3)
def _():        # not now
    c = every("vcsl", r"wood_click_pp_rr[12]", most=0.12)
    return [lp(mix((pitch(y, -12), 0), (pitch(y, -13), -3, 0.07)), 1800) for y in c]


# =============================================================== the styles of the armors
@sound("leaf_count", "skills", "Fight", -25, vary=0.0, near=6, reach=35, rank=1)
def _():        # Red Maple: a leaf more on the blade, five of them, rising
    return [mix((leafstorm(0.35, lambda u: np.exp(-u * 6), 90 + i, 500), -2), (modes([[f, 1, .45, 2], [f * 2, .3, .3, 0]], 0.6, 5000, i), 0)) for i, f in enumerate((466.2, 554.4, 622.3, 740.0, 932.3))]


@sound("full_red", "skills", "Fight", -17, vary=0.0, near=7, reach=50, rank=3)
def _():
    return [outside(mix((leafstorm(1.1, lambda u: min(u / 0.1, 1) * np.exp(-u * 3), 99, 600), 0), (bronze(233.1, 1.8, 5, 1.8, 2200), -3), (shimmer(1.2, 932.3, 61, 5, 0.05, 1.0), -11)), -19)]


@sound("blind", "skills", "Fight", -20, vary=0.3, near=6, reach=45, rank=3)
def _():        # Heron: he was here a moment ago
    f = every("large-wings-flap", r"", most=0.7)
    return [outside(mix((rush(0.8, 0.10, 3000, 350, 140 + i, 1.2), 0), (lp(pitch(f[0], 2 + i), 4000), -3, 0.02)), -16) for i in range(2)]


@sound("grudge", "skills", "Fight", -21, vary=0.5, near=5, reach=35, rank=2)
def _():        # Moon Bear takes back what is his: a low growling breath, a heartbeat
    b = best(src(OWL, r"^breath-male$"), 3, most=0.6)
    return [mix((lp(pitch(b[i], -7), 1400), 0), (thump(50, 0.25, 1.3, i, 0.16), 1), (thump(46, 0.25, 1.3, i, 0.16), -2, 0.17)) for i in range(3)]


@sound("blood", "skills", "Fight", -18, vary=0.3, near=5, reach=40, rank=3)
def _():        # Bare: paid with himself
    c = best(src(TEX, r"^Dagger Sheath Fast$"), 2, most=0.25)
    return [mix((hp(c[i], 900), -3), (thump(48, 0.3, 1.4, i, 0.2), 0, 0.03), (thump(44, 0.3, 1.4, i, 0.2), -3, 0.22)) for i in range(2)]


@sound("tide", "skills", "Fight", -20, vary=0.4, near=6, reach=40, rank=2)
def _():        # Night Tide: a wave draws back over stones
    w = load(src("vcsl", r"(?i)ocean")[0])
    w = trim(w, on=-20, most=1.6)
    return [fade(mix((bp(w[int(i * 0.25 * SR):][:int(0.9 * SR)], 250, 6500), 0), (rush(0.8, 0.12, 1800, 260, 150 + i, 1.3), -1)), 0.03, 0.4) for i in range(2)]


# =============================================================== his breath on the road
def breaths(n, a=0):
    x = load(src(OWL, r"^breath-male$")[0])
    t = [trim(y, on=-22, most=0.75) for y in takes(x, 0.12, -24, least=0.12)]
    return t[a:a + n]


@sound("breath_run", "voices", "Voices", -31, vary=0.8, near=2.5, reach=14, rank=1)
def _():        # out through the mouth, in time with his feet
    return [bp(pitch(y, -1.5), 220, 6500) for y in breaths(7)]


@sound("breath_dry", "voices", "Voices", -26, vary=0.4, near=3, reach=16, rank=2)
def _():        # empty: two, three deep ones
    b = breaths(9)
    return [bp(mix((pitch(b[i], -2.5), 0), (pitch(b[i + 3], -2.5), -2, 0.62), (pitch(b[i + 5], -2.5), -5, 1.30)), 180, 6000) for i in range(3)]


@sound("breath_back", "voices", "Voices", -31, vary=0.4, near=2.5, reach=12, rank=1)
def _():        # it comes back
    b = breaths(14, 8)
    return [bp(pitch(b[i], -2), 220, 5000) for i in range(min(3, len(b)))]


@sound("second_wind", "voices", "Voices", -24, vary=0.0, near=4, reach=20, rank=3)
def _():        # Red Maple remembers: one deep breath, and wind in leaves
    b = breaths(3)
    return [mix((bp(pitch(b[0], -3), 200, 5500), 0), (leafstorm(1.4, lambda u: np.sin(np.pi * u) ** 1.5, 77, 300), -3, 0.1), (rush(1.3, 0.6, 200, 1200, 160, 1.6), -4, 0.1))]


# ---------------------------------------------------------------
def write(id, xs):
    b = BANK[id]
    d = os.path.join(OUT, b["group"])
    os.makedirs(d, exist_ok=True)
    for f in os.listdir(d):
        if re.fullmatch(re.escape(id) + r"_\d+\.(wav|ogg)(\.import)?", f):
            os.remove(os.path.join(d, f))
    files = []
    for i, x in enumerate(xs):
        x = np.nan_to_num(x)
        if b.get("loop"):
            x = x - x.mean(-1, keepdims=x.ndim == 2)
            p = x if x.ndim == 1 else x
            x = limit(x * db(-20.0 - loud(p, 3000)), -2)
        else:
            x = finish(x)
        long = x.shape[-1] / SR > 1.6
        f = os.path.join(d, "%s_%d.%s" % (id, i + 1, "ogg" if long else "wav"))
        ch = 1 if x.ndim == 1 else 2
        enc = ["-c:a", "libvorbis", "-q:a", "5"] if long else ["-c:a", "pcm_s16le"]
        dither = (np.random.default_rng(0).uniform(-.5, .5, x.shape) + np.random.default_rng(1).uniform(-.5, .5, x.shape)) / 32768
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(ch), "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", *enc, f], input=(x + dither).T.astype(np.float32).tobytes(), check=True)
        files.append(os.path.relpath(f, OUT))
    return files


def main(only):
    note = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sources_used.json")
    old = json.load(open(note)) if os.path.exists(note) else {}
    for id, f in RECIPES.items():
        if only and id not in only:
            continue
        dsp.now = id
        dsp.used[id] = set()
        files = write(id, f())
        old[id] = {"files": files, "from": sorted(dsp.used[id])}
        print("%-14s %2d  from %d recordings" % (id, len(files), len(dsp.used[id])), flush=True)
    old = {k: old[k] for k in RECIPES if k in old}
    json.dump(old, open(note, "w"), indent=1)
    with open(os.path.join(OUT, "bank.gd"), "w") as g:
        g.write("extends RefCounted\n## Every sound of the game. Written by tools/sound_builder/build.py: change it there, not here.\n")
        g.write("## level: dB in the game. near: metres at which it has that level. reach: metres at which it is gone. vary: semitones up and down.\n")
        g.write("## rank: 0 = may be left out when much is going on, 3 = always heard. far: comes from beyond the camera's sight.\n\nconst ALL := {\n")
        for id, b in BANK.items():
            if id not in old:
                continue
            base = -20.0 if b.get("loop") else -14.0
            keys = ['"files": %s' % json.dumps(old[id]["files"]), '"bus": "%s"' % b["bus"], '"level": %.1f' % (b["level"] - base)]
            keys += ['"%s": %s' % (k, json.dumps(b[k])) for k in ("near", "reach", "vary", "rank", "loop", "far") if k in b]
            g.write('\t"%s": {%s},\n' % (id, ", ".join(keys)))
        g.write("}\n")


if __name__ == "__main__":
    main(sys.argv[1:])

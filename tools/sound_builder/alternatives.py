"""Builds the alternatives he can choose from on the listening page. python3 alternatives.py <folder>; nothing of it is in the game"""
import os, subprocess, sys
import numpy as np
import dsp
from dsp import *
from build import *
from build import light, edge, bronze_plates, OWL, STR, OUT
dsp.now = "alternatives"
to = sys.argv[1]
os.makedirs(to, exist_ok=True)
seconds = lambda a: int(a * SR)
taken = lambda id: [load(f) for f in sorted(os.path.join(r, f) for r, _, fs in os.walk(OUT) for f in fs if f.startswith(id + "_") and f.endswith((".wav", ".ogg")))]


def same(k):
    return lp(hp(fade(trim(same_man(trim(load(src(STR, k + "$")[0]), on=-30, off=-38)), on=-24, off=-40), 0.004, 0.09), 90), 7500)


ALL = {
    "1A": taken("ronin_hurt"), "1B": [same("05"), same("07"), same("02"), same("15")],
    "2A": taken("ganzo_scoff"), "2B": [plain(src("shop-owner-voice", r"^hmm$")[0], high=7000)], "2C": [plain(src(OWL, r"^laugh1$")[0])],
    "3A": taken("moon_draw"),
    "3B": [mix((fade(edge(i, 1.35), 0.8, 0.30), 0), (hp(fade(best(src("swish-bamboo-stick-weapon-swhoshes", r"swosh-(02|05|08)$"), 2, on=-22, most=0.4)[i], 0.05, 0.2), 900), -9, 1.0)) for i in (0, 1)],
    "3C": [light("slowAsc1", 3.2, 2.0, 0.9, 0.7, 4500), light("slowDesc1", 1.4, 2.0, 0.9, 0.7, 4500)],
    "4A": taken("wear_bronze"), "4B": bronze_plates(1300, 0.16), "4C": bronze_plates(3000, 0.55),
}
for k, xs in ALL.items():
    for i, x in enumerate(xs):
        x = finish(x)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", os.path.join(to, "%s_%02d.wav" % (k, i + 1))], input=x.astype(np.float32).tobytes(), check=True)
    print(k, len(xs))

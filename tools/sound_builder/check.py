"""Measures every finished sound. Prints what is wrong; with -v a line for each sound."""
import json, os, sys
import numpy as np
import dsp
from dsp import *
from scipy import signal
from build import OUT, BANK

STRIKES = {"hit", "hit_heavy", "crush", "on_lacquer", "on_bronze", "on_straw", "on_paper", "guard", "guard_iron", "parry", "deflect", "stagger", "club_ground", "quake", "step_earth", "step_yard", "step_stone", "step_wood", "step_ganzo", "select", "confirm", "back", "ko", "toll", "bell_fall", "moon_hit", "bell_hit", "leaf_touch", "mark"}


def measure(f, is_loop):
    x = load(f, stereo=is_loop)
    m = x.mean(0) if is_loop else x
    e = env(m, 3)
    k = np.argmax(e)
    onset = np.argmax(e > e.max() * db(-12))
    after = e[k:]
    t40 = np.argmax(after < e.max() * db(-40)) / SR if (after < e.max() * db(-40)).any() else 9.9
    S = np.abs(np.fft.rfft(m[:SR * 8])) ** 2
    fr = np.fft.rfftfreq(len(m[:SR * 8]), 1 / SR)
    r = {"sec": x.shape[-1] / SR, "peak": 20 * np.log10(np.abs(x).max()), "dc": abs(m.mean()), "loud": loud(m, 3000 if is_loop else 100), "strike_ms": 1000 * onset / SR, "t40": t40,
         "first": abs(m[0]), "centre": (S * fr).sum() / S.sum(), "low": 10 * np.log10(S[fr < 60].sum() / S.sum() + 1e-12), "end": 20 * np.log10(np.abs(m[-200:]).max() + 1e-9)}
    if is_loop:             # the jump across the seam compared with the usual step from sample to sample, and the level before and after it
        step = np.abs(np.diff(x)).max(0)
        r["seam"] = np.abs(x[:, 0] - x[:, -1]).max() / np.percentile(step, 99)
        r["level_step"] = abs(loud(x[:, :SR // 2], 400) - loud(x[:, -SR // 2:], 400))
        # A tone that stands still for seconds is an engine, not the wind
        P = np.sqrt((np.abs(signal.stft(m, SR, nperseg=8192, noverlap=4096)[2]) ** 2))
        P = 20 * np.log10(np.stack([P[:, i:i + 20].mean(1) for i in range(0, max(P.shape[1] - 20, 1), 10)]) + 1e-9)
        lines = P - signal.medfilt2d(P, (1, 31))
        r["tone"] = lines[:, 12:220].max()
        r["tone_at"] = (12 + np.unravel_index(lines[:, 12:220].argmax(), lines[:, 12:220].shape)[1]) * SR / 8192
        s = [loud(x[:, i:i + SR], 1000) for i in range(0, x.shape[1] - SR, SR)]
        r["swell"] = max(s) - min(s)
    return r


if __name__ == "__main__":
    used = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sources_used.json")))
    bad = 0
    for id, u in used.items():
        L = BANK[id].get("loop", False)
        rs = [measure(os.path.join(OUT, f), L) for f in u["files"]]
        w = []
        for i, r in enumerate(rs):
            n = i + 1
            if r["peak"] > -0.9: w.append("%d peak %.1f" % (n, r["peak"]))
            if r["dc"] > 0.002: w.append("%d dc %.4f" % (n, r["dc"]))
            if not L and r["first"] > (0.03 if u["files"][i].endswith("ogg") else 0.01): w.append("%d starts at %.3f" % (n, r["first"]))
            if not L and r["end"] > -42: w.append("%d ends at %.0f dB" % (n, r["end"]))
            if not L and abs(r["loud"] + 14) > 2.0: w.append("%d loud %.1f" % (n, r["loud"]))
            if id in STRIKES and r["strike_ms"] > (25 if BANK[id]["bus"] in ("Menu", "Steps") else 16):      # a blow must answer at once, a foot may roll
                w.append("%d strikes after %.0f ms" % (n, r["strike_ms"]))
            if L and (r["seam"] > 1.5 or (r["level_step"] > 3.0 and id != "insects")): w.append("%d seam %.2f step %.1f" % (n, r["seam"], r["level_step"]))
        bad += len(w)
        if w or "-v" in sys.argv:
            a = lambda k: "/".join("%.0f" % r[k] if k != "sec" and k != "t40" else "%.1f" % r[k] for r in rs)
            print("%-13s s %s | peak %s | t40 %s | centre %s | strike %s%s %s" % (id, a("sec"), a("peak"), a("t40"), a("centre"), a("strike_ms"), " | swell %.0f tone %.0f dB at %.0f Hz" % (rs[0]["swell"], rs[0]["tone"], rs[0]["tone_at"]) if L else "", " !! " + "; ".join(w) if w else ""))
    print(bad, "problems in", sum(len(u["files"]) for u in used.values()), "files")

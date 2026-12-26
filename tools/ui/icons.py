"""The twelve skill icons and the three signs of the ways, brushed in ink: game/art/skills/*.png, 256 px, transparent.
    python tools/ui/icons.py        They are drawn by skill_sign.gd: Sign.icon(id), also Sign.icon("way_leaf")"""
import numpy as np, cv2
from pathlib import Path
OUT = Path(__file__).resolve().parent.parent.parent / 'game' / 'art' / 'skills'; OUT.mkdir(parents=True, exist_ok=True); N = 768; Y, X = np.mgrid[0:N, 0:N] / (N / 2) - 1; Y = -Y
INK = (28, 22, 19); RED = (168, 50, 43); ORANGE = (201, 118, 44); MOON = (55, 83, 107); PALE = (128, 164, 190); BRONZE = (122, 90, 44)
rng = np.random.default_rng(5)
def field(p, seed): q = np.random.default_rng(seed); n = cv2.resize(q.random((p, p * 9)).astype(np.float32), (N, N), interpolation=cv2.INTER_CUBIC); return n
class Sheet:
    def __init__(s): s.rgb = np.zeros((N, N, 3), np.float32); s.a = np.zeros((N, N), np.float32); s.k = 0
    def lay(s, mask, col): m = np.clip(mask, 0, 1)[..., None]; s.rgb = s.rgb * (1 - m) + np.array(col, np.float32) * m; s.a = np.maximum(s.a, m[..., 0])
    def stroke(s, pts, w, col=INK, dry=.35, taper=(.55, 1., .9, .25)):
        """One stroke through pts: it lands round, swells, and its hairs come apart at the end."""
        from scipy.interpolate import CubicSpline
        s.k += 1; pts = np.array(pts, float); t = np.linspace(0, 1, len(pts)); u = np.linspace(0, 1, 160); c = CubicSpline(t, pts)(u) if len(pts) > 2 else np.stack([np.interp(u, t, pts[:, i]) for i in (0, 1)], 1); wd = w * np.interp(u, np.linspace(0, 1, len(taper)), taper) * (1 + .06 * np.sin(u * 23 + s.k)); d = np.full((N, N), 9., np.float32); at = np.zeros((N, N), np.float32); side = np.zeros((N, N), np.float32); g = np.gradient(c, axis=0); g /= np.linalg.norm(g, axis=1)[:, None]
        for (x, y), r, v, (gx, gy) in zip(c, wd, u, g): e = np.hypot(X - x, Y - y) - r; k = e < d; d[k] = e[k]; at[k] = v; side[k] = ((X - x) * -gy + (Y - y) * gx)[k] / max(r, 1e-3)
        q = np.random.default_rng(s.k * 7); hairs = np.interp(side.ravel(), np.linspace(-1, 1, 25), q.random(25)).reshape(N, N); gone = at > 1 - dry * hairs * 1.25; edge = d + .010 * (hairs - .5); m = np.clip(-edge * N / 2, 0, 1) * ~gone; s.lay(cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.2), col); return s
    def fill(s, poly, col=INK): m = np.zeros((N, N), np.uint8); cv2.fillPoly(m, [np.int32((np.array(poly) * [1, -1] + 1) * N / 2 * 16)], 255, cv2.LINE_AA, 4); s.lay(m / 255., col); return s
    def ring(s, cx, cy, r, w, col=INK, a0=-2.3, turn=6.05, dry=.3, flat=1.): a = a0 - np.linspace(0, turn, 24); return s.stroke(np.stack([cx + r * np.cos(a), cy + r * flat * np.sin(a)], 1), w, col, dry, (.8, 1., .8, .5))
    def moon(s, cx, cy, r, bite, lean, col): dx, dy = np.cos(lean), np.sin(lean); m = np.clip((r - np.hypot(X - cx, Y - cy)) * N / 2, 0, 1) * np.clip((np.hypot(X - cx - dx * bite, Y - cy - dy * bite) - r * .90) * N / 2, 0, 1); s.lay(m, col); return s
    def leaf(s, cx, cy, r, turn, col, line=.035):
        P = [(0, 1.08), (.17, .70), (.42, .50), (.70, .82), (.88, 1.02), (1.22, .48), (1.80, .86), (1.98, .50), (2.75, .50)]; h = [(np.sin(a) * l, np.cos(a) * l) for a, l in P] + [(.05, -.55), (.035, -1.1)]; p = np.array(h + [(-x, y) for x, y in h[::-1]][:-1]); R = np.array([[np.cos(turn), -np.sin(turn)], [np.sin(turn), np.cos(turn)]]); f = lambda k: p * k @ R.T * r + [cx, cy]
        m = np.zeros((N, N), np.uint8); q = np.int32((f(1.) * [1, -1] + 1) * N / 2 * 16); cv2.fillPoly(m, [q], 255, cv2.LINE_AA, 4); cv2.polylines(m, [q], True, 255, int(line * N * .55), cv2.LINE_AA, 4); s.lay(m / 255., INK); m[:] = 0; cv2.fillPoly(m, [q], 255, cv2.LINE_AA, 4); m2 = cv2.erode(m, np.ones((3, 3)), iterations=int(line * N * .18)); s.lay(m2 / 255., col); return s
    def bell(s, cx, cy, h, col, lean=0.):
        t = np.linspace(0, 1, 20); w = h * (.300 + .045 * t + .020 * t ** 10) * np.minimum(1, (t / .14) ** .55 + .10); L = np.stack([-w, h * (.5 - t)], 1); p = np.vstack([L, (L * [-1, 1])[::-1]]); R = np.array([[np.cos(lean), -np.sin(lean)], [np.sin(lean), np.cos(lean)]]); f = lambda q: np.array(q) @ R.T + [cx, cy]; s.fill(f(p * 1.09), INK); s.fill(f(p), col); s.ring(*f([(0, h * .57)])[0], h * .085, h * .032, INK)
        for y, k in ((.20, .57), (-.20, .62), (-.34, .64)): s.stroke(f([(-h * k * .52, h * y), (0, h * (y - .022)), (h * k * .52, h * y)]), h * .020, INK, .1)
        for x in (-.055, .055): s.stroke(f([(h * x, h * .42), (h * x, h * -.21)]), h * .014, INK, .1)
        for x in (-.21, -.13, .13, .21):
            for y in (.31, .10, -.05): s.stroke(f([(h * x, h * (y + .002)), (h * x, h * (y - .002))]), h * .024, INK, .0, (1., 1.))
        return s
    def save(s, name): im = np.dstack([s.rgb[..., ::-1], s.a * 255]).astype(np.uint8); cv2.imwrite(str(OUT / (name + '.png')), cv2.resize(im, (256, 256), interpolation=cv2.INTER_AREA))
W = lambda x0, x1, y, h, n=1.: [(x, y + h * np.sin((x - x0) / (x1 - x0) * np.pi * 2 * n)) for x in np.linspace(x0, x1, 9)]
S = Sheet
# The Falling Leaf
S().stroke([(-.92, -.50), (-.3, -.30), (.35, -.02)], .115, INK, .1, (.15, .6, 1., .8)).stroke([(-.80, -.72), (-.2, -.52), (.20, -.36)], .05, RED, .5).leaf(.42, .30, .50, -.9, RED).save('first_leaf')
S().stroke([(-.72, .66), (.0, .10), (.74, -.52)], .13, INK, .45).stroke([(.70, .70), (.02, .02), (-.70, -.66)], .115, RED, .45).leaf(-.60, -.02, .24, .5, ORANGE).leaf(.05, .66, .21, -.4, RED).leaf(.62, .10, .19, 1.2, ORANGE).save('scattering_wind')
S().stroke(W(-.90, .88, .44, .13), .10, RED, .45).stroke(W(-.92, .80, .02, .15), .13, INK, .45).stroke(W(-.86, .90, -.42, .13), .10, ORANGE, .45).leaf(.46, .24, .27, .7, RED).leaf(-.34, -.20, .24, -.6, RED).save('red_gust')
S().stroke([(np.cos(a) * r, np.sin(a) * r) for a, r in zip(np.linspace(2.4, -5.4, 26), np.linspace(.86, .22, 26))], .085, INK, .3).leaf(.0, .02, .40, .15, RED).leaf(-.62, -.52, .21, .8, ORANGE).leaf(.66, .56, .21, -.5, RED).leaf(.60, -.60, .18, 1.3, ORANGE).save('last_fall')
# The Still Moon
S().moon(0, .34, .42, .24, .5, PALE).stroke(W(-.80, .80, -.18, .05), .070, INK, .4).stroke(W(-.62, .62, -.44, .05), .062, MOON, .4).stroke(W(-.40, .40, -.68, .04), .050, INK, .4).save('moon_water')
S().moon(-.10, .0, .82, .42, .60, INK).moon(-.115, -.005, .73, .37, .60, PALE).stroke([(-.02, -.86), (.42, -.62), (.80, -.12)], .045, MOON, .5).save('crescent')
S().stroke([(-.78, -.74), (-.1, -.12), (.80, .82)], .120, INK, .05, (.9, 1., .85, .1)).stroke([(-.40, -.36), (.1, .14), (.74, .76)], .050, PALE, .05, (.3, 1., .8, .1)).stroke([(-.62, -.34), (-.48, -.46), (-.32, -.62)], .06, INK, .1).moon(.42, -.30, .30, .17, .5, MOON).save('moonlit_edge')
S().ring(0, .0, .74, .115, INK, dry=.25).stroke([(0, .98), (.0, .1), (0, -.98)], .10, PALE, .1, (.1, 1., 1., .1)).stroke([(.13, .55), (.13, -.1), (.12, -.62)], .035, MOON, .3).stroke([(-.13, .62), (-.13, -.1), (-.12, -.5)], .035, MOON, .3).save('full_moon')
# The Temple Bell
S().bell(-.22, .02, 1.02, BRONZE).stroke([(.94, -.30), (.62, -.27), (.36, -.24)], .105, INK, .05, (1., 1., .95, .9)).stroke([(.42, .20), (.60, .34)], .045, RED, .3).stroke([(.52, .02), (.76, .08)], .045, RED, .3).stroke([(.26, .40), (.34, .60)], .045, RED, .3).save('first_toll')
S().bell(.0, -.10, 1.10, BRONZE, .22).stroke([(-.52, .95), (-.50, .5), (-.56, .1)], .05, INK, .5).stroke([(.56, .95), (.60, .62), (.62, .3)], .05, INK, .5).stroke([(-.80, -.80), (0, -.86), (.80, -.78)], .075, INK, .4).save('falling_bell')
S().stroke([(-.86, -.78), (-.50, -.56), (-.32, -.74), (.02, -.50), (.26, -.70), (.86, -.52)], .075, INK, .2).stroke([(-.30 + .34 * np.cos(a), -.40 + .46 * np.sin(a)) for a in np.linspace(2.6, .1, 9)], .085, BRONZE, .3).stroke([(-.05 + .56 * np.cos(a), -.40 + .80 * np.sin(a)) for a in np.linspace(2.0, .05, 9)], .075, INK, .35).stroke([(.12 + .74 * np.cos(a), -.40 + 1.16 * np.sin(a)) for a in np.linspace(1.6, .12, 9)], .055, RED, .45).save('long_echo')
S().ring(0, -.50, .92, .055, RED, flat=.36, dry=.35).ring(0, -.50, .68, .07, INK, flat=.36, dry=.3).bell(0, .12, 1.02, BRONZE).ring(0, -.50, .44, .05, INK, a0=-.2, turn=2.7, flat=.36).save('night_bell')
# the ways
S().leaf(0, .06, .82, .12, RED, .05).save('way_leaf'); S().moon(-.02, 0, .82, .40, .55, MOON).save('way_moon'); S().bell(0, -.06, 1.45, BRONZE).save('way_bell')
# one look at all of them, large and at the size of the duel
if __name__ == '__main__':
    import sys
    if len(sys.argv) > 1:
        L = 'first_leaf scattering_wind red_gust last_fall way_leaf moon_water crescent moonlit_edge full_moon way_moon first_toll falling_bell long_echo night_bell way_bell'.split(); R = []
        for z in (190, 52):
            row = []
            for n in L: im = cv2.resize(cv2.imread(str(OUT / (n + '.png')), -1), (z, z), interpolation=cv2.INTER_AREA).astype(float); a = im[..., 3:] / 255; row.append(np.pad(im[..., :3] * a + np.array([213, 234, 243]) * (1 - a), ((6, 6), (6, 6), (0, 0)), constant_values=230))
            R += [np.hstack(row[i:i + 5]) for i in (0, 5, 10)] if z > 100 else [np.hstack(row)]
        w = max(r.shape[1] for r in R); cv2.imwrite(sys.argv[1], np.vstack([np.pad(r, ((0, 0), (0, w - r.shape[1]), (0, 0)), constant_values=230) for r in R]))

"""What can he see of the arena, metre by metre? Traces lines from the walking camera to the arena floor and to Ganzo, against the ground and the big rocks."""
import json, sys
from land import *
import rockwork as rw
def boxes():
    try: d = json.load(open('out/layout.json'))
    except Exception: return []
    out = []
    for o in d['items']:
        if o['piece'] in ('slab', 'split', 'block'):
            q = rw.points(o); out.append((q.mean(0), np.ptp(q, axis=0).min() * .36))
    return out
B = boxes(); C = np.array([b[0] for b in B]) if B else np.zeros((0, 3)); R = np.array([b[1] for b in B])
def seen(eye, pts):
    n = 0; t = np.linspace(.03, .985, 140)
    for p in pts:
        L = eye + (p - eye) * t[:, None]; ok = (L[:, 1] > height(L[:, 0], L[:, 2]) - .02).all()
        if ok and len(C): d = p - eye; k = np.clip(((C - eye) @ d) / (d @ d), 0, 1); ok = (np.linalg.norm(eye + d * k[:, None] - C, axis=1) > R).all()
        n += ok
    return n / len(pts)
floor = np.array([(r * np.sin(a), .1, r * np.cos(a)) for r in (3, 6, 10) for a in np.arange(0, 6.2, .7)]); ganzo = np.array([(0, y, -3.5) for y in (.5, 1.1, 1.8)])
for m in range(30, 165, 6 if len(sys.argv) < 2 else int(sys.argv[1])):
    i = np.abs(ALONG - m).argmin(); p = LINE[i]; d = unit_ = LINE[min(i + 8, 899)] - p; d = d / np.linalg.norm(d); e = p - d * 3.4; y = max(float(height(p[0:1], p[1:2])[0]) + 2.05, float(height(e[0:1], e[1:2])[0]) + .6); print(m, 'floor %3d%%' % (100 * seen(np.array([e[0], y, e[1]]), floor)), 'Ganzo %3d%%' % (100 * seen(np.array([e[0], y, e[1]]), ganzo)))

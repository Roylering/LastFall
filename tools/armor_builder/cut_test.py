"""Looks for anything that cuts through anything, on the real surfaces.

    godot --headless res://tests/animation_check.tscn -- wear=heron record=/tmp/moves.bin
    python tools/armor_builder/cut_test.py /tmp/moves.bin heron [limit in mm] [use every nth picture]

It bends his body, his armor, his sword and scabbard exactly as the game does, then measures how deep
    hands, forearms and sleeves go into the armor on his body, legs into skirts and coats, sword and scabbard into everything.
"""
import sys, json, struct, numpy as np
from pathlib import Path
from scipy.spatial import cKDTree
CH = Path(__file__).resolve().parent.parent.parent / 'game' / 'characters'

def model(path):
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n]); buf = b[28 + n:]
    def acc(i):
        a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; t = {5126: 'f4', 5121: 'u1', 5123: 'u2', 5125: 'u4'}[a['componentType']]; k = {'VEC3': 3, 'VEC4': 4, 'VEC2': 2, 'SCALAR': 1, 'MAT4': 16}[a['type']]
        return np.frombuffer(buf, t, a['count'] * k, v['byteOffset']).reshape(-1, k)
    out = {}
    for m in g['meshes']:
        q = m['primitives'][0]; A = q['attributes']; v = acc(A['POSITION']).astype(float); j = acc(A['JOINTS_0']).astype(int); w = acc(A['WEIGHTS_0']).astype(float); I = acc(q['indices']).reshape(-1, 3).astype(int)
        nn = acc(A['NORMAL']).astype(float); out[m['name']] = dict(v=v, j=j, w=w, n=nn, F=I)
    names = [x['name'] for x in g['nodes'][:len(g['skins'][0]['joints'])]]; ib = acc(g['skins'][0]['inverseBindMatrices']).reshape(-1, 4, 4); return out, names, -ib[:, 3, :3]

def room(v, kind, q):
    """The same as shaders/make_room.gdshaderinc."""
    if kind not in (1, 2): return v
    for i in range(4 if kind == 1 else 5):
        a = q['arm_from'][i]; b = q['arm_to'][i]; ab = b[:3] - a[:3]
        for _ in range(5):
            t = np.clip((v - a[:3]) @ ab / max(ab @ ab, 1e-4), 0, 1); d = v - a[:3] - t[:, None] * ab; l = np.linalg.norm(d, axis=1); deep = a[3] + (b[3] - a[3]) * t - l; k = deep > 0
            if not k.any(): break
            if kind == 1: v[k] += d[k] / (l[k, None] + 1e-6) * deep[k, None]
            else:
                h = np.clip((v[k, 1] - q['hip'][1]) / max(q['chest'][1] - q['hip'][1], .01), 0, 1.3)[:, None]; inw = q['hip'] + (q['chest'] - q['hip']) * h - v[k]; inw[:, 1] = 0; v[k] += inw / (np.linalg.norm(inw, axis=1, keepdims=True) + 1e-6) * deep[k, None] * 1.25
    v[:, 1] = np.maximum(v[:, 1], .012); return v

ROADCLOTH = ['body_kimono', 'body_collar', 'body_under', 'body_coat', 'body_lining', 'body_hakama', 'body_belt']
def kind_of(n): return 1 if n.startswith(('sleeve', 'sink')) else 2 if n.startswith(('cink', 'cloth')) or n in ROADCLOTH else 3 if n.startswith('body_hair') else 0

def main(rec, ident, limit=8., step=1):
    base, names, rest = model(CH / 'ronin.glb'); ix = {n: i for i, n in enumerate(names)}; arms = {ix[a + k] for a in ('forearm', 'hand') for k in 'LR'}; upper = {ix['upperarm' + k] for k in 'LR'} | {ix['sode'], ix['sodeR']}; legs = {ix[a + k] for a in ('thigh', 'shin', 'foot') for k in 'LR'}
    armor = {'heron:1': 'thorn'}.get(ident, ident).split(':')[0]; meshes = {}
    if armor == 'road': meshes = {k: v for k, v in base.items() if k.count('_') == 1 or k.split('_')[2] in ('arms', 'armwraps', 'shins', 'sandals', 'feet', 'hands', 'saya')}
    else:
        meshes = {k: v for k, v in base.items() if k.startswith('drawn') or (k.count('_') > 1 and k.split('_')[2] in ('hands', 'saya'))}
        for f in armor.split('+'): meshes.update({f + '/' + k: v for k, v in model(CH / 'armor' / (f + '.glb'))[0].items()})
    P = []
    for name, m in meshes.items():
        short = name.split('/')[-1]
        if short.startswith(('ink', 'cink', 'sink', 'gourd', 'stopper', 'sheathed')) or 'gourd' in short: continue
        top = m['j'][np.arange(len(m['v'])), np.argmax(m['w'], 1)]; piece = short.split('_')[2] if short.count('_') > 1 else ''
        part = np.where(np.isin(top, list(arms)), 'arm', np.where(np.isin(top, list(upper)), 'upper arm', np.where(np.isin(top, list(legs)), 'leg', 'body'))).astype(object)
        if piece == 'saya' and not short.endswith('sageo'): part[:] = 'scabbard'
        if short.startswith('drawn'): part[:] = 'sword'
        for side, s in (('L', 1), ('R', -1)): part[(part == 'arm') & np.isin(top, [ix['forearm' + side], ix['hand' + side]])] = 'arm ' + side; part[(part == 'upper arm') & (m['v'][:, 0] * s > 0)] = 'upper arm ' + side; part[(part == 'leg') & np.isin(top, [ix[a + side] for a in ('thigh', 'shin', 'foot')])] = 'leg ' + side
        out = np.ones(len(part), bool)                    # the inside of a cloth is not a surface anything can touch
        for z in set(part):
            if z in ('sword', 'scabbard'): continue
            side = z[-1] if z[-1] in 'LR' else ''; a, b = {'b': ('hips', 'neck'), 'l': ('thigh' + side, 'foot' + side), 'a': ('forearm' + side, 'hand' + side), 'u': ('upperarm' + side, 'forearm' + side)}[z[0]]
            a, b = rest[ix[a]], rest[ix[b]]; x = (b - a) / np.linalg.norm(b - a); k = part == z; g = m['v'][k] - a; g = g - np.outer(g @ x, x); out[k] = np.einsum('ij,ij->i', g, m['n'][k]) > -.25 * np.linalg.norm(g, axis=1)
        P.append(dict(name=short, part=part, out=out, kind=kind_of(short), **m))
    raw = open(rec, 'rb').read(); o = 0; labels = []; found = {}; frames = 0; shown = 0; B = len(names); worst = {}
    PAIRS = [('arm L', 'body'), ('arm R', 'body'), ('arm L', 'leg'), ('arm R', 'leg'), ('sword', 'body'), ('sword', 'leg'), ('sword', 'arm'), ('sword', 'upper arm'), ('scabbard', 'leg'), ('scabbard', 'body'), ('arm L', 'arm R'), ('arm R', 'upper arm L'), ('arm L', 'upper arm R')]
    while o < len(raw):
        tag, size = struct.unpack_from('<II', raw, o); o += 8; blob = raw[o:o + size]; o += size
        if tag == 1: labels.append(blob.decode()); continue
        if tag == 3: bones = blob.decode().split(','); order = [bones.index(n) for n in names]; continue
        shown += 1
        if shown % step: continue
        f = np.frombuffer(blob, 'f4').astype(float); frames += 1; T = f[3:3 + 12 * B].reshape(B, 4, 3)[order]; k = 3 + 12 * B; q = {}
        for nm, c in (('arm_from', 5), ('arm_to', 5), ('body_from', 4), ('body_to', 4)): q[nm] = f[k:k + 4 * c].reshape(c, 4); k += 4 * c
        q['hip'] = f[k:k + 3]; q['chest'] = f[k + 3:k + 6]; label = labels[int(f[0])]; S = {}
        for m in P:
            if m['name'].startswith('drawn') and f[1] > .5: continue
            v = np.zeros_like(m['v']); n = np.zeros_like(v)
            for c in range(4):
                j = m['j'][:, c]; w = m['w'][:, c:c + 1]; R = T[j, :3]; v += w * (np.einsum('ni,nij->nj', m['v'] - rest[j], R) + T[j, 3]); n += w * np.einsum('ni,nij->nj', m['n'], R)
            v = room(v, m['kind'], q); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
            for pt in set(m['part']): z = (m['part'] == pt) & m['out']; S.setdefault(pt, []).append((v[z], n[z], m['name']))
        S = {a: (np.vstack([x[0] for x in L]), np.vstack([x[1] for x in L]), np.concatenate([[x[2]] * len(x[0]) for x in L])) for a, L in S.items()}; tree = {}
        for a, b in PAIRS:
            bs = [z for z in S if z == b or (b in ('leg', 'arm', 'upper arm') and z.startswith(b + ' '))]
            if a not in S: continue
            pv, _, pn = S[a]; st = max(1, len(pv) // 900); pv = pv[::st]; pn = pn[::st]
            if a == 'sword': sel = pv[:, 1] > -9
            for z in bs:
                if a.startswith('arm') and z.startswith('upper') and a[-1] == z[-1]: continue
                tv, tn, tm = S[z]
                if z not in tree: tree[z] = cKDTree(tv)
                d, i = tree[z].query(pv, distance_upper_bound=.045); ok = np.isfinite(d)
                if a == 'sword' and z.startswith('arm'): continue          # his hands are on it
                if a == 'scabbard' and z == 'body': ok &= pv[:, 1] < q['hip'][1] - .06       # it is tucked into the belt
                if not ok.any(): continue
                g = pv[ok] - tv[i[ok]]; deep = -np.einsum('ij,ij->i', g, tn[i[ok]]); side = np.linalg.norm(g + deep[:, None] * tn[i[ok]], axis=1); deep = np.where(side < .012, deep, 0); x = int(np.argmax(deep))
                if deep[x] * 1000 > limit:
                    if 'WHERE' in __import__('os').environ: hd = ix['head'] if pv[ok][x][1] > 1.45 else ix['hips']; print(f'    {a} in {z} {deep[x]*1000:.0f} mm, {label} at {f[2]:.2f}: {pn[ok][x]} in {tm[i[ok]][x]}, seen from the {names[hd]} (rest pose)', np.round((tv[i[ok]][x] - T[hd, 3]) @ np.linalg.inv(T[hd, :3]) + rest[hd], 3))
                    key = f'{a} in {z}'; r = found.setdefault(key, {}); e = r.setdefault(label, [0, 0., '', '']); e[0] += 1
                    if deep[x] * 1000 > e[1]: e[1] = deep[x] * 1000; e[2] = pn[ok][x]; e[3] = tm[i[ok]][x]
    print(f'{ident}: {frames} pictures in {len(labels)} moves, limit {limit:.0f} mm'); total = 0
    for key, r in sorted(found.items()):
        n = sum(e[0] for e in r.values()); total += n; w = sorted(r.items(), key=lambda t: -t[1][1])[:4]
        print(f'  {key}: {n} pictures in {len(r)} moves. Worst: ' + '; '.join(f'{l} {e[1]:.0f} mm ({e[2]} in {e[3]}, {e[0]}x)' for l, e in w))
    print('  nothing cuts' if not total else f'  {total} findings')

if __name__ == '__main__': main(sys.argv[1], sys.argv[2], float(sys.argv[3]) if len(sys.argv) > 3 else 8., int(sys.argv[4]) if len(sys.argv) > 4 else 1)

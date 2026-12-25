"""Puts every armor on the viewer page: its model, and his moves as he does them in it (his arms go other ways round thick clothes).

    python tools/viewer/armor.py --godot C:/path/to/Godot.exe

Run it after a change in game/scripts/armory.gd or tools/armor_builder/. Writes tools/viewer/armor/ and the list in index.html.
"""
import argparse, json, re, shutil, struct, subprocess, sys, tempfile
from pathlib import Path
HERE = Path(__file__).resolve().parent; ROOT = HERE.parent.parent; GAME = ROOT / 'game'; OUT = HERE / 'armor'
ap = argparse.ArgumentParser(); ap.add_argument('--godot', required=True); ap.add_argument('--only', default=''); a = ap.parse_args()
LIST = '''extends Node
func _ready() -> void:
	var A = load("res://scripts/armory.gd")
	var o := []
	for id in A.ORDER:
		var w: Dictionary = A.ALL[id].duplicate(true)
		w.id = id
		w.pace = A.pace_of(w.weight)
		w.shoulders = w.get("fit", {}).get("shoulders", 0.0)
		w.erase("fit")
		o.append(w)
	FileAccess.open("@OUT@", FileAccess.WRITE).store_string(JSON.stringify(o))
	get_tree().quit()
'''
with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp); game = tmp / 'game'; shutil.copytree(GAME, game, ignore=shutil.ignore_patterns('.godot', 'world'))
    shutil.copytree(GAME / 'world', game / 'world')
    run = lambda *q: subprocess.run([a.godot, '--headless', '--path', str(game), *q], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    src = (ROOT / 'tools' / 'ronin_builder' / 'record_moves.gd').read_text(encoding='utf-8'); scene = (game / 'tests' / 'animation_check.tscn').read_text(encoding='utf-8')
    (game / 'tests' / 'record_moves.gd').write_text(src.replace('@OUT@', (tmp / 'moves.json').as_posix()), encoding='utf-8'); (game / 'tests' / 'record_moves.tscn').write_text(scene.replace('animation_check.gd', 'record_moves.gd'), encoding='utf-8')
    (game / 'tests' / 'list_armor.gd').write_text(LIST.replace('@OUT@', (tmp / 'list.json').as_posix()), encoding='utf-8'); (game / 'tests' / 'list_armor.tscn').write_text(scene.replace('animation_check.gd', 'list_armor.gd'), encoding='utf-8')
    run('--import'); run('res://tests/list_armor.tscn'); armor = json.loads((tmp / 'list.json').read_text()); OUT.mkdir(exist_ok=True); shown = []
    for w in armor:
        keep = {k: w[k] for k in ('id', 'name', 'kanji', 'story', 'weight', 'pace', 'shoulders', 'cut', 'thrust', 'crush', 'files', 'styles', 'styles_rename', 'kanji_of', 'style_hides', 'style_hair', 'keeps', 'hides', 'hair') if k in w}; shown.append(keep)
        for f in w['files']: shutil.copy(GAME / 'characters' / 'armor' / (f + '.glb'), OUT)
        if not w['files'] or (a.only and w['id'] not in a.only.split(',')): continue
        run('res://tests/record_moves.tscn', '--', 'wear=' + w['id']); b = json.loads((tmp / 'moves.json').read_text()); clips = {}; blob = bytearray(); names = b['names']; more = ['sword', 'saya', 'gourd', 'sode', 'sodeR']
        for c, fr in b['clips'].items():          # turns as 16-bit numbers, places as floats: small enough for a phone
            clips[c] = [len(blob), len(fr)]
            for i in range(len(names)):
                last = None
                for f in fr:
                    q = f[0][i]
                    if last and sum(x * y for x, y in zip(q, last)) < 0: q = [-x for x in q]
                    last = q; blob += struct.pack('<4h', *[max(-32767, min(32767, round(x * 32767))) for x in q])
            for f in fr: blob += struct.pack('<18f', *f[1], *[x for p in f[2] for x in p])
        head = json.dumps(dict(bones=names, places=['hips'] + more, clips=clips), separators=(',', ':')).encode(); head += b' ' * (-len(head) % 4); (OUT / (w['id'] + '.moves.bin')).write_bytes(struct.pack('<I', len(head)) + head + bytes(blob)); print(w['id'], (OUT / (w['id'] + '.moves.bin')).stat().st_size // 1024, 'KB', flush=True)
    page = (HERE / 'index.html').read_text(encoding='utf-8'); line = 'const ARMOR=' + json.dumps(shown, ensure_ascii=False, separators=(',', ':')) + ';\n'
    (HERE / 'index.html').write_text(re.sub(r'const ARMOR=.*?;\n', lambda m: line, page), encoding='utf-8'); print('done')

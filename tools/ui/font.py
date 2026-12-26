"""Cuts the brush font down to the characters the game uses.
    python3 tools/ui/font.py <folder with the files of the npm package @fontsource/yuji-boku>
Run it again whenever a new kanji appears in a script. Yuji Boku, SIL Open Font License."""
import sys, glob, subprocess
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.merge import Merger
from fontTools.subset import Subsetter, Options
game = Path(__file__).resolve().parent.parent.parent / 'game'
need = {c for p in game.rglob('*.gd') for c in p.read_text() if 0x3000 < ord(c) < 0xa000}
parts = []
for f in sorted(glob.glob(sys.argv[1] + '/*.woff2')):
    t = TTFont(f); own = {c for c in need if ord(c) in t.getBestCmap()}
    if own:
        need -= own; o = Options(); o.layout_features = []; s = Subsetter(o); s.populate(unicodes=[ord(c) for c in own]); s.subset(t)
        t.flavor = None; t.save(f'/tmp/yuji_{len(parts)}.ttf'); parts.append(f'/tmp/yuji_{len(parts)}.ttf')
assert not need, 'not in the font: ' + ''.join(need)
t = Merger().merge(parts) if len(parts) > 1 else TTFont(parts[0]); t.flavor = 'woff2'; t.save(game / 'journey/font/yuji_boku_kanji.woff2')
print(len(t.getBestCmap()), 'characters')

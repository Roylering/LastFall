"""Writes docs/Sound_plan.md (the tables) and the listening page.
python3 pages.py [listen.html <folder with the old game/audio> <folder made by alternatives.py> "Title=scene.wav" ...]"""
import base64, html, json, os, re, subprocess, sys
import soundfile
from build import BANK, OUT
from words import GROUPS, ROUND, CHOICES
here = os.path.dirname(os.path.abspath(__file__))
USED = json.load(open(os.path.join(here, "sources_used.json")))
S = json.load(open(os.path.join(here, "sources.json")))
known = {i[0] for g in GROUPS for i in g[2]}
assert not set(BANK) - known, "no words for %s" % (set(BANK) - known)


def table():
    t = ["## Every sound", "", "Level: dB in the game, loudest tenth of a second (what never stops: loudest three seconds). \"Built\" means made in `synth.py`; most sounds are recordings with a built part.", ""]
    for g, _, items in GROUPS:
        t += ["### " + g, "", "| Id | What | Files | Bus | Level | Made from |", "|---|---|---|---|---|---|"]
        for id, name, more in items:
            if id not in USED:
                continue
            packs = sorted({f.split("/")[0] for f in USED[id]["from"]})
            t.append("| `%s` | %s | %d | %s | %g | %s |" % (id, name + (": " + more if more else ""), len(USED[id]["files"]), BANK[id]["bus"], BANK[id]["level"], ", ".join("%d" % S[p]["no"] for p in packs) or "built"))
        t.append("")
    t += ["## Sources and licences", "", "All of them are CC0 (public domain): free for a paid game, no credit needed. We name the authors all the same. \"Mirror only\" means: the CC0 mirror says so, but the original page could not be read. The numbers are those of the table above.", "", "| No. | Pack | By | Where from | Licence | Licence seen | Files used |", "|---|---|---|---|---|---|---|"]
    count = {}
    for f in {f for u in USED.values() for f in u["from"]}:
        count[f.split("/")[0]] = count.get(f.split("/")[0], 0) + 1
    for p, s in sorted(S.items(), key=lambda q: q[1]["no"]):
        if p in count:
            t.append("| %d | %s | %s | %s | %s | %s | %d |" % (s["no"], s["title"], s["by"], s["url"], s["licence"], s["checked"], count[p]))
    i = next(k for k, l in enumerate(t) if l.startswith("## Sources"))
    open(os.path.join(OUT, "CREDITS.md"), "w").write("# Where the sounds of Last Fall come from\n\nMade by the workshop in `tools/sound_builder` from the recordings below. Written by `pages.py`.\n\n" + "\n".join(l for l in t[i:]).replace("The numbers are those of the table above.", "") + "\n")
    f = os.path.join(here, "../../docs/Sound_plan.md")
    text = open(f).read()
    head = text.split("<!-- made by tools/sound_builder/pages.py -->")[0]
    open(f, "w").write(head + "<!-- made by tools/sound_builder/pages.py -->\n\n" + "\n".join(t) + "\n")


def mp3(path, most=None, rate="48k", ch="1"):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", path, *(["-t", str(most), "-af", "afade=t=out:st=%g:d=1" % (most - 1)] if most else []), "-ac", ch, "-c:a", "libmp3lame", "-b:a", rate, "-f", "mp3", "-"], capture_output=True).stdout
    return "data:audio/mpeg;base64," + base64.b64encode(r).decode()


def page(out, before, others, scenes):
    data, rows = {}, []
    e = html.escape

    def put(key, files, loop=False):
        if key not in data:
            data[key] = [mp3(f, 12 if loop else None, "96k" if loop else "48k", "2" if loop else "1") for f in files]
        return '<div class="v"><button class="p" data-id="%s" aria-label="Play all">&#9654;</button>%s</div>' % (key, "".join('<button data-id="%s" data-n="%d">%d</button>' % (key, k, k + 1) for k in range(len(files))) if len(files) > 1 else "")

    def there(folder, id):
        f = [os.path.join(r, x) for r, _, fs in os.walk(folder) for x in fs if re.fullmatch(re.escape(id) + r"_\d+\.(wav|ogg)", x)]
        return sorted(f, key=lambda x: int(re.search(r"_(\d+)\.", x)[1]))

    rows.append('<section><h2>In the game</h2><p>Recorded by the game itself: exactly what you hear when you play.</p>%s</section>' % "".join('<div class="s"><b class="n">%s</b><audio controls preload="none" src="%s"></audio></div>' % (e(t), mp3(f, None, "80k", "2")) for t, f in scenes))
    c = []
    for k, (title, options) in enumerate(CHOICES, 1):
        c.append('<h3>%d. %s</h3>' % (k, e(title)) + "".join('<div class="s"><div class="n"><b>%s</b> %s%s</div>%s</div>' % (a, e(w), ' <em>in the game now</em>' if now else "", put("c%d%s" % (k, a), there(others, "%d%s" % (k, a)))) for a, w, now in options))
    rows.append('<section class="first"><h2>Please choose</h2><p>Here I was not sure. A letter is enough as an answer, for example: 1 A, 2 C.</p>%s</section>' % "".join(c))
    changed = set()
    for g, note, items in ROUND:
        t = ""
        for old, new, name in items:
            changed.add(new)
            o = there(before, old)
            t += '<div class="s"><b class="n">%s</b><div class="c"><i>Old</i>%s</div><div class="c new"><i>New</i>%s</div></div>' % (e(name), put("o_" + old, o) if o else "", put(new, [os.path.join(OUT, f) for f in USED[new]["files"]]))
        rows.append('<section><h2>%s</h2><p>%s</p>%s</section>' % (e(g), e(note), t))
    rows.append('<h2 class="rest">Not touched</h2><p>Everything else is as you heard it. What you called good was not opened: parry, birds, the broom, Earthbreaker.</p>')
    for g, note, items in GROUPS:
        t = "".join('<div class="s"><div class="n"><b>%s</b>%s</div>%s</div>' % (e(n), "<span>%s</span>" % e(w) if w else "", put(i, [os.path.join(OUT, f) for f in USED[i]["files"]], BANK[i].get("loop"))) for i, n, w in items if i in USED and i not in changed)
        if t:
            rows.append('<details><summary>%s</summary>%s</details>' % (e(g), t))
    open(out, "w").write(PAGE.replace("@@ROWS", "\n".join(rows)).replace("@@DATA", json.dumps(data)))
    print(out, os.path.getsize(out) // 1000, "kB,", len(changed), "changed")


PAGE = """<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Last Fall: sounds, second round</title>
<style>
:root{--paper:#efe6d2;--ink:#221d1a;--soft:#6d6152;--red:#a8322b;--line:#cbbd9f}
@media(prefers-color-scheme:dark){:root{--paper:#1f1b18;--ink:#eadfca;--soft:#a99c86;--red:#d8685c;--line:#453c33}}
*{box-sizing:border-box}body{margin:0;background:var(--paper);color:var(--ink);font:16px/1.5 Georgia,"Hiragino Mincho ProN",serif}
main{max-width:940px;margin:0 auto;padding:32px 16px 96px}h1{font-size:34px;font-weight:600;margin:0}h2{font-size:21px;margin:44px 0 4px}h3{font-size:16px;margin:20px 0 4px}p{margin:0 0 12px;color:var(--soft);max-width:68ch}
.s{display:flex;align-items:center;gap:8px 16px;padding:8px 0;border-top:1px solid var(--line);flex-wrap:wrap}.n{flex:1 1 200px}.n span{display:block;color:var(--soft);font-size:14px}em{color:var(--red);font-style:normal;font-size:14px;margin-left:8px}
.c{display:flex;align-items:center;gap:8px;flex:1 1 300px}.c i{font-style:normal;color:var(--soft);width:32px;font-size:14px}.new i{color:var(--red)}
button{font:inherit;color:inherit;background:none;border:1px solid var(--line);min-width:36px;height:36px;padding:0;cursor:pointer}button:hover,button:focus-visible{border-color:var(--red);outline:none}button.on{background:var(--red);border-color:var(--red);color:#fff}
.v{display:flex;gap:4px;flex-wrap:wrap}.p{width:44px;font-size:13px}.first{border:2px solid var(--red);padding:0 16px 12px;margin-top:40px}.first h2{margin-top:16px}
.bar{position:sticky;top:0;background:var(--paper);border-bottom:1px solid var(--line);padding:8px 0;z-index:1;margin-top:8px}.bar button{padding:0 16px}audio{flex:1 1 300px;max-width:100%}
details{border-top:1px solid var(--line)}summary{cursor:pointer;padding:10px 0;font-weight:600}
</style></head><body><main><h1>Last Fall: sounds, second round</h1><p>After your verdict. The arrow plays all variations one after another, a number plays one.</p>
<div class="bar"><button id="stop">Stop</button></div>
@@ROWS</main><script>
const D=@@DATA;let a=null,run=0;
function mark(id,n){document.querySelectorAll('.on').forEach(b=>b.classList.remove('on'));if(id)document.querySelectorAll(`button[data-id="${id}"]`).forEach(b=>{if(b.dataset.n===undefined||+b.dataset.n===n)b.classList.add('on')})}
function one(id,n){return new Promise(ok=>{if(a)a.pause();a=new Audio(D[id][n]);a.volume=.8;a.onended=ok;a.onerror=ok;mark(id,n);a.play().catch(ok)})}
document.addEventListener('click',async e=>{const b=e.target.closest('button');if(!b)return;const me=++run;if(b.id==='stop'){if(a)a.pause();document.querySelectorAll('audio').forEach(x=>x.pause());mark();return}
const id=b.dataset.id;if(b.dataset.n!==undefined){await one(id,+b.dataset.n)}else for(let i=0;i<D[id].length&&me===run;i++){await one(id,i);if(me===run)await new Promise(r=>setTimeout(r,250))}if(me===run)mark()});
</script></body></html>"""

if __name__ == "__main__":
    table()
    if len(sys.argv) > 1:
        page(sys.argv[1], sys.argv[2], sys.argv[3], [a.split("=", 1) for a in sys.argv[4:]])

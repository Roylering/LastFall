"""Writes docs/Sound_plan.md (the tables) and the listening page. python3 pages.py [listen.html [scene.wav ...]]"""
import base64, html, json, os, re, subprocess, sys
import soundfile
from build import BANK, OUT
from words import GROUPS, UNSURE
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


def page(out, scenes):
    data, rows = {}, []

    def row(id, name, more):
        b = BANK[id]
        n = len(USED[id]["files"])
        if id not in data:
            data[id] = {"lv": b["level"], "f": [mp3(os.path.join(OUT, f), 12 if b.get("loop") else None, "96k" if b.get("loop") else "64k", "2" if b.get("loop") else "1") for f in USED[id]["files"]]}
        return '<div class="s"><button class="p" data-id="%s" aria-label="Play %s">&#9654;</button><div class="n"><b>%s</b>%s</div><div class="v">%s</div></div>' % (
            id, html.escape(name), html.escape(name), "<span>%s</span>" % html.escape(more) if more else "", "".join('<button data-id="%s" data-n="%d">%d</button>' % (id, i, i + 1) for i in range(n)) if n > 1 else "")
    names = {i[0]: i[1] for g in GROUPS for i in g[2]}
    if scenes:
        rows.append('<section><h2>Whole scenes</h2><p>Recorded by the game itself: exactly what the player hears.</p>%s</section>' % "".join('<div class="w"><b>%s</b><audio controls preload="none" src="%s"></audio></div>' % (html.escape(t), mp3(f, None, "80k", "2")) for t, f in scenes))
    rows.append('<section class="first"><h2>Please listen to these first</h2><p>I cannot hear, I can only measure. These are the ones I am least sure of.</p>%s</section>' % "".join(row(i, names[i], w) for i, w in UNSURE if i in USED))
    for g, note, items in GROUPS:
        rows.append('<section><h2>%s</h2><p>%s</p>%s</section>' % (html.escape(g), html.escape(note), "".join(row(*i) for i in items if i[0] in USED)))
    open(out, "w").write(PAGE.replace("@@ROWS", "\n".join(rows)).replace("@@DATA", json.dumps(data)).replace("@@COUNT", "%d sounds, %d files" % (len(USED), sum(len(u["files"]) for u in USED.values()))))
    print(out, os.path.getsize(out) // 1000, "kB")


PAGE = """<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Last Fall: the sounds</title>
<style>
:root{--paper:#efe6d2;--ink:#221d1a;--soft:#6d6152;--red:#a8322b;--line:#cbbd9f}
@media(prefers-color-scheme:dark){:root{--paper:#1f1b18;--ink:#eadfca;--soft:#a99c86;--red:#d8685c;--line:#453c33}}
*{box-sizing:border-box}body{margin:0;background:var(--paper);color:var(--ink);font:16px/1.5 Georgia,"Hiragino Mincho ProN",serif}
main{max-width:860px;margin:0 auto;padding:32px 16px 96px}h1{font-size:34px;font-weight:600;margin:0}h2{font-size:21px;margin:40px 0 4px}p{margin:0 0 12px;color:var(--soft);max-width:66ch}
.s,.w{display:flex;align-items:center;gap:12px;padding:8px 0;border-top:1px solid var(--line);flex-wrap:wrap}.n{flex:1 1 230px}.n span{display:block;color:var(--soft);font-size:14px}
button{font:inherit;color:inherit;background:none;border:1px solid var(--line);min-width:36px;height:36px;cursor:pointer}button:hover,button:focus-visible{border-color:var(--red);outline:none}button.on{background:var(--red);border-color:var(--red);color:#fff}
.p{width:44px;height:44px;font-size:14px}.v{display:flex;gap:4px;flex-wrap:wrap}.first{border:2px solid var(--red);padding:0 16px 8px;margin-top:32px}.first h2{margin-top:16px}
.bar{position:sticky;top:0;background:var(--paper);border-bottom:1px solid var(--line);padding:8px 0;display:flex;gap:16px;align-items:center;flex-wrap:wrap;z-index:1;margin-top:16px}label{display:flex;gap:8px;align-items:center;min-height:36px}.w audio{flex:1 1 300px}.w b{flex:0 1 220px}
</style></head><body><main><h1>Last Fall: the sounds</h1><p>@@COUNT. The arrow plays all variations one after another, a number plays one.</p>
<div class="bar"><button id="stop" style="padding:0 12px">Stop</button><label><input type="checkbox" id="real"> As loud as in the game</label></div>
@@ROWS</main><script>
const D=@@DATA;let a=null,run=0;const real=document.getElementById('real');
function mark(id,n){document.querySelectorAll('.on').forEach(b=>b.classList.remove('on'));if(id)document.querySelectorAll(`button[data-id="${id}"]`).forEach(b=>{if(b.dataset.n===undefined||+b.dataset.n===n)b.classList.add('on')})}
function one(id,n){return new Promise(ok=>{if(a)a.pause();a=new Audio(D[id].f[n]);a.volume=real.checked?Math.min(1,Math.pow(10,(D[id].lv+8.5)/20)):0.8;a.onended=ok;a.onerror=ok;mark(id,n);a.play().catch(ok)})}
document.addEventListener('click',async e=>{const b=e.target.closest('button');if(!b)return;const me=++run;if(b.id==='stop'){if(a)a.pause();mark();return}
const id=b.dataset.id;if(b.dataset.n!==undefined){await one(id,+b.dataset.n)}else for(let i=0;i<D[id].f.length&&me===run;i++){await one(id,i);if(me===run)await new Promise(r=>setTimeout(r,180))}if(me===run)mark()});
</script></body></html>"""

if __name__ == "__main__":
    table()
    if len(sys.argv) > 1:
        page(sys.argv[1], [a.split("=", 1) for a in sys.argv[2:]])

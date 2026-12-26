"""Fetches the free recordings the sounds are made of (only those really used). python3 fetch.py <folder>, then SOUND_SOURCES=<folder> python3 build.py
Where from, who made them and under which licence: sources.json"""
import concurrent.futures as cf, json, os, subprocess, sys, urllib.parse
here = os.path.dirname(os.path.abspath(__file__))
S = json.load(open(os.path.join(here, "sources.json")))
files = sorted({f for u in json.load(open(os.path.join(here, "sources_used.json"))).values() for f in u["from"]})
to = sys.argv[1]


def get(f):
    pack, rest = f.split("/", 1)
    s = S[pack]
    out = os.path.join(to, f)
    if os.path.exists(out):
        return 0
    os.makedirs(os.path.dirname(out), exist_ok=True)
    path = (s.get("prefix", {}).get(rest.split("/", 1)[0], "") + rest) if pack in ("vcsl", "kenney-impact") else f
    return subprocess.run(["curl", "-sf", "--retry", "3", "-m", "200", "-o", out, "https://raw.githubusercontent.com/%s/HEAD/%s" % (s["mirror"], urllib.parse.quote(path))]).returncode


with cf.ThreadPoolExecutor(12) as ex:
    bad = [f for f, r in zip(files, ex.map(get, files)) if r]
print(len(files), "recordings,", len(bad), "failed", bad[:5])

"""Rebuilds a character from code, puts him in the game, and refreshes his viewer page.

    pip install numpy scipy scikit-image shapely fast_simplification
    python tools/rebuild.py ronin --godot C:/path/to/Godot.exe
    python tools/rebuild.py ganzo --godot C:/path/to/Godot.exe

Body, face, clothes and colours: tools/<name>_builder/build.py.
The shapes a face can make, and the shared sculpting tools: tools/ronin_builder/.
How they move is NOT here: that is game/scripts/<name>_moves.gd, and <name>_faces.gd for expressions.
Leave out --godot to rebuild only the model in the game.
"""
import argparse, json, re, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILDER = ROOT / "tools" / "ronin_builder"
GAME = ROOT / "game"

ap = argparse.ArgumentParser()
ap.add_argument("who", choices=["ronin", "ganzo"])
ap.add_argument("--godot", help="path to the Godot program, needed to record his moves for the viewer")
args = ap.parse_args()
WHO = args.who
VIEWER = ROOT / "tools" / ("viewer" if WHO == "ronin" else "viewer_" + WHO)

with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    for f in ("build.py", "head.py", "kit.py", "faces.py", "sdf.py", "export.py"):
        shutil.copy(BUILDER / f, tmp)
    shutil.copy(ROOT / "tools" / f"{WHO}_builder" / "build.py", tmp)
    subprocess.run([sys.executable, "build.py"], cwd=tmp, check=True)
    subprocess.run([sys.executable, "-c", f"import export; export.write('ronin.glb', pieces={WHO == 'ronin'})"], cwd=tmp, check=True)
    shutil.copy(tmp / "ronin.glb", GAME / "characters" / f"{WHO}.glb")
    if not args.godot:
        print("Model updated. Run again with --godot to refresh the viewer.")
        sys.exit()

    # Record every move from a scratch copy of the game
    game = tmp / "game"
    shutil.copytree(GAME, game, ignore=shutil.ignore_patterns(".godot"))
    out = tmp / "moves.json"
    script = (BUILDER / "record_moves.gd").read_text(encoding="utf-8").replace("@OUT@", out.as_posix())
    (game / "tests" / "record_moves.gd").write_text(script, encoding="utf-8")
    scene = (game / "tests" / "animation_check.tscn").read_text(encoding="utf-8").replace("animation_check.gd", "record_moves.gd")
    (game / "tests" / "record_moves.tscn").write_text(scene, encoding="utf-8")
    subprocess.run([args.godot, "--headless", "--path", str(game), "--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.run([args.godot, "--headless", "--path", str(game), "res://tests/record_moves.tscn", "--", f"--who={WHO}"], stdout=subprocess.DEVNULL)
    if not out.exists():
        sys.exit("Godot did not record the moves. Open the game in Godot and look for script errors.")
    b = json.loads(out.read_text(encoding="utf-8"))
    clips = {}
    for name, frames in b["clips"].items():
        tracks = {}
        for i, bone in enumerate(b["names"]):
            q = [f[0][i] for f in frames]
            for j in range(1, len(q)):
                if sum(x * y for x, y in zip(q[j - 1], q[j])) < 0:
                    q[j] = [-x for x in q[j]]
            tracks[bone] = q
        moved = {n: [f[2][i] for f in frames] for i, n in enumerate(["sword", "saya", "gourd", "sode"] + ["sodeR"])}
        clips[name] = ([i / 30 for i in range(len(frames))], tracks, [f[1] for f in frames], moved, [f[6] or {} for f in frames])
    for name, mix in b["expressions"].items():      # each expression is also an animation of its own
        clips["Face " + name.replace("_", " ")] = ([0, 0.5], {}, None, {}, [mix or {}, mix or {}])
    (tmp / "clips.json").write_text(json.dumps(clips))
    subprocess.run([sys.executable, "-c", "import json,export; export.write('ronin_view.glb', json.load(open('clips.json')), pieces=" + str(WHO == "ronin") + ")"], cwd=tmp, check=True)
    shutil.copy(tmp / "ronin_view.glb", VIEWER / f"{WHO}.glb")
    flags = {k: ["".join(str(int(f[n])) for f in r) for n in (3, 4, 5)] for k, r in b["clips"].items()}
    page = (VIEWER / "index.html").read_text(encoding="utf-8")
    line = "const SHEATH=" + json.dumps(flags, separators=(",", ":")) + ";\n"
    (VIEWER / "index.html").write_text(re.sub(r"const SHEATH=.*?;\n", lambda m: line, page), encoding="utf-8")
    print("Model, moves and viewer updated.")

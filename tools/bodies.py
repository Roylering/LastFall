"""After a change to a character or an armor: rounds the models, lets Godot import them and makes the whole bodies (characters/whole).

    python tools/bodies.py --godot <path to godot> [red_maple ganzo ...]      without names: all of them, about ten minutes"""
import os, subprocess, sys

here = os.path.dirname(os.path.abspath(__file__))
game = os.path.join(here, "..", "game")
args = sys.argv[1:]
godot = args.pop(args.index("--godot") + 1) if "--godot" in args else "godot"
args = [a for a in args if a != "--godot"]
own = os.path.join(game, "override.cfg")          # only while this runs: the strongest packing
subprocess.check_call([sys.executable, os.path.join(here, "round_glb.py")])
subprocess.check_call([godot, "--headless", "--path", game, "--import"])
try:
    open(own, "w").write("[compression]\n\nformats/zstd/compression_level=19\n")
    subprocess.check_call([godot, "--headless", "--path", game, "-s", os.path.join(here, "armor_builder", "whole.gd")] + (["--", ",".join(args)] if args else []))
finally:
    if os.path.exists(own):
        os.remove(own)

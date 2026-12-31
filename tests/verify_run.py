"""Independent audit of the supplied complete run, CPython 3.10+ stdlib.
No Godot, state snapshots or files written by the game are used.
"""
from pathlib import Path
import json

root = Path(__file__).resolve().parents[1]
d = json.loads((root / "materials/route.json").read_text(encoding="utf-8"))
line = "".join(sec["tiles"] for sec in d["segments"])
tokens = (root / "reference/gold.rle").read_text(encoding="ascii").strip()
tape = []
for run in tokens.split(","):
    value, duration = map(int, run.split("x"))
    assert 0 <= value <= 3 and 0 < duration <= d["deadline_ticks"] - len(tape)
    tape.extend([value] * duration)

# This auditor expects a clean reference run. Reject any collision immediately.
# Jump height is evaluated analytically from takeoff tick, not by integration.
width = d["tile_width"]
offset = d["centre_delta"]
ticks = d["tiles_per_sector"] * width
jump_at = None
x = hold = previous = normal = 0
finish = len(line) * width
splits, marks, windows, seen = [], [], [], set()
for n, flags in enumerate(tape, 1):
    assert x < finish, "Input after delivery"
    hold = hold + 1 if flags & 2 and jump_at is None else 0
    if flags & 1 and not previous & 1 and jump_at is None and not hold:
        jump_at = n
    previous = flags
    height = 0
    if jump_at is not None:
        step = n - jump_at + 1
        height = max(0, (2*d["takeoff"] + 1 - step)*step//2)
        if height == 0:
            jump_at = None
    speed = d["base_speed"]
    if windows and n <= windows[-1][1]:
        speed = d["boost_speed"]
    if hold > 43:
        speed = 7
    start = x
    x = min(x + speed, finish)
    if start // ticks < x // ticks:
        splits.append(n)
    if x == finish:
        break
    i, local = divmod(x, width)
    kind = line[i]
    delta = local - (width//2 + offset[i])
    if kind == "C" and abs(delta) < d["half_crate_band"]:
        assert height >= d["crate_height"], (n, "crate", height)
    if kind == "G" and abs(delta) < d["half_gap"]:
        assert height > 0, (n, "water")
    if kind == "S" and abs(delta) < d["half_sorter_band"]:
        assert hold >= 4 and height == 0, (n, "gate")
    if kind in "CSGH" and i not in seen and abs(delta) <= 38:
        good = (hold >= 4) if kind == "S" else (height >= d["postmark_lift"])
        if good:
            seen.add(i)
            marks.append((n, i, x))
            if len(marks) % d["postal_combo"] == 0:
                windows.append((n+1, n+d["boost_ticks"]))
    if kind in "CSGH" and delta >= 150:
        assert i in seen, (n, "missed", i)
assert x == finish and n == len(tape)
assert len(marks) == 24 and len(windows) == 8
assert splits == [1112, 2204, 3296]
print(f"RLE frames {n} | x {x} | postmarks {len(marks)} | splits {splits}")
print("Contact steps", [m[0] for m in marks])
print("Speed windows", windows)
print("PASS independent closed-form jump and clean delivery")

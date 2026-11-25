#!/usr/bin/env python3
"""Read a scene audit (tools/scene_audit.sh): what the camera sees and what it costs.
Usage: python3 tools/scene_audit.py logs/audit_<name>.json [logs/audit_<base>.json]
With a base file the mesh and draw numbers are shown as base -> now."""
import json, sys

def load(p):
    with open(p) as f: return json.load(f)

def med(a):
    a = sorted(a)
    return a[len(a) // 2] if a else 0

d = load(sys.argv[1])
b = load(sys.argv[2]) if len(sys.argv) > 2 else None
print(f"viewport {d['viewport'][0]:.0f}x{d['viewport'][1]:.0f}  (PixelPost draws the 3D at half of this)")
kinds = sorted(d["kinds"], key=lambda k: -d["kinds"][k])
print("camera kinds (samples):", ", ".join(f"{k} {d['kinds'][k]}" for k in kinds))
for kind in kinds:
    print(f"\n[{kind}]  on screen %, px per metre min / mean / max")
    if kind in d.get("reach", {}):
        print("  view reach by depth z (half-width m, top height m): " + ", ".join(f"z{z}: {v[0]:.1f}/{v[1]:.1f}" for z, v in d["reach"][kind].items()))
    for name, s in d["places"][kind].items():
        n, on, lo, total, hi = s[:5]
        at = f"  at {s[5][0]},{s[5][1]}" if len(s) > 5 else ""
        if on == 0: print(f"  {name:32s}   0%"); continue
        print(f"  {name:32s} {100 * on / n:3.0f}%  {lo:5.0f} / {total / on:5.0f} / {hi:5.0f}{at}")

def cost(x):
    return {m["name"]: m for m in x["meshes"]}
now, base = cost(d), cost(b) if b else {}
print("\nmeshes: triangles (instances)")
tot = tot_b = 0
for name in sorted(now, key=lambda k: -now[k]["tris"]):
    m = now[name]; tot += m["tris"]
    was = f"{base[name]['tris']:>7} -> " if name in base else ("    new -> " if b else "")
    print(f"  {name:22s} {was}{m['tris']:>7} ({m['instances']})")
if b: tot_b = sum(m["tris"] for m in b["meshes"])
def pair(key, f=lambda v: v):
    return (f"{f(b[key])} -> " if b else "") + f"{f(d[key])}"
print(f"  total triangles {str(tot_b) + ' -> ' if b else ''}{tot}")
print(f"nodes under the world {pair('nodes')}, labels {pair('labels')}, people {pair('people')}")
print(f"draw calls median {pair('draws', med)}, max {pair('draws', max)}; primitives median {pair('prims', med)}")
if d.get("gpu_ms") and max(d["gpu_ms"]) > 0:   # 0 where the renderer has no GPU timer (the Mac)
    print(f"GPU ms on the 3D + UI viewport, median {pair('gpu_ms', lambda v: round(med(v), 2))}; renderer CPU ms median {pair('render_cpu_ms', lambda v: round(med(v), 2))}")

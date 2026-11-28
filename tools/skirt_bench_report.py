#!/usr/bin/env python3
"""skirt_bench_report.py <name> [base]: the skirt bench's numbers per view, and the change from a base run."""
import json, sys, os

ROOT = os.path.join(os.path.dirname(__file__), "..", "logs", "skirt_bench")
ROWS = [("panty", "panty px showing", "mean"), ("panty_side", "  beside / through the skirt", "mean"), ("panty_below", "  below the hem (fine)", "mean"), ("panty_frames", "frames with panty showing", None),
        ("thigh_side", "thigh px beside the skirt's top", "mean"), ("thigh_in", "thigh px seen through it", "mean"), ("thigh_over", "thigh px in the waist opening (fine)", "mean"),
        ("flicker", "flicker px", "mean"), ("flicker_frames", "frames with flicker", None),
        ("skirt", "skirt px", "mean"), ("pop_mm", "cloth pop mm", "p95"), ("pop_frames", "frames with a pop > 1 cm", None),
        ("deep_mm", "deepest in a thigh mm", "p95"), ("stretch", "worst stretch", "max"), ("above", "points above the band", "max"),
        ("frames_not_one_step", "frames with 0 or 2 cloth steps", None),
        ("lead_mm", "newest tick ahead of drawn hips mm", "p95")]

def load(name, view):
    with open(os.path.join(ROOT, "%s_%s.json" % (name, view))) as f: return json.load(f)["summary"]

def val(s, key, stat):
    v = s[key]
    return v[stat] if stat else v

name = sys.argv[1]
base = sys.argv[2] if len(sys.argv) > 2 else None
for view in ("match", "hero", "orbit"):
    if not os.path.exists(os.path.join(ROOT, "%s_%s.json" % (name, view))): continue
    s = load(name, view)
    b = load(base, view) if base else None
    print("== %s view, %d frames%s" % (view, s["frames"], (" (base %s)" % base) if base else ""))
    for key, label, stat in ROWS:
        v = val(s, key, stat)
        line = "  %-28s %10.2f" % (label + (" (%s)" % stat if stat else ""), v)
        if b and key in b:
            bv = val(b, key, stat)
            line += "   base %10.2f   %+.2f" % (bv, v - bv)
        print(line)
    if "angles" in s:
        ba = {(a["yaw"], a["elev"]): a for a in b["angles"]} if b and "angles" in b else {}
        print("  per angle (yaw from her facing, degrees above the hips): %% of the skirt's pixels%s" % (", change from base in brackets" if ba else ""))
        print("    %4s %5s %6s | %12s %12s %12s %12s %12s %12s" % ("yaw", "elev", "frames", "panty side", "panty hem", "thigh side", "thigh thru", "thigh open", "flicker"))
        def share(a, key): return 100.0 * a[key] / max(a["skirt"], 1.0)
        def cell(a, key):
            base = ba.get((a["yaw"], a["elev"]))
            text = "%.1f" % share(a, key)
            if base and key in base: text += " (%+.1f)" % (share(a, key) - share(base, key))
            return text.rjust(12)
        for a in s["angles"]:
            print("    %4d %5.0f %6d | %s %s %s %s %s %s" % (a["yaw"], a["elev"], a["frames"], cell(a, "panty_side"), cell(a, "panty_below"), cell(a, "thigh_side"), cell(a, "thigh_in"), cell(a, "thigh_over"), cell(a, "flicker")))

#!/usr/bin/env python3
"""Create the editable shot style poses (data/postures/30+) as first drafts.
Usage: python3 tools/make_shot_styles.py [--force | --rules]
Each style file is a copy of its parent contact pose (scripts/shot_style.gd STYLES) with a new
id and name, no reach zone (the contact planner never picks it) and a draft Wind-up / Finish.
The game plays the difference between the style file and its parent on any contact pose, so
edit the style in Pose Studio or with tools/pose_set.py s<id> like any stroke.
An existing style file is kept (your edits) unless --force is given.

Draft values per style:
  wind / fin      length of the Wind-up / Finish paddle travel, as a share of the parent's
  wind_add / fin_add   metres added after that (forehand side, up, forward)
  sweep           length of the finish in time, as a share of the parent's
  windup / finish body fields added at that key (crouch_amount, torso_pitch_deg, weight_shift ...)
"""
import glob, os, re, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "pose_studio"))
import tres_edit  # noqa: E402

# id: (file slug, shown name, parent id, draft)
DRAFTS = {
    30: ("deep_return", "Style: Deep Return", 0, dict(wind=0.7, fin=0.8, sweep=1.1)),
    31: ("chip_return", "Style: Chip Return", 0, dict(wind=0.45, wind_add=(0, 0.3, 0), fin=0.5, fin_add=(0, -0.3, 0.2), sweep=0.9, finish={"torso_pitch_deg": 4.0})),
    34: ("drop_shot", "Style: Drop", 13, dict(wind=0.5, fin=0.6, fin_add=(0, 0.1, 0.05), sweep=1.3, windup={"crouch_amount": 0.08})),
    35: ("drip", "Style: Drip", 13, dict(wind=0.75, fin=0.9, fin_add=(0, 0.15, 0), sweep=1.0)),
    36: ("passing_shot", "Style: Passing Shot", 0, dict(wind=0.9, fin=1.1, sweep=1.0)),
    37: ("half_volley", "Style: Half Volley", 5, dict(wind=0.3, fin=0.5, sweep=0.8, windup={"crouch_amount": 0.1})),
    38: ("topspin_lob", "Style: Topspin Lob", 5, dict(wind=0.8, fin=1.0, fin_add=(0, 0.3, 0), sweep=1.1)),
    39: ("defensive_lob", "Style: Defensive Lob", 5, dict(wind=0.45, fin=0.8, fin_add=(0, 0.3, 0), sweep=1.3, finish={"torso_pitch_deg": -6.0})),
    40: ("push_dink", "Style: Push Dink", 13, dict(wind=0.55, fin=0.35, fin_add=(0, -0.08, 0.1), sweep=0.9, windup={"crouch_amount": 0.1})),
    41: ("lift_dink", "Style: Lift Dink", 5, dict(wind=0.25, fin=0.4, fin_add=(0, 0.15, 0), sweep=1.2, windup={"crouch_amount": 0.12})),
    42: ("roll_dink", "Style: Roll Dink", 13, dict(wind=0.4, wind_add=(0, -0.06, 0), fin=0.6, fin_add=(0, 0.2, 0), sweep=0.9, windup={"crouch_amount": 0.08})),
    43: ("slice_dink", "Style: Slice Dink", 13, dict(wind=0.4, wind_add=(0, 0.15, 0), fin=0.45, fin_add=(0, -0.2, 0.12), sweep=1.0, windup={"crouch_amount": 0.08})),
    44: ("dink_volley", "Style: Dink Volley", 1, dict(wind=0.8, fin=0.8, fin_add=(0, -0.03, 0.05), sweep=0.8)),
    50: ("punch_volley", "Style: Punch Volley", 1, dict(wind=1.5, fin=1.8, fin_add=(0, 0, 0.1), sweep=0.7, finish={"weight_shift": 0.15})),
    51: ("block", "Style: Block", 1, dict(wind=0.3, fin=0.3, sweep=0.6)),
    52: ("reset", "Style: Reset", 15, dict(wind=0.85, fin=0.5, sweep=0.9, windup={"crouch_amount": 0.08})),   # wind-up kept near the pose's own: 0.5 raised wobbly wind-ups from 18% to 27% (shots_v3)
    53: ("drop_volley", "Style: Drop Volley", 1, dict(wind=0.3, fin=0.3, fin_add=(0, -0.12, 0), sweep=0.7)),
    54: ("roll_volley", "Style: Roll Volley", 13, dict(wind=0.5, wind_add=(0, -0.05, 0), fin=0.8, fin_add=(0, 0.3, 0), sweep=0.9)),
    55: ("swinging_volley", "Style: Swinging Volley", 0, dict(wind=0.6, fin=0.9, sweep=0.9)),
    56: ("speed_up", "Style: Speed-Up", 1, dict(wind=2.0, fin=2.2, fin_add=(0, 0.05, 0.1), sweep=0.7, finish={"weight_shift": 0.15})),
    57: ("flick", "Style: Flick", 1, dict(wind=1.2, wind_add=(0, -0.05, 0), fin=1.6, fin_add=(0, 0.2, 0), sweep=0.6)),
    58: ("counter", "Style: Counter", 1, dict(wind=0.8, fin=1.2, sweep=0.6)),
    64: ("slice_overhead", "Style: Slice Overhead", 4, dict(wind=1.0, fin=1.0, fin_add=(-0.35, 0.1, 0), sweep=1.0)),
    67: ("chicken_wing", "Style: Chicken Wing", 1, dict(wind=0.3, fin=0.3, fin_add=(0.05, 0.03, 0), sweep=0.6, windup={"torso_pitch_deg": -4.0}, finish={"torso_pitch_deg": -4.0})),
    68: ("scorpion", "Style: Scorpion", 1, dict(wind=0.6, wind_add=(0, 0.1, 0), fin=1.4, fin_add=(0, -0.15, 0.12), sweep=0.6, contact={"crouch_amount": 0.35}, windup={"crouch_amount": 0.35}, finish={"crouch_amount": 0.3})),
    69: ("around_the_post", "Style: Around The Post", 10, dict(wind=0.8, fin=1.0, fin_add=(0, -0.2, 0.2), sweep=1.0, windup={"crouch_amount": 0.15}, finish={"crouch_amount": 0.15})),
    66: ("poach", "Style: Poach Finish", 0, dict(wind=0.55, fin=1.2, fin_add=(-0.15, -0.2, 0.15), sweep=0.8, finish={"weight_shift": 0.25, "torso_pitch_deg": 5.0})),
}
# Trigger and ball effect per style (posture_definition.gd "Shot Style"; only the fields that
# differ from the defaults). kind: 1 soft, 2 hard, 3 return, 4 lob, 5 lob under pressure, 6 smash.
# air: 1 volley, 2 after the bounce. zone: 1 kitchen, 2 mid-court, 3 back, 4 off the kitchen line.
# fav (favoured by): 1 roller, 2 slicer, 3 plain. spin: 1 flat, 2 topspin, 3 slice (0 keep).
RULES = {
    30: dict(kind=3, favoured_by=4, priority=10, spin=2, arc=-0.3),   # arc 0: with +0.3 returns flew as lobs (shots_v1)
    31: dict(kind=3, favoured_by=2, priority=5, spin=3, speed=-0.3, arc=-0.2),
    34: dict(kind=1, air=2, zone=3, priority=10),
    35: dict(kind=2, air=2, zone=2, charge_min=0.45, charge_max=0.75, priority=20, spin=2, arc=-0.3),
    36: dict(kind=2, air=2, zone=4, charge_min=0.6, aim_wide_min=1.7, favoured_by=4, priority=22, spin=2, speed=0.3),
    37: dict(trigger=1),   # off: with the style on, half-volleys snapped back (4 of 35) and flew higher and faster than without (shots_v2 against shots_off)
    38: dict(kind=4, favoured_by=7, priority=10, spin=2, spin_amount=1.3),
    39: dict(kind=5, priority=10, spin=1, arc=0.4),
    40: dict(kind=1, air=2, zone=1, favoured_by=3, priority=18, spin=3, spin_amount=0.8),
    41: dict(kind=1, air=2, zone=1, height_max=0.4, priority=30, spin=1, speed=-0.2),
    42: dict(kind=1, air=2, zone=1, height_min=0.45, favoured_by=1, priority=12),   # spin kept as planned: with topspin 16 of 210 roll dinks went into the net over four runs (7.6%; plain dinks 1.7%). Look only until the spin is tuned   # no extra spin or pace: 4 of 52 went into the net (shots_v1)
    43: dict(kind=1, air=2, zone=1, height_min=0.45, favoured_by=2, priority=15, spin=3, spin_amount=1.3),
    44: dict(kind=1, air=1, zone=1, height_max=0.95, priority=20, spin=1),
    50: dict(kind=2, air=1, charge_min=0.38, priority=10, spin=1, speed=0.3, arc=-0.2),
    51: dict(air=1, pace_min=7.0, charge_max=0.48, priority=30, speed=-0.2),   # -0.5 and flat put 4 of 45 in the net (0 of 30 without the style)
    52: dict(kind=1, zone=2, priority=10, spin=3),
    53: dict(kind=1, air=1, height_min=0.8, priority=15, spin=3, speed=-0.5),
    54: dict(kind=2, air=1, height_max=0.95, charge_min=0.6, favoured_by=1, priority=20, spin=2, spin_amount=1.4),
    55: dict(kind=2, air=1, zone=4, height_min=1.1, charge_min=0.6, favoured_by=4, priority=25, spin=2, speed=0.3),
    56: dict(kind=2, zone=1, charge_min=0.5, priority=20, spin=2, speed=0.4, arc=-0.3),
    57: dict(kind=2, air=1, zone=1, height_min=0.8, height_max=1.1, charge_min=0.5, priority=22, spin=2, spin_amount=1.3, speed=0.2),
    58: dict(kind=2, air=1, pace_min=8.0, charge_min=0.48, priority=30, spin=1, speed=0.2, arc=-0.2),
    64: dict(kind=6, favoured_by=2, only_favoured=1, priority=20, spin=3, speed=-0.1),
    # Body balls (fast, at the body, in the air): jammed at the paddle shoulder, or head-high and squatted under.
    67: dict(kind=8, height_min=1.15, height_max=1.45, priority=30, spin=1, speed=-1.0, effect_strength=2.0),   # a weak block: half a hold softer
    68: dict(kind=8, height_min=1.45, height_max=1.9, favoured_by=5, priority=35, spin=1, speed=0.3, arc=-0.3),   # contact_body=1 (squat at contact too) raised snap-backs in bench style_v3: off, the squat shows in Wind-up and Finish
    # Around the post: any shot met outside the net post, kept low so it can pass beside it.
    69: dict(zone=5, favoured_by=5, priority=50, spin=1, speed=0.2, arc=-1.0),
    # Poach finish: a hard volley at 0.9 m or higher on the partner's side of the pair.
    66: dict(kind=7, air=1, height_min=0.9, favoured_by=6, priority=40, spin=1, speed=0.4, arc=-0.3),
}
DEFAULTS = dict(trigger=0, kind=0, air=0, zone=0, side=0, contact_body=0, height_min=0.0, height_max=3.0, pace_min=0.0, pace_max=30.0, charge_min=0.0, charge_max=1.0,
                aim_wide_min=0.0, favoured_by=0, only_favoured=0, priority=10, effect_strength=1.0, spin=0, spin_amount=1.0, speed=0.0, arc=0.0)
VEC = re.compile(r"Vector3\(([^)]*)\)")


def with_rules(text, sid, overwrite):
    """Add the style's trigger / effect fields (all of them, so they can be read and edited in
    the file). Existing values are kept unless overwrite."""
    values = dict(DEFAULTS)
    values.update(RULES.get(sid, {}))
    for name, value in values.items():
        field = "style_" + name
        if not overwrite and tres_edit.get_value(text, "contact", field) is not None:
            continue
        text = put(text, "contact", field, ("%d" % value) if isinstance(value, int) else ("%.4g" % value if "." in "%.4g" % value else "%.1f" % value))
    return text


def vec(text, field):
    value = tres_edit.get_value(text, "contact", field)
    m = VEC.match(value or "")
    return [float(p) for p in m.group(1).split(",")] if m else [0.0, 0.0, 0.0]


def num(text, stage, field, default=0.0):
    try:
        value = tres_edit.get_value(text, stage, field)
        return float(value) if value is not None else default
    except (tres_edit.TresEditError, ValueError):
        return default


def put(text, stage, field, value):
    return tres_edit.set_value(text, stage, field, value)[0]


def fmt(v):
    return "Vector3(%s)" % ", ".join("%.6g" % c for c in v)


def build(sid, slug, name, parent_id, draft):
    hits = glob.glob(f"data/postures/{parent_id:02d}_*.tres")
    assert len(hits) == 1, hits
    text = open(hits[0]).read()
    text = put(text, "contact", "posture_id", str(sid))
    text = put(text, "contact", "display_name", f'"{name}"')
    text = put(text, "contact", "has_zone", "false")
    text = put(text, "contact", "notes", f'"Shot style, first draft: a copy of pose {parent_id:02d} with its own Wind-up and Finish. The game plays the difference from pose {parent_id:02d} on any contact pose (scripts/shot_style.gd). Edit the Wind-up and Finish keys; the Contact key and the reach zone are not used."')
    text = put(text, "contact", "last_tuned_by", '"make_shot_styles.py"')
    for key, add_key, field in (("wind", "wind_add", "charge_paddle_offset"), ("fin", "fin_add", "ft_paddle_offset")):
        v = [c * draft.get(key, 1.0) for c in vec(text, field)]
        v = [a + b for a, b in zip(v, draft.get(add_key, (0, 0, 0)))]
        text = put(text, "contact", field, fmt(v))
    sweep = draft.get("sweep", 1.0)
    for field in ("ft_duration_sweep", "ft_duration_settle"):
        text = put(text, "contact", field, "%.4g" % (num(text, "contact", field, 0.18) * sweep))
    for stage in ("contact", "windup", "finish"):
        for field, add in draft.get(stage, {}).items():
            text = put(text, stage, field, "%.6g" % (num(text, stage, field) + add))
    return with_rules(text, sid, True)


def build_backhand_overhead():
    """Pose 70: a NEW contact point, above the non-paddle shoulder. A copy of High Overhead (04)
    mirrored to the backhand side: reach zone, paddle spot and the sideways part of the keys."""
    text = open(glob.glob("data/postures/04_*.tres")[0]).read()
    text = put(text, "contact", "posture_id", "70")
    text = put(text, "contact", "display_name", '"Backhand Overhead"')
    text = put(text, "contact", "zone_x_min", "-0.3")   # -0.5 left 7 of 10 contacts stretched (shots_v2)
    text = put(text, "contact", "zone_y_max", "2.3")
    text = put(text, "contact", "zone_x_max", "-0.04")
    text = put(text, "contact", "paddle_forehand_mul", "-0.15")
    text = put(text, "contact", "left_hand_mode", "4")
    text = put(text, "contact", "notes", '"Backhand overhead, first draft: High Overhead (04) with its reach zone and paddle on the non-paddle side. Arm, elbow and body keys are still the forehand overhead\'s: shape them in Pose Studio."')
    text = put(text, "contact", "last_tuned_by", '"make_shot_styles.py"')
    for field in ("charge_paddle_offset", "ft_paddle_offset"):
        v = vec(text, field)
        text = put(text, "contact", field, fmt([-v[0], v[1], v[2]]))
    return text


def build_behind(parent_id, sid, name, edits, note):
    """A contact pose that meets the ball BEHIND the body (zone_behind): a copy of a low / mid-low
    pose with its reach zone and paddle moved behind the player. First attempt: the body keys are
    the parent's (facing the net)."""
    text = open(glob.glob(f"data/postures/{parent_id:02d}_*.tres")[0]).read()
    text = put(text, "contact", "posture_id", str(sid))
    text = put(text, "contact", "display_name", f'"{name}"')
    text = put(text, "contact", "family", "2")   # centre family: your footwork planner does not aim for it
    for field, value in edits.items():
        text = put(text, "contact", field, value)
    text = put(text, "contact", "notes", f'"{note}"')
    text = put(text, "contact", "last_tuned_by", '"make_shot_styles.py"')
    return text


BEHIND = {
    71: ("tweener", 6, "Tweener", dict(zone_x_min="-0.2", zone_x_max="0.2", zone_y_min="0.25", zone_y_max="0.5", zone_forward_offset="-0.15",
                                         zone_behind="0.4", paddle_forehand_mul="0.0", paddle_forward_mul="-0.15", crouch_amount="0.4"),
         "Tweener, first attempt: Low Forward (06) with the ball met 15 cm behind the body, between the legs. AI tricksters only. The body still faces the net: turn it in Pose Studio."),
    72: ("behind_the_back", 13, "Behind The Back", dict(zone_x_min="0.1", zone_x_max="0.5", zone_y_min="0.7", zone_y_max="1.1", zone_forward_offset="-0.2",
                                                           zone_behind="0.45", paddle_forehand_mul="0.3", paddle_forward_mul="-0.2"),
         "Behind the back, first attempt: Mid-Low Forehand (13) with the ball met 20 cm behind the paddle-side hip. AI tricksters only. Arm and body keys are the forehand's: shape them in Pose Studio."),
}


def main():
    for sid, (slug, parent, name, edits, note) in BEHIND.items():
        path = f"data/postures/{sid:02d}_{slug}.tres"
        if not os.path.exists(path) or "--force" in sys.argv:
            open(path, "w").write(build_behind(parent, sid, name, edits, note))
            print(f"contact pose {sid} ({name}) written")
    path70 = "data/postures/70_backhand_overhead.tres"
    if not os.path.exists(path70) or "--force" in sys.argv:
        open(path70, "w").write(build_backhand_overhead())
        print("contact pose 70 (backhand overhead) written")
    force = "--force" in sys.argv
    rules = "--rules" in sys.argv   # rewrite only the trigger / ball effect fields from RULES (poses kept)
    made = kept = 0
    for sid, (slug, name, parent, draft) in sorted(DRAFTS.items()):
        path = f"data/postures/{sid:02d}_style_{slug}.tres"
        if os.path.exists(path) and not force:
            # Keep the edited pose; only add trigger / effect fields it does not have yet.
            text = open(path).read()
            added = with_rules(text, sid, rules)
            if added != text: open(path, "w").write(added)
            kept += 1
            continue
        open(path, "w").write(build(sid, slug, name, parent, draft))
        made += 1
    print(f"shot styles: {made} written, {kept} kept (use --force to rewrite)")


if __name__ == "__main__":
    main()

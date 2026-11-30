extends Node3D
## A 3D miniskirt over a player's bottom card (visual only; user, 2026-11-28: "a 3d miniskirt
## overlay so that it simulates under the hidden 3d mesh with cloth physics so that it renders
## above the panty"). A child of the player's card rig, so outside the player: nothing is added
## under BodyPivot. Looks that wear one have a "skirt" entry in assets/pixel_cards/cards_meta.json
## (tools/bake_pixel_cards.py skirt_meta, from data/sprite_profiles/<id>.json).
##
## Cloth: a ring of COLS x ROWS points. Row 0 is pinned to the waistband on the hips, the rows
## below hang from it: gravity, damping, each point kept at its length from the point above and
## in reach of its ring neighbours, a pull toward the skirt's own flared shape (pleats hold their
## form), then pushed out of the body. The body is the hidden 3D skeleton as the rig draws it
## (card motion included): one ellipsoid for the pelvis and glutes, one tapered capsule per thigh.
## Points live in world space, so walking, stopping and turning swing the skirt. Fixed steps, no
## random numbers (the bench's seeded AI shares the global generator).
##
## Drawing (shaders/skirt_cloth.gdshader): the cards are flat and sit at layer depths, not at
## their real depth, so every vertex is slid along its line of sight onto the skirt's own plane
## (pixel_card_rig.gd skirt_plane, LAYER_SKIRT). Over the panty and the thighs; under the waist,
## the chest, the near arm and the hands.
##
## Ruffles (user, 2026-11-28: "ruffles and whites and affected by light and more fluid and
## loose"): the drawn mesh is finer than the cloth (SUB columns per cloth column, smooth curves
## through the cloth's points) and carries the look's "ruffles" tiers: a gathered yoke, then each
## tier stands out from the cloth toward its edge, waving in and out (WAVES round the skirt) with
## a near-level edge; the next tier starts tucked under it. The light is a smooth fall-off on the
## bent mesh's own normals (no bands), and the skirt casts its own shadows (shadow_map).

const SHADER: = preload("res://shaders/skirt_cloth.gdshader")
const GroundShadows: = preload("res://scripts/fx/ground_shadows.gd")
const COLS: = 16
const ROWS: = 6                    # row 0 is the pinned waistband
const STEP: = 1.0 / 60.0
const MAX_STEPS: = 2               # per frame
const ITERATIONS: = 4               # passes a step: the legs push in each ...
const SHAPE_PASSES: = 2             # ... the shape and the ring in the first ones only (run in all four, the ring gathered the skirt in: 20% smaller in the hero view)
## A light skirt on air (user, 2026-11-28: "the lift and drop is too instant, would there be
## easing? or less gravity"): it falls under less than the full pull, and the air under the open
## bell takes AIR_FALL of its downward speed each step (it sinks back at about 35 cm/s, not
## 100) and AIR_RISE of its upward speed. One multiply a point: no cost. Staged stroke
## (tools/skirt_cloth_tests.gd): drop from the peak 0.17 -> 0.63 s, peak at 0.22 -> 0.32 s.
const GRAVITY: = 6.0
const AIR_RISE: = 0.85
const AIR_FALL: = 0.7
const DAMPING: = 0.982             # share of a point's speed kept each step: loose, and what it loses is
                                   # lost against the air, so a running skirt flows back behind the hips
const SHAPE_PULL: = 0.08           # share of the way back to the skirt's own shape (round each row's own middle) each step
## How much of the shape pull acts up and down: none, so a strong swing can lift the hem (the
## bell keeps its form sideways); at 1 it pulled the hem back to its rest height every step.
## Staged stroke (100 deg in 0.15 s, tools/skirt_cloth_tests.gd): hem lift +4 -> +16 cm, opens 11% -> 36%.
const SHAPE_UP: = 0.0
const SPIN_EASE: = 8.0             # rad/s of hip turn at which the shape's hold is halved
const HIPS_HOLD: = 0.85             # share of that hold that is round the row's place under the hips, not its own middle
const RING_MIN: = 0.45             # ring neighbours never closer than this share of their rest distance (it gathers in)
## ... and never further than this share at the hem (less up the skirt, none at the waistband): the
## gathered fabric of a ruffled skirt lets the hem flare out and up on a strong swing (user,
## 2026-11-28: "its not fun not seeing the panty below the skirt when doing strong shots").
## At 1 (the rest size) the hem could not rise without stretching, and stayed down.
const RING_MAX: = 2.0
const OVER_THIGH: = 0.6            # how much "up" counts beside "outward" for the side of a leg the cloth is pushed to
## A leg moves cloth PUSH_SHARE of the way out, and at most MAX_PUSH, each pass (ITERATIONS a
## step): it slides out over the leg in a few steps instead of jumping out in one. All the way at
## once, the hem on a raised thigh jumped 15 to 20 cm a frame and still points flipped between two
## places every step (tools/skirt_bench.sh, tools/skirt_replay.gd: pops p95 120 -> 27 mm, frames over 5 cm 184 -> 2).
const PUSH_SHARE: = 0.15
const MAX_PUSH: = 0.012
const BAND_CLEAR: = 0.01           # metres under the waistband that the free rows stay
const CONTACT_GRIP: = 0.3          # share of a point's speed lost while it lies on a leg
const SKIN_GAP: = 0.008            # metres the cloth stays off the body
const RESET_M: = 0.5               # the hips jumped this far in one frame: back to the rest shape
const SIM_RANGE: = 13.0            # metres from the camera past which the script's skirt keeps its rest shape (cost)
const NATIVE_SIM_RANGE: = 40.0     # ... and the C++ one's: the whole court, so far-side players' skirts move too
## The skirt's waistband sits RISE above the panty's. The bottom card is a flat drawing of the
## panty seen from above, the skirt a real ring seen by the real camera: its near rim is lower on
## the screen than the drawn band unless it starts higher (measured: a texel of panty band showed
## above the skirt from every angle).
const RISE: = 0.05
const TILT_SHARE: = 0.5            # the hips' own up beside the world's (1 to 1 = half the tilt's tangent)
const BAND_OUT: = 0.02             # the waistband ring's half width over the top of the hips': wide enough that the panty's band does not show beside it
const FLARE: = 0.07                # metres the hem stands off the hips' widest line
const SEAT_BACK: = 0.022           # the pelvis ellipsoid's middle behind the hip line (the glutes)
const SEAT_DEPTH: = 0.125          # ... and its front-to-back radius
const SEAT_HEIGHT: = 0.10
const WAIST_DEPTH: = 0.095         # the waistband ring's front-to-back radius
const HEM_DEPTH: = 0.16
const HEM_BACK: = 0.02
# The drawn mesh and its ruffles.
const SUB: = 3                     # drawn columns per cloth column
const DC: = COLS * SUB             # drawn columns round the skirt (the seam column is drawn twice)
const WAVES: = 10                  # folds round a tier on average (FOLD_COUNTS: each tier its own)
const YOKE: = 0.36                 # share of the length above the first tier (gathered, close to the cloth)
## The yoke is drawn this share of TIER_OUT off the cloth (the waistband not): the hips
## (on the thigh cards) poked out beside the top of the skirt from behind and from the sides
## (tools/skirt_bench.sh "thigh px beside the skirt's top"). Drawn only: the cloth is as it was.
const YOKE_OUT: = 0.45
const TIER_OUT: = 0.034            # metres a tier's edge stands off the cloth (puffy: user, 2026-11-28, fewer panty pixels beside it)
const RUFFLE_AMP: = 0.016          # metres a tier's edge waves in and out
const RUFFLE_DROP: = 0.004         # metres the edge hangs lower at a wave's crest (a gathered hem stays near level: 10 mm read as round puffs)
const LIFT_STEP: = 0.0015          # metres each tier is drawn in front of the one under it (it lies over it; 3 depth steps for a far player)
const SQUASH: = 0.01               # the skirt's own depth kept, per metre (the shader's `squash`)
const LIFT_BASE: = 0.0004          # ... and the whole skirt in front of `over`: the ruffles stand out past the cloth's own depth
const BAND_TONE: = 0.94            # the waistband
## The skirt's own cast shadows (user, 2026-11-28: "have its own cast shadows"): each frame the
## drawn mesh is rasterised as the sun sees it into a small depth map (_shadow_map; C++ twin
## PickleSkirt.shadow_map), and the shader darkens what lies behind cloth nearer the sun: the band
## under each tier's ruffled edge, a fold's far side when the sun is low. Nothing is painted on.
const SHADOW_SIZE: = 64             # texels a side
const SHADOW_HALF: = 0.36           # metres from the hips to the map's edge (the hem swings out to about 0.3)
const SHADOW_DEPTH: = 0.5           # metres either way along the sun that the map holds
const SHADOW_RANGE: = 14.0          # metres from the camera past which no map is made (a few pixels of skirt: the sun's angle alone)
const SHADOW_BIAS: = 0.006          # metres (the shader's): cloth this close behind is not its own shadow
const SHADOW_OFFSET: = 0.006        # metres the looked-up point moves off the cloth toward the sun
## A map is made every SHADOW_EVERY frames (skirts take turns); it is kept about the hips, so in
## between it moves with the player and only the cloth's own swing is a frame late (cost: 16 us a
## map on the Mac at full clock, about 85 us in a match).
const SHADOW_EVERY: = 2
## Folds' own occlusion: a point sunk between the folds either side of it sees less sky (a white
## cloth in full sun cannot get much brighter, so this is what still marks its folds). From the
## bent mesh each frame: how far a vertex lies inside its neighbours AO_SPAN columns either side,
## measured from the hips' axis (no curvature bias), full at AO_DEPTH. Per vertex in COLOR.g.
const AO_SPAN: = 2
const AO_DEPTH: = 0.02
## Uneven folds (user, 2026-11-28: "make the ruffles realistic"; 2026-11-29: the hem "looks like a
## flower and too uniform"): gathered cloth does not fall into equal scallops. Each tier has its own
## list of folds (FOLD_COUNTS), laid round the skirt from its own start, each fold with its own
## width, how far its crest stands out, how deep the crease after it sinks, where in the fold the
## crest sits, and how much longer it hangs: all from a fixed hash (_rand), so the same every run.
## A fold rises from its crease steeply (the pinched pleat) and rounds over at its crest. The hem
## line also rises and falls slowly round the skirt on its own (HEM_SWAY), not with the folds, so
## the edge is not a level star of petals. It bends the mesh (shape_mesh); light and shadows follow.
const FOLD_COUNTS: = [10, 9, 11, 10]   # folds a tier
const FOLD_WIDTH: = Vector2(0.55, 1.7) # a fold's width before the tier's folds are scaled to a whole round
const FOLD_CREST: = Vector2(0.25, 1.2) # how far a crest stands out (of RUFFLE_AMP)
const FOLD_CREASE: = Vector2(-1.0, -0.3) # ... and a crease sinks in
const FOLD_SKEW: = Vector2(0.3, 0.7)   # where in its fold the crest sits (share of the width)
const DEPTH_MAX: = 1.2                 # FOLD_CREST.y: the farthest out a fold reaches
const HEM_SWAY: = 0.0035               # metres: the hem line hangs 0 to twice this lower, slowly round the skirt
const HEM_FOLD: = 0.004                # metres: up to this much more length at a fold's crest (each fold its own)
var spec: Dictionary = {}          # the look's "skirt" entry
var steps_run: int = 0             # simulation steps since setup (tests)
var frame_steps: int = 0           # steps run this frame (tools/skirt_bench.gd)
var frame_hips := Transform3D()    # the hips this frame's cloth was placed on (tools/skirt_bench.gd)
var _rig
var _player
var _hips: Node3D
var _legs: Array = []              # [thigh pivot, shin pivot] per leg
var _pts := PackedVector3Array()   # COLS * ROWS, row by row, world space
var _prev := PackedVector3Array()
var _touched := PackedByteArray()  # per point: it lay on a leg last step
var _rest := PackedVector3Array()  # the skirt's own shape in the hips' frame (x side, y up, z forward)
var _last_fwd := Vector3.ZERO      # the hips' facing at the last step (their turn speed)
var _ring_max := PackedFloat32Array()   # per row: how far ring neighbours may part, share of rest (RING_MAX at the hem)
var _rest_mid := PackedVector3Array()   # per row: the middle of its rest shape (hips' frame)
var _len := PackedFloat32Array()   # per point: rest distance to the point above
var _ring := PackedFloat32Array()  # per row: rest distance between ring neighbours
var _verts := PackedVector3Array() # (DC + 1) * drawn rows: the seam column is drawn twice
var _norms := PackedVector3Array() # per drawn vertex, outward, not unit: the drawn mesh's own (the ruffles bend it)
var _nbytes := PackedByteArray()   # the mesh's normal and tangent stream (octahedral, 2 x 16 bits each)
var _abytes := PackedByteArray()   # the mesh's attribute stream: per vertex colour (RGBA8: g = occlusion), UV, UV2
var _astride: int = 20
var _hz := PackedVector3Array()    # ROWS * DC: each cloth row round the skirt at the drawn columns
var _hw := PackedFloat32Array()    # SUB * 4: Catmull-Rom weights round the ring
var _rows: Array = []              # per drawn row: {r, w (4 weights), amp, out, tone, lift, edge, tier}
var _wave: Array = []              # per tier: PackedFloat32Array(DC), how far out (of RUFFLE_AMP)
var _hem: Array = []               # per tier: PackedFloat32Array(DC), metres the edge hangs lower
static var _fold_tables: Dictionary = {}   # tier -> its folds (_folds)
var _mesh: ArrayMesh
var _mat: ShaderMaterial
var _inst: MeshInstance3D
var _left: float = 0.0             # time not yet simulated
var _last_origin := Vector3.INF
var _settled: bool = false
var _tick_before: Array = []       # [hips frame, thighs] as the card build before the last read them
var _tick_now: Array = []          # ... and as the last
## The cloth and the drawn mesh in C++ (native/src/pickle_skirt.cpp, class PickleSkirt): about 25x
## cheaper than this script, which stays as its twin and the fallback (no library, or
## PerfToggles.native_math off). Change both together. Tests set `native_ok` false to run the script.
var _to_sun := Vector3(-0.809, 0.469, -0.354)   # the shader's to_sun (the rig sets it)
var _shading: bool = true
var _shadow_img: Image
var _shadow_tex: ImageTexture
var _shadow_axes: Array = []        # the last map's [centre, x, y, z] (tests: shadow_at)
var _shadow_bytes := PackedByteArray()
var _shadow_frame: int = 0
var _shadow_fresh: bool = false     # the map was made while in range and shown (else: make it now)
var _sm_depth := PackedFloat32Array()
var native_ok: bool = true
var _nat = null

## The skirt's shape and rest lengths from the look's numbers (metres). Pure: tests call it.
func build(skirt: Dictionary) -> void:
	spec = skirt
	var body: Dictionary = skirt.get("body", {})
	var hip: float = float(body.get("hip", 0.17))
	var top_r: float = float(body.get("iliac", 0.15)) + BAND_OUT
	var band_y: float = float(body.get("band_y", 0.062)) + RISE
	var length: float = float(skirt.get("length", 0.22))
	var hem_r: float = hip + FLARE
	_rest.resize(COLS * ROWS)
	for r in ROWS:
		var t: float = float(r) / float(ROWS - 1)
		for i in COLS:
			var ang: float = TAU * float(i) / float(COLS)
			_rest[r * COLS + i] = Vector3(lerpf(top_r, hem_r, t) * cos(ang), band_y - length * t,
				lerpf(WAIST_DEPTH, HEM_DEPTH, t) * sin(ang) - lerpf(0.004, HEM_BACK, t))
	_ring_max.resize(ROWS)
	for r in ROWS: _ring_max[r] = lerpf(1.0, RING_MAX, float(r) / float(ROWS - 1))
	_rest_mid.resize(ROWS)
	for r in ROWS:
		var m := Vector3.ZERO
		for i in COLS: m += _rest[r * COLS + i]
		_rest_mid[r] = m / float(COLS)
	_len.resize(COLS * ROWS)
	_ring.resize(ROWS)
	for r in ROWS:
		_ring[r] = _rest[r * COLS].distance_to(_rest[r * COLS + 1])
		for i in COLS:
			_len[r * COLS + i] = _rest[r * COLS + i].distance_to(_rest[(r - 1) * COLS + i]) if r > 0 else 0.0
	_pts.resize(COLS * ROWS)
	_prev.resize(COLS * ROWS)
	_settled = false
	steps_run = 0
	_plan_rows(int(skirt.get("ruffles", 0)))
	_native_setup()

func _native_setup() -> void:
	_nat = null
	if not native_ok or NativeMath.lib() == null or not ClassDB.class_exists(&"PickleSkirt"): return
	var body: Dictionary = spec.get("body", {})
	var consts := PackedFloat64Array([COLS, ROWS, DC, GRAVITY, AIR_RISE, AIR_FALL, DAMPING, SHAPE_PULL, SHAPE_UP,
		SPIN_EASE, HIPS_HOLD, RING_MIN, OVER_THIGH, PUSH_SHARE, MAX_PUSH, BAND_CLEAR, CONTACT_GRIP, SKIN_GAP,
		SEAT_BACK, SEAT_DEPTH, SEAT_HEIGHT, float(body.get("hip", 0.17)), float(body.get("thigh_top", 0.09)),
		float(body.get("knee", 0.06)), float(body.get("thigh_lean", 0.04)), STEP, ITERATIONS, SHAPE_PASSES,
		TIER_OUT, RUFFLE_AMP, RUFFLE_DROP, AO_SPAN, AO_DEPTH])
	var row_data := PackedFloat64Array()
	for row in _rows:
		var w: PackedFloat32Array = row.w
		row_data.append_array([row.r, w[0], w[1], w[2], w[3], row.amp, row.out, 1.0 if row.edge else 0.0, row.tier])
	var waves := PackedFloat32Array()   # the folds, then the hem drops (the C++ reads the second half)
	for wv in _wave: waves.append_array(wv)
	for hm in _hem: waves.append_array(hm)
	_nat = ClassDB.instantiate(&"PickleSkirt")
	_nat.setup(consts, _rest, _len, _ring, _ring_max, _rest_mid, row_data, _hw, waves)
	_nat.set_attributes(_abytes)

## The drawn rows down the skirt: t (share of the length), how far out and how wavy, tone, lift.
func _plan_rows(tiers: int) -> void:
	var plan: Array = []   # [t, amp, out, tone, tier, edge]
	var yoke_end: float = YOKE if tiers > 0 else 1.0
	plan.append([0.0, 0.0, 0.0, BAND_TONE, 0, false])   # the waistband stays on the cloth: pushed out too, it opened the top seen from above
	plan.append([yoke_end * 0.5, 0.06, YOKE_OUT, 1.0, 0, false])
	if tiers == 0: plan.append([1.0, 0.1, 0.0, 1.0, 0, true])
	for k in tiers:
		var a: float = lerpf(yoke_end, 1.0, float(k) / float(tiers))
		var b: float = lerpf(yoke_end, 1.0, float(k + 1) / float(tiers))
		plan.append([a, 0.15, YOKE_OUT if k == 0 else 0.0, 1.0, k, false])   # under the tier above: its cast shadow, not a tone
		plan.append([(a + b) * 0.5, 0.55, 0.45, 1.0, k, false])
		plan.append([b, 1.0, 1.0, 1.0, k, true])
	_rows.clear()
	for row in plan:
		var at: float = float(row[0]) * float(ROWS - 1)
		var r0: int = mini(int(floor(at)), ROWS - 2)
		var f: float = at - float(r0)
		var k: int = int(row[4])
		_rows.append({"r": r0, "w": _catmull(f), "amp": row[1], "out": row[2], "tone": row[3],
			"lift": LIFT_BASE + float(maxi(tiers - 1 - k, 0)) * LIFT_STEP,
			"edge": row[5], "tier": k})
	_hw.resize(SUB * 4)
	for s_n in SUB:
		var w: PackedFloat32Array = _catmull(float(s_n) / float(SUB))
		for j in 4: _hw[s_n * 4 + j] = w[j]
	_wave.clear()
	_hem.clear()
	for k in maxi(tiers, 1):
		var wv := PackedFloat32Array()
		var hm := PackedFloat32Array()
		wv.resize(DC)
		hm.resize(DC)
		for c in DC:
			wv[c] = ruffle(float(c), k).x
			hm[c] = hem_drop(float(c), k)
		_wave.append(wv)
		_hem.append(hm)
	_hz.resize(ROWS * DC)
	_verts.resize((DC + 1) * _rows.size())
	_abytes = PackedByteArray()   # until setup builds the mesh (tests): the same layout, zeros
	_abytes.resize(_verts.size() * _astride)
	_norms.resize(_verts.size())

## A fixed hash in 0..1 (no random numbers: the same folds every run, on every device).
static func _rand(i: int, k: int, slot: int) -> float:
	var h: float = sin(float(i) * 12.9898 + float(k) * 78.233 + float(slot) * 37.719) * 43758.5453
	return h - floor(h)

## Tier `k`'s folds: start angle of each fold (one more: the first plus a whole round), its crest,
## the crease it starts from, where its crest sits, its extra length, and the hem line's phases.
static func _folds(k: int) -> Dictionary:
	if _fold_tables.has(k): return _fold_tables[k]
	var n: int = FOLD_COUNTS[k % FOLD_COUNTS.size()]
	var widths := PackedFloat32Array()
	var total: float = 0.0
	for i in n:
		widths.append(lerpf(FOLD_WIDTH.x, FOLD_WIDTH.y, _rand(i, k, 0)))
		total += widths[i]
	var bounds := PackedFloat32Array([TAU * _rand(n, k, 7)])
	var crest := PackedFloat32Array()
	var crease := PackedFloat32Array()
	var skew := PackedFloat32Array()
	var drop := PackedFloat32Array()
	for i in n:
		bounds.append(bounds[i] + TAU * widths[i] / total)
		crest.append(lerpf(FOLD_CREST.x, FOLD_CREST.y, _rand(i, k, 1)))
		crease.append(lerpf(FOLD_CREASE.x, FOLD_CREASE.y, _rand(i, k, 2)))
		skew.append(lerpf(FOLD_SKEW.x, FOLD_SKEW.y, _rand(i, k, 3)))
		drop.append(HEM_FOLD * _rand(i, k, 4))
	var t: Dictionary = {"n": n, "bounds": bounds, "crest": crest, "crease": crease, "skew": skew, "drop": drop,
		"sway": Vector2(TAU * _rand(n, k, 8), TAU * _rand(n, k, 9))}
	_fold_tables[k] = t
	return t

## At angle `th` round tier `k`: x how far out (of RUFFLE_AMP), y where in its fold (1 on the crest,
## -1 in the crease), z the fold's crest, w the fold's own extra length here (metres).
static func _fold_at(th: float, k: int) -> Vector4:
	var f: Dictionary = _folds(k)
	var b: PackedFloat32Array = f.bounds
	var n: int = f.n
	var a: float = b[0] + fposmod(th - b[0], TAU)
	var i: int = 0
	while i < n - 1 and a >= b[i + 1]: i += 1
	var t: float = (a - b[i]) / (b[i + 1] - b[i])
	var s: float = f.skew[i]
	var q: float = sin(0.5 * PI * t / s) if t < s else sin(0.5 * PI * (1.0 - t) / (1.0 - s))
	var base: float = lerpf(f.crease[i], f.crease[(i + 1) % n], t)
	var crest: float = f.crest[i]
	return Vector4(base + (crest - base) * q, 2.0 * q - 1.0, crest, float(f.drop[i]) * q)

## Tier `tier`'s ruffle at drawn column `u` (0 to DC round the skirt): x how far out (of
## RUFFLE_AMP, FOLD_CREASE.x to DEPTH_MAX), y its slope per radian round the skirt, z where in its
## fold (1 on the crest, -1 in the crease), w the fold's crest.
static func ruffle(u: float, tier: int) -> Vector4:
	var th: float = TAU * u / float(DC)
	var at: Vector4 = _fold_at(th, tier)
	var e: float = 0.0005
	var slope: float = (_fold_at(th + e, tier).x - _fold_at(th - e, tier).x) / (2.0 * e)
	return Vector4(at.x, slope, at.y, at.z)

## How far tier `tier`'s edge hangs lower at drawn column `u` (metres): a little more on the crests
## (RUFFLE_DROP, each fold its own HEM_FOLD more) and the hem line's own slow rise and fall.
static func hem_drop(u: float, tier: int) -> float:
	var th: float = TAU * u / float(DC)
	var at: Vector4 = _fold_at(th, tier)
	var sw: Vector2 = _folds(tier).sway
	var line: float = HEM_SWAY * (1.0 + 0.6 * sin(2.0 * th + sw.x) + 0.4 * sin(3.0 * th + sw.y))
	return RUFFLE_DROP * (0.5 + 0.5 * at.y) + at.w + line

## Catmull-Rom weights at `f` (0 to 1) between the 2nd and 3rd of four points.
static func _catmull(f: float) -> PackedFloat32Array:
	var f2: float = f * f
	var f3: float = f2 * f
	return PackedFloat32Array([0.5 * (-f3 + 2.0 * f2 - f), 0.5 * (3.0 * f3 - 5.0 * f2 + 2.0),
		0.5 * (-3.0 * f3 + 4.0 * f2 + f), 0.5 * (f3 - f2)])

func drawn_rows() -> int:
	return _rows.size()

## Drawn between steps (user, 2026-11-29: "the skirt is not updating well during slow motion, it
## lags behind frames"). The cloth steps every STEP of game time; in slow motion that is once every
## few frames, while the hips (the cards' blend) move every frame: the cloth stood still and then
## jumped, off the hips in between. Each frame it is drawn `_shown_alpha` of the way from its step
## before the last (_prev, on the hips of that step) to its last step (_pts, on theirs), every point
## taken in its own step's hips frame and put on the hips as they are shown now, so the waistband
## sits on the hips every frame and the cloth moves smoothly between steps (one step behind, as
## any interpolation: 17 ms of game time). The simulation itself is unchanged.
var _step_hips_a := Transform3D()   # the hips the step before the last was taken on
var _step_hips_b := Transform3D()   # ... and the last step
var _shown_alpha: float = 1.0       # how far from the step before the last to the last one it is drawn

## `delta` of game time on `hips` (slow motion makes it small): the steps it completes, and how far
## toward the next one it is drawn (update, then shape_blended with _step_hips_a/_b, _shown_alpha).
func advance(hips: Transform3D, thighs: Array, delta: float) -> void:
	_left = minf(_left + delta, STEP * MAX_STEPS)
	frame_steps = 0
	while _left >= STEP:
		_left -= STEP
		_step_hips_a = _step_hips_b
		sim_step(hips, thighs)
		_step_hips_b = hips
		frame_steps += 1
	_shown_alpha = _left / STEP
	_last_origin = hips.origin

## The drawn mesh this frame on the hips as shown (`hips`), between the last two steps.
func shape_shown(hips: Transform3D) -> void:
	shape_blended(hips, _step_hips_a, _step_hips_b, _shown_alpha)

## Twin: PickleSkirt.shape_blended (native/src/pickle_skirt.cpp).
func shape_blended(shown: Transform3D, hips_a: Transform3D, hips_b: Transform3D, alpha: float) -> void:
	if _nat != null:
		_nat.shape_blended(shown, hips_a, hips_b, alpha)
		return
	var inv_a: Transform3D = hips_a.affine_inverse()
	var inv_b: Transform3D = hips_b.affine_inverse()
	var keep: PackedVector3Array = _pts
	var blended := PackedVector3Array()
	blended.resize(_pts.size())
	for n in _pts.size():
		if n < COLS: blended[n] = shown * _rest[n]
		else: blended[n] = shown * (inv_a * _prev[n]).lerp(inv_b * _pts[n], alpha)
	_pts = blended
	shape_mesh(shown)
	_pts = keep

## The drawn mesh from the cloth on `hips`: smooth curves through the cloth points, the ruffles,
## and each vertex's outward normal, the bent mesh's own (user, 2026-11-28: "dont bake textures or
## normals it should bend by mesh"). Pure: tests call it.
func shape_mesh(hips: Transform3D) -> void:
	if _nat != null:
		_nat.shape(hips)
		return
	var up: Vector3 = hips.basis.y
	var mid: Vector3 = hips.origin
	for r in ROWS:
		var base: int = r * COLS
		for i in COLS:
			var p0: Vector3 = _pts[base + (i + COLS - 1) % COLS]
			var p1: Vector3 = _pts[base + i]
			var p2: Vector3 = _pts[base + (i + 1) % COLS]
			var p3: Vector3 = _pts[base + (i + 2) % COLS]
			var at: int = r * DC + i * SUB
			_hz[at] = p1
			for s_n in range(1, SUB):
				var w: int = s_n * 4
				_hz[at + s_n] = p0 * _hw[w] + p1 * _hw[w + 1] + p2 * _hw[w + 2] + p3 * _hw[w + 3]
	var stride: int = DC + 1
	for d in _rows.size():
		var row: Dictionary = _rows[d]
		var r0: int = row.r
		var w: PackedFloat32Array = row.w
		var a0: int = maxi(r0 - 1, 0) * DC
		var a1: int = r0 * DC
		var a2: int = (r0 + 1) * DC
		var a3: int = mini(r0 + 2, ROWS - 1) * DC
		var out_m: float = float(row.out) * TIER_OUT
		var amp_m: float = float(row.amp) * RUFFLE_AMP
		var edge: bool = row.edge
		var wv: PackedFloat32Array = _wave[row.tier]
		var hm: PackedFloat32Array = _hem[row.tier]
		for c in DC:
			var p: Vector3 = _hz[a0 + c] * w[0] + _hz[a1 + c] * w[1] + _hz[a2 + c] * w[2] + _hz[a3 + c] * w[3]
			var rad: Vector3 = p - mid
			rad -= up * rad.dot(up)
			rad = rad.normalized()
			p += rad * out_m
			p += rad * (amp_m * wv[c])
			if edge: p -= up * (float(row.amp) * hm[c])
			_verts[d * stride + c] = p
		_verts[d * stride + DC] = _verts[d * stride]
	var last: int = _rows.size() - 1
	for d in _rows.size():
		var above: int = maxi(d - 1, 0) * stride
		var below: int = mini(d + 1, last) * stride
		var row_at: int = d * stride
		for c in DC:
			var n: Vector3 = (_verts[row_at + c + 1] - _verts[row_at + (c + DC - 1) % DC]).cross(_verts[below + c] - _verts[above + c])
			_norms[row_at + c] = n
		_norms[row_at + DC] = _norms[row_at]
	_occlude(hips)

## Each drawn vertex's occlusion (AO_SPAN, AO_DEPTH) into the attribute stream's colour g.
## Twin: PickleSkirt shape (native/src/pickle_skirt.cpp).
func _occlude(hips: Transform3D) -> void:
	if _abytes.is_empty(): return
	var up: Vector3 = hips.basis.y
	var mid: Vector3 = hips.origin
	var stride: int = DC + 1
	var rad := PackedFloat32Array()
	rad.resize(DC)
	for d in _rows.size():
		var row_at: int = d * stride
		for c in DC:
			var v: Vector3 = _verts[row_at + c] - mid
			rad[c] = (v - up * v.dot(up)).length()
		for c in DC:
			var sunk: float = 0.5 * (rad[(c + DC - AO_SPAN) % DC] + rad[(c + AO_SPAN) % DC]) - rad[c]
			_abytes[(row_at + c) * _astride + 1] = clampi(int(sunk / AO_DEPTH * 255.0 + 0.5), 0, 255)
		_abytes[(row_at + DC) * _astride + 1] = _abytes[row_at * _astride + 1]

func drawn() -> PackedVector3Array:
	return _nat.drawn() if _nat != null else _verts

func drawn_normals() -> PackedVector3Array:
	return _nat.drawn_normals() if _nat != null else _norms

## How far in front of the skirt's plane the shader draws drawn vertex `n` (its tier's lift).
func lift_of(n: int) -> float:
	return float(_rows[n / (DC + 1)].lift)

## The cloth at rest on `hips` (its basis: x side, y up, z forward; unit axes).
func reset(hips: Transform3D) -> void:
	for n in _pts.size():
		_pts[n] = hips * _rest[n]
		_prev[n] = _pts[n]
	_last_origin = hips.origin
	_touched.resize(COLS * ROWS)
	_touched.fill(0)
	_left = 0.0
	_settled = true
	_step_hips_a = hips
	_step_hips_b = hips
	_shown_alpha = 1.0
	if _nat != null: _nat.reset(hips)

## One fixed step. `thighs`: per leg [hip joint, knee joint] (world).
func sim_step(hips: Transform3D, thighs: Array) -> void:
	steps_run += 1
	if _nat != null:
		var flat := PackedVector3Array()
		for leg in thighs: flat.append_array([leg[0], leg[1]])
		_nat.step(hips, flat)
		return
	var body: Dictionary = spec.get("body", {})
	var hip: float = float(body.get("hip", 0.17))
	var thigh_top: float = float(body.get("thigh_top", 0.09)) + SKIN_GAP
	var knee: float = float(body.get("knee", 0.06)) + SKIN_GAP
	var lean: float = float(body.get("thigh_lean", 0.04))
	var side: Vector3 = hips.basis.x
	var up: Vector3 = hips.basis.y
	var fwd: Vector3 = hips.basis.z
	var seat: Vector3 = hips.origin - fwd * SEAT_BACK
	var seat_r := Vector3(hip + SKIN_GAP, SEAT_HEIGHT + SKIN_GAP, SEAT_DEPTH + SKIN_GAP)
	# Each thigh as drawn: its top fills from the hip's widest line toward the middle (the baker's
	# lean), so the capsule starts that far inside the hip joint.
	var caps: Array = []
	for leg in thighs:
		var a: Vector3 = leg[0]
		var inward: float = signf((hips.origin - a).dot(side))
		caps.append([a + side * (inward * lean), leg[1]])
	var band: Vector3 = hips * Vector3(0.0, _rest[0].y - BAND_CLEAR, 0.0)
	var outward := PackedVector3Array()   # per column: out from the body's middle, level with the hips
	outward.resize(COLS)
	for i in COLS: outward[i] = side * cos(TAU * float(i) / float(COLS)) + fwd * sin(TAU * float(i) / float(COLS))
	var touched := PackedByteArray()
	touched.resize(COLS * ROWS)
	var fall := Vector3(0.0, -GRAVITY * STEP * STEP, 0.0)
	for n in range(COLS, COLS * ROWS):
		var p: Vector3 = _pts[n]
		var moved: Vector3 = (p - _prev[n]) * DAMPING
		moved.y *= AIR_RISE if moved.y > 0.0 else AIR_FALL
		_prev[n] = p
		_pts[n] = p + moved + fall
	for i in COLS: _pts[i] = hips * _rest[i]
	# A fast turn of the hips eases the shape's hold, so the hem swings out and opens (user,
	# 2026-11-28: "the skirt hem should open up more if doing fast rotations"); it settles back after.
	var spin: float = 0.0
	if _last_fwd != Vector3.ZERO: spin = absf(_last_fwd.signed_angle_to(fwd, up)) / STEP   # rad/s
	_last_fwd = fwd
	var spin_ease: float = 1.0 / (1.0 + spin / SPIN_EASE)
	for pass_n in ITERATIONS:
		for r in range(1 if pass_n < SHAPE_PASSES else ROWS, ROWS):   # the shape and the ring: the first passes only
			var row: int = r * COLS
			# The skirt's own shape round the row's middle where the row now is, not where the hips
			# hold it: the flare and the ring keep their form while the whole skirt swings on.
			var mid := Vector3.ZERO
			for i in COLS: mid += _pts[row + i]
			mid /= float(COLS)
			var shape_mid: Vector3 = hips.basis * _rest_mid[r]
			mid = mid.lerp(hips.origin + shape_mid, HIPS_HOLD)   # part of the hold is the hips': the skirt does not wander off them
			for i in COLS:
				var to: Vector3 = (mid + hips.basis * _rest[row + i] - shape_mid - _pts[row + i]) * (SHAPE_PULL * spin_ease / float(SHAPE_PASSES))
				_pts[row + i] += to - up * (to.dot(up) * (1.0 - SHAPE_UP))   # the bell sideways; its height mostly left to gravity and the swing
			# The ring: neighbours pulled together past their rest distance, kept apart under RING_MIN of it.
			var rest: float = _ring[r]
			for i in COLS:
				var a_n: int = row + i
				var b_n: int = row + (i + 1) % COLS
				var gap: Vector3 = _pts[b_n] - _pts[a_n]
				var g: float = gap.length()
				if g < 1e-6: continue
				var want: float = clampf(g, rest * RING_MIN, rest * _ring_max[r])
				if want == g: continue
				var fix: Vector3 = gap * (0.5 * (g - want) / g)
				_pts[a_n] += fix
				_pts[b_n] -= fix
		# Out of the body: the pelvis and glutes, then each thigh.
		for n in range(COLS, COLS * ROWS):
			var p: Vector3 = _pts[n]
			var o: Vector3 = p - seat
			var q := Vector3(o.dot(side) / seat_r.x, o.dot(up) / seat_r.y, o.dot(fwd) / seat_r.z)
			var inside: float = q.length()
			var flat: float = q.x * q.x + q.z * q.z
			if inside < 1.0 and flat > 1e-8:
				# Out sideways only, at its own height: pushed out from the middle, a point above it
				# went up and the hang pulled it back down, 3 to 4 cm every frame (tools/skirt_bench.sh).
				var k: float = sqrt((1.0 - q.y * q.y) / flat)
				p = seat + side * (q.x * k * seat_r.x) + up * (q.y * seat_r.y) + fwd * (q.z * k * seat_r.z)
			for cap in caps:
				var a: Vector3 = cap[0]
				var ab: Vector3 = cap[1] - a
				var t_raw: float = (p - a).dot(ab) / maxf(ab.length_squared(), 1e-6)
				# Not the round end over the hip joint: an 11 cm ball there reaches the waistband
				# and kept the cloth under it always inside a leg (the pelvis holds that part).
				if t_raw <= 0.0: continue
				var t: float = minf(t_raw, 1.0)
				var c: Vector3 = a + ab * t
				var radius: float = lerpf(thigh_top, knee, t)
				var off: Vector3 = p - c
				var far: float = off.length()
				if far >= radius: continue
				# Out on the skirt's side of the leg: away from the body's middle and up, never the
				# nearest way out (a raised thigh would push the cloth out underneath itself), and
				# never above the waistband (it may then stay on the leg, drawn over the thigh card).
				var axis: Vector3 = ab.normalized()
				var out: Vector3 = outward[n % COLS] + up * OVER_THIGH
				out -= axis * out.dot(axis)
				out = out.normalized() if out.length_squared() > 1e-6 else Vector3.ZERO
				# Along that way only, as far as it takes to leave the leg: a push that is continuous
				# where "nearest" and "outward" would swap (that swap made a point flip 12 mm every step).
				if out == Vector3.ZERO: continue
				# Never above the waistband: the push stops there (it may leave the point on the leg,
				# drawn over the thigh card). One way and one limit, no switching: a sideways or a
				# "leave it" case here made points near the waistband jump 4 to 5 cm every frame in a
				# ready stance (tools/skirt_bench.sh).
				var push: float = _exit_along(off, out, radius)
				var rise: float = out.dot(up)
				if rise > 1e-4: push = minf(push, maxf((band - p).dot(up) / rise, 0.0))
				p += out * minf(push * PUSH_SHARE, MAX_PUSH)
				touched[n] = 1
			_pts[n] = p
		# Hang, last: cloth does not stretch. The point above holds each point at its length, in
		# the direction the steps above left it. Where a thigh is raised past the waistband the
		# cloth cannot reach round it; it lies on the thigh's line and is drawn over the thigh card.
		for n in range(COLS, COLS * ROWS):
			var above: Vector3 = _pts[n - COLS]
			var d: Vector3 = _pts[n] - above
			var dist: float = d.length()
			if dist > 1e-6: _pts[n] = above + d * (_len[n] / dist)
	# Cloth lying on a leg moves with it: most of its own speed is lost there (it shivered). (A
	# hold toward its last place, once here against flipping, made moving cloth lag and jump:
	# pops p95 48 -> 79 mm with it.)
	for n in range(COLS, COLS * ROWS):
		if touched[n] == 1: _prev[n] = _prev[n].lerp(_pts[n], CONTACT_GRIP)
	_touched = touched

## How far along unit `way` a point at `off` from a leg's axis point must go to stand `radius` off it.
static func _exit_along(off: Vector3, way: Vector3, radius: float) -> float:
	var along: float = off.dot(way)
	return -along + sqrt(maxf(along * along - off.length_squared() + radius * radius, 0.0))

## How far inside the body the deepest point is, metres (0 = none; tests).
func deepest_in_body(hips: Transform3D, thighs: Array) -> float:
	var body: Dictionary = spec.get("body", {})
	var lean: float = float(body.get("thigh_lean", 0.04))
	var worst: float = 0.0
	var pts: PackedVector3Array = points()
	for n in range(COLS, COLS * ROWS):
		var p: Vector3 = pts[n]
		for leg in thighs:
			var a: Vector3 = leg[0] + hips.basis.x * (signf((hips.origin - leg[0]).dot(hips.basis.x)) * lean)
			var ab: Vector3 = leg[1] - a
			var t_raw: float = (p - a).dot(ab) / maxf(ab.length_squared(), 1e-6)
			if t_raw <= 0.0: continue   # over the hip joint: the pelvis's part, as in sim_step
			var t: float = minf(t_raw, 1.0)
			var radius: float = lerpf(float(body.get("thigh_top", 0.09)), float(body.get("knee", 0.06)), t)
			worst = maxf(worst, radius - p.distance_to(a + ab * t))
	return worst

## The largest stretch of a hanging segment over its rest length, as a share (0.05 = 5%; tests).
func worst_stretch() -> float:
	var worst: float = 0.0
	var pts: PackedVector3Array = points()
	for n in range(COLS, COLS * ROWS):
		worst = maxf(worst, pts[n].distance_to(pts[n - COLS]) / _len[n] - 1.0)
	return worst

func points() -> PackedVector3Array:
	return _nat.points() if _nat != null else _pts

## How far from the camera this skirt simulates (past it, the rest shape).
func sim_range() -> float:
	return NATIVE_SIM_RANGE if _nat != null else SIM_RANGE

## Per point: 1 when it lay on a leg in the last step (tools/skirt_replay.gd --dump).
## Per drawn vertex, its occlusion 0 to 1 (tests).
func occlusion() -> PackedFloat32Array:
	var bytes: PackedByteArray = _nat.attributes() if _nat != null else _abytes
	var out := PackedFloat32Array()
	for n in _verts.size(): out.append(float(bytes[n * _astride + 1]) / 255.0)
	return out

func touched() -> PackedByteArray:
	return _nat.touched_points() if _nat != null else _touched

# ---------------------------------------------------------------- in the game

func setup(rig, player, skirt: Dictionary, colours: Dictionary) -> void:
	_rig = rig
	_player = player
	_hips = player.body_pivot.get_node_or_null("HipsMesh")
	for side_name in ["right", "left"]:
		var leg = player.get(side_name + "_leg_node")
		if leg != null and leg.get("thigh_pivot") != null and leg.get("shin_pivot") != null: _legs.append([leg.thigh_pivot, leg.shin_pivot])
	build(skirt)
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var stride: int = DC + 1
	var count: int = stride * _rows.size()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()       # x: the tier's lift (metres), y: 1 on a tier's edge (its trim)
	var tones := PackedColorArray()
	var index := PackedInt32Array()
	for d in _rows.size():
		var row: Dictionary = _rows[d]
		for i in stride:
			uvs.append(Vector2(float(i), float(d)))
			uv2s.append(Vector2(float(row.lift), 1.0 if row.edge else 0.0))
			tones.append(Color(float(row.tone), 0.0, 0.0))   # r: tone (the waistband), g: occlusion (each frame: _occlude)
	for d in _rows.size() - 1:
		for i in DC:
			var a: int = d * stride + i
			var b: int = a + 1
			var c: int = a + stride
			var e: int = c + 1
			index.append_array(PackedInt32Array([a, c, b, b, c, e]))   # clockwise seen from outside the ring: only the outside is drawn
	var normals := PackedVector3Array()
	normals.resize(count)
	normals.fill(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = tones
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = index
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	# The vertex stream is every position, then every normal and tangent (4 + 4 bytes); the
	# tangents are kept as built, the normals rewritten each frame.
	var stream: PackedByteArray = RenderingServer.mesh_get_surface(_mesh.get_rid(), 0).vertex_data
	_nbytes = stream.slice(count * 12)
	if _nat != null: _nat.set_tangents(_nbytes)
	_abytes = RenderingServer.mesh_get_surface(_mesh.get_rid(), 0).attribute_data
	_astride = _abytes.size() / count   # colour RGBA8 first (4), then UV and UV2 (8 each)
	if _nat != null: _nat.set_attributes(_abytes)
	_mesh.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 20, 120))   # vertices are world space and move every frame
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	set_colours(colours)
	_mat.set_shader_parameter("squash", SQUASH)
	# Its shadow on the court: the mesh once more, flattened along the sun, merged with the
	# player's card shadow (shaders/mesh_shadow.gdshader, as the paddle's).
	_mat.next_pass = GroundShadows.mesh_shadow_material()
	_mesh.surface_set_material(0, _mat)
	_inst = MeshInstance3D.new()
	_inst.mesh = _mesh
	_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_inst.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_inst)

## `colours`: cloth and hem trim (atlas colours, as the cards' texels are) and the atlas gain.
func set_colours(colours: Dictionary) -> void:
	if _mat == null: return
	for key in ["cloth", "hem", "gain"]:
		if colours.has(key): _mat.set_shader_parameter(key, colours[key])

func set_param(param: StringName, value: Variant) -> void:
	if param == &"to_sun": _to_sun = value
	elif param == &"shading": _shading = float(value) > 0.5
	if _mat != null: _mat.set_shader_parameter(param, value)

## The hips as the rig draws them, with unit axes: x side, y up, z the way the body faces.
func _hips_frame() -> Transform3D:
	var xf: Transform3D = _rig._xf(_hips)
	# The bottom card is a flat drawing that only leans on the screen: it never tips toward the
	# camera with the pelvis. A skirt hung from the pelvis' full tilt tipped its near rim well
	# under the drawn panty in every crouch (measured: the panty's band stood three texels clear
	# of it), so it hangs from a frame that takes only TILT_SHARE of that tilt.
	var up: Vector3 = (Vector3.UP + xf.basis.y.normalized() * TILT_SHARE).normalized()
	var fwd: Vector3 = xf.basis * _player._get_forward_axis()
	fwd = (fwd - up * fwd.dot(up)).normalized()
	return Transform3D(Basis(up.cross(fwd), up, fwd), xf.origin)

## Once per rendered frame, after the rig placed its cards (the rig calls it).
## The rig built its cards for a new tick (tick mode, pixel_card_rig.gd): the joints as that
## build read them. The cards then show a blend from the build before to this one each frame
## (`_blend_shown`), and so does the body the skirt hangs on: read straight, the hips and thighs
## moved only every other frame at 60 fps, and the waistband and the cloth on the legs jumped
## with them (tools/skirt_bench.sh: pops over 1 cm in most frames).
## `plane`: the skirt's depth plane for this build (pixel_card_rig.gd skirt_plane). The cards sit at
## their layer depths as built and are blended between builds, so the plane is too: taken from
## the newest tick it was up to 15 cm off the drawn cards in depth while moving, and the skirt
## (6 mm in front of the panty card) fell behind it every other frame: the panty flicker.
func on_tick_build(plane: Array) -> void:
	if _hips == null or not is_instance_valid(_hips): return
	var thighs: Array = []
	for leg in _legs: thighs.append([_rig._pos(leg[0]), _rig._pos(leg[1])])
	var now: Array = [_hips_frame(), thighs, plane]
	_tick_before = _tick_now if not _tick_now.is_empty() else now
	_tick_now = now

## The hips and thighs as the cards show them this frame.
func _body_shown(plane: Array = []) -> Array:
	if not bool(_rig.get("_tick_mode")) or _tick_now.is_empty():
		var thighs: Array = []
		for leg in _legs: thighs.append([_rig._pos(leg[0]), _rig._pos(leg[1])])
		return [_hips_frame(), thighs, plane]
	var t: float = clampf(float(_rig.get("_blend_shown")), 0.0, 1.0)
	# A teleport (players placed for a point): the cards show the new tick unblended (pixel_card_rig.gd
	# TICK_JUMP_SQ), so the hips do too; blended, the skirt slid from the old spot for a tick.
	if (_tick_now[0] as Transform3D).origin.distance_squared_to((_tick_before[0] as Transform3D).origin) > _rig.TICK_JUMP_SQ: t = 1.0
	var hips: Transform3D = (_tick_before[0] as Transform3D).interpolate_with(_tick_now[0], t)
	var thighs: Array = []
	for k in mini(_tick_before[1].size(), _tick_now[1].size()):
		thighs.append([(_tick_before[1][k][0] as Vector3).lerp(_tick_now[1][k][0], t), (_tick_before[1][k][1] as Vector3).lerp(_tick_now[1][k][1], t)])
	var shown_plane: Array = [(_tick_before[2][0] as Vector3).lerp(_tick_now[2][0], t), (_tick_before[2][1] as Vector3).lerp(_tick_now[2][1], t).normalized()]
	return [hips, thighs, shown_plane]

# ---------------------------------------------------------------- photo mode replays
## Photo mode pauses the game, and paused means stopped: the cloth takes no steps of its own. A
## rally replay (scripts/fx/photo_history.gd show_back) places the players' joints tick by tick
## and calls this once per placed tick (through the rig's skirt_replay_tick): the cloth then takes
## that tick's steps on the replayed hips and thighs, so it swings with the rally as it did in
## play (user, 2026-11-29: "make the skirt work in photo mode, or rally replay"). `restart`: a
## jump in the rally (scrubbing, the first tick): back to the rest shape on these hips; the
## replay runs a second of ticks before the shown one so the cloth arrives in motion.
var _replay_body: Array = []       # [hips, thighs] of the last replayed tick
var _replay_moved: bool = false    # a replayed tick moved the cloth: the next update makes a new shadow map

func replay_tick(restart: bool) -> void:
	if _hips == null or not is_instance_valid(_hips): return
	var hips: Transform3D = _hips_frame()
	var thighs: Array = []
	for leg in _legs: thighs.append([_rig._pos(leg[0]), _rig._pos(leg[1])])
	if restart or not _settled or _replay_body.is_empty() or hips.origin.distance_to((_replay_body[0] as Transform3D).origin) > RESET_M:
		reset(hips)
		_last_fwd = Vector3.ZERO
	else:
		var steps: int = maxi(int(round(1.0 / (float(Engine.physics_ticks_per_second) * STEP))), 1)
		var was_hips: Transform3D = _replay_body[0]
		var was_thighs: Array = _replay_body[1]
		for n in steps:
			var t: float = float(n + 1) / float(steps)
			var mid: Array = []
			for k in mini(thighs.size(), was_thighs.size()):
				mid.append([(was_thighs[k][0] as Vector3).lerp(thighs[k][0], t), (was_thighs[k][1] as Vector3).lerp(thighs[k][1], t)])
			_step_hips_a = _step_hips_b
			_step_hips_b = was_hips.interpolate_with(hips, t)
			sim_step(_step_hips_b, mid)
	_shown_alpha = 1.0   # paused: drawn at the replayed tick itself
	_replay_body = [hips, thighs]
	_last_origin = hips.origin
	_left = 0.0
	_replay_moved = true

## The live cloth when photo mode opened, to put back when it closes or shows the paused moment.
func save_state() -> Array:
	var steps: Array = [_step_hips_a, _step_hips_b, _shown_alpha]
	if _nat != null: return [_nat.points(), _nat.prev_points(), _nat.last_facing(), _last_origin, _settled] + steps
	return [_pts.duplicate(), _prev.duplicate(), _last_fwd, _last_origin, _settled] + steps

func load_saved(state: Array) -> void:
	if state.size() != 8: return
	if _nat != null: _nat.load_state(state[0], state[1], state[2])
	else:
		_pts = (state[0] as PackedVector3Array).duplicate()
		_prev = (state[1] as PackedVector3Array).duplicate()
		_last_fwd = state[2]
	_last_origin = state[3]
	_settled = state[4]
	_step_hips_a = state[5]
	_step_hips_b = state[6]
	_shown_alpha = state[7]
	_replay_body = []
	_replay_moved = true

func update(delta: float, cam_pos: Vector3, plane: Array, hidden: bool) -> void:
	_inst.visible = not hidden
	if hidden or _hips == null or not is_instance_valid(_hips):
		_settled = false
		return
	var started: int = Time.get_ticks_usec()
	var body: Array = _body_shown(plane)
	var hips: Transform3D = body[0]
	plane = body[2]
	var near: bool = cam_pos.distance_to(hips.origin) < sim_range()
	if not _settled or not near or hips.origin.distance_to(_last_origin) > RESET_M:
		reset(hips)
	elif not get_tree().paused:   # paused means stopped
		advance(hips, body[1], delta)
	frame_hips = hips
	shape_shown(hips)
	if _nat != null:
		_mesh.surface_update_vertex_region(0, 0, _nat.stream())   # positions and normals, one upload
		_mesh.surface_update_attribute_region(0, 0, _nat.attributes())   # the folds' occlusion
	else:
		_mesh.surface_update_vertex_region(0, 0, _verts.to_byte_array())
		_mesh.surface_update_vertex_region(0, _verts.size() * 12, _encode_normals())
		_mesh.surface_update_attribute_region(0, 0, _abytes)
	_mat.set_shader_parameter("plane_point", plane[0])
	_mat.set_shader_parameter("plane_z", plane[1])
	_mat.set_shader_parameter("hips_mid", hips.origin)
	var shadows: bool = _shading and cam_pos.distance_to(hips.origin) < SHADOW_RANGE
	if not shadows: _shadow_fresh = false
	elif not get_tree().paused or _replay_moved:   # paused means stopped: the last map still fits (unless a replay moved the cloth)
		_shadow_frame += 1
		if not _shadow_fresh or _replay_moved or (_shadow_frame + get_instance_id()) % SHADOW_EVERY == 0:
			_replay_moved = false
			var shadow_started: int = Time.get_ticks_usec()
			var axes: Array = shadow_axes(hips.origin, _to_sun)
			var bytes: PackedByteArray = shadow_map(axes)
			var rastered: int = Time.get_ticks_usec()
			_upload_shadow(bytes)
			_shadow_fresh = true
			PerfMonitor.record("card.skirt_shadow_map", rastered - shadow_started)
			PerfMonitor.record("card.skirt_shadow_upload", Time.get_ticks_usec() - rastered)
			_mat.set_shader_parameter("shadow_x", axes[1])
			_mat.set_shader_parameter("shadow_y", axes[2])
			_mat.set_shader_parameter("shadow_z", axes[3])
		_mat.set_shader_parameter("shadow_centre", hips.origin)   # the map about the hips as they are now
	_mat.set_shader_parameter("shadow_on", 1.0 if shadows and _shadow_fresh else 0.0)
	PerfMonitor.record("card.skirt", Time.get_ticks_usec() - started)

## The shadow map's frame for the sun `to_sun` about `centre`: [centre, x, y, z (toward the sun)].
static func shadow_axes(centre: Vector3, to_sun: Vector3) -> Array:
	var z: Vector3 = to_sun.normalized()
	var x: Vector3 = Vector3.UP.cross(z)
	x = Vector3.RIGHT if x.length() < 1e-3 else x.normalized()
	return [centre, x, z.cross(x), z]

## The drawn mesh seen from the sun: each triangle rasterised at texel centres, each texel keeping
## the depth nearest the sun, two bytes a texel (16 bits over +-SHADOW_DEPTH, high byte first;
## 0 = nothing there). Twin: PickleSkirt.shadow_map (native/src/pickle_skirt.cpp).
func shadow_map(axes: Array) -> PackedByteArray:
	_shadow_axes = axes
	if _nat != null:
		_shadow_bytes = _nat.shadow_map(axes[0], axes[1], axes[2], axes[3], SHADOW_SIZE, SHADOW_HALF, SHADOW_DEPTH)
		return _shadow_bytes
	var size: int = SHADOW_SIZE
	var scale: float = float(size) / (2.0 * SHADOW_HALF)
	var count: int = _verts.size()
	var sx := PackedFloat64Array()
	var sy := PackedFloat64Array()
	var sz := PackedFloat64Array()
	sx.resize(count)
	sy.resize(count)
	sz.resize(count)
	for n in count:
		var q: Vector3 = _verts[n] - axes[0]
		sx[n] = q.dot(axes[1]) * scale + 0.5 * size
		sy[n] = q.dot(axes[2]) * scale + 0.5 * size
		sz[n] = q.dot(axes[3])
	_sm_depth.resize(size * size)
	_sm_depth.fill(-1e9)
	var stride: int = DC + 1
	for d in _rows.size() - 1:
		for i in DC:
			var a: int = d * stride + i
			var c: int = a + stride
			for t in [[a, c, a + 1], [a + 1, c, c + 1]]:
				var ia: int = t[0]
				var ib: int = t[1]
				var ic: int = t[2]
				var ax: float = sx[ia]
				var ay: float = sy[ia]
				var bx: float = sx[ib]
				var by: float = sy[ib]
				var cx: float = sx[ic]
				var cy: float = sy[ic]
				var area: float = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
				if absf(area) < 1e-12: continue
				var x0: int = maxi(int(floor(minf(ax, minf(bx, cx)))), 0)
				var x1: int = mini(int(ceil(maxf(ax, maxf(bx, cx)))), size - 1)
				var y0: int = maxi(int(floor(minf(ay, minf(by, cy)))), 0)
				var y1: int = mini(int(ceil(maxf(ay, maxf(by, cy)))), size - 1)
				for y in range(y0, y1 + 1):
					var py: float = float(y) + 0.5
					for x in range(x0, x1 + 1):
						var px: float = float(x) + 0.5
						var wa: float = ((bx - px) * (cy - py) - (by - py) * (cx - px)) / area
						var wb: float = ((cx - px) * (ay - py) - (cy - py) * (ax - px)) / area
						var wc: float = 1.0 - wa - wb
						if wa < 0.0 or wb < 0.0 or wc < 0.0: continue
						var z: float = wa * sz[ia] + wb * sz[ib] + wc * sz[ic]
						if z > _sm_depth[y * size + x]: _sm_depth[y * size + x] = z
	_shadow_bytes.resize(size * size * 2)
	for t in size * size:
		var z: float = _sm_depth[t]
		var q: int = 0
		if z > -1e8: q = clampi(int((z + SHADOW_DEPTH) / (2.0 * SHADOW_DEPTH) * 65535.0), 1, 65535)
		_shadow_bytes[t * 2] = q >> 8
		_shadow_bytes[t * 2 + 1] = q & 255
	return _shadow_bytes

## How much of world point `p` (cloth normal `n`) lies in the skirt's own shadow, 0 to 1, from the
## last shadow_map. Twin of the shader's sun_shadow (tests).
func shadow_at(p: Vector3, n: Vector3) -> float:
	if _shadow_axes.is_empty(): return 0.0
	var z: Vector3 = _shadow_axes[3]
	var ns: Vector3 = n.normalized() * (1.0 if n.dot(z) >= 0.0 else -1.0)
	var q: Vector3 = p + ns * SHADOW_OFFSET - _shadow_axes[0]
	var size: int = SHADOW_SIZE
	var u: float = (q.dot(_shadow_axes[1]) / (2.0 * SHADOW_HALF) + 0.5) * size - 0.5
	var v: float = (q.dot(_shadow_axes[2]) / (2.0 * SHADOW_HALF) + 0.5) * size - 0.5
	var depth: float = q.dot(z)
	var i0: int = int(floor(u))
	var j0: int = int(floor(v))
	var fu: float = u - float(i0)
	var fv: float = v - float(j0)
	var lit: Array = []
	for k in 4:
		var i: int = clampi(i0 + k % 2, 0, size - 1)
		var j: int = clampi(j0 + k / 2, 0, size - 1)
		var t: int = j * size + i
		var qv: int = (_shadow_bytes[t * 2] << 8) | _shadow_bytes[t * 2 + 1]
		var occ: float = float(qv) / 65535.0 * 2.0 * SHADOW_DEPTH - SHADOW_DEPTH
		lit.append(1.0 if qv == 0 or depth >= occ - SHADOW_BIAS else 0.0)
	return 1.0 - lerpf(lerpf(lit[0], lit[1], fu), lerpf(lit[2], lit[3], fu), fv)

func _upload_shadow(bytes: PackedByteArray) -> void:
	if _shadow_img == null:
		_shadow_img = Image.create_from_data(SHADOW_SIZE, SHADOW_SIZE, false, Image.FORMAT_RG8, bytes)
		_shadow_tex = ImageTexture.create_from_image(_shadow_img)
		_mat.set_shader_parameter("shadow_map", _shadow_tex)
	else:
		_shadow_img.set_data(SHADOW_SIZE, SHADOW_SIZE, false, Image.FORMAT_RG8, bytes)
		_shadow_tex.update(_shadow_img)

## The normals as the vertex stream keeps them: octahedral, two 16-bit numbers (Godot's
## Vector3.octahedron_encode), each followed by its tangent as built.
func _encode_normals() -> PackedByteArray:
	for n in _norms.size():
		var v: Vector3 = _norms[n]
		var l1: float = absf(v.x) + absf(v.y) + absf(v.z)
		if l1 < 1e-9: v = Vector3.UP
		else: v /= l1
		var ox: float = v.x
		var oy: float = v.y
		if v.z < 0.0:
			ox = (1.0 - absf(v.y)) * (1.0 if v.x >= 0.0 else -1.0)
			oy = (1.0 - absf(v.x)) * (1.0 if v.y >= 0.0 else -1.0)
		_nbytes.encode_u16(n * 8, clampi(int((ox * 0.5 + 0.5) * 65535.0), 0, 65535))
		_nbytes.encode_u16(n * 8 + 2, clampi(int((oy * 0.5 + 0.5) * 65535.0), 0, 65535))
	return _nbytes

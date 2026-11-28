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
## a scalloped edge; the next tier starts tucked under it. The light is a smooth fall-off on the
## mesh's own normals (no bands), with a little shadow under each tier.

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
const WAVES: = 12                  # ruffle waves round the skirt (4 drawn columns each)
const YOKE: = 0.36                 # share of the length above the first tier (gathered, close to the cloth)
## The yoke is drawn this share of TIER_OUT off the cloth (the waistband not): the hips
## (on the thigh cards) poked out beside the top of the skirt from behind and from the sides
## (tools/skirt_bench.sh "thigh px beside the skirt's top"). Drawn only: the cloth is as it was.
const YOKE_OUT: = 0.45
const TIER_OUT: = 0.034            # metres a tier's edge stands off the cloth (puffy: user, 2026-11-28, fewer panty pixels beside it)
const RUFFLE_AMP: = 0.016          # metres a tier's edge waves in and out
const RUFFLE_DROP: = 0.010         # metres the edge hangs lower at a wave's crest (scallops)
const LIFT_STEP: = 0.0015          # metres each tier is drawn in front of the one under it (it lies over it; 3 depth steps for a far player)
const SQUASH: = 0.01               # the skirt's own depth kept, per metre (the shader's `squash`)
const LIFT_BASE: = 0.0004          # ... and the whole skirt in front of `over`: the ruffles stand out past the cloth's own depth
const BAND_TONE: = 0.94            # the waistband
const UNDER_TONE: = 0.8            # cloth just under a tier's edge (in its shadow)
const EDGE_TONE: = 0.96
## Vertical shadows down the ruffles (user, 2026-11-28: "it dont see vertical shadows on the
## ruffles"): each wave's trough is darker, the fold's own shade whatever the sun (a white cloth
## in full sun is at the brightest white the cards show, so the sun alone could not mark them).
## FOLD_DARK at a tier's edge, FOLD_TOP of it where the tier starts, so a shadow runs down it.
const FOLD_DARK: = 0.34
const CREASE_SHARP: = 1.6           # a crease narrower than the crest (the shader's pow)
const FOLD_TOP: = 0.45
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
var _norms := PackedVector3Array() # per drawn vertex, outward, not unit: the bell's, without its waves (the shader adds them)
var _bell := PackedVector3Array()  # per drawn vertex: where it would be without its ruffle wave (its normal's surface)
var _nbytes := PackedByteArray()   # the mesh's normal and tangent stream (octahedral, 2 x 16 bits each)
var _hz := PackedVector3Array()    # ROWS * DC: each cloth row round the skirt at the drawn columns
var _hw := PackedFloat32Array()    # SUB * 4: Catmull-Rom weights round the ring
var _rows: Array = []              # per drawn row: {r, w (4 weights), amp, out, tone, lift, edge, tier}
var _wave: Array = []              # per tier: PackedFloat32Array(DC), -1 to 1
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
		TIER_OUT, RUFFLE_AMP, RUFFLE_DROP])
	var row_data := PackedFloat64Array()
	for row in _rows:
		var w: PackedFloat32Array = row.w
		row_data.append_array([row.r, w[0], w[1], w[2], w[3], row.amp, row.out, 1.0 if row.edge else 0.0, row.tier])
	var waves := PackedFloat32Array()
	for wv in _wave: waves.append_array(wv)
	_nat = ClassDB.instantiate(&"PickleSkirt")
	_nat.setup(consts, _rest, _len, _ring, _ring_max, _rest_mid, row_data, _hw, waves)

## The drawn rows down the skirt: t (share of the length), how far out and how wavy, tone, lift.
func _plan_rows(tiers: int) -> void:
	var plan: Array = []   # [t, amp, out, tone, tier, edge]
	var yoke_end: float = YOKE if tiers > 0 else 1.0
	plan.append([0.0, 0.0, 0.0, BAND_TONE, 0, false])   # the waistband stays on the cloth: pushed out too, it opened the top seen from above
	plan.append([yoke_end * 0.5, 0.06, YOKE_OUT, 1.0, 0, false])
	if tiers == 0: plan.append([1.0, 0.1, 0.0, EDGE_TONE, 0, true])
	for k in tiers:
		var a: float = lerpf(yoke_end, 1.0, float(k) / float(tiers))
		var b: float = lerpf(yoke_end, 1.0, float(k + 1) / float(tiers))
		plan.append([a, 0.15, YOKE_OUT if k == 0 else 0.0, 1.0 if k == 0 else UNDER_TONE, k, false])
		plan.append([(a + b) * 0.5, 0.55, 0.45, 1.0, k, false])
		plan.append([b, 1.0, 1.0, EDGE_TONE, k, true])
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
	for k in maxi(tiers, 1):
		var wv := PackedFloat32Array()
		wv.resize(DC)
		for c in DC: wv[c] = sin(TAU * float(WAVES) * float(c) / float(DC) + PI * float(k))
		_wave.append(wv)
	_hz.resize(ROWS * DC)
	_verts.resize((DC + 1) * _rows.size())
	_bell.resize(_verts.size())
	_norms.resize(_verts.size())

## Catmull-Rom weights at `f` (0 to 1) between the 2nd and 3rd of four points.
static func _catmull(f: float) -> PackedFloat32Array:
	var f2: float = f * f
	var f3: float = f2 * f
	return PackedFloat32Array([0.5 * (-f3 + 2.0 * f2 - f), 0.5 * (3.0 * f3 - 5.0 * f2 + 2.0),
		0.5 * (-3.0 * f3 + 4.0 * f2 + f), 0.5 * (f3 - f2)])

func drawn_rows() -> int:
	return _rows.size()

## The drawn mesh from the cloth on `hips`: smooth curves through the cloth points, the ruffles,
## and each vertex's outward normal. The normal is the bell's (each tier's flare, not its waves):
## the shader tilts it per pixel by the wave's own slope, which 4 vertices a wave could not carry.
## Pure: tests call it.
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
		for c in DC:
			var p: Vector3 = _hz[a0 + c] * w[0] + _hz[a1 + c] * w[1] + _hz[a2 + c] * w[2] + _hz[a3 + c] * w[3]
			var rad: Vector3 = p - mid
			rad -= up * rad.dot(up)
			rad = rad.normalized()
			p += rad * out_m
			_bell[d * stride + c] = p
			p += rad * (amp_m * wv[c])
			if edge: p -= up * (RUFFLE_DROP * float(row.amp) * (0.5 + 0.5 * wv[c]))
			_verts[d * stride + c] = p
		_verts[d * stride + DC] = _verts[d * stride]
		_bell[d * stride + DC] = _bell[d * stride]
	var last: int = _rows.size() - 1
	for d in _rows.size():
		var above: int = maxi(d - 1, 0) * stride
		var below: int = mini(d + 1, last) * stride
		var row_at: int = d * stride
		for c in DC:
			var n: Vector3 = (_bell[row_at + c + 1] - _bell[row_at + (c + DC - 1) % DC]).cross(_bell[below + c] - _bell[above + c])
			_norms[row_at + c] = n
		_norms[row_at + DC] = _norms[row_at]

## How much darker drawn vertex (row `d`, column `c`) is for the fold it lies in: 0 on a wave's
## crest, the most in its trough; the gathered yoke barely, a tier more toward its edge. The
## shader works it out per pixel (skirt_cloth.gdshader `crease`, its FOLD_DARK); this is its twin for tests.
func fold_shade(d: int, c: int) -> float:
	var row: Dictionary = _rows[d]
	var amp: float = float(row.amp)
	var strength: float = lerpf(FOLD_TOP, 1.0, amp) if amp >= 0.15 else amp * 2.0
	return FOLD_DARK * strength * pow(0.5 - 0.5 * _wave[row.tier][c], CREASE_SHARP)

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
			# r: tone, g: how wavy (the shader's folds), b: the tier's wave phase (half a wave a tier)
			tones.append(Color(float(row.tone), float(row.amp), 0.5 * float(int(row.tier) % 2)))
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
		var thighs: Array = body[1]
		_left = minf(_left + delta, STEP * MAX_STEPS)
		frame_steps = 0
		while _left >= STEP:
			_left -= STEP
			sim_step(hips, thighs)
			frame_steps += 1
		_last_origin = hips.origin
	frame_hips = hips
	shape_mesh(hips)
	if _nat != null:
		_mesh.surface_update_vertex_region(0, 0, _nat.stream())   # positions and normals, one upload
	else:
		_mesh.surface_update_vertex_region(0, 0, _verts.to_byte_array())
		_mesh.surface_update_vertex_region(0, _verts.size() * 12, _encode_normals())
	_mat.set_shader_parameter("plane_point", plane[0])
	_mat.set_shader_parameter("plane_z", plane[1])
	_mat.set_shader_parameter("hips_mid", hips.origin)
	PerfMonitor.record("card.skirt", Time.get_ticks_usec() - started)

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

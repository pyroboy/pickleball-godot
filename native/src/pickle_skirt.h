// Native cloth and drawn mesh of one 3D skirt (scripts/graphics/skirt_cloth.gd is the reference
// and the fallback: PerfToggles.native_math off, or no library). Twins: step = sim_step,
// shape = shape_mesh, stream = the vertex region the script uploads (positions, then each
// vertex's octahedral normal followed by its tangent as built, _encode_normals). One object per
// skirt; it keeps the cloth (points, last points, the hips' last facing). Normals are the drawn
// mesh's own (the ruffles bend the mesh); shadow_map is the skirt's own shadow from the sun.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/transform3d.hpp>
#include <godot_cpp/variant/vector3.hpp>
#include <vector>

namespace godot {

class PickleSkirt : public RefCounted {
	GDCLASS(PickleSkirt, RefCounted)

	struct Row {
		int r = 0, tier = 0;
		float w[4] = {0, 0, 0, 0};
		double amp = 0.0, out = 0.0;
		bool edge = false;
	};

	int cols = 0, rows = 0, dc = 0;
	// Constants and body numbers, as skirt_cloth.gd has them.
	double gravity = 0, air_rise = 0, air_fall = 0, damping = 0, shape_pull = 0, shape_up = 0, spin_ease = 0,
		   hips_hold = 0, ring_min = 0, over_thigh = 0, push_share = 0, max_push = 0, band_clear = 0,
		   contact_grip = 0, skin_gap = 0, seat_back = 0, seat_depth = 0, seat_height = 0, hip = 0,
		   thigh_top = 0, knee = 0, lean = 0, step_s = 0, tier_out = 0, ruffle_amp = 0, ruffle_drop = 0;
	int iterations = 0, shape_passes = 0;

	std::vector<Vector3> rest, rest_mid, pts, prev, outward_unit;
	std::vector<float> len, ring, ring_max, hw, waves;
	std::vector<uint8_t> touched;
	std::vector<Row> drawn_rows;
	std::vector<Vector3> hz, verts, norms;
	Vector3 last_fwd;
	PackedByteArray stream_bytes; // positions, then normal + tangent per vertex
	std::vector<double> sm_x, sm_y, sm_z, sm_depth; // the shadow map's work
	PackedByteArray sm_bytes;
	PackedByteArray attr_bytes; // the mesh's attribute stream (colour g = occlusion)
	std::vector<double> rad_work;
	std::vector<Vector3> shown_pts; // shape_blended's points
	void shape_from(const std::vector<Vector3> &p_src, const Transform3D &p_hips);
	int ao_span = 2;
	double ao_depth = 0.02;

protected:
	static void _bind_methods();

public:
	// consts: see skirt_cloth.gd _native_setup (order matters). row_data: 9 numbers per drawn
	// row (r, w0..w3, amp, out, edge, tier). waves: tiers x dc folds (of ruffle_amp), then
	// tiers x dc hem drops (metres).
	void setup(const PackedFloat64Array &p_consts, const PackedVector3Array &p_rest, const PackedFloat32Array &p_len,
			const PackedFloat32Array &p_ring, const PackedFloat32Array &p_ring_max, const PackedVector3Array &p_rest_mid,
			const PackedFloat64Array &p_rows, const PackedFloat32Array &p_hw, const PackedFloat32Array &p_waves);
	void set_tangents(const PackedByteArray &p_normal_block); // the mesh's normal + tangent block as built
	void set_attributes(const PackedByteArray &p_attribute_block); // the attribute block as built (colour first)
	PackedByteArray attributes() const; // after shape(): with each vertex's occlusion in colour g
	void reset(const Transform3D &p_hips);
	// thighs: per leg its hip joint and knee joint (world).
	void step(const Transform3D &p_hips, const PackedVector3Array &p_thighs);
	void shape(const Transform3D &p_hips);
	// Drawn between the last two steps (twin: skirt_cloth.gd shape_blended).
	void shape_blended(const Transform3D &p_shown, const Transform3D &p_a, const Transform3D &p_b, double p_alpha);
	PackedByteArray stream(); // after shape(): the whole vertex region
	PackedVector3Array points() const;
	PackedVector3Array drawn() const;
	PackedVector3Array drawn_normals() const;
	PackedByteArray touched_points() const;
	// Tests: put the cloth in a given state (the script twin's points, last points, last facing).
	void load_state(const PackedVector3Array &p_pts, const PackedVector3Array &p_prev, const Vector3 &p_last_fwd);
	// Photo mode keeps the live cloth while a replay moves it (skirt_cloth.gd save_state / load_saved).
	PackedVector3Array prev_points() const;
	Vector3 last_facing() const;
	// The skirt's own shadow map from the sun (twin: skirt_cloth.gd _shadow_map).
	PackedByteArray shadow_map(const Vector3 &p_centre, const Vector3 &p_x, const Vector3 &p_y, const Vector3 &p_z,
			int p_size, double p_half, double p_depth_half);
};

} // namespace godot

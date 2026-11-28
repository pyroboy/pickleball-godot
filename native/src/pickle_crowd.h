// Native crowd cards (scripts/environment/env_people.gd is the reference and the fallback:
// PerfToggles.native_math off, or no library). Twins: write = People.solve followed by
// CardBatch.write for one person; the vertex and UV blocks are CardBatch's verts / uvs, uploaded
// by the world the same way. One object per crowd (barangay_world.gd). Tables (arm, leg and
// posture presets, part draw bias, sizes) come from env_people.gd's constants at setup, so the
// numbers live in one place.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/templates/hash_map.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/vector3.hpp>
#include <vector>

namespace godot {

class PickleCrowd : public RefCounted {
	GDCLASS(PickleCrowd, RefCounted)

	struct Part {
		double ax = 0.0, ay = 0.0, end_y = 0.0, bias = 0.0;
		bool has_end = false;
		int row = 0;
	};
	struct Profile {
		double bx = 0.0, by = 0.0;
		double shorts[3] = {0.15, -0.15, 0.15};
		double torso[3] = {0.2, -0.35, 0.2};
		double head[3] = {0.15, -0.15, 0.15};
	};
	struct Pair {
		Vector3 a, b;
	};
	struct Posture {
		String r, l;
		double push = 0.0, lean = 0.0;
		bool sit_kind = false; // its right leg is a seated preset
	};

	Part parts[9]; // head, torso, shorts, upper_arm, forearm, hand, thigh, shin, shoe
	std::vector<Profile> profiles;
	HashMap<String, Pair> arms;
	HashMap<String, Pair> legs;
	HashMap<String, Posture> postures;
	double cell_x = 24.0, cell_y = 24.0, tex_x = 1.0, tex_y = 1.0, texel = 0.05, view_deg = 45.0;
	int cols = 8;
	double hysteresis = 6.0, bias_blend = 0.04, limb_overlap = 1.04;
	double upper_arm = 0.27, forearm = 0.25, thigh = 0.42, shin = 0.4;
	int per_person = 15;
	PackedVector3Array verts;
	PackedVector2Array uvs;

	Pair arm(const Dictionary &p_person, const Variant &p_key, double p_side) const;
	int cell(Dictionary p_cells, const String &p_key, const Vector3 &p_fwd, const Vector3 &p_at, const Vector3 &p_cam) const;

protected:
	static void _bind_methods();

public:
	// meta: crowd_meta.json as parsed. tables: arms, legs, postures, part_bias (env_people.gd
	// constants) and numbers (cards per person, hysteresis, bias blend, limb overlap, bone lengths).
	void setup(const Dictionary &p_meta, const Dictionary &p_tables, int p_people);
	// Solves person i (a People dictionary; its "cells" are updated like the script's) and lays
	// its cards into the blocks. Returns the joints the props read: right wrist, right elbow,
	// left wrist, the body's up, left hip, facing, left shoulder, right shoulder.
	PackedVector3Array write(int p_index, const Dictionary &p_person, const Vector3 &p_cam);
	PackedByteArray vertex_bytes() const;
	PackedByteArray uv_bytes() const;
	PackedVector3Array vertices() const { return verts; }
	PackedVector2Array uv_block() const { return uvs; }
};

} // namespace godot

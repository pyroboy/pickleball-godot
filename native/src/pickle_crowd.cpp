#include "pickle_crowd.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/math.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/basis.hpp>
#include <godot_cpp/variant/transform3d.hpp>
#include <godot_cpp/variant/vector2.hpp>

using namespace godot;

namespace {

const char *PART_NAMES[9] = {"head", "torso", "shorts", "upper_arm", "forearm", "hand", "thigh", "shin", "shoe"};
enum { P_HEAD, P_TORSO, P_SHORTS, P_UPPER_ARM, P_FOREARM, P_HAND, P_THIGH, P_SHIN, P_SHOE };

double num(const Variant &v, double fallback = 0.0) {
	switch (v.get_type()) {
		case Variant::FLOAT:
		case Variant::INT:
			return double(v);
		default:
			return fallback;
	}
}

void read3(const Dictionary &ext, const char *key, double out[3]) {
	if (!ext.has(key)) return;
	Array a = ext[key];
	for (int k = 0; k < 3 && k < a.size(); k++) out[k] = num(a[k], out[k]);
}

} // namespace

void PickleCrowd::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "meta", "tables", "people"), &PickleCrowd::setup);
	ClassDB::bind_method(D_METHOD("write", "index", "person", "cam"), &PickleCrowd::write);
	ClassDB::bind_method(D_METHOD("vertex_bytes"), &PickleCrowd::vertex_bytes);
	ClassDB::bind_method(D_METHOD("uv_bytes"), &PickleCrowd::uv_bytes);
	ClassDB::bind_method(D_METHOD("vertices"), &PickleCrowd::vertices);
	ClassDB::bind_method(D_METHOD("uv_block"), &PickleCrowd::uv_block);
}

void PickleCrowd::setup(const Dictionary &p_meta, const Dictionary &p_tables, int p_people) {
	Array cell = p_meta["cell"];
	Array atlas = p_meta["atlas_px"];
	cell_x = num(cell[0]);
	cell_y = num(cell[1]);
	tex_x = num(atlas[0], 1.0);
	tex_y = num(atlas[1], 1.0);
	cols = int(num(p_meta["cols"], 8));
	texel = num(p_meta["meters_per_texel"], 0.05);
	view_deg = num(p_meta["view_deg"], 45.0);
	Dictionary meta_parts = p_meta["parts"];
	Dictionary bias = p_tables["part_bias"];
	for (int i = 0; i < 9; i++) {
		Part &pt = parts[i];
		pt = Part();
		Dictionary info = meta_parts.get(PART_NAMES[i], Dictionary());
		Array anchor = info.get("anchor", Array());
		if (anchor.size() >= 2) {
			pt.ax = num(anchor[0]);
			pt.ay = num(anchor[1]);
		}
		pt.row = int(num(info.get("row", 0)));
		pt.has_end = info.has("end");
		if (pt.has_end) {
			Array e = info["end"];
			pt.end_y = num(e[1]);
		}
		pt.bias = num(bias.get(PART_NAMES[i], 0.0));
	}
	profiles.clear();
	Array profs = p_meta["profiles"];
	for (int i = 0; i < profs.size(); i++) {
		Dictionary pd = profs[i];
		Profile pr;
		Array block = pd["block"];
		pr.bx = num(block[0]);
		pr.by = num(block[1]);
		Dictionary ext = pd.get("extents", Dictionary());
		read3(ext, "shorts", pr.shorts);
		read3(ext, "torso", pr.torso);
		read3(ext, "head", pr.head);
		profiles.push_back(pr);
	}
	arms.clear();
	legs.clear();
	postures.clear();
	Dictionary a = p_tables["arms"];
	Array keys = a.keys();
	for (int i = 0; i < keys.size(); i++) {
		Array pair = a[keys[i]];
		arms.insert(String(keys[i]), Pair{ Vector3(pair[0]), Vector3(pair[1]) });
	}
	Dictionary l = p_tables["legs"];
	keys = l.keys();
	for (int i = 0; i < keys.size(); i++) {
		Array pair = l[keys[i]];
		legs.insert(String(keys[i]), Pair{ Vector3(pair[0]), Vector3(pair[1]) });
	}
	Array sit = p_tables["sit_legs"];
	Dictionary ps = p_tables["postures"];
	keys = ps.keys();
	for (int i = 0; i < keys.size(); i++) {
		Array q = ps[keys[i]];
		Posture po;
		po.r = q[0];
		po.l = q[1];
		po.push = num(q[2]);
		po.lean = num(q[3]);
		po.sit_kind = sit.has(q[0]);
		postures.insert(String(keys[i]), po);
	}
	Dictionary n = p_tables["numbers"];
	per_person = int(num(n["cards_per_person"], 15));
	hysteresis = num(n["hysteresis_deg"], 6.0);
	bias_blend = num(n["bias_blend"], 0.04);
	limb_overlap = num(n["limb_overlap"], 1.04);
	upper_arm = num(n["upper_arm"], 0.27);
	forearm = num(n["forearm"], 0.25);
	thigh = num(n["thigh"], 0.42);
	shin = num(n["shin"], 0.4);
	verts.resize(int64_t(p_people) * per_person * 4);
	uvs.resize(int64_t(p_people) * per_person * 4);
}

// env_people.gd _arm
PickleCrowd::Pair PickleCrowd::arm(const Dictionary &p_person, const Variant &p_key, double p_side) const {
	Variant v = p_person[p_key];
	Pair pair;
	if (v.get_type() == Variant::ARRAY) {
		Array arr = v;
		pair.a = arr[0];
		pair.b = arr[1];
	} else {
		const Pair *found = arms.getptr(String(v));
		if (found == nullptr) found = arms.getptr("idle_stand");
		if (found != nullptr) pair = *found;
	}
	return Pair{ Vector3(pair.a.x * p_side, pair.a.y, pair.a.z), Vector3(pair.b.x * p_side, pair.b.y, pair.b.z) };
}

// env_people.gd CardBatch._cell
int PickleCrowd::cell(Dictionary p_cells, const String &p_key, const Vector3 &p_fwd, const Vector3 &p_at, const Vector3 &p_cam) const {
	Vector3 to_cam = p_cam - p_at;
	to_cam.y = 0.0;
	Vector3 f(p_fwd.x, 0, p_fwd.z);
	if (to_cam.length() < 0.001 || f.length() < 0.001) return int(num(p_cells.get(p_key, 0)));
	double step = view_deg;
	double rel = Math::rad_to_deg(double(to_cam.normalized().signed_angle_to(f.normalized(), Vector3(0, 1, 0))));
	int64_t cur = int64_t(num(p_cells.get(p_key, -1), -1));
	if (cur >= 0 && Math::abs(Math::wrapf(rel - double(cur) * step, -180.0, 180.0)) <= step * 0.5 + hysteresis) return int(cur);
	cur = Math::posmod(int64_t(Math::round(rel / step)), int64_t(cols));
	p_cells[p_key] = cur;
	return int(cur);
}

PackedVector3Array PickleCrowd::write(int p_index, const Dictionary &p_person, const Vector3 &p_cam) {
	static const Vector3 UP(0, 1, 0);
	static const Vector3 RIGHT(1, 0, 0);
	const Dictionary &p = p_person;
	// ---- People.solve
	double s = num(p["s"], 1.0);
	double yaw = num(p["yaw"]);
	Vector3 fwd(Math::sin(yaw), 0, Math::cos(yaw));
	Vector3 side_axis(Math::cos(yaw), 0, -Math::sin(yaw));
	Transform3D root(Basis(UP, yaw), Vector3(p["pos"]) + UP * real_t(num(p["bounce"])) + side_axis * real_t(num(p["sway"])));
	bool seated = bool(p["seated"]);
	double walk = num(p["walk"], -1.0);
	double hip_y = seated ? (num(p["seat_h"], 0.44) + 0.06) : (thigh + shin + 0.07) * s;
	const Posture *posture = postures.getptr(String(p.get("posture", "")));
	if (posture == nullptr) posture = postures.getptr(seated ? "normal" : "stand");
	if (posture != nullptr && seated != posture->sit_kind) posture = postures.getptr(seated ? "normal" : "stand");
	Posture fallback;
	if (posture == nullptr) posture = &fallback;
	double hip_push = posture->push;
	Vector3 hip_j[2], knee_j[2], ankle_j[2]; // [0] left, [1] right
	for (int si = 0; si < 2; si++) {
		double side = si == 0 ? -1.0 : 1.0;
		Vector3 hip(real_t(side * 0.09 * s), real_t(hip_y), real_t(hip_push));
		Vector3 knee, ankle;
		const Pair *leg = legs.getptr(side > 0.0 ? posture->r : posture->l);
		Pair lp = leg != nullptr ? *leg : Pair{ Vector3(0, -1, 0), Vector3(0, -1, 0) };
		Vector3 td = Vector3(lp.a.x * side, lp.a.y, lp.a.z).normalized();
		Vector3 sd = Vector3(lp.b.x * side, lp.b.y, lp.b.z).normalized();
		if (seated) {
			knee = hip + td * real_t(thigh) * real_t(s);
			ankle = knee + sd * real_t(shin) * real_t(s);
			if (ankle.y < 0.07) ankle.y = 0.07;
		} else if (walk < 0.0) {
			knee = hip + td * real_t(thigh) * real_t(s);
			ankle = knee + sd * real_t(shin) * real_t(s);
		} else {
			double ph = walk + (side > 0.0 ? 0.0 : Math::PI);
			double swing = Math::sin(ph);
			Vector3 thigh_dir = Vector3(0, -1, real_t(0.55 * swing)).normalized();
			knee = hip + thigh_dir * real_t(thigh) * real_t(s);
			double bend = 0.75 * Math::max(0.0, Math::cos(ph));
			ankle = knee + Vector3(0, -1, real_t(0.55 * swing - bend)).normalized() * real_t(shin) * real_t(s);
		}
		hip_j[si] = root.xform(hip);
		knee_j[si] = root.xform(knee);
		ankle_j[si] = root.xform(ankle);
	}
	int profile_count = int(profiles.size());
	int64_t profile_id = int64_t(num(p["profile"]));
	const Profile &prof = profiles[profile_count > 0 ? int(Math::posmod(profile_id, int64_t(profile_count))) : 0];
	Vector3 pelvis(0, real_t(hip_y), real_t(hip_push));
	Transform3D upper = root * Transform3D(Basis(RIGHT, num(p["lean"]) + posture->lean), pelvis);
	double sc = s;
	Vector3 j_shorts = upper.xform(Vector3(0, real_t((0.08 - prof.shorts[0] + 0.03) * sc), 0));
	double torso_rel = (0.06 - prof.torso[1]) * sc;
	Vector3 j_torso = upper.xform(Vector3(0, real_t(torso_rel), 0));
	Vector3 j_up = upper.basis.get_column(1);
	double top = torso_rel + prof.torso[0] * sc;
	Vector3 neck(0, real_t(top - 0.03 * sc), 0);
	Transform3D head_xf = upper * Transform3D(Basis(UP, num(p["head_yaw"])) * Basis(RIGHT, num(p["head_pitch"])), neck);
	Vector3 j_head = head_xf.xform(Vector3(0, real_t((-prof.head[1] - 0.04) * sc), 0));
	Vector3 j_head_up = head_xf.basis.get_column(1);
	Vector3 j_head_fwd = head_xf.basis.get_column(2);
	double shoulder_x = Math::max(0.12, prof.torso[2] - 0.05) * sc;
	Vector3 sh_j[2], el_j[2], wr_j[2];
	static const Variant ARM_L("arm_l"), ARM_R("arm_r");
	for (int si = 0; si < 2; si++) {
		double side = si == 0 ? -1.0 : 1.0;
		Pair a = arm(p, si == 0 ? ARM_L : ARM_R, side);
		Vector3 sh(real_t(side * shoulder_x), real_t(top - 0.08 * sc), 0);
		Vector3 el = sh + a.a.normalized() * real_t(upper_arm) * real_t(s);
		Vector3 wr = el + a.b.normalized() * real_t(forearm) * real_t(s);
		sh_j[si] = upper.xform(sh);
		el_j[si] = upper.xform(el);
		wr_j[si] = upper.xform(wr);
	}
	PackedVector3Array out;
	out.resize(8);
	out.set(0, wr_j[1]);
	out.set(1, el_j[1]);
	out.set(2, wr_j[0]);
	out.set(3, j_up);
	out.set(4, hip_j[0]);
	out.set(5, fwd);
	out.set(6, sh_j[0]);
	out.set(7, sh_j[1]);

	// ---- CardBatch.write
	int64_t base = int64_t(p_index) * per_person * 4;
	if (base < 0 || base + per_person * 4 > verts.size()) return out;
	Vector3 *vw = verts.ptrw();
	Vector2 *uw = uvs.ptrw();
	if (!bool(p["visible"])) {
		for (int v = 0; v < per_person * 4; v++) vw[base + v] = Vector3(0, -40, 0);
		return out;
	}
	double st = texel * s;
	Dictionary cells = p["cells"];
	int body_cell = cell(cells, "body", fwd, j_torso, p_cam);
	int head_cell = cell(cells, "head", j_head_fwd, j_head, p_cam);
	struct Card {
		int part;
		Vector3 a, b, prev, hint, side_root;
		bool has_b, has_prev, mirrored, has_root;
		int cell;
	};
	Card cards[15];
	int n = 0;
	cards[n++] = Card{ P_HEAD, j_head, Vector3(), Vector3(), j_head_up, Vector3(), false, false, false, false, head_cell };
	cards[n++] = Card{ P_TORSO, j_torso, Vector3(), Vector3(), j_up, Vector3(), false, false, false, false, body_cell };
	cards[n++] = Card{ P_SHORTS, j_shorts, Vector3(), Vector3(), UP, Vector3(), false, false, false, false, body_cell };
	for (int k = 0; k < 2; k++) {
		int si = k == 0 ? 1 : 0; // "r" first, then "l"
		bool m = si == 0;
		cards[n++] = Card{ P_UPPER_ARM, sh_j[si], el_j[si], Vector3(), Vector3(), sh_j[si], true, false, m, true, body_cell };
		cards[n++] = Card{ P_FOREARM, el_j[si], wr_j[si], Vector3(), Vector3(), sh_j[si], true, false, m, true, body_cell };
		cards[n++] = Card{ P_HAND, wr_j[si], Vector3(), el_j[si], Vector3(), sh_j[si], false, true, m, true, body_cell };
		cards[n++] = Card{ P_THIGH, hip_j[si], knee_j[si], Vector3(), Vector3(), hip_j[si], true, false, m, true, body_cell };
		cards[n++] = Card{ P_SHIN, knee_j[si], ankle_j[si], Vector3(), Vector3(), hip_j[si], true, false, m, true, body_cell };
		cards[n++] = Card{ P_SHOE, ankle_j[si], Vector3(), Vector3(), UP, hip_j[si], false, false, m, true, body_cell };
	}
	int c = 0;
	for (int ci = 0; ci < n && c < per_person; ci++) {
		const Card &card = cards[ci];
		const Part &info = parts[card.part];
		bool limb = info.has_end && card.has_b;
		Vector3 a = card.a;
		Vector3 b;
		if (limb) b = card.b;
		else if (card.has_prev) b = a + (a - card.prev).normalized() * real_t(0.06);
		else b = a;
		Vector3 mid = (a + b) * real_t(0.5);
		Vector3 z = (p_cam - mid).normalized();
		Vector3 up_dir;
		double sy = st;
		if (limb || card.has_prev) {
			Vector3 d = b - a;
			Vector3 dp = d - z * d.dot(z);
			double texel_len = limb ? Math::max(info.end_y - info.ay, 1.0) : 1.2;
			if (dp.length() < 0.0001) dp = -(UP - z * z.y);
			up_dir = -dp.normalized();
			if (limb) sy = double(dp.length()) / texel_len;
		} else {
			up_dir = (card.hint - z * card.hint.dot(z)).normalized();
		}
		Vector3 x = up_dir.cross(z).normalized();
		int k = card.cell;
		if (card.mirrored) {
			x = -x;
			k = (cols - k) % cols;
		}
		Vector3 origin = a + z * (mid - a).dot(z);
		double bias = info.bias;
		if (card.has_root) bias *= Math::clamp(double((card.side_root - j_torso).dot(z)) / bias_blend, -1.0, 1.0);
		origin += z * real_t(bias);
		double ys = sy * (limb ? limb_overlap : 1.0);
		double x0 = -info.ax * st;
		double x1 = (cell_x - info.ax) * st;
		double y0 = -info.ay * ys;
		double y1 = (cell_y - info.ay) * ys;
		int64_t v = base + c * 4;
		vw[v] = origin + x * real_t(x0) - up_dir * real_t(y0);
		vw[v + 1] = origin + x * real_t(x1) - up_dir * real_t(y0);
		vw[v + 2] = origin + x * real_t(x1) - up_dir * real_t(y1);
		vw[v + 3] = origin + x * real_t(x0) - up_dir * real_t(y1);
		double u0 = (prof.bx + k) * cell_x / tex_x;
		double u1 = (prof.bx + k + 1.0) * cell_x / tex_x;
		double v0 = (prof.by + double(info.row)) * cell_y / tex_y;
		double v1 = (prof.by + double(info.row) + 1.0) * cell_y / tex_y;
		uw[v] = Vector2(real_t(u0), real_t(v0));
		uw[v + 1] = Vector2(real_t(u1), real_t(v0));
		uw[v + 2] = Vector2(real_t(u1), real_t(v1));
		uw[v + 3] = Vector2(real_t(u0), real_t(v1));
		c++;
	}
	return out;
}

PackedByteArray PickleCrowd::vertex_bytes() const {
	return verts.to_byte_array();
}

PackedByteArray PickleCrowd::uv_bytes() const {
	return uvs.to_byte_array();
}

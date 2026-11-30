#include "pickle_skirt.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/math.hpp>
#include <cmath>
#include <cstring>

using namespace godot;

void PickleSkirt::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "consts", "rest", "len", "ring", "ring_max", "rest_mid", "rows", "hw", "waves"), &PickleSkirt::setup);
	ClassDB::bind_method(D_METHOD("set_tangents", "normal_block"), &PickleSkirt::set_tangents);
	ClassDB::bind_method(D_METHOD("set_attributes", "attribute_block"), &PickleSkirt::set_attributes);
	ClassDB::bind_method(D_METHOD("attributes"), &PickleSkirt::attributes);
	ClassDB::bind_method(D_METHOD("reset", "hips"), &PickleSkirt::reset);
	ClassDB::bind_method(D_METHOD("step", "hips", "thighs"), &PickleSkirt::step);
	ClassDB::bind_method(D_METHOD("shape", "hips"), &PickleSkirt::shape);
	ClassDB::bind_method(D_METHOD("stream"), &PickleSkirt::stream);
	ClassDB::bind_method(D_METHOD("points"), &PickleSkirt::points);
	ClassDB::bind_method(D_METHOD("drawn"), &PickleSkirt::drawn);
	ClassDB::bind_method(D_METHOD("drawn_normals"), &PickleSkirt::drawn_normals);
	ClassDB::bind_method(D_METHOD("touched_points"), &PickleSkirt::touched_points);
	ClassDB::bind_method(D_METHOD("load_state", "pts", "prev", "last_fwd"), &PickleSkirt::load_state);
	ClassDB::bind_method(D_METHOD("prev_points"), &PickleSkirt::prev_points);
	ClassDB::bind_method(D_METHOD("shape_blended", "shown", "hips_a", "hips_b", "alpha"), &PickleSkirt::shape_blended);
	ClassDB::bind_method(D_METHOD("last_facing"), &PickleSkirt::last_facing);
	ClassDB::bind_method(D_METHOD("shadow_map", "centre", "x", "y", "z", "size", "half", "depth_half"), &PickleSkirt::shadow_map);
}

void PickleSkirt::setup(const PackedFloat64Array &p_consts, const PackedVector3Array &p_rest, const PackedFloat32Array &p_len,
		const PackedFloat32Array &p_ring, const PackedFloat32Array &p_ring_max, const PackedVector3Array &p_rest_mid,
		const PackedFloat64Array &p_rows, const PackedFloat32Array &p_hw, const PackedFloat32Array &p_waves) {
	const double *k = p_consts.ptr();
	cols = (int)k[0];
	rows = (int)k[1];
	dc = (int)k[2];
	gravity = k[3];
	air_rise = k[4];
	air_fall = k[5];
	damping = k[6];
	shape_pull = k[7];
	shape_up = k[8];
	spin_ease = k[9];
	hips_hold = k[10];
	ring_min = k[11];
	over_thigh = k[12];
	push_share = k[13];
	max_push = k[14];
	band_clear = k[15];
	contact_grip = k[16];
	skin_gap = k[17];
	seat_back = k[18];
	seat_depth = k[19];
	seat_height = k[20];
	hip = k[21];
	thigh_top = k[22];
	knee = k[23];
	lean = k[24];
	step_s = k[25];
	iterations = (int)k[26];
	shape_passes = (int)k[27];
	tier_out = k[28];
	ruffle_amp = k[29];
	ruffle_drop = k[30];
	if (p_consts.size() > 32) {
		ao_span = MAX((int)k[31], 1);
		ao_depth = k[32];
	}
	const int n = cols * rows;
	rest.assign(p_rest.ptr(), p_rest.ptr() + n);
	rest_mid.assign(p_rest_mid.ptr(), p_rest_mid.ptr() + rows);
	len.assign(p_len.ptr(), p_len.ptr() + n);
	ring.assign(p_ring.ptr(), p_ring.ptr() + rows);
	ring_max.assign(p_ring_max.ptr(), p_ring_max.ptr() + rows);
	hw.assign(p_hw.ptr(), p_hw.ptr() + p_hw.size());
	waves.assign(p_waves.ptr(), p_waves.ptr() + p_waves.size());
	pts.assign(n, Vector3());
	prev.assign(n, Vector3());
	touched.assign(n, 0);
	outward_unit.resize(cols);
	for (int i = 0; i < cols; i++) {
		const double ang = 6.283185307179586 * (double)i / (double)cols;
		outward_unit[i] = Vector3((real_t)std::cos(ang), 0.0f, (real_t)std::sin(ang)); // x: side, z: forward
	}
	const int count_rows = p_rows.size() / 9;
	drawn_rows.resize(count_rows);
	const double *r = p_rows.ptr();
	for (int d = 0; d < count_rows; d++) {
		Row &row = drawn_rows[d];
		row.r = (int)r[d * 9];
		for (int j = 0; j < 4; j++) row.w[j] = (float)r[d * 9 + 1 + j];
		row.amp = r[d * 9 + 5];
		row.out = r[d * 9 + 6];
		row.edge = r[d * 9 + 7] > 0.5;
		row.tier = (int)r[d * 9 + 8];
	}
	hz.assign(rows * dc, Vector3());
	verts.assign((dc + 1) * count_rows, Vector3());
	norms.assign(verts.size(), Vector3());
	last_fwd = Vector3();
}

void PickleSkirt::set_tangents(const PackedByteArray &p_normal_block) {
	const int64_t count = (int64_t)verts.size();
	stream_bytes.resize(count * 20);
	uint8_t *w = stream_bytes.ptrw();
	memset(w, 0, count * 20);
	memcpy(w + count * 12, p_normal_block.ptr(), MIN((int64_t)p_normal_block.size(), count * 8));
}

void PickleSkirt::reset(const Transform3D &p_hips) {
	for (size_t n = 0; n < pts.size(); n++) {
		pts[n] = p_hips.xform(rest[n]);
		prev[n] = pts[n];
	}
	std::fill(touched.begin(), touched.end(), 0);
}

// Twin of skirt_cloth.gd _exit_along.
static inline double exit_along(const Vector3 &off, const Vector3 &way, double radius) {
	const double along = off.dot(way);
	return -along + std::sqrt(MAX(along * along - off.length_squared() + radius * radius, 0.0));
}

static inline double sign_d(double x) {
	return x > 0.0 ? 1.0 : (x < 0.0 ? -1.0 : 0.0);
}

void PickleSkirt::step(const Transform3D &p_hips, const PackedVector3Array &p_thighs) {
	const int total = cols * rows;
	const double t_top = thigh_top + skin_gap;
	const double t_knee = knee + skin_gap;
	const Vector3 side = p_hips.basis.get_column(0);
	const Vector3 up = p_hips.basis.get_column(1);
	const Vector3 fwd = p_hips.basis.get_column(2);
	const Vector3 seat = p_hips.origin - fwd * (real_t)seat_back;
	const Vector3 seat_r((real_t)(hip + skin_gap), (real_t)(seat_height + skin_gap), (real_t)(seat_depth + skin_gap));
	// Each thigh as drawn: its top starts `lean` inside the hip joint.
	const int legs = p_thighs.size() / 2;
	Vector3 cap_a[2], cap_b[2];
	for (int l = 0; l < legs && l < 2; l++) {
		const Vector3 a = p_thighs[l * 2];
		const double inward = sign_d((p_hips.origin - a).dot(side));
		cap_a[l] = a + side * (real_t)(inward * lean);
		cap_b[l] = p_thighs[l * 2 + 1];
	}
	const int caps = MIN(legs, 2);
	const Vector3 band = p_hips.xform(Vector3(0.0f, (real_t)(rest[0].y - band_clear), 0.0f));
	Vector3 outward[64];
	for (int i = 0; i < cols && i < 64; i++) outward[i] = side * outward_unit[i].x + fwd * outward_unit[i].z;
	std::vector<uint8_t> hit(total, 0);
	const Vector3 fall(0.0f, (real_t)(-gravity * step_s * step_s), 0.0f);
	for (int n = cols; n < total; n++) {
		const Vector3 p = pts[n];
		Vector3 moved = (p - prev[n]) * (real_t)damping;
		moved.y *= (real_t)(moved.y > 0.0f ? air_rise : air_fall);
		prev[n] = p;
		pts[n] = p + moved + fall;
	}
	for (int i = 0; i < cols; i++) pts[i] = p_hips.xform(rest[i]);
	double spin = 0.0;
	if (last_fwd != Vector3()) spin = std::abs((double)last_fwd.signed_angle_to(fwd, up)) / step_s;
	last_fwd = fwd;
	const double ease = 1.0 / (1.0 + spin / spin_ease);
	for (int pass = 0; pass < iterations; pass++) {
		for (int r = (pass < shape_passes ? 1 : rows); r < rows; r++) {
			const int row = r * cols;
			Vector3 mid;
			for (int i = 0; i < cols; i++) mid += pts[row + i];
			mid /= (real_t)cols;
			const Vector3 shape_mid = p_hips.basis.xform(rest_mid[r]);
			mid = mid.lerp(p_hips.origin + shape_mid, (real_t)hips_hold);
			const real_t pull = (real_t)(shape_pull * ease / (double)shape_passes);
			for (int i = 0; i < cols; i++) {
				const Vector3 to = (mid + p_hips.basis.xform(rest[row + i]) - shape_mid - pts[row + i]) * pull;
				pts[row + i] += to - up * (real_t)(to.dot(up) * (1.0 - shape_up));
			}
			const double rest_d = ring[r];
			for (int i = 0; i < cols; i++) {
				const int a_n = row + i;
				const int b_n = row + (i + 1) % cols;
				const Vector3 gap = pts[b_n] - pts[a_n];
				const double g = gap.length();
				if (g < 1e-6) continue;
				const double want = CLAMP(g, rest_d * ring_min, rest_d * ring_max[r]);
				if (want == g) continue;
				const Vector3 fix = gap * (real_t)(0.5 * (g - want) / g);
				pts[a_n] += fix;
				pts[b_n] -= fix;
			}
		}
		// Out of the body: the pelvis and glutes, then each thigh.
		for (int n = cols; n < total; n++) {
			Vector3 p = pts[n];
			const Vector3 o = p - seat;
			const Vector3 q(o.dot(side) / seat_r.x, o.dot(up) / seat_r.y, o.dot(fwd) / seat_r.z);
			const double inside = q.length();
			const double flat = (double)q.x * q.x + (double)q.z * q.z;
			if (inside < 1.0 && flat > 1e-8) {
				const double kk = std::sqrt((1.0 - (double)q.y * q.y) / flat);
				p = seat + side * (real_t)(q.x * kk * seat_r.x) + up * (q.y * seat_r.y) + fwd * (real_t)(q.z * kk * seat_r.z);
			}
			for (int c = 0; c < caps; c++) {
				const Vector3 a = cap_a[c];
				const Vector3 ab = cap_b[c] - a;
				const double t_raw = (p - a).dot(ab) / MAX((double)ab.length_squared(), 1e-6);
				if (t_raw <= 0.0) continue;
				const double t = MIN(t_raw, 1.0);
				const Vector3 cp = a + ab * (real_t)t;
				const double radius = t_top + (t_knee - t_top) * t;
				const Vector3 off = p - cp;
				const double far = off.length();
				if (far >= radius) continue;
				const Vector3 axis = ab.normalized();
				Vector3 out = outward[n % cols] + up * (real_t)over_thigh;
				out -= axis * out.dot(axis);
				out = out.length_squared() > 1e-6f ? out.normalized() : Vector3();
				if (out == Vector3()) continue;
				double push = exit_along(off, out, radius);
				const double rise = out.dot(up);
				if (rise > 1e-4) push = MIN(push, MAX((double)(band - p).dot(up) / rise, 0.0));
				p += out * (real_t)MIN(push * push_share, max_push);
				hit[n] = 1;
			}
			pts[n] = p;
		}
		// Hang, last: cloth does not stretch.
		for (int n = cols; n < total; n++) {
			const Vector3 above = pts[n - cols];
			const Vector3 d = pts[n] - above;
			const double dist = d.length();
			if (dist > 1e-6) pts[n] = above + d * (real_t)(len[n] / dist);
		}
	}
	for (int n = cols; n < total; n++) {
		if (hit[n] == 1) prev[n] = prev[n].lerp(pts[n], (real_t)contact_grip);
	}
	touched.swap(hit);
}

void PickleSkirt::shape(const Transform3D &p_hips) {
	shape_from(pts, p_hips);
}

// Twin of skirt_cloth.gd shape_blended: the cloth drawn part-way (`alpha`) from its step before
// the last (prev, on the hips `p_a`) to its last step (pts, on `p_b`), each point taken in its
// own step's hips frame and put on the hips as shown now (`p_shown`), so the waistband never
// lags the hips while the cloth only steps every few frames (slow motion).
void PickleSkirt::shape_blended(const Transform3D &p_shown, const Transform3D &p_a, const Transform3D &p_b, double p_alpha) {
	const Transform3D inv_a = p_a.affine_inverse();
	const Transform3D inv_b = p_b.affine_inverse();
	shown_pts.resize(pts.size());
	for (size_t n = 0; n < pts.size(); n++) {
		if ((int)n < cols) {
			shown_pts[n] = p_shown.xform(rest[n]);
			continue;
		}
		const Vector3 la = inv_a.xform(prev[n]);
		const Vector3 lb = inv_b.xform(pts[n]);
		shown_pts[n] = p_shown.xform(la.lerp(lb, (real_t)p_alpha));
	}
	shape_from(shown_pts, p_shown);
}

void PickleSkirt::shape_from(const std::vector<Vector3> &src, const Transform3D &p_hips) {
	const Vector3 up = p_hips.basis.get_column(1);
	const Vector3 mid = p_hips.origin;
	const int sub = dc / cols;
	for (int r = 0; r < rows; r++) {
		const int base = r * cols;
		for (int i = 0; i < cols; i++) {
			const Vector3 p0 = src[base + (i + cols - 1) % cols];
			const Vector3 p1 = src[base + i];
			const Vector3 p2 = src[base + (i + 1) % cols];
			const Vector3 p3 = src[base + (i + 2) % cols];
			const int at = r * dc + i * sub;
			hz[at] = p1;
			for (int s = 1; s < sub; s++) {
				const float *w = &hw[s * 4];
				hz[at + s] = p0 * w[0] + p1 * w[1] + p2 * w[2] + p3 * w[3];
			}
		}
	}
	const int stride = dc + 1;
	const int count_rows = (int)drawn_rows.size();
	for (int d = 0; d < count_rows; d++) {
		const Row &row = drawn_rows[d];
		const int r0 = row.r;
		const int a0 = MAX(r0 - 1, 0) * dc;
		const int a1 = r0 * dc;
		const int a2 = (r0 + 1) * dc;
		const int a3 = MIN(r0 + 2, rows - 1) * dc;
		const double out_m = row.out * tier_out;
		const double amp_m = row.amp * ruffle_amp;
		const float *wv = &waves[row.tier * dc];
		const float *hm = &waves[waves.size() / 2 + row.tier * dc]; // the hem drops (metres) follow the folds
		for (int c = 0; c < dc; c++) {
			Vector3 p = hz[a0 + c] * row.w[0] + hz[a1 + c] * row.w[1] + hz[a2 + c] * row.w[2] + hz[a3 + c] * row.w[3];
			Vector3 rad = p - mid;
			rad -= up * rad.dot(up);
			rad = rad.normalized();
			p += rad * (real_t)out_m;
			p += rad * (real_t)(amp_m * wv[c]);
			if (row.edge) p -= up * (real_t)(row.amp * hm[c]);
			verts[d * stride + c] = p;
		}
		verts[d * stride + dc] = verts[d * stride];
	}
	const int last = count_rows - 1;
	for (int d = 0; d < count_rows; d++) {
		const int above = MAX(d - 1, 0) * stride;
		const int below = MIN(d + 1, last) * stride;
		const int row_at = d * stride;
		for (int c = 0; c < dc; c++) {
			norms[row_at + c] = (verts[row_at + c + 1] - verts[row_at + (c + dc - 1) % dc]).cross(verts[below + c] - verts[above + c]);
		}
		norms[row_at + dc] = norms[row_at];
	}
	// Twin of skirt_cloth.gd _occlude: how far each vertex lies inside its neighbours ao_span
	// columns either side (radial distances from the hips' axis), full at ao_depth, in colour g.
	const int64_t count = (int64_t)verts.size();
	if (attr_bytes.size() > 0 && count > 0) {
		const int64_t astride = attr_bytes.size() / count;
		uint8_t *ab = attr_bytes.ptrw();
		rad_work.resize(dc);
		for (int d = 0; d < count_rows; d++) {
			const int row_at = d * stride;
			for (int c = 0; c < dc; c++) {
				Vector3 v = verts[row_at + c] - mid;
				v -= up * v.dot(up);
				rad_work[c] = (double)v.length();
			}
			for (int c = 0; c < dc; c++) {
				const double sunk = 0.5 * (rad_work[(c + dc - ao_span) % dc] + rad_work[(c + ao_span) % dc]) - rad_work[c];
				ab[(row_at + c) * astride + 1] = (uint8_t)CLAMP((int)(sunk / ao_depth * 255.0 + 0.5), 0, 255);
			}
			ab[(row_at + dc) * astride + 1] = ab[row_at * astride + 1];
		}
	}
}

void PickleSkirt::set_attributes(const PackedByteArray &p_attribute_block) {
	attr_bytes = p_attribute_block;
}

PackedByteArray PickleSkirt::attributes() const {
	return attr_bytes;
}

PackedByteArray PickleSkirt::stream() {
	const int64_t count = (int64_t)verts.size();
	if (stream_bytes.size() != count * 20) set_tangents(PackedByteArray());
	uint8_t *w = stream_bytes.ptrw();
	float *pos = reinterpret_cast<float *>(w);
	for (int64_t n = 0; n < count; n++) {
		pos[n * 3] = (float)verts[n].x;
		pos[n * 3 + 1] = (float)verts[n].y;
		pos[n * 3 + 2] = (float)verts[n].z;
	}
	// Twin of skirt_cloth.gd _encode_normals: octahedral, two 16-bit numbers, then the tangent as built.
	uint8_t *nb = w + count * 12;
	for (int64_t n = 0; n < count; n++) {
		Vector3 v = norms[n];
		const double l1 = std::abs((double)v.x) + std::abs((double)v.y) + std::abs((double)v.z);
		if (l1 < 1e-9) v = Vector3(0, 1, 0);
		else v /= (real_t)l1;
		double ox = v.x;
		double oy = v.y;
		if (v.z < 0.0f) {
			ox = (1.0 - std::abs((double)v.y)) * (v.x >= 0.0f ? 1.0 : -1.0);
			oy = (1.0 - std::abs((double)v.x)) * (v.y >= 0.0f ? 1.0 : -1.0);
		}
		const uint16_t ex = (uint16_t)CLAMP((int64_t)((ox * 0.5 + 0.5) * 65535.0), (int64_t)0, (int64_t)65535);
		const uint16_t ey = (uint16_t)CLAMP((int64_t)((oy * 0.5 + 0.5) * 65535.0), (int64_t)0, (int64_t)65535);
		memcpy(nb + n * 8, &ex, 2);
		memcpy(nb + n * 8 + 2, &ey, 2);
	}
	return stream_bytes;
}

PackedVector3Array PickleSkirt::points() const {
	PackedVector3Array out;
	out.resize(pts.size());
	if (!pts.empty()) memcpy(out.ptrw(), pts.data(), pts.size() * sizeof(Vector3));
	return out;
}

PackedVector3Array PickleSkirt::prev_points() const {
	PackedVector3Array out;
	out.resize(prev.size());
	if (!prev.empty()) memcpy(out.ptrw(), prev.data(), prev.size() * sizeof(Vector3));
	return out;
}

Vector3 PickleSkirt::last_facing() const {
	return last_fwd;
}

PackedVector3Array PickleSkirt::drawn() const {
	PackedVector3Array out;
	out.resize(verts.size());
	if (!verts.empty()) memcpy(out.ptrw(), verts.data(), verts.size() * sizeof(Vector3));
	return out;
}

PackedVector3Array PickleSkirt::drawn_normals() const {
	PackedVector3Array out;
	out.resize(norms.size());
	if (!norms.empty()) memcpy(out.ptrw(), norms.data(), norms.size() * sizeof(Vector3));
	return out;
}

PackedByteArray PickleSkirt::touched_points() const {
	PackedByteArray out;
	out.resize(touched.size());
	if (!touched.empty()) memcpy(out.ptrw(), touched.data(), touched.size());
	return out;
}

void PickleSkirt::load_state(const PackedVector3Array &p_pts, const PackedVector3Array &p_prev, const Vector3 &p_last_fwd) {
	if (p_pts.size() != (int64_t)pts.size() || p_prev.size() != (int64_t)prev.size()) return;
	memcpy(pts.data(), p_pts.ptr(), pts.size() * sizeof(Vector3));
	memcpy(prev.data(), p_prev.ptr(), prev.size() * sizeof(Vector3));
	last_fwd = p_last_fwd;
}

// Twin of skirt_cloth.gd _shadow_map: the drawn mesh seen from the sun (orthographic: x, y across
// the light, z toward the sun, about `centre`), every triangle rasterised at texel centres, each
// texel keeping the depth nearest the sun. Two bytes a texel (16 bits over -depth_half to
// depth_half, high byte first); 0 = nothing there.
PackedByteArray PickleSkirt::shadow_map(const Vector3 &p_centre, const Vector3 &p_x, const Vector3 &p_y, const Vector3 &p_z,
		int p_size, double p_half, double p_depth_half) {
	const int size = MAX(p_size, 1);
	const int64_t count = (int64_t)verts.size();
	sm_x.resize(count);
	sm_y.resize(count);
	sm_z.resize(count);
	const double scale = (double)size / (2.0 * p_half);
	for (int64_t n = 0; n < count; n++) {
		const Vector3 q = verts[n] - p_centre;
		sm_x[n] = (double)q.dot(p_x) * scale + 0.5 * size;
		sm_y[n] = (double)q.dot(p_y) * scale + 0.5 * size;
		sm_z[n] = (double)q.dot(p_z);
	}
	sm_depth.assign((size_t)size * size, -1e9);
	const int stride = dc + 1;
	const int count_rows = (int)drawn_rows.size();
	// Edge functions and the depth plane stepped along each texel row (same coverage and depth
	// as the script's per-texel barycentrics, to float rounding).
	auto tri = [&](int a, int b, int c) {
		const float ax = (float)sm_x[a], ay = (float)sm_y[a], bx = (float)sm_x[b], by = (float)sm_y[b], cx = (float)sm_x[c], cy = (float)sm_y[c];
		const float area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
		if (std::abs(area) < 1e-12f) return;
		const int x0 = MAX((int)std::floor(MIN(ax, MIN(bx, cx))), 0);
		const int x1 = MIN((int)std::ceil(MAX(ax, MAX(bx, cx))), size - 1);
		const int y0 = MAX((int)std::floor(MIN(ay, MIN(by, cy))), 0);
		const int y1 = MIN((int)std::ceil(MAX(ay, MAX(by, cy))), size - 1);
		if (x0 > x1 || y0 > y1) return;
		const float inv = 1.0f / area;
		// wa = ((bx - px)(cy - py) - (by - py)(cx - px)) / area, linear in px, py; likewise wb.
		const float wa_x = (by - cy) * inv, wa_y = (cx - bx) * inv, wa_0 = (bx * cy - by * cx) * inv;
		const float wb_x = (cy - ay) * inv, wb_y = (ax - cx) * inv, wb_0 = (cx * ay - cy * ax) * inv;
		const float za = (float)sm_z[a], zb = (float)sm_z[b], zc = (float)sm_z[c];
		for (int y = y0; y <= y1; y++) {
			const float py = y + 0.5f;
			const float px0 = x0 + 0.5f;
			float wa = wa_x * px0 + wa_y * py + wa_0;
			float wb = wb_x * px0 + wb_y * py + wb_0;
			double *row = &sm_depth[(size_t)y * size];
			for (int x = x0; x <= x1; x++, wa += wa_x, wb += wb_x) {
				const float wc = 1.0f - wa - wb;
				if (wa < 0.0f || wb < 0.0f || wc < 0.0f) continue;
				const double z = (double)(wa * za + wb * zb + wc * zc);
				if (z > row[x]) row[x] = z;
			}
		}
	};
	for (int d = 0; d < count_rows - 1; d++) {
		for (int i = 0; i < dc; i++) {
			const int a = d * stride + i;
			const int b = a + 1;
			const int c = a + stride;
			const int e = c + 1;
			tri(a, c, b);
			tri(b, c, e);
		}
	}
	if (sm_bytes.size() != (int64_t)size * size * 2) sm_bytes.resize((int64_t)size * size * 2);
	uint8_t *w = sm_bytes.ptrw();
	for (int64_t t = 0; t < (int64_t)size * size; t++) {
		const double z = sm_depth[t];
		int q = 0;
		if (z > -1e8) q = (int)CLAMP((int64_t)((z + p_depth_half) / (2.0 * p_depth_half) * 65535.0), (int64_t)1, (int64_t)65535);
		w[t * 2] = (uint8_t)(q >> 8);
		w[t * 2 + 1] = (uint8_t)(q & 255);
	}
	return sm_bytes;
}

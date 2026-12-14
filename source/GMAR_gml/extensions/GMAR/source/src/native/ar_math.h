// The little maths GMAR needs, header only and free of platform types, so the same code runs on the phones and in the
// desktop autotest. Matrices are column-major float[16] with the translation in 12-14 (OpenGL, ARKit, ARCore and
// GameMaker all store them that way). World: metres, +X right, +Y up, -Z forward, right-handed.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstddef>
#include <vector>

namespace ar {

struct Vec3 {
    float x = 0, y = 0, z = 0;
};
inline Vec3 operator+(Vec3 a, Vec3 b) { return { a.x + b.x, a.y + b.y, a.z + b.z }; }
inline Vec3 operator-(Vec3 a, Vec3 b) { return { a.x - b.x, a.y - b.y, a.z - b.z }; }
inline Vec3 operator*(Vec3 a, float s) { return { a.x * s, a.y * s, a.z * s }; }
inline float dot(Vec3 a, Vec3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
inline Vec3 cross(Vec3 a, Vec3 b) { return { a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x }; }
inline float length(Vec3 a) { return std::sqrt(dot(a, a)); }
inline Vec3 normalize(Vec3 a) {
    const float l = length(a);
    return l > 1e-12f ? a * (1.0f / l) : Vec3{};
}

struct Mat4 {
    float m[16] = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 };
};

// position + unit quaternion (x y z w)
struct Pose {
    Vec3 p;
    float q[4] = { 0, 0, 0, 1 };
};

inline Mat4 mat_from_pose(const Pose& s) {
    const float x = s.q[0], y = s.q[1], z = s.q[2], w = s.q[3];
    Mat4 r;
    r.m[0] = 1 - 2 * (y * y + z * z); r.m[1] = 2 * (x * y + z * w); r.m[2] = 2 * (x * z - y * w); r.m[3] = 0;
    r.m[4] = 2 * (x * y - z * w); r.m[5] = 1 - 2 * (x * x + z * z); r.m[6] = 2 * (y * z + x * w); r.m[7] = 0;
    r.m[8] = 2 * (x * z + y * w); r.m[9] = 2 * (y * z - x * w); r.m[10] = 1 - 2 * (x * x + y * y); r.m[11] = 0;
    r.m[12] = s.p.x; r.m[13] = s.p.y; r.m[14] = s.p.z; r.m[15] = 1;
    return r;
}

// From a rigid matrix (rotation + translation)
inline Pose pose_from_mat(const Mat4& a) {
    const float* m = a.m;
    Pose r;
    r.p = { m[12], m[13], m[14] };
    const float t = m[0] + m[5] + m[10];
    float x, y, z, w;
    if (t > 0) {
        const float s = std::sqrt(t + 1.0f) * 2;
        w = 0.25f * s; x = (m[6] - m[9]) / s; y = (m[8] - m[2]) / s; z = (m[1] - m[4]) / s;
    } else if (m[0] > m[5] && m[0] > m[10]) {
        const float s = std::sqrt(1.0f + m[0] - m[5] - m[10]) * 2;
        w = (m[6] - m[9]) / s; x = 0.25f * s; y = (m[4] + m[1]) / s; z = (m[8] + m[2]) / s;
    } else if (m[5] > m[10]) {
        const float s = std::sqrt(1.0f + m[5] - m[0] - m[10]) * 2;
        w = (m[8] - m[2]) / s; x = (m[4] + m[1]) / s; y = 0.25f * s; z = (m[9] + m[6]) / s;
    } else {
        const float s = std::sqrt(1.0f + m[10] - m[0] - m[5]) * 2;
        w = (m[1] - m[4]) / s; x = (m[8] + m[2]) / s; y = (m[9] + m[6]) / s; z = 0.25f * s;
    }
    const float l = std::sqrt(x * x + y * y + z * z + w * w);
    if (l > 1e-12f) { r.q[0] = x / l; r.q[1] = y / l; r.q[2] = z / l; r.q[3] = w / l; }
    return r;
}

// Inverse of a rotation + translation: camera pose <-> view matrix
inline Mat4 rigid_inverse(const Mat4& a) {
    const float* m = a.m;
    Mat4 r;
    for (int c = 0; c < 3; c++)
        for (int k = 0; k < 3; k++) r.m[c * 4 + k] = m[k * 4 + c];
    r.m[3] = r.m[7] = r.m[11] = 0; r.m[15] = 1;
    for (int k = 0; k < 3; k++) r.m[12 + k] = -(r.m[k] * m[12] + r.m[4 + k] * m[13] + r.m[8 + k] * m[14]);
    return r;
}

inline Vec3 transform_point(const Mat4& a, Vec3 v) {
    const float* m = a.m;
    return { m[0] * v.x + m[4] * v.y + m[8] * v.z + m[12], m[1] * v.x + m[5] * v.y + m[9] * v.z + m[13],
             m[2] * v.x + m[6] * v.y + m[10] * v.z + m[14] };
}
inline Vec3 transform_dir(const Mat4& a, Vec3 v) {
    const float* m = a.m;
    return { m[0] * v.x + m[4] * v.y + m[8] * v.z, m[1] * v.x + m[5] * v.y + m[9] * v.z, m[2] * v.x + m[6] * v.y + m[10] * v.z };
}

// OpenGL clip space (z -1..1) perspective from a vertical field of view in radians
inline Mat4 perspective(float fovy, float aspect, float zn, float zf) {
    Mat4 r;
    for (float& v : r.m) v = 0;
    const float f = 1.0f / std::tan(fovy * 0.5f);
    r.m[0] = f / aspect; r.m[5] = f; r.m[10] = (zf + zn) / (zn - zf); r.m[11] = -1; r.m[14] = 2 * zf * zn / (zn - zf);
    return r;
}

struct Ray {
    Vec3 o, d; // d is a unit vector
};

// The ray from the camera through view position (u, v), 0-1, v from the top. Works with off-centre projections.
inline Ray view_ray(const Mat4& camera, const Mat4& proj, float u, float v) {
    const float nx = u * 2 - 1, ny = 1 - v * 2;
    const Vec3 d = { (nx + proj.m[8]) / proj.m[0], (ny + proj.m[9]) / proj.m[5], -1 };
    return { { camera.m[12], camera.m[13], camera.m[14] }, normalize(transform_dir(camera, d)) };
}

// Distance along the ray to the plane through p with normal n, from its front side only; < 0 = no hit
inline float ray_plane(const Ray& r, Vec3 p, Vec3 n) {
    const float dn = dot(r.d, n);
    if (dn > -1e-5f) return -1; // parallel, or looking at its back
    return dot(p - r.o, n) / dn;
}

// Even-odd test: right for concave outlines too. poly: x0 z0 x1 z1 ...
inline bool point_in_polygon(const std::vector<float>& poly, float x, float z) {
    const size_t n = poly.size() / 2;
    bool in = false;
    for (size_t i = 0, j = n - 1; i < n; j = i++) {
        const float xi = poly[i * 2], zi = poly[i * 2 + 1], xj = poly[j * 2], zj = poly[j * 2 + 1];
        if ((zi > z) != (zj > z) && x < (xj - xi) * (z - zi) / (zj - zi) + xi) in = !in;
    }
    return n >= 3 && in;
}

// A pose on a surface: +Y is the normal, +Z points back towards where the ray came from, so a model facing +Z looks
// at the player. ARCore's convention for hit poses; GMAR uses it on iOS too.
inline Pose surface_pose(Vec3 p, Vec3 n, Vec3 ray_dir) {
    const Vec3 y = normalize(n);
    Vec3 z = y * dot(ray_dir, y) - ray_dir;
    if (length(z) < 1e-3f) z = std::fabs(y.z) < 0.9f ? Vec3{ 0, 0, 1 } - y * y.z : Vec3{ 0, 1, 0 } - y * y.y;
    z = normalize(z);
    const Vec3 x = cross(y, z);
    Mat4 m;
    m.m[0] = x.x; m.m[1] = x.y; m.m[2] = x.z; m.m[4] = y.x; m.m[5] = y.y; m.m[6] = y.z;
    m.m[8] = z.x; m.m[9] = z.y; m.m[10] = z.z; m.m[12] = p.x; m.m[13] = p.y; m.m[14] = p.z;
    return pose_from_mat(m);
}

// uv matrix: image = (a x + c y + e, b x + d y + f), x and y in the view from the top-left, both 0-1
struct UvMat {
    float a = 1, b = 0, c = 0, d = 1, e = 0, f = 0;
};

// From where the view's corners (0,0), (1,0) and (0,1) land in the image
inline UvMat uv_from_corners(const float* p00, const float* p10, const float* p01) {
    return { p10[0] - p00[0], p10[1] - p00[1], p01[0] - p00[0], p01[1] - p00[1], p00[0], p00[1] };
}

// How far to turn the stored camera image clockwise to stand upright in the view, and whether the view mirrors it
inline int uv_rotation(UvMat m, bool* mirrored) {
    const bool mir = m.a * m.d - m.b * m.c < 0;
    if (mirrored) *mirrored = mir;
    if (mir) { m.a = -m.a; m.b = -m.b; }
    if (std::fabs(m.a) >= std::fabs(m.b)) return m.a >= 0 ? 0 : 180;
    return m.b < 0 ? 90 : 270;
}

} // namespace ar

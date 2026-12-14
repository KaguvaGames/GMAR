// The desktop's simulated AR: a small room (floor, table, back wall) seen by a camera the game moves with
// ar_simulation_set_camera. It exists so a game can be built and tested in the IDE, and so the autotest can check the
// whole path (poses, projection, camera image, planes, hit tests, anchors, depth, faces) against known numbers.
//
// The room, metres: floor y = 0, x and z -2..2. Table top y = 0.7, centre (0.6, 0.7, -1), 0.8 x 0.5, 5 cm thick.
// Back wall z = -2, 2.5 high, facing +Z. Planes are "found" over the first frames, as on a phone:
//   frame 3 floor (2 x 2 m, grows to 4 x 4 until frame 20), 4 a second piece of floor that merges into it at frame 12,
//   6 the table, 9 the wall.
// The camera image is stored landscape, 320 x 240, like a phone's sensor: a portrait view sees it turned 90 degrees.
#include "ar_backend.h"
#include <chrono>
#include <cstring>
#include <map>

namespace ar {
namespace {

constexpr int SW = 320, SH = 240;
constexpr float FOCAL = 260.0f; // pixels
constexpr float DEG = 3.14159265358979f / 180.0f;
constexpr uint64_t FLOOR = 1, FLOOR_PIECE = 2, TABLE = 3, WALL = 4, FACE = 9;

struct Surface {
    float t = 1e9f;
    Vec3 normal{ 0, 1, 0 };
    float rgb[3] = { 150, 170, 190 };
    bool hit() const { return t < 1e8f; }
};

void paint(Surface& s, float t, Vec3 n, float r, float g, float b) {
    s.t = t;
    s.normal = n;
    s.rgb[0] = r;
    s.rgb[1] = g;
    s.rgb[2] = b;
}

bool odd_cell(float a, float b, float size) {
    return ((static_cast<int>(std::floor(a / size)) + static_cast<int>(std::floor(b / size))) & 1) != 0;
}

Surface cast(const Ray& r) {
    Surface s;
    const float eps = 1e-6f;
    if (r.d.y < -eps) { // floor, a 25 cm checkerboard
        const float t = -r.o.y / r.d.y;
        const Vec3 p = r.o + r.d * t;
        if (t > 0 && std::fabs(p.x) <= 2 && std::fabs(p.z) <= 2) {
            const bool odd = odd_cell(p.x, p.z, 0.25f);
            paint(s, t, { 0, 1, 0 }, odd ? 196.0f : 160.0f, odd ? 170.0f : 134.0f, odd ? 138.0f : 104.0f);
        }
    }
    if (r.d.z < -eps) { // back wall
        const float t = (-2 - r.o.z) / r.d.z;
        const Vec3 p = r.o + r.d * t;
        if (t > 0 && t < s.t && std::fabs(p.x) <= 2 && p.y >= 0 && p.y <= 2.5f) {
            const bool stripe = std::fmod(p.x + 10.0f, 0.5f) < 0.02f || std::fmod(p.y, 0.5f) < 0.02f;
            paint(s, t, { 0, 0, 1 }, stripe ? 170.0f : 214.0f, stripe ? 176.0f : 220.0f, stripe ? 180.0f : 214.0f);
        }
    }
    // table slab
    const Vec3 lo = { 0.2f, 0.65f, -1.25f }, hi = { 1.0f, 0.7f, -0.75f };
    float t0 = 0, t1 = 1e9f;
    Vec3 n{ 0, 1, 0 };
    const float o[3] = { r.o.x, r.o.y, r.o.z }, d[3] = { r.d.x, r.d.y, r.d.z }, l[3] = { lo.x, lo.y, lo.z }, h[3] = { hi.x, hi.y, hi.z };
    for (int i = 0; i < 3; i++) {
        if (std::fabs(d[i]) < eps) {
            if (o[i] < l[i] || o[i] > h[i]) t1 = -1;
            continue;
        }
        float a = (l[i] - o[i]) / d[i], b = (h[i] - o[i]) / d[i];
        if (a > b) std::swap(a, b);
        if (a > t0) {
            t0 = a;
            const float side = d[i] > 0 ? -1.0f : 1.0f;
            n = { i == 0 ? side : 0, i == 1 ? side : 0, i == 2 ? side : 0 };
        }
        t1 = std::min(t1, b);
    }
    if (t1 > t0 && t0 > 0 && t0 < s.t) {
        const bool top = n.y > 0.5f;
        paint(s, t0, n, top ? 150.0f : 96.0f, top ? 96.0f : 60.0f, top ? 62.0f : 40.0f);
    }
    return s;
}

PlaneSnap rectangle(uint64_t key, int type, int label, const Pose& pose, float w, float l) {
    PlaneSnap p;
    p.key = key;
    p.type = type;
    p.label = label;
    p.pose = pose;
    p.width = w;
    p.length = l;
    const float x = w * 0.5f, z = l * 0.5f;
    p.polygon = { -x, -z, x, -z, x, z, -x, z };
    return p;
}

Pose at(float x, float y, float z) {
    Pose p;
    p.p = { x, y, z };
    return p;
}

class SimBackend final : public Backend {
    Options options;
    int mode = MODE_WORLD;
    int frames = 0;
    Mat4 camera, proj;
    UvMat uv;
    std::vector<uint8_t> image;
    std::vector<uint16_t> depth_mm;
    std::map<uint64_t, Pose> anchors;
    uint64_t next_anchor = 1;

public:
    const char* name() const override { return "simulation"; }
    bool available() override { return true; }
    void check_support(int, std::function<void(const Support&)> done) override {
        Support s;
        s.supported = true;
        done(s);
    }
    int permission_status() override { return PERM_GRANTED; }
    void permission_request(std::function<void(int)> done) override { done(PERM_GRANTED); }

    int features() const {
        int f = F_AUTOFOCUS;
        if (mode == MODE_FACE) f = F_FACE | F_BLENDSHAPES;
        else f |= F_WORLD | (options.planes & PLANES_HORIZONTAL ? F_HORIZONTAL : 0) | (options.planes & PLANES_VERTICAL ? F_VERTICAL : 0) |
                  (options.depth ? F_DEPTH : 0);
        if (options.light) f |= F_LIGHT;
        if (options.light == LIGHT_HDR) f |= F_LIGHT_HDR;
        return f;
    }
    void start(int m, const Options& o, Started done) override {
        mode = m;
        options = o;
        frames = 0;
        anchors.clear();
        done(OK, "", features());
    }
    int configure(const Options& o, int* feats, std::string*) override {
        options = o;
        if (o.reset) {
            frames = 0;
            anchors.clear();
        }
        *feats = features();
        return OK;
    }
    int pause() override { return OK; }
    int resume(std::string*) override { return OK; }
    void stop() override {
        anchors.clear();
        image.clear();
        depth_mm.clear();
    }

    int update(int w, int h, const Options& o, FrameSnap& f) override {
        frames++;
        const Simulation& s = simulation();
        f.time_ns = std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
        f.tracking = s.tracking;
        f.reason = s.reason;

        // yaw turns around +Y, then pitch around the camera's own X
        const float cy = std::cos(s.yaw * DEG), sy = std::sin(s.yaw * DEG), cp = std::cos(s.pitch * DEG), sp = std::sin(s.pitch * DEG);
        camera = Mat4();
        float* m = camera.m;
        m[0] = cy; m[1] = 0; m[2] = -sy;
        m[4] = sy * sp; m[5] = cp; m[6] = cy * sp;
        m[8] = sy * cp; m[9] = -sp; m[10] = cy * cp;
        m[12] = s.x; m[13] = s.y; m[14] = s.z;
        f.view = rigid_inverse(camera);

        // the view is filled, the rest of the image is cropped, as ARKit and ARCore do
        const bool portrait = h > w;
        const float uw = static_cast<float>(portrait ? SH : SW), uh = static_cast<float>(portrait ? SW : SH);
        const float image_aspect = uw / uh, view_aspect = static_cast<float>(w) / static_cast<float>(h);
        float crop_w = 1, crop_h = 1;
        if (view_aspect > image_aspect) crop_h = image_aspect / view_aspect;
        else crop_w = view_aspect / image_aspect;
        const float ox = (1 - crop_w) * 0.5f, oy = (1 - crop_h) * 0.5f;
        if (portrait) uv = { 0, -crop_w, crop_h, 0, oy, 1 - ox }; // u = upright y, v = 1 - upright x
        else uv = { crop_w, 0, 0, crop_h, ox, oy };
        for (float& v : proj.m) v = 0;
        proj.m[0] = 2 * FOCAL / (crop_w * uw);
        proj.m[5] = 2 * FOCAL / (crop_h * uh);
        proj.m[10] = (o.zf + o.zn) / (o.zn - o.zf);
        proj.m[11] = -1;
        proj.m[14] = 2 * o.zf * o.zn / (o.zn - o.zf);
        f.proj = proj;
        f.uv = uv;
        const float k[6] = { FOCAL, FOCAL, SW * 0.5f, SH * 0.5f, SW, SH };
        std::copy(k, k + 6, f.intrinsics);

        if (options.light) {
            f.light.valid = true;
            f.light.intensity = 0.9f;
            f.light.temperature = 5000;
            f.light.rgb[0] = 1.05f;
            f.light.rgb[2] = 0.9f;
            if (options.light == LIGHT_HDR) {
                f.light.has_direction = true;
                const Vec3 d = normalize({ 0.3f, -1, -0.4f });
                f.light.direction[0] = d.x; f.light.direction[1] = d.y; f.light.direction[2] = d.z;
                f.light.main_rgb[0] = f.light.main_rgb[1] = f.light.main_rgb[2] = 1.5f;
                f.light.sh.assign(27, 0.1f);
            }
        }
        if (mode == MODE_FACE) {
            if (frames >= 3) {
                FaceSnap face;
                face.key = FACE;
                face.pose = pose_from_mat(camera); // the same way up as the camera, so +Z points at it
                face.pose.p = transform_point(camera, { 0, 0, -0.5f });
                f.faces.push_back(face);
            }
        } else if (s.tracking != TRACK_NONE) {
            add_planes(f);
        } else {
            known_planes_only(f);
        }
        render();
        return 1;
    }

    void add_planes(FrameSnap& f) const {
        if (options.planes & PLANES_HORIZONTAL) {
            if (frames >= 3) {
                const float size = 2.0f + 2.0f * static_cast<float>(std::min(frames, 20) - 3) / 17.0f;
                f.planes.push_back(rectangle(FLOOR, PLANE_UP, 2, at(0, 0, 0), size, size));
            }
            if (frames >= 4 && frames < 12) f.planes.push_back(rectangle(FLOOR_PIECE, PLANE_UP, 2, at(-1.5f, 0.004f, -1.5f), 0.5f, 0.5f));
            if (frames >= 12) f.merged.push_back({ FLOOR_PIECE, FLOOR });
            if (frames >= 6) f.planes.push_back(rectangle(TABLE, PLANE_UP, 4, at(0.6f, 0.7f, -1), 0.8f, 0.5f));
        }
        if ((options.planes & PLANES_VERTICAL) && frames >= 9) {
            Pose p = at(0, 1.25f, -2); // its +Y is the room's +Z
            p.q[0] = std::sqrt(0.5f);
            p.q[3] = std::sqrt(0.5f);
            f.planes.push_back(rectangle(WALL, PLANE_VERTICAL, 1, p, 4, 2.5f));
        }
    }
    void known_planes_only(FrameSnap& f) const { // while tracking is lost planes stay, but are not tracked
        add_planes(f);
        for (PlaneSnap& p : f.planes) p.tracked = false;
    }

    void render() {
        image.resize(SW * SH * 4);
        depth_mm.resize(SW * SH);
        const float det = uv.a * uv.d - uv.b * uv.c;
        const Vec3 fwd = { -camera.m[8], -camera.m[9], -camera.m[10] };
        for (int y = 0; y < SH; y++) {
            for (int x = 0; x < SW; x++) {
                const float iu = (static_cast<float>(x) + 0.5f) / SW - uv.e, iv = (static_cast<float>(y) + 0.5f) / SH - uv.f;
                const float u = (uv.d * iu - uv.c * iv) / det, v = (uv.a * iv - uv.b * iu) / det;
                const Ray r = view_ray(camera, proj, u, v);
                const Surface s = cast(r);
                uint8_t* p = &image[static_cast<size_t>(y * SW + x) * 4];
                const float shade = s.hit() ? std::max(0.55f, 1.0f - s.t * 0.06f) : 1.0f;
                for (int c = 0; c < 3; c++) p[c] = static_cast<uint8_t>(std::min(255.0f, s.rgb[c] * shade));
                p[3] = 255;
                const float z = s.hit() ? s.t * dot(r.d, fwd) * 1000.0f : 0.0f;
                depth_mm[static_cast<size_t>(y * SW + x)] = static_cast<uint16_t>(z > 65535 ? 0 : z + 0.5f);
            }
        }
    }

    int camera_method() override { return 2; }
    bool camera_read(uint8_t* out, int w, int h) override {
        if (image.empty()) return false;
        for (int y = 0; y < h; y++) {
            for (int x = 0; x < w; x++, out += 4) {
                const float u = (static_cast<float>(x) + 0.5f) / static_cast<float>(w), v = (static_cast<float>(y) + 0.5f) / static_cast<float>(h);
                const int ix = std::min(SW - 1, std::max(0, static_cast<int>((uv.a * u + uv.c * v + uv.e) * SW)));
                const int iy = std::min(SH - 1, std::max(0, static_cast<int>((uv.b * u + uv.d * v + uv.f) * SH)));
                std::memcpy(out, &image[static_cast<size_t>(iy * SW + ix) * 4], 4);
            }
        }
        return true;
    }
    bool depth(DepthImage& d) override {
        if (mode != MODE_WORLD || depth_mm.empty()) return false;
        d.width = SW;
        d.height = SH;
        d.mm = depth_mm;
        return true;
    }
    void hit_estimated(const Ray& r, bool, float, float, std::vector<EstimatedHit>& out) override {
        const Surface s = cast(r);
        if (mode == MODE_WORLD && s.hit()) out.push_back({ s.t, r.o + r.d * s.t, s.normal });
    }

    int anchor_create(const Pose& pose, uint64_t, uint64_t* key) override {
        if (anchors.size() >= 256) return LIMIT_REACHED;
        *key = next_anchor++;
        anchors[*key] = pose;
        return OK;
    }
    bool anchor_get(uint64_t key, AnchorSnap& out) override {
        const auto it = anchors.find(key);
        if (it == anchors.end()) return false;
        out.tracked = simulation().tracking != TRACK_NONE;
        out.pose = it->second;
        return true;
    }
    void anchor_destroy(uint64_t key) override { anchors.erase(key); }

    bool face_mesh(uint64_t, FaceMesh& m) override { // a 16 x 20 cm mask, 2 triangles
        m.position = { -0.08f, 0.1f, 0, 0.08f, 0.1f, 0, 0.08f, -0.1f, 0, -0.08f, -0.1f, 0 };
        m.normal = { 0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1 };
        m.uv = { 0, 0, 1, 0, 1, 1, 0, 1 };
        m.index = { 0, 3, 2, 0, 2, 1 };
        return true;
    }
    float face_blend_shape(uint64_t, const std::string& n) override { return n == "jawOpen" ? 0.25f : -1.0f; }
    void points(std::vector<float>& p) override {
        if (mode != MODE_WORLD) return;
        for (int z = -2; z <= 2; z++)
            for (int x = -2; x <= 2; x++) {
                const float v[4] = { static_cast<float>(x), 0, static_cast<float>(z), 1 };
                p.insert(p.end(), v, v + 4);
            }
    }
    bool raw_image(RawImage& r) override {
        if (image.empty()) return false;
        auto copy = std::make_shared<std::vector<uint8_t>>(image);
        r.width = SW;
        r.height = SH;
        r.format = IMAGE_RGBA8;
        r.time_ns = std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
        r.planes[0] = copy->data();
        r.strides[0] = SW * 4;
        r.hold = copy;
        return true;
    }
};

} // namespace

std::unique_ptr<Backend> make_simulation() { return std::make_unique<SimBackend>(); }
std::unique_ptr<Backend> make_platform_backend() { return nullptr; } // no AR system on desktop

} // namespace ar

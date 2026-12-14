// GMAR's core: everything that is the same on every platform. See ar_backend.h for what a platform provides.
#include "GMAR_native.h"
#include <cstdio>
#include <cstring>
#include <deque>
#include <map>
#include <mutex>
#include "ar_backend.h"
#include "ar_handoff.h"

#define GMAR_VERSION "1.0.0"

using namespace ar;
using gm::wire::GMFunction;
namespace gs = gm_structs;

namespace {

// ---------------------------------------------------------------------------------------------------------------------
// State that any thread may touch. The lock is a leaf: nothing that can call back into GMAR runs while it is held.
// ---------------------------------------------------------------------------------------------------------------------
struct Shared {
    std::mutex mx;
    int state = STATE_NONE;
    int mode = MODE_WORLD;
    int features = 0;
    bool paused_by_game = false;
    bool ended = false;          // the session ended by itself: the game thread still has to clean up
    uint64_t epoch = 0;          // one per request, so answers of an ended request are ignored
    GMFunction request_cb, event_cb, permission_cb;
    bool listener_off = false;   // the game cleared its callback: drop events instead of keeping them
    std::deque<gs::ArEvent> early;
    std::string last_error;
};
Shared& sh() {
    static Shared* s = new Shared; // never destroyed: the system may call in while the game closes
    return *s;
}

int fail(int code, const std::string& message) {
    Shared& s = sh();
    std::lock_guard<std::mutex> lock(s.mx);
    s.last_error = message;
    return code;
}

void emit(int type, int handle = 0, int value = 0, int reason = 0, const std::string& message = "") {
    gs::ArEvent e;
    e.type = type;
    e.handle = handle;
    e.value = value;
    e.reason = reason;
    e.message = message;
    Shared& s = sh();
    GMFunction cb;
    {
        std::lock_guard<std::mutex> lock(s.mx);
        if (!s.event_cb) {
            if (!s.listener_off && s.early.size() < 64) s.early.push_back(e);
            return;
        }
        cb = s.event_cb;
    }
    cb.call(e);
}

// ---------------------------------------------------------------------------------------------------------------------
// State of the game thread
// ---------------------------------------------------------------------------------------------------------------------
struct PlaneRec {
    int handle = 0, revision = 1;
    PlaneSnap snap;
};
struct AnchorRec {
    uint64_t key = 0;
    bool tracked = false;
    Pose pose;
};
struct FaceRec {
    int handle = 0;
    FaceSnap snap;
};
struct HitRec {
    int type = 0;
    float distance = 0;
    uint64_t plane_key = 0;
    int plane = 0;
    Pose pose;
};

struct Game {
    std::unique_ptr<Backend> platform, simulated;
    bool platform_made = false;
    bool simulate = false;
    Backend* running = nullptr;  // the backend of the session
    Options options;
    FrameSnap frame;
    uint64_t frame_id = 0;
    int tracking = -1, reason = -1;
    std::map<uint64_t, PlaneRec> planes;
    std::map<int, uint64_t> plane_keys;
    std::map<uint64_t, FaceRec> faces;
    std::map<int, AnchorRec> anchors;
    std::vector<HitRec> hits;
    int next_plane = 1, next_anchor = 1, next_face = 1;
    DepthImage depth;
    uint64_t depth_frame = 0;
    bool depth_ok = false;
    std::vector<float> points;
    uint64_t points_frame = 0;
};
Game& g() {
    static Game* s = new Game;
    return *s;
}

Backend* backend() {
    Game& a = g();
    if (a.simulate) return a.simulated.get();
    if (!a.platform_made) {
        a.platform_made = true;
        a.platform = make_platform_backend();
    }
    return a.platform.get();
}

const char* const UNSUPPORTED =
    "AR needs an iPhone or iPad with ARKit, or an Android device with ARCore. "
    "On desktop, ar_simulation_set_enabled(true) gives a synthetic room to test with.";
const char* const REFUSED_ANCHOR = "The AR system refused the anchor";

void clear_tables() {
    Game& a = g();
    a.planes.clear();
    a.plane_keys.clear();
    a.faces.clear();
    a.anchors.clear();
    a.hits.clear();
    a.frame = FrameSnap();
    a.frame_id = 0;
    a.tracking = a.reason = -1;
    a.depth = DepthImage();
    a.depth_frame = 0;
    a.depth_ok = false;
    a.points.clear();
    a.points_frame = 0;
}

int state() {
    Shared& s = sh();
    std::lock_guard<std::mutex> lock(s.mx);
    return s.state;
}
int features() {
    Shared& s = sh();
    std::lock_guard<std::mutex> lock(s.mx);
    return s.features;
}

// The session, or null. Finishes the clean-up when the session ended by itself.
Backend* session() {
    Shared& s = sh();
    bool ended;
    {
        std::lock_guard<std::mutex> lock(s.mx);
        ended = s.ended;
        s.ended = false;
    }
    Game& a = g();
    if (ended && a.running) {
        a.running->stop();
        a.running = nullptr;
        handoff::on_session_end();
        clear_tables();
    }
    return a.running;
}

int no_session() { return fail(NO_SESSION, "There is no AR session (ar_session_request)"); }
int no_frame() { return fail(NO_FRAME, "No camera frame yet: call ar_frame_update every step and wait for it to return true"); }

// The session when its newest frame has a camera pose, else null and *error says why
Backend* posed(int* error) {
    Backend* b = session();
    const Game& a = g();
    *error = OK;
    if (!b) *error = no_session();
    else if (a.frame_id == 0) *error = no_frame();
    else if (a.frame.tracking == TRACK_NONE) *error = fail(NOT_TRACKING, "The camera's position is not known now (ar_tracking_get_state)");
    return *error == OK ? b : nullptr;
}

int read_options(const gs::ArSessionOptions& o, Options& out, std::string& why) {
    auto in_range = [&](const std::optional<std::int32_t>& v, int top, int& target, const char* text) {
        if (!v) return true;
        if (*v < 0 || *v > top) {
            why = text;
            return false;
        }
        target = *v;
        return true;
    };
    if (!in_range(o.plane_detection, 3, out.planes, "plane_detection: use ArPlaneDetection")) return INVALID_ARGUMENT;
    if (!in_range(o.light_mode, 2, out.light, "light_mode: use ArLightMode")) return INVALID_ARGUMENT;
    if (!in_range(o.depth_mode, 1, out.depth, "depth_mode: use ArDepthMode")) return INVALID_ARGUMENT;
    if (o.auto_focus) out.auto_focus = *o.auto_focus;
    if (o.depth_near) out.zn = static_cast<float>(*o.depth_near);
    if (o.depth_far) out.zf = static_cast<float>(*o.depth_far);
    if (!(out.zn > 0) || !(out.zf > out.zn)) {
        why = "depth_near and depth_far: 0 < near < far";
        return INVALID_ARGUMENT;
    }
    out.reset = o.reset && *o.reset;
    return OK;
}

gs::ArSessionResult session_result(int code, const std::string& message, int mode, int feats) {
    gs::ArSessionResult r;
    r.success = code == OK;
    r.code = code;
    r.error = message;
    r.mode = mode;
    r.features = code == OK ? feats : 0;
    return r;
}

std::vector<double> pose_array(const Pose& p) { return { p.p.x, p.p.y, p.p.z, p.q[0], p.q[1], p.q[2], p.q[3] }; }

bool same_plane(const PlaneSnap& a, const PlaneSnap& b) {
    const float mm = 0.001f;
    if (a.type != b.type || a.label != b.label || a.tracked != b.tracked || a.polygon.size() != b.polygon.size()) return false;
    if (length(a.pose.p - b.pose.p) > mm || std::fabs(a.width - b.width) > mm || std::fabs(a.length - b.length) > mm) return false;
    for (int i = 0; i < 4; i++)
        if (std::fabs(a.pose.q[i] - b.pose.q[i]) > 0.0005f) return false;
    for (size_t i = 0; i < a.polygon.size(); i++)
        if (std::fabs(a.polygon[i] - b.polygon[i]) > mm) return false;
    return true;
}

// What changed since the last frame -> events
void diff_planes() {
    Game& a = g();
    std::map<uint64_t, bool> seen;
    for (PlaneSnap& p : a.frame.planes) {
        seen[p.key] = true;
        const auto it = a.planes.find(p.key);
        if (it == a.planes.end()) {
            PlaneRec r;
            r.handle = a.next_plane++;
            r.snap = std::move(p);
            const int h = r.handle;
            const uint64_t key = r.snap.key;
            a.plane_keys[h] = key;
            a.planes.emplace(key, std::move(r));
            emit(EV_PLANE_ADDED, h);
        } else if (!same_plane(it->second.snap, p)) {
            it->second.snap = std::move(p);
            it->second.revision++;
            emit(EV_PLANE_UPDATED, it->second.handle);
        }
    }
    for (auto it = a.planes.begin(); it != a.planes.end();) {
        if (seen.count(it->first)) {
            ++it;
            continue;
        }
        int into = 0;
        for (const auto& m : a.frame.merged) {
            if (m.first != it->first) continue;
            const auto t = a.planes.find(m.second);
            if (t != a.planes.end()) into = t->second.handle;
        }
        const int h = it->second.handle;
        a.plane_keys.erase(h);
        it = a.planes.erase(it);
        emit(EV_PLANE_REMOVED, h, into);
    }
    a.frame.planes.clear();
}

void diff_faces() {
    Game& a = g();
    std::map<uint64_t, bool> seen;
    for (const FaceSnap& f : a.frame.faces) {
        seen[f.key] = true;
        const auto it = a.faces.find(f.key);
        if (it != a.faces.end()) {
            it->second.snap = f;
            continue;
        }
        FaceRec r;
        r.handle = a.next_face++;
        r.snap = f;
        a.faces.emplace(f.key, r);
        emit(EV_FACE_ADDED, r.handle);
    }
    for (auto it = a.faces.begin(); it != a.faces.end();) {
        if (seen.count(it->first)) {
            ++it;
            continue;
        }
        const int h = it->second.handle;
        it = a.faces.erase(it);
        emit(EV_FACE_REMOVED, h);
    }
}

void update_anchors(Backend* b) {
    for (auto& kv : g().anchors) {
        AnchorRec& r = kv.second;
        AnchorSnap s;
        const bool tracked = b->anchor_get(r.key, s) && s.tracked;
        if (tracked) r.pose = s.pose; // while it is lost, keep the last pose we trusted
        if (tracked == r.tracked) continue;
        r.tracked = tracked;
        emit(EV_ANCHOR_TRACKING, kv.first, tracked ? 1 : 0);
    }
}

const FaceRec* find_face(int handle) {
    for (const auto& kv : g().faces)
        if (kv.second.handle == handle) return &kv.second;
    return nullptr;
}

const DepthImage* depth_now() {
    Game& a = g();
    Backend* b = session();
    if (!b || a.frame_id == 0 || !a.options.depth) return nullptr;
    if (a.depth_frame != a.frame_id) {
        a.depth_frame = a.frame_id;
        DepthImage d;
        if (b->depth(d) && d.width > 0 && d.height > 0) {
            a.depth = std::move(d);
            a.depth_ok = true;
        } // else keep the last one: depth comes at a lower rate than the camera
    }
    return a.depth_ok ? &a.depth : nullptr;
}

int depth_mm(const DepthImage& d, const UvMat& m, float u, float v) {
    const float iu = m.a * u + m.c * v + m.e, iv = m.b * u + m.d * v + m.f;
    const int x = static_cast<int>(std::floor(iu * static_cast<float>(d.width)));
    const int y = static_cast<int>(std::floor(iv * static_cast<float>(d.height)));
    if (x < 0 || y < 0 || x >= d.width || y >= d.height) return 0;
    return d.mm[static_cast<size_t>(y) * static_cast<size_t>(d.width) + static_cast<size_t>(x)];
}

const std::vector<float>& points_now() {
    Game& a = g();
    Backend* b = session();
    if (b && a.frame_id != 0 && a.points_frame != a.frame_id) {
        a.points_frame = a.frame_id;
        a.points.clear();
        b->points(a.points);
    }
    return a.points;
}

// Plane hits are worked out here, from the planes' outlines, so they behave the same on ARKit and ARCore
int do_hit_test(Backend* b, const Ray& ray, bool from_view, float u, float v, int filter) {
    Game& a = g();
    a.hits.clear();
    for (const auto& kv : a.planes) {
        const PlaneSnap& p = kv.second.snap;
        if (!p.tracked) continue;
        const Mat4 m = mat_from_pose(p.pose);
        const Vec3 n = { m.m[4], m.m[5], m.m[6] };
        const float t = ray_plane(ray, p.pose.p, n);
        if (t < 0) continue;
        const Vec3 at = ray.o + ray.d * t;
        const Vec3 local = transform_point(rigid_inverse(m), at);
        // the strictest type that holds; inside the outline counts as inside the rectangle and on the surface too
        int type = HIT_INFINITE, holds = HIT_INFINITE;
        if (point_in_polygon(p.polygon, local.x, local.z)) {
            type = HIT_POLYGON;
            holds = HIT_POLYGON | HIT_BOUNDS | HIT_INFINITE;
        } else if (std::fabs(local.x) <= p.width * 0.5f && std::fabs(local.z) <= p.length * 0.5f) {
            type = HIT_BOUNDS;
            holds = HIT_BOUNDS | HIT_INFINITE;
        }
        if (holds & filter) a.hits.push_back({ type, t, kv.first, kv.second.handle, surface_pose(at, n, ray.d) });
    }
    if (filter & HIT_ESTIMATED) {
        std::vector<EstimatedHit> est;
        b->hit_estimated(ray, from_view, u, v, est);
        for (const EstimatedHit& e : est)
            a.hits.push_back({ HIT_ESTIMATED, e.distance, 0, 0, surface_pose(e.position, e.normal, ray.d) });
    }
    std::stable_sort(a.hits.begin(), a.hits.end(), [](const HitRec& x, const HitRec& y) { return x.distance < y.distance; });
    return static_cast<int>(a.hits.size());
}

int add_anchor(Backend* b, const Pose& pose, uint64_t plane_key) {
    uint64_t key = 0;
    const int r = b->anchor_create(pose, plane_key, &key);
    if (r != OK) return fail(r, REFUSED_ANCHOR);
    Game& a = g();
    AnchorRec rec;
    rec.key = key;
    rec.pose = pose;
    rec.tracked = true;
    const int h = a.next_anchor++;
    a.anchors[h] = rec;
    return h;
}

bool room_in(const gm::wire::GMBuffer& buffer, int offset, int64_t bytes) {
    return buffer.data() && offset >= 0 && static_cast<int64_t>(buffer.length()) - offset >= bytes;
}

// Ends the session: a request still pending answers Cancelled, a running session sends SessionEnded
int end_session() {
    Shared& s = sh();
    Game& a = g();
    GMFunction pending;
    int mode;
    {
        std::lock_guard<std::mutex> lock(s.mx);
        if (s.state == STATE_NONE && !a.running) {
            s.last_error = "There is no AR session";
            return NO_SESSION;
        }
        s.epoch++;
        s.state = STATE_NONE;
        s.features = 0;
        s.ended = false;
        s.paused_by_game = false;
        pending = std::move(s.request_cb);
        s.request_cb = nullptr;
        mode = s.mode;
    }
    if (a.running) {
        a.running->stop();
        a.running = nullptr;
    }
    handoff::on_session_end();
    clear_tables();
    if (pending) pending.call(session_result(CANCELLED, "The session was ended before it started", mode, 0));
    else emit(EV_ENDED, 0, 1);
    return OK;
}

} // namespace

// ---------------------------------------------------------------------------------------------------------------------
// Host: called by the backends from any thread
// ---------------------------------------------------------------------------------------------------------------------
void Host::system_paused() {
    Shared& s = sh();
    {
        std::lock_guard<std::mutex> lock(s.mx);
        if (s.state != STATE_RUNNING) return;
        s.state = STATE_PAUSED;
    }
    emit(EV_PAUSED, 0, 1);
}
void Host::system_resumed() {
    Shared& s = sh();
    {
        std::lock_guard<std::mutex> lock(s.mx);
        if (s.state != STATE_PAUSED || s.paused_by_game) return;
        s.state = STATE_RUNNING;
    }
    emit(EV_RESUMED, 0, 1);
}
void Host::ended(const std::string& why) {
    Shared& s = sh();
    {
        std::lock_guard<std::mutex> lock(s.mx);
        if (s.state == STATE_NONE || s.state == STATE_STARTING) return;
        s.state = STATE_NONE;
        s.features = 0;
        s.ended = true;
        s.epoch++;
        s.last_error = why;
    }
    emit(EV_ENDED, 0, 0, 0, why);
}
void Host::error(int code, const std::string& message) {
    fail(code, message);
    emit(EV_ERROR, 0, code, 0, message);
}
void Host::set_error(const std::string& message) { fail(OK, message); }

Simulation& ar::simulation() {
    static Simulation s;
    return s;
}

// ---------------------------------------------------------------------------------------------------------------------
// The raw functions of spec.gmidl
// ---------------------------------------------------------------------------------------------------------------------
std::string __ar_get_version() {
    Backend* b = backend();
    return std::string("GMAR " GMAR_VERSION " (") + (b ? b->name() : "no AR on this platform") + ")";
}
std::string __ar_last_error() {
    Shared& s = sh();
    std::lock_guard<std::mutex> lock(s.mx);
    return s.last_error;
}

bool __ar_is_available() {
    Backend* b = backend();
    return b && b->available();
}

std::int32_t __ar_is_session_supported(std::int32_t mode, const GMFunction& callback) {
    auto answer = [callback, mode](const Support& r) {
        gs::ArSupportResult o;
        o.success = r.code == OK;
        o.code = r.code;
        o.error = r.message;
        o.mode = mode;
        o.supported = r.supported;
        o.needs_install = r.needs_install;
        callback.call(o);
    };
    Support r;
    if (mode != MODE_WORLD && mode != MODE_FACE) {
        r.code = INVALID_ARGUMENT;
        r.message = "mode: use ArMode";
        answer(r);
        return fail(r.code, r.message);
    }
    Backend* b = backend();
    if (!b) { // a clear answer, not a failure
        r.message = UNSUPPORTED;
        answer(r);
        return OK;
    }
    b->check_support(mode, answer);
    return OK;
}

std::int32_t __ar_camera_permission_status() {
    Backend* b = backend();
    return b ? b->permission_status() : PERM_DENIED;
}

std::int32_t __ar_camera_permission_request(const GMFunction& callback) {
    auto answer = [](const GMFunction& cb, int code, int status, const std::string& message) {
        gs::ArPermissionResult o;
        o.success = code == OK;
        o.code = code;
        o.error = message;
        o.status = status;
        cb.call(o);
    };
    Backend* b = backend();
    if (!b) {
        answer(callback, NOT_SUPPORTED, PERM_DENIED, UNSUPPORTED);
        return fail(NOT_SUPPORTED, UNSUPPORTED);
    }
    Shared& s = sh();
    bool busy;
    {
        std::lock_guard<std::mutex> lock(s.mx);
        busy = s.permission_cb || s.state == STATE_STARTING;
        if (!busy) s.permission_cb = callback;
    }
    if (busy) {
        const std::string why = "The player is already being asked for the camera";
        answer(callback, BUSY, b->permission_status(), why);
        return fail(BUSY, why);
    }
    b->permission_request([answer](int status) {
        Shared& t = sh();
        GMFunction cb;
        {
            std::lock_guard<std::mutex> lock(t.mx);
            cb = std::move(t.permission_cb);
            t.permission_cb = nullptr;
        }
        if (!cb) return;
        if (status == PERM_GRANTED) answer(cb, OK, status, "");
        else answer(cb, PERMISSION_DENIED, status, "The player did not allow the camera");
    });
    return OK;
}

std::int32_t __ar_simulation_set_enabled(bool enabled) {
    Game& a = g();
    if (session() || state() != STATE_NONE) return fail(BUSY, "End the AR session first");
    if (enabled && !a.simulated) a.simulated = make_simulation();
    if (enabled && !a.simulated) return fail(NOT_SUPPORTED, "The simulated room only exists on Windows, macOS and Linux");
    a.simulate = enabled;
    return OK;
}
bool __ar_simulation_is_enabled() { return g().simulate; }
std::int32_t __ar_simulation_set_camera(double x, double y, double z, double yaw, double pitch) {
    if (!g().simulate) return fail(NOT_SUPPORTED, "Only with ar_simulation_set_enabled(true)");
    Simulation& s = simulation();
    s.x = static_cast<float>(x);
    s.y = static_cast<float>(y);
    s.z = static_cast<float>(z);
    s.yaw = static_cast<float>(yaw);
    s.pitch = static_cast<float>(std::min(89.0, std::max(-89.0, pitch)));
    return OK;
}
std::int32_t __ar_simulation_set_tracking(std::int32_t tracking, std::int32_t reason) {
    if (!g().simulate) return fail(NOT_SUPPORTED, "Only with ar_simulation_set_enabled(true)");
    if (tracking < TRACK_NONE || tracking > TRACK_NORMAL || reason < WHY_NONE || reason > WHY_BAD_STATE)
        return fail(INVALID_ARGUMENT, "tracking: use ArTracking, reason: use ArTrackingReason");
    simulation().tracking = tracking;
    simulation().reason = reason;
    return OK;
}

std::int32_t __ar_session_request(std::int32_t mode, const std::optional<gs::ArSessionOptions>& options, const GMFunction& callback) {
    auto refuse = [&](int code, const std::string& message) {
        callback.call(session_result(code, message, mode, 0));
        return fail(code, message);
    };
    if (mode != MODE_WORLD && mode != MODE_FACE) return refuse(INVALID_ARGUMENT, "mode: use ArMode");
    Options o;
    if (options) {
        std::string why;
        const int r = read_options(*options, o, why);
        if (r != OK) return refuse(r, why);
    }
    Backend* b = backend();
    if (!b) return refuse(NOT_SUPPORTED, UNSUPPORTED);
    if (session() || state() != STATE_NONE) return refuse(BUSY, "There is an AR session already (ar_session_end)");

    Shared& s = sh();
    Game& a = g();
    uint64_t epoch = 0;
    bool asking;
    {
        std::lock_guard<std::mutex> lock(s.mx);
        asking = static_cast<bool>(s.permission_cb);
        if (!asking) {
            s.state = STATE_STARTING;
            s.mode = mode;
            s.features = 0;
            s.paused_by_game = false;
            s.request_cb = callback;
            epoch = ++s.epoch;
        }
    }
    if (asking) return refuse(BUSY, "The player is being asked for the camera: wait for that callback");
    clear_tables();
    a.options = o;
    a.options.reset = false;
    a.running = b;
    b->start(mode, o, [epoch, mode](int code, const std::string& message, int feats) {
        Shared& t = sh();
        GMFunction cb;
        {
            std::lock_guard<std::mutex> lock(t.mx);
            if (t.epoch != epoch || t.state != STATE_STARTING) return; // ended meanwhile: already answered
            cb = std::move(t.request_cb);
            t.request_cb = nullptr;
            if (code == OK) {
                t.state = STATE_RUNNING;
                t.features = feats;
            } else {
                t.state = STATE_NONE;
                t.ended = true;
                t.last_error = message;
            }
        }
        if (cb) cb.call(session_result(code, message, mode, feats));
    });
    return OK;
}

std::int32_t __ar_session_configure(const gs::ArSessionOptions& options) {
    Backend* b = session();
    if (!b) return no_session();
    if (state() == STATE_STARTING) return fail(BUSY, "The session is still starting");
    Game& a = g();
    Options o = a.options;
    std::string why;
    int r = read_options(options, o, why);
    if (r != OK) return fail(r, why);
    int feats = features();
    r = b->configure(o, &feats, &why);
    if (r != OK) return fail(r, why);
    if (o.reset) { // the system forgot everything: so does GMAR, with an event for each plane
        for (const auto& kv : a.plane_keys) emit(EV_PLANE_REMOVED, kv.first);
        a.planes.clear();
        a.plane_keys.clear();
        a.anchors.clear();
        a.hits.clear();
        o.reset = false;
    }
    if (!o.depth) a.depth_ok = false;
    a.options = o;
    Shared& s = sh();
    std::lock_guard<std::mutex> lock(s.mx);
    s.features = feats;
    return OK;
}

std::int32_t __ar_session_pause() {
    Backend* b = session();
    if (!b) return no_session();
    Shared& s = sh();
    bool tell;
    {
        std::lock_guard<std::mutex> lock(s.mx);
        if (s.state == STATE_STARTING) {
            s.last_error = "The session is still starting";
            return BUSY;
        }
        tell = s.state == STATE_RUNNING;
        s.state = STATE_PAUSED;
        s.paused_by_game = true;
    }
    const int r = b->pause();
    if (tell) emit(EV_PAUSED, 0, 0);
    return r;
}

std::int32_t __ar_session_resume() {
    Backend* b = session();
    if (!b) return no_session();
    Shared& s = sh();
    {
        std::lock_guard<std::mutex> lock(s.mx);
        if (s.state == STATE_STARTING) {
            s.last_error = "The session is still starting";
            return BUSY;
        }
        if (s.state == STATE_RUNNING) return OK;
    }
    std::string why;
    const int r = b->resume(&why);
    if (r != OK) return fail(r, why);
    {
        std::lock_guard<std::mutex> lock(s.mx);
        s.paused_by_game = false;
        s.state = STATE_RUNNING;
    }
    emit(EV_RESUMED, 0, 0);
    return OK;
}

std::int32_t __ar_session_end() {
    session();
    return end_session();
}
std::int32_t __ar_session_get_state() { return state(); }
std::int32_t __ar_session_get_mode() {
    Shared& s = sh();
    std::lock_guard<std::mutex> lock(s.mx);
    return s.state == STATE_NONE ? -1 : s.mode;
}
std::int32_t __ar_session_get_features() { return features(); }

std::int32_t __ar_set_event_callback(const GMFunction& callback) {
    Shared& s = sh();
    std::deque<gs::ArEvent> early;
    {
        std::lock_guard<std::mutex> lock(s.mx);
        s.event_cb = callback;
        s.listener_off = false;
        early.swap(s.early);
    }
    for (const gs::ArEvent& e : early) callback.call(e);
    return OK;
}
std::int32_t __ar_clear_event_callback() {
    Shared& s = sh();
    std::lock_guard<std::mutex> lock(s.mx);
    s.event_cb = nullptr;
    s.listener_off = true;
    s.early.clear();
    return OK;
}

// ---------------------------------------------------------------------------------------------------------------------
// Frame
// ---------------------------------------------------------------------------------------------------------------------
std::int32_t __ar_frame_update(std::int32_t width, std::int32_t height) {
    Backend* b = session();
    if (!b) return no_session();
    if (width < 1 || height < 1) return fail(INVALID_ARGUMENT, "The view needs a size in pixels");
    if (state() != STATE_RUNNING) return 0;
    Game& a = g();
    FrameSnap f;
    const int r = b->update(width, height, a.options, f);
    if (r <= 0) return r; // the backend has set the error text
    a.frame = std::move(f);
    a.frame_id++;
    a.hits.clear();
    if (a.frame.tracking != a.tracking || a.frame.reason != a.reason) {
        a.tracking = a.frame.tracking;
        a.reason = a.frame.reason;
        emit(EV_TRACKING, 0, a.tracking, a.reason);
    }
    diff_planes();
    diff_faces();
    update_anchors(b);
    handoff::on_frame(*b, a.frame, __ar_session_get_mode());
    return 1;
}

std::vector<double> __ar_frame_get() {
    const Game& a = g();
    if (!session() || a.frame_id == 0) return {};
    const FrameSnap& f = a.frame;
    const Mat4 cam = rigid_inverse(f.view);
    std::vector<double> o = { static_cast<double>(a.frame_id), static_cast<double>(f.time_ns) * 1e-9,
                              static_cast<double>(f.tracking), static_cast<double>(f.reason) };
    o.reserve(71);
    for (const float v : f.view.m) o.push_back(v);
    for (const float v : f.proj.m) o.push_back(v);
    for (const float v : cam.m) o.push_back(v);
    for (const double v : pose_array(pose_from_mat(cam))) o.push_back(v);
    for (const float v : f.intrinsics) o.push_back(v);
    for (const float v : { f.uv.a, f.uv.b, f.uv.c, f.uv.d, f.uv.e, f.uv.f }) o.push_back(v);
    return o;
}

std::int32_t __ar_camera_get_method() {
    Backend* b = session();
    return b && g().frame_id ? b->camera_method() : 0;
}
std::int32_t __ar_camera_render(std::int32_t width, std::int32_t height, bool top_first) {
    Backend* b = session();
    if (!b) return no_session();
    if (!g().frame_id) return no_frame();
    return b->camera_render(width, height, top_first);
}
std::int32_t __ar_camera_probe() {
    Backend* b = session();
    return b ? b->camera_probe() : no_session();
}
std::int32_t __ar_camera_read(gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t width, std::int32_t height) {
    Backend* b = session();
    if (!b) return no_session();
    if (!g().frame_id) return no_frame();
    if (width < 1 || height < 1 || !room_in(buffer, offset, int64_t(width) * height * 4))
        return fail(INVALID_ARGUMENT, "The buffer needs width * height * 4 bytes");
    return b->camera_read(static_cast<uint8_t*>(buffer.data()) + offset, width, height)
               ? static_cast<int>(OK)
               : fail(NOT_SUPPORTED, "This camera is drawn on the GPU (__ar_camera_render)");
}

double __ar_depth_get(double u, double v) {
    const DepthImage* d = depth_now();
    return d ? depth_mm(*d, g().frame.uv, static_cast<float>(u), static_cast<float>(v)) * 0.001 : 0;
}
bool __ar_depth_is_available() { return depth_now() != nullptr; }
std::int32_t __ar_depth_read(gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t width, std::int32_t height) {
    if (!session()) return no_session();
    if (width < 1 || height < 1 || !room_in(buffer, offset, int64_t(width) * height * 4))
        return fail(INVALID_ARGUMENT, "The buffer needs width * height * 4 bytes");
    const DepthImage* d = depth_now();
    if (!d) return fail(NO_FRAME, "No depth: ask for depth_mode: ArDepthMode.Auto, and check ar_depth_is_available()");
    uint8_t* o = static_cast<uint8_t*>(buffer.data()) + offset;
    for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++, o += 4) {
            const int mm = depth_mm(*d, g().frame.uv, (static_cast<float>(x) + 0.5f) / static_cast<float>(width),
                                    (static_cast<float>(y) + 0.5f) / static_cast<float>(height));
            o[0] = static_cast<uint8_t>(mm >> 8);
            o[1] = static_cast<uint8_t>(mm & 255);
            o[2] = mm ? 255 : 0;
            o[3] = 255;
        }
    }
    return OK;
}

gs::ArLight __ar_light_get() {
    gs::ArLight o{};
    o.intensity = o.red = o.green = o.blue = 1;
    o.direction_y = -1;
    if (!session() || !g().frame_id || !g().options.light || !g().frame.light.valid) return o;
    const LightSnap& l = g().frame.light;
    o.valid = true;
    o.intensity = l.intensity;
    o.temperature = l.temperature;
    o.red = l.rgb[0];
    o.green = l.rgb[1];
    o.blue = l.rgb[2];
    o.has_direction = l.has_direction;
    o.direction_x = l.direction[0];
    o.direction_y = l.direction[1];
    o.direction_z = l.direction[2];
    o.main_red = l.main_rgb[0];
    o.main_green = l.main_rgb[1];
    o.main_blue = l.main_rgb[2];
    o.harmonics.assign(l.sh.begin(), l.sh.end());
    return o;
}

// ---------------------------------------------------------------------------------------------------------------------
// Planes, hits, anchors, faces, points
// ---------------------------------------------------------------------------------------------------------------------
std::vector<std::int32_t> __ar_plane_get_list() {
    session();
    std::vector<std::int32_t> o;
    for (const auto& kv : g().plane_keys) o.push_back(kv.first);
    return o;
}
std::optional<gs::ArPlane> __ar_plane_get(std::int32_t plane) {
    session();
    const Game& a = g();
    const auto k = a.plane_keys.find(plane);
    if (k == a.plane_keys.end()) {
        fail(INVALID_HANDLE, "Unknown plane");
        return std::nullopt;
    }
    const PlaneRec& r = a.planes.at(k->second);
    gs::ArPlane o;
    o.plane = r.handle;
    o.type = r.snap.type;
    o.label = r.snap.label;
    o.tracked = r.snap.tracked;
    o.width = r.snap.width;
    o.length = r.snap.length;
    o.revision = r.revision;
    o.pose = pose_array(r.snap.pose);
    o.polygon.assign(r.snap.polygon.begin(), r.snap.polygon.end());
    return o;
}

std::int32_t __ar_hit_test(double u, double v, std::int32_t filter) {
    if (filter <= 0 || filter > HIT_ALL) return fail(INVALID_ARGUMENT, "filter: use ArHitFilter");
    int e;
    Backend* b = posed(&e);
    if (!b) return e;
    const FrameSnap& f = g().frame;
    const float fu = static_cast<float>(u), fv = static_cast<float>(v);
    return do_hit_test(b, view_ray(rigid_inverse(f.view), f.proj, fu, fv), true, fu, fv, filter);
}
std::int32_t __ar_hit_test_ray(double ox, double oy, double oz, double dx, double dy, double dz, std::int32_t filter) {
    if (filter <= 0 || filter > HIT_ALL) return fail(INVALID_ARGUMENT, "filter: use ArHitFilter");
    const Vec3 d = { static_cast<float>(dx), static_cast<float>(dy), static_cast<float>(dz) };
    if (!(length(d) > 1e-6f)) return fail(INVALID_ARGUMENT, "The ray needs a direction");
    int e;
    Backend* b = posed(&e);
    if (!b) return e;
    const Vec3 o = { static_cast<float>(ox), static_cast<float>(oy), static_cast<float>(oz) };
    return do_hit_test(b, { o, normalize(d) }, false, 0, 0, filter);
}
std::optional<gs::ArHit> __ar_hit_test_get(std::int32_t index) {
    const Game& a = g();
    if (index < 0 || index >= static_cast<int>(a.hits.size())) {
        fail(INVALID_HANDLE, "No such hit result (they last until the next frame)");
        return std::nullopt;
    }
    const HitRec& h = a.hits[static_cast<size_t>(index)];
    gs::ArHit o;
    o.type = h.type;
    o.distance = h.distance;
    o.plane = h.plane;
    o.pose = pose_array(h.pose);
    return o;
}

std::int32_t __ar_anchor_create(const std::vector<double>& pose) {
    if (pose.size() != 7) return fail(INVALID_ARGUMENT, "pose: position [x, y, z] and orientation [x, y, z, w]");
    const double l = std::sqrt(pose[3] * pose[3] + pose[4] * pose[4] + pose[5] * pose[5] + pose[6] * pose[6]);
    if (!(l > 1e-6) || !std::isfinite(l) || !std::isfinite(pose[0] + pose[1] + pose[2]))
        return fail(INVALID_ARGUMENT, "The orientation must be a quaternion");
    Pose p;
    p.p = { static_cast<float>(pose[0]), static_cast<float>(pose[1]), static_cast<float>(pose[2]) };
    for (size_t i = 0; i < 4; i++) p.q[i] = static_cast<float>(pose[3 + i] / l);
    int e;
    Backend* b = posed(&e);
    return b ? add_anchor(b, p, 0) : e;
}
std::int32_t __ar_anchor_create_from_hit(std::int32_t index) {
    int e;
    Backend* b = posed(&e);
    if (!b) return e;
    const Game& a = g();
    if (index < 0 || index >= static_cast<int>(a.hits.size()))
        return fail(INVALID_HANDLE, "No such hit result (they last until the next frame)");
    const HitRec h = a.hits[static_cast<size_t>(index)];
    return add_anchor(b, h.pose, h.plane_key);
}
std::vector<std::int32_t> __ar_anchor_get_list() {
    session();
    std::vector<std::int32_t> o;
    for (const auto& kv : g().anchors) o.push_back(kv.first);
    return o;
}
std::int32_t __ar_anchor_destroy(std::int32_t anchor) {
    Backend* b = session();
    Game& a = g();
    const auto it = a.anchors.find(anchor);
    if (!b || it == a.anchors.end()) return fail(INVALID_HANDLE, "Unknown anchor (anchors end with their session)");
    b->anchor_destroy(it->second.key);
    a.anchors.erase(it);
    return OK;
}
bool __ar_anchor_is_tracked(std::int32_t anchor) {
    session();
    const auto it = g().anchors.find(anchor);
    return it != g().anchors.end() && it->second.tracked;
}

std::vector<std::int32_t> __ar_face_get_list() {
    session();
    std::vector<std::int32_t> o;
    for (const auto& kv : g().faces) o.push_back(kv.second.handle);
    std::sort(o.begin(), o.end());
    return o;
}
bool __ar_face_is_tracked(std::int32_t face) {
    session();
    const FaceRec* f = find_face(face);
    return f && f->snap.tracked;
}
std::int32_t __ar_face_get_vertex_count(std::int32_t face) {
    Backend* b = session();
    const FaceRec* f = find_face(face);
    if (!b || !f) return fail(INVALID_HANDLE, "Unknown face");
    FaceMesh m;
    return b->face_mesh(f->snap.key, m) ? static_cast<int>(m.index.size()) : 0;
}
std::int32_t __ar_face_write(std::int32_t face, gm::wire::GMBuffer buffer, std::int32_t offset) {
    Backend* b = session();
    const FaceRec* f = find_face(face);
    if (!b || !f) return fail(INVALID_HANDLE, "Unknown face");
    FaceMesh m;
    if (!b->face_mesh(f->snap.key, m)) return 0;
    if (!room_in(buffer, offset, static_cast<int64_t>(m.index.size()) * 32))
        return fail(INVALID_ARGUMENT, "The buffer needs 32 bytes a vertex (ar_face_get_vertex_count)");
    uint8_t* o = static_cast<uint8_t*>(buffer.data()) + offset;
    const size_t count = m.position.size() / 3;
    for (const uint16_t i : m.index) {
        float v[8] = {};
        if (i < count) {
            std::memcpy(v, &m.position[i * 3u], 12);
            if (m.normal.size() >= count * 3) std::memcpy(v + 3, &m.normal[i * 3u], 12);
            if (m.uv.size() >= count * 2) std::memcpy(v + 6, &m.uv[i * 2u], 8);
        }
        std::memcpy(o, v, 32);
        o += 32;
    }
    return static_cast<int>(m.index.size());
}
double __ar_face_get_blend_shape(std::int32_t face, std::string_view name) {
    Backend* b = session();
    const FaceRec* f = find_face(face);
    if (!b || !f) {
        fail(INVALID_HANDLE, "Unknown face");
        return -1;
    }
    return static_cast<double>(b->face_blend_shape(f->snap.key, std::string(name)));
}

std::vector<double> __ar_pose_get(std::int32_t kind, std::int32_t handle) {
    session();
    if (kind == 1) {
        const auto it = g().anchors.find(handle);
        if (it != g().anchors.end()) return pose_array(it->second.pose);
    } else if (kind == 2) {
        if (const FaceRec* f = find_face(handle)) return pose_array(f->snap.pose);
    }
    fail(INVALID_HANDLE, kind == 2 ? "Unknown face" : "Unknown anchor (anchors end with their session)");
    return {};
}

std::int32_t __ar_points_get_count() { return static_cast<int>(points_now().size() / 4); }
std::int32_t __ar_points_read(gm::wire::GMBuffer buffer, std::int32_t offset) {
    if (!session()) return no_session();
    const std::vector<float>& p = points_now();
    const int64_t bytes = static_cast<int64_t>(p.size()) * 4;
    if (!room_in(buffer, offset, bytes)) return fail(INVALID_ARGUMENT, "The buffer needs 16 bytes a point (ar_points_get_count)");
    if (bytes) std::memcpy(static_cast<uint8_t*>(buffer.data()) + offset, p.data(), static_cast<size_t>(bytes));
    return static_cast<int>(p.size() / 4);
}

std::int32_t __ar_frames_set_enabled(bool enabled) {
    if (enabled && !backend()) return fail(NOT_SUPPORTED, UNSUPPORTED);
    handoff::set_enabled(enabled);
    return OK;
}
std::int32_t __ar_frames_get_state() { return handoff::state(); }

// The game is closing: stop the camera and drop the callbacks without calling them
void __ar_shutdown() {
    Shared& s = sh();
    GMFunction request, event, permission; // released after the lock
    {
        std::lock_guard<std::mutex> lock(s.mx);
        std::swap(request, s.request_cb);
        std::swap(event, s.event_cb);
        std::swap(permission, s.permission_cb);
        s.listener_off = true;
        s.early.clear();
    }
    if (g().running || state() != STATE_NONE) end_session();
    handoff::set_enabled(false);
}

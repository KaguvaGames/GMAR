// What a platform has to provide. The core (GMAR_native.cpp) owns handles, events, callbacks, plane hit tests and
// argument checks, the same on every platform; a backend only reports what its AR system sees.
//   src/ios/ar_arkit.mm          ARKit
//   src/android/ar_arcore.cpp    ARCore (C API) + GMARPlatform.java
//   src/sim/ar_sim.cpp           desktop: a synthetic room
// Threads: the core calls every method on the game thread, except the completion callbacks and Host calls, which a
// backend may make from any thread.
#pragma once
#include <cstdint>
#include <functional>
#include <memory>
#include <string>
#include <utility>
#include <vector>
#include "ar_math.h"

namespace ar {

// Same values as the enums in spec.gmidl
enum { OK = 0, NOT_SUPPORTED = -1, NO_SESSION = -2, BUSY = -3, INVALID_ARGUMENT = -4, INVALID_HANDLE = -5, NO_FRAME = -6,
       FAILED = -7, PERMISSION_DENIED = -8, NOT_INSTALLED = -9, CAMERA_UNAVAILABLE = -10, NOT_TRACKING = -11,
       LIMIT_REACHED = -12, CANCELLED = -13 };
enum { MODE_WORLD = 0, MODE_FACE = 1 };
enum { PLANES_HORIZONTAL = 1, PLANES_VERTICAL = 2 };
enum { LIGHT_OFF = 0, LIGHT_AMBIENT = 1, LIGHT_HDR = 2 };
enum { STATE_NONE = 0, STATE_STARTING = 1, STATE_RUNNING = 2, STATE_PAUSED = 3 };
enum { TRACK_NONE = 0, TRACK_LIMITED = 1, TRACK_NORMAL = 2 };
enum { WHY_NONE = 0, WHY_INITIALIZING, WHY_MOTION, WHY_FEATURES, WHY_RELOCALIZING, WHY_LIGHT, WHY_CAMERA, WHY_BAD_STATE };
enum { F_WORLD = 1, F_HORIZONTAL = 2, F_VERTICAL = 4, F_LIGHT = 8, F_LIGHT_HDR = 16, F_DEPTH = 32, F_PEOPLE = 64,
       F_FACE = 128, F_BLENDSHAPES = 256, F_AUTOFOCUS = 512 };
enum { PLANE_UP = 0, PLANE_DOWN = 1, PLANE_VERTICAL = 2 };
enum { HIT_POLYGON = 1, HIT_BOUNDS = 2, HIT_INFINITE = 4, HIT_ESTIMATED = 8, HIT_ALL = 15 };
enum { EV_TRACKING = 1, EV_PLANE_ADDED, EV_PLANE_UPDATED, EV_PLANE_REMOVED, EV_ANCHOR_TRACKING, EV_FACE_ADDED,
       EV_FACE_REMOVED, EV_PAUSED, EV_RESUMED, EV_ENDED, EV_ERROR };
enum { IMAGE_NV12 = 1, IMAGE_RGBA8 = 2 };     // GMCAMERA_FORMAT_* (ar_handoff.cpp checks that they match)
enum { IMAGE_BT601 = 0, IMAGE_BT709 = 1 };   // GMCAMERA_MATRIX_*
enum { PERM_UNKNOWN = 0, PERM_DENIED = 1, PERM_GRANTED = 2 };

struct Options {
    int planes = PLANES_HORIZONTAL | PLANES_VERTICAL;
    int light = LIGHT_AMBIENT;
    int depth = 0;
    bool auto_focus = true;
    float zn = 0.05f, zf = 100.0f;
    bool reset = false;
};

struct Support {
    int code = OK; // != OK: the question could not be answered
    bool supported = false;
    bool needs_install = false;
    std::string message;
};

struct PlaneSnap {
    uint64_t key = 0; // the platform's identity of the plane, never 0
    int type = PLANE_UP, label = 0;
    bool tracked = true;
    Pose pose;
    float width = 0, length = 0;
    std::vector<float> polygon;
};
struct FaceSnap {
    uint64_t key = 0;
    bool tracked = true;
    Pose pose;
};
struct LightSnap {
    bool valid = false;
    float intensity = 1, temperature = 0, rgb[3] = { 1, 1, 1 };
    bool has_direction = false;
    float direction[3] = { 0, -1, 0 }, main_rgb[3] = { 0, 0, 0 };
    std::vector<float> sh;
};
struct FrameSnap {
    int64_t time_ns = 0;
    int tracking = TRACK_NONE, reason = WHY_INITIALIZING;
    Mat4 view, proj; // view: for the way the screen is turned now; proj: OpenGL clip space
    float intrinsics[6] = {};
    UvMat uv;
    LightSnap light;
    std::vector<PlaneSnap> planes; // every plane there is now: the core finds out what changed
    std::vector<FaceSnap> faces;
    std::vector<std::pair<uint64_t, uint64_t>> merged; // plane that went into another one
};
struct AnchorSnap {
    bool tracked = false;
    Pose pose;
};
struct EstimatedHit {
    float distance = 0;
    Vec3 position, normal{ 0, 1, 0 };
};
struct DepthImage {
    int width = 0, height = 0; // in the camera image's orientation, seen through FrameSnap::uv
    std::vector<uint16_t> mm;  // 0 = unknown
};
struct FaceMesh {
    std::vector<float> position, normal, uv; // 3, 3, 2 a vertex
    std::vector<uint16_t> index;
};
// The raw camera image for other extensions. Planes stay valid while `hold` lives.
struct RawImage {
    int width = 0, height = 0, format = 0; // IMAGE_*
    int matrix = 0, full_range = 1;
    int64_t time_ns = 0;
    const uint8_t* planes[2] = {};
    int strides[2] = {};
    void* native_buffer = nullptr;
    int max_held = 8;
    std::shared_ptr<void> hold;
};

// Things that happen by themselves, from any thread
struct Host {
    static void system_paused();
    static void system_resumed();
    static void ended(const std::string& why);
    static void error(int code, const std::string& message);
    static void set_error(const std::string& message); // the text ar_last_error() gives
};

class Backend {
public:
    using Started = std::function<void(int code, const std::string& message, int features)>;
    virtual ~Backend() = default;

    virtual const char* name() const = 0;
    virtual bool available() = 0; // quick answer, may be "no" until the system has been asked once
    virtual void check_support(int mode, std::function<void(const Support&)> done) = 0;
    virtual int permission_status() = 0;
    virtual void permission_request(std::function<void(int status)> done) = 0;

    // Asks for the camera if needed, starts the session, then calls done exactly once (stop() meanwhile: or never)
    virtual void start(int mode, const Options& o, Started done) = 0;
    virtual int configure(const Options& o, int* features, std::string* message) = 0;
    virtual int pause() = 0;
    virtual int resume(std::string* message) = 0;
    virtual void stop() = 0;

    virtual int update(int width, int height, const Options& o, FrameSnap& out) = 0; // 1 new, 0 nothing new, < 0 error

    virtual int camera_method() = 0;
    virtual int camera_render(int, int, bool) { return NOT_SUPPORTED; }
    virtual int camera_probe() { return NOT_SUPPORTED; }
    virtual bool camera_read(uint8_t*, int, int) { return false; }
    virtual bool depth(DepthImage&) { return false; }
    virtual void hit_estimated(const Ray&, bool /*from_view*/, float /*u*/, float /*v*/, std::vector<EstimatedHit>&) {}

    virtual int anchor_create(const Pose& pose, uint64_t plane_key, uint64_t* key) = 0;
    virtual bool anchor_get(uint64_t key, AnchorSnap& out) = 0; // false: it no longer exists
    virtual void anchor_destroy(uint64_t key) = 0;

    virtual bool face_mesh(uint64_t, FaceMesh&) { return false; }
    virtual float face_blend_shape(uint64_t, const std::string&) { return -1; }
    virtual void points(std::vector<float>&) {} // x y z confidence
    virtual bool raw_image(RawImage&) { return false; }
};

std::unique_ptr<Backend> make_platform_backend(); // null: this platform has no AR system
std::unique_ptr<Backend> make_simulation();

struct Simulation {
    float x = 0, y = 1.5f, z = 2.0f, yaw = 0, pitch = -25; // degrees; yaw 0 looks along -Z, positive turns left
    int tracking = TRACK_NORMAL, reason = WHY_NONE;
};
Simulation& simulation();

} // namespace ar

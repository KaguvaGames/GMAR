// ARCore backend (Android), on ARCore's C API.
//
// Threads: the game's GL thread makes every Backend call; ARCore itself only insists on that thread for
// ArSession_update (it fills our texture) and on the main thread for ArCoreApk_requestInstall. The activity's pause and
// resume come on the main thread. One mutex guards the session; callbacks into the core run without it.
//
// Starting: camera permission -> Google Play Services for AR (its install screen pauses the game: go on at the next
// resume) -> session -> configuration -> resume.
#include <arcore_c_api.h>
#include <jni.h>
#include <cmath>
#include <cstring>
#include <map>
#include <mutex>
#include <set>
#include <thread>
#include "ar_backend.h"
#include "gl/ar_gl.h"

namespace ar {
namespace {

// ---------------------------------------------------------------------------------------------------------------------
// Java (GMARPlatform.java)
// ---------------------------------------------------------------------------------------------------------------------
JavaVM* vm = nullptr;
jclass platform = nullptr;
jmethodID m_activity, m_status, m_request, m_rotation, m_post;

struct Env {
    JNIEnv* e = nullptr;
    bool attached = false;
    Env() {
        if (!vm) return;
        if (vm->GetEnv(reinterpret_cast<void**>(&e), JNI_VERSION_1_6) == JNI_OK) return;
        e = nullptr;
        attached = vm->AttachCurrentThread(&e, nullptr) == JNI_OK;
        if (!attached) e = nullptr;
    }
    ~Env() {
        if (attached) vm->DetachCurrentThread();
    }
    Env(const Env&) = delete;
    Env& operator=(const Env&) = delete;
    explicit operator bool() const { return e && platform; }
    bool threw() {
        if (!e->ExceptionCheck()) return false;
        e->ExceptionDescribe();
        e->ExceptionClear();
        return true;
    }
};

// The current activity as a local reference, or null
struct Activity {
    Env& env;
    jobject obj = nullptr;
    explicit Activity(Env& v) : env(v) {
        if (!env) return;
        obj = env.e->CallStaticObjectMethod(platform, m_activity);
        if (env.threw()) obj = nullptr;
    }
    ~Activity() {
        if (obj) env.e->DeleteLocalRef(obj);
    }
    Activity(const Activity&) = delete;
    Activity& operator=(const Activity&) = delete;
};

int java_int(jmethodID m) {
    Env env;
    if (!env) return 0;
    const jint r = env.e->CallStaticIntMethod(platform, m);
    return env.threw() ? 0 : r;
}

void on_main_thread(std::function<void()> task) {
    Env env;
    if (!env) return;
    auto* t = new std::function<void()>(std::move(task));
    env.e->CallStaticVoidMethod(platform, m_post, static_cast<jlong>(reinterpret_cast<intptr_t>(t)));
    if (env.threw()) delete t;
}

// ---------------------------------------------------------------------------------------------------------------------
// ARCore's answers
// ---------------------------------------------------------------------------------------------------------------------
int code_of(ArStatus s, std::string& why) {
    switch (s) {
        case AR_SUCCESS: return OK;
        case AR_ERROR_CAMERA_PERMISSION_NOT_GRANTED: why = "The player did not allow the camera"; return PERMISSION_DENIED;
        case AR_ERROR_CAMERA_NOT_AVAILABLE: why = "Another app, or GMCamera, is using the camera"; return CAMERA_UNAVAILABLE;
        case AR_ERROR_NOT_TRACKING: why = "ARCore is not tracking now"; return NOT_TRACKING;
        case AR_ERROR_RESOURCE_EXHAUSTED: why = "Too many anchors"; return LIMIT_REACHED;
        case AR_ERROR_SESSION_PAUSED: why = "The session is paused"; return FAILED;
        case AR_ERROR_MISSING_GL_CONTEXT: why = "ARCore found no OpenGL context on this thread"; return FAILED;
        case AR_ERROR_UNSUPPORTED_CONFIGURATION: why = "This device's ARCore does not support these options"; return NOT_SUPPORTED;
        case AR_ERROR_METADATA_NOT_FOUND:
            why = "The manifest has no com.google.ar.core entry: turn on one of GMAR's two Android options";
            return FAILED;
        case AR_UNAVAILABLE_ARCORE_NOT_INSTALLED: why = "Google Play Services for AR is not installed"; return NOT_INSTALLED;
        case AR_UNAVAILABLE_USER_DECLINED_INSTALLATION:
            why = "The player did not install Google Play Services for AR";
            return NOT_INSTALLED;
        case AR_UNAVAILABLE_APK_TOO_OLD: why = "Google Play Services for AR is too old"; return NOT_INSTALLED;
        case AR_UNAVAILABLE_DEVICE_NOT_COMPATIBLE: why = "This device does not support ARCore"; return NOT_SUPPORTED;
        case AR_UNAVAILABLE_SDK_TOO_OLD: why = "The game was built with an ARCore version that is too old"; return NOT_SUPPORTED;
        default: why = "ARCore error " + std::to_string(static_cast<int>(s)) + " (see adb logcat)"; return FAILED;
    }
}

// Temporary ARCore objects that free themselves
template <class T, void (*Free)(T*)> struct Own {
    T* p = nullptr;
    Own() = default;
    ~Own() {
        if (p) Free(p);
    }
    Own(const Own&) = delete;
    Own& operator=(const Own&) = delete;
    operator T*() const { return p; }
};

constexpr float MIDDLE_GREY = 0.466f; // ARCore's pixel intensity (gamma) of a normally lit room

enum class Phase { Idle, Permission, Install, Running };

class ArCore;
ArCore* instance = nullptr; // made once, never destroyed

class ArCore final : public Backend {
public:
    ArCore() { instance = this; }

    const char* name() const override { return "ARCore"; }

    bool available() override {
        Env env;
        Activity act(env);
        ArAvailability a = AR_AVAILABILITY_UNKNOWN_ERROR;
        if (act.obj) ArCoreApk_checkAvailability(env.e, act.obj, &a);
        return supported(a);
    }

    void check_support(int, std::function<void(const Support&)> done) override {
        Env env;
        Activity act(env);
        if (!act.obj) {
            Support r;
            r.code = FAILED;
            r.message = NO_JAVA;
            done(r);
            return;
        }
        using Done = std::function<void(const Support&)>;
        ArCoreApk_checkAvailabilityAsync(env.e, act.obj, new Done(std::move(done)), [](void* p, ArAvailability a) {
            const std::unique_ptr<Done> cb(static_cast<Done*>(p));
            Support r;
            r.supported = supported(a);
            r.needs_install = a == AR_AVAILABILITY_SUPPORTED_NOT_INSTALLED || a == AR_AVAILABILITY_SUPPORTED_APK_TOO_OLD;
            if (a == AR_AVAILABILITY_UNKNOWN_TIMED_OUT || a == AR_AVAILABILITY_UNKNOWN_ERROR || a == AR_AVAILABILITY_UNKNOWN_CHECKING) {
                r.code = FAILED;
                r.message = "Google Play could not say whether this device supports ARCore: try again with a connection";
            } else if (!r.supported) {
                r.message = "This device does not support ARCore";
            }
            (*cb)(r);
        });
    }

    int permission_status() override { return java_int(m_status); }

    void permission_request(std::function<void(int)> done) override {
        if (!platform || permission_status() == PERM_GRANTED) {
            done(platform ? PERM_GRANTED : PERM_DENIED);
            return;
        }
        {
            std::lock_guard<std::mutex> lock(mx_);
            permission_done_ = std::move(done);
        }
        ask_camera();
    }

    void start(int mode, const Options& o, Started done) override {
        if (!platform) {
            done(NOT_SUPPORTED, NO_JAVA, 0);
            return;
        }
        const bool granted = permission_status() == PERM_GRANTED;
        uint64_t gen;
        {
            std::lock_guard<std::mutex> lock(mx_);
            mode_ = mode;
            options_ = o;
            done_ = std::move(done);
            gen = ++generation_;
            phase_ = granted ? Phase::Install : Phase::Permission;
            paused_by_game_ = continue_on_resume_ = asked_install_ = false;
        }
        if (granted) on_main_thread([this, gen] { install(gen); });
        else ask_camera();
    }

    int configure(const Options& o, int* features, std::string* message) override {
        std::unique_lock<std::mutex> lock(mx_);
        if (!session_) {
            *message = "The session is not running";
            return FAILED;
        }
        if (o.reset) { // ARCore can't forget its map: a new session does
            drop_session();
            options_ = o;
            const int r = make_session(features, *message);
            if (r == OK) return OK;
            phase_ = Phase::Idle;
            lock.unlock();
            Host::ended(*message);
            return r;
        }
        const ArStatus s = apply(o, features);
        if (s != AR_SUCCESS) return code_of(s, *message);
        options_ = o;
        return OK;
    }

    int pause() override {
        std::lock_guard<std::mutex> lock(mx_);
        paused_by_game_ = true;
        if (session_ && !session_paused_) {
            ArSession_pause(session_);
            session_paused_ = true;
        }
        return OK;
    }

    int resume(std::string* message) override {
        std::lock_guard<std::mutex> lock(mx_);
        paused_by_game_ = false;
        return in_front_ ? resume_session(*message) : OK; // else the activity's resume does it
    }

    void stop() override {
        std::lock_guard<std::mutex> lock(mx_);
        generation_++;
        phase_ = Phase::Idle;
        done_ = nullptr;
        continue_on_resume_ = false;
        drop_session();
        if (texture_) glDeleteTextures(1, &texture_);
        texture_ = 0;
        gl::release();
    }

    int update(int width, int height, const Options& o, FrameSnap& out) override {
        std::unique_lock<std::mutex> lock(mx_);
        if (!session_ || session_paused_) return 0;
        if (!texture_ || !glIsTexture(texture_)) { // the first frame, or Android threw the GL context away
            texture_ = gl::make_external_texture();
            texture_set_ = false;
        }
        if (!texture_set_) {
            ArSession_setCameraTextureName(session_, texture_);
            texture_set_ = true;
        }
        const int rotation = java_int(m_rotation);
        if (rotation != rotation_ || width != width_ || height != height_) {
            rotation_ = rotation;
            width_ = width;
            height_ = height;
            ArSession_setDisplayGeometry(session_, rotation, width, height);
        }
        ArStatus s;
        {
            gl::StateGuard guard; // ARCore binds its own textures
            s = ArSession_update(session_, frame_);
        }
        if (s != AR_SUCCESS) {
            std::string why;
            const int code = code_of(s, why);
            lock.unlock();
            Host::set_error(why);
            return code;
        }
        int64_t time = 0;
        ArFrame_getTimestamp(session_, frame_, &time);
        if (time == 0 || time == time_) return 0;
        time_ = out.time_ns = time;

        ArCamera* camera = nullptr;
        ArFrame_acquireCamera(session_, frame_, &camera);
        read_camera(camera, o, out);
        ArCamera_release(camera);
        read_light(out);
        if (mode_ == MODE_FACE) read_faces(out);
        else read_planes(out);
        return 1;
    }

    int camera_method() override { return 1; }

    int camera_render(int width, int height, bool top_first) override {
        std::lock_guard<std::mutex> lock(mx_);
        if (!session_ || !texture_ || !time_) return NO_FRAME;
        gl::Source src;
        src.external = true;
        src.tex[0] = texture_;
        const char* error = "";
        if (gl::draw(src, uv_, width, height, top_first, &error)) return OK;
        Host::set_error(error);
        return FAILED;
    }

    int camera_probe() override { return gl::probe(); }

    bool depth(DepthImage& out) override {
        std::lock_guard<std::mutex> lock(mx_);
        if (!session_ || !depth_on_) return false;
        Own<ArImage, ArImage_release> img;
        if (ArFrame_acquireDepthImage16Bits(session_, frame_, &img.p) != AR_SUCCESS) return false; // none until the phone moved
        int32_t w = 0, h = 0, stride = 0, length = 0;
        const uint8_t* data = nullptr;
        ArImage_getWidth(session_, img, &w);
        ArImage_getHeight(session_, img, &h);
        ArImage_getPlaneRowStride(session_, img, 0, &stride);
        ArImage_getPlaneData(session_, img, 0, &data, &length);
        if (!data || w <= 0 || h <= 0 || stride < w * 2 || int64_t(stride) * (h - 1) + w * 2 > length) return false;
        out.width = w;
        out.height = h;
        const size_t row = static_cast<size_t>(w);
        out.mm.resize(row * static_cast<size_t>(h));
        for (int32_t y = 0; y < h; y++)
            std::memcpy(out.mm.data() + static_cast<size_t>(y) * row, data + static_cast<size_t>(y) * static_cast<size_t>(stride), row * 2);
        return true;
    }

    void hit_estimated(const Ray& ray, bool from_view, float u, float v, std::vector<EstimatedHit>& out) override {
        std::lock_guard<std::mutex> lock(mx_);
        if (!session_) return;
        Own<ArHitResultList, ArHitResultList_destroy> list;
        Own<ArHitResult, ArHitResult_destroy> hit;
        Own<ArPose, ArPose_destroy> pose;
        ArHitResultList_create(session_, &list.p);
        ArHitResult_create(session_, &hit.p);
        ArPose_create(session_, nullptr, &pose.p);
        if (from_view) {
            ArFrame_hitTest(session_, frame_, u * static_cast<float>(width_), v * static_cast<float>(height_), list);
        } else {
            const float o[3] = { ray.o.x, ray.o.y, ray.o.z }, d[3] = { ray.d.x, ray.d.y, ray.d.z };
            ArFrame_hitTestRay(session_, frame_, o, d, list);
        }
        int32_t n = 0;
        ArHitResultList_getSize(session_, list, &n);
        bool with_normal = false;
        for (int32_t i = 0; i < n && !with_normal; i++) { // nearest first; one with a normal beats one without
            ArHitResultList_getItem(session_, list, i, hit);
            Own<ArTrackable, ArTrackable_release> what;
            ArHitResult_acquireTrackable(session_, hit, &what.p);
            ArTrackableType type = AR_TRACKABLE_NOT_VALID;
            ArTrackable_getType(session_, what, &type);
            if (type == AR_TRACKABLE_DEPTH_POINT) {
                with_normal = true;
            } else if (type == AR_TRACKABLE_POINT) {
                ArPointOrientationMode m = AR_POINT_ORIENTATION_INITIALIZED_TO_IDENTITY;
                ArPoint_getOrientationMode(session_, ArAsPoint(what), &m);
                with_normal = m == AR_POINT_ORIENTATION_ESTIMATED_SURFACE_NORMAL;
                if (!with_normal && !out.empty()) continue;
            } else {
                continue; // planes: the core finds those itself
            }
            ArHitResult_getHitPose(session_, hit, pose);
            const Pose p = read(pose);
            EstimatedHit e;
            ArHitResult_getDistance(session_, hit, &e.distance);
            e.position = p.p;
            if (with_normal) {
                const Mat4 m = mat_from_pose(p);
                e.normal = { m.m[4], m.m[5], m.m[6] };
            }
            out.assign(1, e);
        }
    }

    int anchor_create(const Pose& pose, uint64_t plane_key, uint64_t* key) override {
        std::lock_guard<std::mutex> lock(mx_);
        if (!session_) return NO_SESSION;
        const float raw[7] = { pose.q[0], pose.q[1], pose.q[2], pose.q[3], pose.p.x, pose.p.y, pose.p.z };
        Own<ArPose, ArPose_destroy> p;
        ArPose_create(session_, raw, &p.p);
        ArAnchor* a = nullptr;
        const auto it = planes_.find(plane_key);
        const ArStatus s = it != planes_.end() ? ArTrackable_acquireNewAnchor(session_, ArAsTrackable(it->second), p, &a)
                                               : ArSession_acquireNewAnchor(session_, p, &a);
        if (s != AR_SUCCESS) {
            std::string why;
            return code_of(s, why);
        }
        *key = next_key_++;
        anchors_[*key] = a;
        return OK;
    }

    bool anchor_get(uint64_t key, AnchorSnap& out) override {
        std::lock_guard<std::mutex> lock(mx_);
        const auto it = anchors_.find(key);
        if (!session_ || it == anchors_.end()) return false;
        ArTrackingState s = AR_TRACKING_STATE_STOPPED;
        ArAnchor_getTrackingState(session_, it->second, &s);
        if (s == AR_TRACKING_STATE_STOPPED) return false;
        out.tracked = s == AR_TRACKING_STATE_TRACKING;
        Own<ArPose, ArPose_destroy> p;
        ArPose_create(session_, nullptr, &p.p);
        ArAnchor_getPose(session_, it->second, p);
        out.pose = read(p);
        return true;
    }

    void anchor_destroy(uint64_t key) override {
        std::lock_guard<std::mutex> lock(mx_);
        const auto it = anchors_.find(key);
        if (it == anchors_.end()) return;
        if (session_) ArAnchor_detach(session_, it->second);
        ArAnchor_release(it->second);
        anchors_.erase(it);
    }

    bool face_mesh(uint64_t key, FaceMesh& out) override {
        std::lock_guard<std::mutex> lock(mx_);
        const auto it = faces_.find(key);
        if (!session_ || it == faces_.end()) return false;
        const float *pos = nullptr, *nor = nullptr, *uv = nullptr;
        const uint16_t* idx = nullptr;
        int32_t np = 0, nn = 0, nu = 0, nt = 0;
        ArAugmentedFace_getMeshVertices(session_, it->second, &pos, &np);
        ArAugmentedFace_getMeshNormals(session_, it->second, &nor, &nn);
        ArAugmentedFace_getMeshTextureCoordinates(session_, it->second, &uv, &nu);
        ArAugmentedFace_getMeshTriangleIndices(session_, it->second, &idx, &nt);
        if (!pos || !nor || !uv || !idx || np <= 0 || nn != np || nu != np || nt <= 0) return false;
        out.position.assign(pos, pos + np * 3);
        out.normal.assign(nor, nor + np * 3);
        out.uv.assign(uv, uv + np * 2);
        out.index.assign(idx, idx + nt * 3);
        return true;
    }

    void points(std::vector<float>& out) override {
        std::lock_guard<std::mutex> lock(mx_);
        if (!session_) return;
        Own<ArPointCloud, ArPointCloud_release> cloud;
        if (ArFrame_acquirePointCloud(session_, frame_, &cloud.p) != AR_SUCCESS) return;
        int32_t n = 0;
        const float* data = nullptr;
        ArPointCloud_getNumberOfPoints(session_, cloud, &n);
        ArPointCloud_getData(session_, cloud, &data);
        if (data && n > 0) out.assign(data, data + n * 4);
    }

    // The CPU image: YUV_420_888, whose chroma order is the device's business. Copied as NV12.
    bool raw_image(RawImage& out) override {
        std::lock_guard<std::mutex> lock(mx_);
        if (!session_) return false;
        Own<ArImage, ArImage_release> img;
        if (ArFrame_acquireCameraImage(session_, frame_, &img.p) != AR_SUCCESS) return false;
        int32_t w = 0, h = 0, planes = 0;
        ArImage_getWidth(session_, img, &w);
        ArImage_getHeight(session_, img, &h);
        ArImage_getNumberOfPlanes(session_, img, &planes);
        if (planes != 3 || w < 2 || h < 2 || (w & 1) || (h & 1)) return false;
        const uint8_t* data[3] = {};
        int32_t length[3] = {}, row[3] = {}, px[3] = {};
        for (int i = 0; i < 3; i++) {
            ArImage_getPlaneData(session_, img, i, &data[i], &length[i]);
            ArImage_getPlaneRowStride(session_, img, i, &row[i]);
            ArImage_getPlanePixelStride(session_, img, i, &px[i]);
            const int cw = i ? w / 2 : w, ch = i ? h / 2 : h;
            if (!data[i] || int64_t(row[i]) * (ch - 1) + int64_t(px[i]) * (cw - 1) + 1 > length[i]) return false;
        }
        auto bytes = std::make_shared<std::vector<uint8_t>>(static_cast<size_t>(w) * static_cast<size_t>(h) * 3 / 2);
        uint8_t* d = bytes->data();
        for (int32_t y = 0; y < h; y++) std::memcpy(d + y * w, data[0] + y * row[0], static_cast<size_t>(w));
        uint8_t* c = d + w * h;
        for (int32_t y = 0; y < h / 2; y++) {
            const uint8_t *cb = data[1] + y * row[1], *cr = data[2] + y * row[2];
            for (int32_t x = 0; x < w / 2; x++) {
                *c++ = cb[x * px[1]];
                *c++ = cr[x * px[2]];
            }
        }
        out.width = w;
        out.height = h;
        out.format = IMAGE_NV12;
        out.matrix = IMAGE_BT601;
        out.full_range = 1;
        ArImage_getTimestamp(session_, img, &out.time_ns);
        out.planes[0] = d;
        out.planes[1] = d + w * h;
        out.strides[0] = out.strides[1] = w;
        out.hold = bytes;
        return true;
    }

    // ---- from Java, on the main thread ----

    void activity_paused() {
        bool told = false;
        {
            std::lock_guard<std::mutex> lock(mx_);
            in_front_ = false;
            if (session_ && !session_paused_) {
                ArSession_pause(session_); // frees the camera for other apps
                session_paused_ = told = true;
            }
        }
        if (told) Host::system_paused();
    }

    void activity_resumed() {
        uint64_t gen = 0;
        bool go_on = false, resumed = false;
        std::string why;
        {
            std::lock_guard<std::mutex> lock(mx_);
            in_front_ = true;
            if (phase_ == Phase::Install && continue_on_resume_) {
                continue_on_resume_ = false;
                go_on = true;
                gen = generation_;
            } else if (phase_ == Phase::Running && session_ && session_paused_ && !paused_by_game_) {
                resumed = resume_session(why) == OK;
                if (!resumed) phase_ = Phase::Idle; // the core calls stop()
            }
        }
        if (go_on) install(gen);
        else if (resumed) Host::system_resumed();
        else if (!why.empty()) Host::ended(why);
    }

    void permission_answer(bool granted) {
        std::function<void(int)> asked;
        uint64_t gen;
        bool starting;
        {
            std::lock_guard<std::mutex> lock(mx_);
            asked = std::move(permission_done_);
            permission_done_ = nullptr;
            starting = phase_ == Phase::Permission;
            gen = generation_;
            if (starting && granted) phase_ = Phase::Install;
        }
        if (asked) asked(granted ? PERM_GRANTED : PERM_DENIED);
        if (!starting) return;
        if (granted) install(gen);
        else finish(gen, PERMISSION_DENIED, "The player did not allow the camera", 0);
    }

private:
    static constexpr const char* NO_JAVA = "GMAR's Java part did not start (see adb logcat)";
    static bool supported(ArAvailability a) { return a >= AR_AVAILABILITY_SUPPORTED_NOT_INSTALLED; }
    static void release_plane(ArPlane* p) { ArTrackable_release(ArAsTrackable(p)); }

    void ask_camera() {
        Env env;
        if (!env) return;
        env.e->CallStaticVoidMethod(platform, m_request);
        env.threw();
    }

    void finish(uint64_t gen, int code, const std::string& message, int features) {
        Started done;
        {
            std::lock_guard<std::mutex> lock(mx_);
            if (gen != generation_) return;
            done = std::move(done_);
            done_ = nullptr;
            if (code != OK) phase_ = Phase::Idle;
        }
        if (done) done(code, message, features);
    }

    // Main thread: Google Play Services for AR, then the session
    void install(uint64_t gen) {
        bool first;
        {
            std::lock_guard<std::mutex> lock(mx_);
            if (gen != generation_ || phase_ != Phase::Install) return;
            if (!in_front_) { // right after the permission question: the activity is not back yet
                continue_on_resume_ = true;
                return;
            }
            first = !asked_install_;
        }
        Env env;
        Activity act(env);
        if (!act.obj) return finish(gen, FAILED, "The game's activity is gone", 0);
        ArInstallStatus status = AR_INSTALL_STATUS_INSTALLED;
        const ArStatus s = ArCoreApk_requestInstall(env.e, act.obj, first ? 1 : 0, &status);
        std::string why;
        if (s != AR_SUCCESS) {
            const int code = code_of(s, why);
            return finish(gen, code, why, 0);
        }
        int features = 0, code;
        {
            std::lock_guard<std::mutex> lock(mx_);
            if (gen != generation_) return;
            if (status == AR_INSTALL_STATUS_INSTALL_REQUESTED) {
                asked_install_ = continue_on_resume_ = true;
                return;
            }
            code = make_session(&features, why);
            if (code == OK) phase_ = Phase::Running;
        }
        finish(gen, code, why, features);
    }

    // ---- with the lock held ----

    int make_session(int* features, std::string& why) {
        Env env;
        Activity act(env);
        if (!act.obj) {
            why = "The game's activity is gone";
            return FAILED;
        }
        ArStatus s = ArSession_create(env.e, act.obj, &session_);
        if (s != AR_SUCCESS) {
            session_ = nullptr;
            return code_of(s, why);
        }
        session_paused_ = true; // ARCore's sessions start paused
        ArFrame_create(session_, &frame_);
        if (mode_ == MODE_FACE && !front_camera()) {
            drop_session();
            why = "This device's ARCore has no front camera mode";
            return NOT_SUPPORTED;
        }
        s = apply(options_, features);
        int code = s == AR_SUCCESS ? OK : code_of(s, why);
        if (code == OK && !paused_by_game_ && in_front_) code = resume_session(why);
        if (code != OK) drop_session();
        return code;
    }

    bool front_camera() {
        Own<ArCameraConfigFilter, ArCameraConfigFilter_destroy> filter;
        Own<ArCameraConfigList, ArCameraConfigList_destroy> list;
        Own<ArCameraConfig, ArCameraConfig_destroy> config;
        ArCameraConfigFilter_create(session_, &filter.p);
        ArCameraConfigFilter_setFacingDirection(session_, filter, AR_CAMERA_CONFIG_FACING_DIRECTION_FRONT);
        ArCameraConfigList_create(session_, &list.p);
        ArSession_getSupportedCameraConfigsWithFilter(session_, filter, list);
        int32_t n = 0;
        ArCameraConfigList_getSize(session_, list, &n);
        if (n < 1) return false;
        ArCameraConfig_create(session_, &config.p);
        ArCameraConfigList_getItem(session_, list, 0, config);
        return ArSession_setCameraConfig(session_, config) == AR_SUCCESS;
    }

    ArStatus apply(const Options& o, int* features) {
        const bool face = mode_ == MODE_FACE;
        // ARCore has no HDR lighting with the front camera
        const int light = face && o.light == LIGHT_HDR ? static_cast<int>(LIGHT_AMBIENT) : o.light;
        int32_t has_depth = 0;
        if (!face && o.depth) ArSession_isDepthModeSupported(session_, AR_DEPTH_MODE_AUTOMATIC, &has_depth);
        Own<ArConfig, ArConfig_destroy> c;
        ArConfig_create(session_, &c.p);
        ArConfig_setUpdateMode(session_, c, AR_UPDATE_MODE_LATEST_CAMERA_IMAGE); // never wait for the camera
        ArConfig_setFocusMode(session_, c, o.auto_focus ? AR_FOCUS_MODE_AUTO : AR_FOCUS_MODE_FIXED);
        ArConfig_setPlaneFindingMode(session_, c, face ? AR_PLANE_FINDING_MODE_DISABLED : static_cast<ArPlaneFindingMode>(o.planes));
        ArConfig_setAugmentedFaceMode(session_, c, face ? AR_AUGMENTED_FACE_MODE_MESH3D : AR_AUGMENTED_FACE_MODE_DISABLED);
        ArConfig_setLightEstimationMode(session_, c, static_cast<ArLightEstimationMode>(light));
        ArConfig_setDepthMode(session_, c, has_depth ? AR_DEPTH_MODE_AUTOMATIC : AR_DEPTH_MODE_DISABLED);
        const ArStatus s = ArSession_configure(session_, c);
        if (s != AR_SUCCESS) return s;
        light_ = light;
        depth_on_ = has_depth != 0;
        int f = face ? F_FACE : F_WORLD;
        if (!face && (o.planes & PLANES_HORIZONTAL)) f |= F_HORIZONTAL;
        if (!face && (o.planes & PLANES_VERTICAL)) f |= F_VERTICAL;
        if (light_ != LIGHT_OFF) f |= F_LIGHT;
        if (light_ == LIGHT_HDR) f |= F_LIGHT_HDR;
        if (depth_on_) f |= F_DEPTH;
        if (o.auto_focus) f |= F_AUTOFOCUS;
        *features = f;
        return AR_SUCCESS;
    }

    int resume_session(std::string& why) {
        if (!session_ || !session_paused_) return OK;
        const ArStatus s = ArSession_resume(session_);
        if (s != AR_SUCCESS) return code_of(s, why);
        session_paused_ = false;
        return OK;
    }

    void drop_session() {
        for (auto& a : anchors_) ArAnchor_release(a.second);
        anchors_.clear();
        for (auto& p : planes_) release_plane(p.second);
        planes_.clear();
        for (ArPlane* p : old_planes_) release_plane(p);
        old_planes_.clear();
        for (auto& f : faces_) ArTrackable_release(ArAsTrackable(f.second));
        faces_.clear();
        if (frame_) ArFrame_destroy(frame_);
        frame_ = nullptr;
        if (session_) {
            if (!session_paused_) ArSession_pause(session_); // gives the camera back now
            std::thread([](ArSession* s) { // "will take several seconds", says ARCore: not on the game's thread
                Env env;
                ArSession_destroy(s);
            }, session_).detach();
        }
        session_ = nullptr;
        session_paused_ = true;
        was_tracking_ = depth_on_ = texture_set_ = false;
        time_ = 0;
        rotation_ = -1;
        width_ = height_ = 0;
    }

    Pose read(const ArPose* p) const {
        float r[7];
        ArPose_getPoseRaw(session_, p, r);
        Pose out;
        out.p = { r[4], r[5], r[6] };
        for (int i = 0; i < 4; i++) out.q[i] = r[i];
        return out;
    }

    void read_camera(ArCamera* camera, const Options& o, FrameSnap& out) {
        ArTrackingState s = AR_TRACKING_STATE_STOPPED;
        ArCamera_getTrackingState(session_, camera, &s);
        if (s == AR_TRACKING_STATE_TRACKING) {
            out.tracking = TRACK_NORMAL;
            out.reason = WHY_NONE;
            was_tracking_ = true;
        } else {
            ArTrackingFailureReason r = AR_TRACKING_FAILURE_REASON_NONE;
            ArCamera_getTrackingFailureReason(session_, camera, &r);
            out.tracking = TRACK_NONE;
            switch (r) {
                case AR_TRACKING_FAILURE_REASON_BAD_STATE: out.reason = WHY_BAD_STATE; break;
                case AR_TRACKING_FAILURE_REASON_INSUFFICIENT_LIGHT: out.reason = WHY_LIGHT; break;
                case AR_TRACKING_FAILURE_REASON_EXCESSIVE_MOTION: out.reason = WHY_MOTION; break;
                case AR_TRACKING_FAILURE_REASON_INSUFFICIENT_FEATURES: out.reason = WHY_FEATURES; break;
                case AR_TRACKING_FAILURE_REASON_CAMERA_UNAVAILABLE: out.reason = WHY_CAMERA; break;
                default: out.reason = was_tracking_ ? WHY_RELOCALIZING : WHY_INITIALIZING; break;
            }
        }
        ArCamera_getViewMatrix(session_, camera, out.view.m);
        ArCamera_getProjectionMatrix(session_, camera, o.zn, o.zf, out.proj.m);
        const float corners[6] = { 0, 0, 1, 0, 0, 1 };
        float uv[6] = {};
        ArFrame_transformCoordinates2d(session_, frame_, AR_COORDINATES_2D_VIEW_NORMALIZED, 3, corners,
                                       AR_COORDINATES_2D_TEXTURE_NORMALIZED, uv);
        uv_ = out.uv = uv_from_corners(uv, uv + 2, uv + 4);
        Own<ArCameraIntrinsics, ArCameraIntrinsics_destroy> k;
        ArCameraIntrinsics_create(session_, &k.p);
        ArCamera_getTextureIntrinsics(session_, camera, k); // of the picture camera_render draws
        ArCameraIntrinsics_getFocalLength(session_, k, &out.intrinsics[0], &out.intrinsics[1]);
        ArCameraIntrinsics_getPrincipalPoint(session_, k, &out.intrinsics[2], &out.intrinsics[3]);
        int32_t w = 0, h = 0;
        ArCameraIntrinsics_getImageDimensions(session_, k, &w, &h);
        out.intrinsics[4] = static_cast<float>(w);
        out.intrinsics[5] = static_cast<float>(h);
    }

    void read_light(FrameSnap& out) {
        if (light_ == LIGHT_OFF) return;
        Own<ArLightEstimate, ArLightEstimate_destroy> e;
        ArLightEstimate_create(session_, &e.p);
        ArFrame_getLightEstimate(session_, frame_, e);
        ArLightEstimateState s = AR_LIGHT_ESTIMATE_STATE_NOT_VALID;
        ArLightEstimate_getState(session_, e, &s);
        if (s != AR_LIGHT_ESTIMATE_STATE_VALID) return;
        LightSnap& l = out.light;
        l.valid = true;
        if (light_ == LIGHT_HDR) {
            float d[3];
            ArLightEstimate_getEnvironmentalHdrMainLightDirection(session_, e, d); // towards the light
            ArLightEstimate_getEnvironmentalHdrMainLightIntensity(session_, e, l.main_rgb);
            l.has_direction = true;
            for (int i = 0; i < 3; i++) l.direction[i] = -d[i];
            l.sh.resize(27);
            ArLightEstimate_getEnvironmentalHdrAmbientSphericalHarmonics(session_, e, l.sh.data());
            l.intensity = 0.2126f * l.main_rgb[0] + 0.7152f * l.main_rgb[1] + 0.0722f * l.main_rgb[2];
            const float top = std::max(l.main_rgb[0], std::max(l.main_rgb[1], l.main_rgb[2]));
            for (int i = 0; i < 3; i++) l.rgb[i] = top > 0 ? l.main_rgb[i] / top : 1;
            return;
        }
        float c[4] = {};
        ArLightEstimate_getColorCorrection(session_, e, c);
        l.intensity = c[3] / MIDDLE_GREY;
        for (int i = 0; i < 3; i++) l.rgb[i] = c[i];
    }

    void read_planes(FrameSnap& out) {
        Own<ArTrackableList, ArTrackableList_destroy> list;
        ArTrackableList_create(session_, &list.p);
        ArSession_getAllTrackables(session_, AR_TRACKABLE_PLANE, list);
        int32_t n = 0;
        ArTrackableList_getSize(session_, list, &n);
        Own<ArPose, ArPose_destroy> pose;
        ArPose_create(session_, nullptr, &pose.p);
        std::set<uint64_t> seen;
        for (int32_t i = 0; i < n; i++) {
            Own<ArTrackable, ArTrackable_release> t;
            ArTrackableList_acquireItem(session_, list, i, &t.p);
            ArTrackingState s = AR_TRACKING_STATE_STOPPED;
            ArTrackable_getTrackingState(session_, t, &s);
            if (s == AR_TRACKING_STATE_STOPPED) continue;
            ArPlane* plane = ArAsPlane(t);
            const uint64_t key = reinterpret_cast<uintptr_t>(plane);
            Own<ArPlane, release_plane> into;
            ArPlane_acquireSubsumedBy(session_, plane, &into.p);
            if (into.p) {
                out.merged.emplace_back(key, reinterpret_cast<uintptr_t>(into.p));
                continue;
            }
            seen.insert(key);
            if (!planes_.count(key)) { // our reference keeps the pointer, which is the plane's identity
                planes_[key] = plane;
                t.p = nullptr;
            }
            PlaneSnap p;
            p.key = key;
            p.tracked = s == AR_TRACKING_STATE_TRACKING;
            ArPlaneType type = AR_PLANE_HORIZONTAL_UPWARD_FACING;
            ArPlane_getType(session_, plane, &type);
            p.type = type == AR_PLANE_VERTICAL ? PLANE_VERTICAL : type == AR_PLANE_HORIZONTAL_DOWNWARD_FACING ? PLANE_DOWN : PLANE_UP;
            ArPlane_getCenterPose(session_, plane, pose);
            p.pose = read(pose);
            ArPlane_getExtentX(session_, plane, &p.width);
            ArPlane_getExtentZ(session_, plane, &p.length);
            int32_t size = 0;
            ArPlane_getPolygonSize(session_, plane, &size);
            if (size > 0) {
                p.polygon.resize(static_cast<size_t>(size));
                ArPlane_getPolygon(session_, plane, p.polygon.data());
            }
            out.planes.push_back(std::move(p));
        }
        // Planes that are gone are released one frame later: their address can't come back as a new plane in the very
        // frame that reports them removed.
        for (ArPlane* p : old_planes_) release_plane(p);
        old_planes_.clear();
        for (auto it = planes_.begin(); it != planes_.end();) {
            if (seen.count(it->first)) {
                ++it;
                continue;
            }
            old_planes_.push_back(it->second);
            it = planes_.erase(it);
        }
    }

    void read_faces(FrameSnap& out) {
        Own<ArTrackableList, ArTrackableList_destroy> list;
        ArTrackableList_create(session_, &list.p);
        ArSession_getAllTrackables(session_, AR_TRACKABLE_FACE, list);
        int32_t n = 0;
        ArTrackableList_getSize(session_, list, &n);
        Own<ArPose, ArPose_destroy> pose;
        ArPose_create(session_, nullptr, &pose.p);
        std::set<uint64_t> seen;
        for (int32_t i = 0; i < n; i++) {
            Own<ArTrackable, ArTrackable_release> t;
            ArTrackableList_acquireItem(session_, list, i, &t.p);
            ArTrackingState s = AR_TRACKING_STATE_STOPPED;
            ArTrackable_getTrackingState(session_, t, &s);
            if (s == AR_TRACKING_STATE_STOPPED) continue;
            ArAugmentedFace* face = ArAsFace(t);
            FaceSnap f;
            f.key = reinterpret_cast<uintptr_t>(face);
            f.tracked = s == AR_TRACKING_STATE_TRACKING;
            ArAugmentedFace_getCenterPose(session_, face, pose);
            f.pose = read(pose);
            seen.insert(f.key);
            if (!faces_.count(f.key)) {
                faces_[f.key] = face;
                t.p = nullptr;
            }
            out.faces.push_back(f);
        }
        for (auto it = faces_.begin(); it != faces_.end();) {
            if (seen.count(it->first)) {
                ++it;
                continue;
            }
            ArTrackable_release(ArAsTrackable(it->second));
            it = faces_.erase(it);
        }
    }

    std::mutex mx_;
    Phase phase_ = Phase::Idle;
    uint64_t generation_ = 0;
    Started done_;
    std::function<void(int)> permission_done_;
    bool in_front_ = true, continue_on_resume_ = false, asked_install_ = false, paused_by_game_ = false;
    int mode_ = MODE_WORLD, light_ = LIGHT_OFF;
    Options options_;

    ArSession* session_ = nullptr;
    ArFrame* frame_ = nullptr;
    bool session_paused_ = true, was_tracking_ = false, depth_on_ = false, texture_set_ = false;
    GLuint texture_ = 0;
    int rotation_ = -1, width_ = 0, height_ = 0;
    int64_t time_ = 0;
    UvMat uv_;
    std::map<uint64_t, ArPlane*> planes_;
    std::vector<ArPlane*> old_planes_;
    std::map<uint64_t, ArAugmentedFace*> faces_;
    std::map<uint64_t, ArAnchor*> anchors_;
    uint64_t next_key_ = 1;
};

} // namespace

std::unique_ptr<Backend> make_platform_backend() { return std::make_unique<ArCore>(); }
std::unique_ptr<Backend> make_simulation() { return nullptr; }

} // namespace ar

// ---------------------------------------------------------------------------------------------------------------------
// com.kaguvagames.gmar.GMARPlatform
// ---------------------------------------------------------------------------------------------------------------------
extern "C" JNIEXPORT void JNICALL Java_com_kaguvagames_gmar_GMARPlatform_nativeInit(JNIEnv* env, jclass cls) {
    using namespace ar;
    if (platform) return;
    env->GetJavaVM(&vm);
    // a missing method leaves a Java exception pending, which GMARPlatform.attach reports
    if (!(m_activity = env->GetStaticMethodID(cls, "activity", "()Landroid/app/Activity;"))) return;
    if (!(m_status = env->GetStaticMethodID(cls, "cameraStatus", "()I"))) return;
    if (!(m_request = env->GetStaticMethodID(cls, "requestCamera", "()V"))) return;
    if (!(m_rotation = env->GetStaticMethodID(cls, "displayRotation", "()I"))) return;
    if (!(m_post = env->GetStaticMethodID(cls, "post", "(J)V"))) return;
    platform = static_cast<jclass>(env->NewGlobalRef(cls));
}
extern "C" JNIEXPORT void JNICALL Java_com_kaguvagames_gmar_GMARPlatform_nativePause(JNIEnv*, jclass) {
    if (ar::instance) ar::instance->activity_paused();
}
extern "C" JNIEXPORT void JNICALL Java_com_kaguvagames_gmar_GMARPlatform_nativeResume(JNIEnv*, jclass) {
    if (ar::instance) ar::instance->activity_resumed();
}
extern "C" JNIEXPORT void JNICALL Java_com_kaguvagames_gmar_GMARPlatform_nativePermission(JNIEnv*, jclass, jboolean granted) {
    if (ar::instance) ar::instance->permission_answer(granted == JNI_TRUE);
}
extern "C" JNIEXPORT void JNICALL Java_com_kaguvagames_gmar_GMARPlatform_nativeTask(JNIEnv*, jclass, jlong task) {
    const std::unique_ptr<std::function<void()>> t(reinterpret_cast<std::function<void()>*>(static_cast<intptr_t>(task)));
    if (t && *t) (*t)();
}

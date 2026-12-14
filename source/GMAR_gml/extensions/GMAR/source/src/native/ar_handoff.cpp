#include "ar_handoff.h"
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstring>
#include <mutex>
#include "gmcamera_frame.h"

static_assert(ar::IMAGE_NV12 == GMCAMERA_FORMAT_NV12 && ar::IMAGE_RGBA8 == GMCAMERA_FORMAT_RGBA8 &&
              ar::IMAGE_BT601 == GMCAMERA_MATRIX_BT601 && ar::IMAGE_BT709 == GMCAMERA_MATRIX_BT709, "gmcamera_frame.h changed");

namespace ar::handoff {
namespace {

struct Frame {
    RawImage img;
    uint64_t id = 0;
    int rotation = 0, facing = GMCAMERA_FACING_BACK;
    bool mirrored = false;
};

struct State {
    std::mutex mx;
    std::condition_variable cv;
    bool enabled = false;   // the game asked for it
    bool open = false;      // frames are coming: the "camera" exists for readers
    uint32_t epoch = 0;     // one per session: ids start again at 1
    uint64_t next_id = 1;
    std::shared_ptr<Frame> latest;
    int held = 0;
    int32_t source = 0;     // GMCamera's handle for "ext:ar" (game thread only)
    int source_facing = 0;
};
State& st() {
    static State* s = new State; // never destroyed: readers may still hold frames while the game closes
    return *s;
}

int32_t fill(const std::shared_ptr<Frame>& f, GMCameraFrame* out) {
    const uint32_t size = out->struct_size;
    if (size < sizeof(GMCameraFrame)) return GMCAMERA_INVALID_ARGUMENT;
    const RawImage& i = f->img;
    std::memset(out, 0, sizeof(GMCameraFrame));
    out->struct_size = size;
    out->camera = CAMERA;
    out->id = f->id;
    out->timestamp_ns = i.time_ns;
    out->width = i.width;
    out->height = i.height;
    out->format = i.format;
    out->rotation = f->rotation;
    out->mirrored = f->mirrored ? 1 : 0;
    out->facing = f->facing;
    out->matrix = i.matrix;
    out->full_range = i.full_range;
    out->plane_count = i.format == GMCAMERA_FORMAT_NV12 ? 2 : 1;
    for (int p = 0; p < out->plane_count; p++) {
        out->planes[p] = i.planes[p];
        out->strides[p] = i.strides[p];
    }
    out->native_buffer = i.native_buffer;
    out->internal_ref = new std::shared_ptr<Frame>(f);
    return GMCAMERA_OK;
}

// The lock is held
int32_t take(uint64_t after, GMCameraFrame* out) {
    State& s = st();
    if (!s.latest || s.latest->id <= after) return GMCAMERA_NO_NEW_FRAME;
    if (s.held >= s.latest->img.max_held) return GMCAMERA_TOO_MANY_HELD;
    const int32_t r = fill(s.latest, out);
    if (r == GMCAMERA_OK) s.held++;
    return r;
}

int32_t api_acquire(int32_t camera, uint64_t after, GMCameraFrame* out) {
    if (!out) return GMCAMERA_INVALID_ARGUMENT;
    State& s = st();
    std::lock_guard<std::mutex> lock(s.mx);
    if (camera != CAMERA || !s.open) return GMCAMERA_INVALID_CAMERA;
    return take(after, out);
}

int32_t api_wait(int32_t camera, uint64_t after, int32_t timeout_ms, GMCameraFrame* out) {
    if (!out) return GMCAMERA_INVALID_ARGUMENT;
    State& s = st();
    std::unique_lock<std::mutex> lock(s.mx);
    if (camera != CAMERA || !s.open) return GMCAMERA_INVALID_CAMERA;
    const uint32_t epoch = s.epoch;
    s.cv.wait_for(lock, std::chrono::milliseconds(timeout_ms < 0 ? 0 : timeout_ms),
                  [&] { return !s.open || s.epoch != epoch || (s.latest && s.latest->id > after); });
    if (!s.open || s.epoch != epoch) return GMCAMERA_INVALID_CAMERA;
    const int32_t r = take(after, out);
    return r == GMCAMERA_NO_NEW_FRAME ? GMCAMERA_TIMEOUT : r;
}

void api_release(GMCameraFrame* f) {
    if (!f || !f->internal_ref) return;
    delete static_cast<std::shared_ptr<Frame>*>(f->internal_ref);
    f->internal_ref = nullptr;
    f->native_buffer = nullptr;
    for (auto& p : f->planes) p = nullptr;
    State& s = st();
    std::lock_guard<std::mutex> lock(s.mx);
    if (s.held > 0) s.held--;
}

inline uint8_t clamp8(float v) { return static_cast<uint8_t>(v < 0 ? 0 : v > 255 ? 255 : v + 0.5f); }

int64_t api_convert(const GMCameraFrame* f, int32_t mirror, uint8_t* out, int64_t capacity) {
    if (!f || !f->planes[0]) return GMCAMERA_INVALID_ARGUMENT;
    const int w = f->width, h = f->height, rot = f->rotation;
    const bool turned = rot == 90 || rot == 270;
    const int uw = turned ? h : w, uh = turned ? w : h;
    const int64_t need = int64_t(uw) * uh * 4;
    if (!out || capacity < need) return need;
    const bool m709 = f->matrix == GMCAMERA_MATRIX_BT709;
    const float rv = m709 ? 1.5748f : 1.402f, gu = m709 ? 0.187324f : 0.344136f, gv = m709 ? 0.468124f : 0.714136f,
                bu = m709 ? 1.8556f : 1.772f;
    const float ys = f->full_range ? 1.0f : 255.0f / 219.0f, cs = f->full_range ? 1.0f : 255.0f / 224.0f,
                yo = f->full_range ? 0.0f : 16.0f;
    for (int y = 0; y < uh; y++) {
        for (int x = 0; x < uw; x++) {
            const int ux = mirror ? uw - 1 - x : x;
            int sx, sy; // where this upright pixel is stored
            switch (rot) {
                case 90: sx = y; sy = h - 1 - ux; break;
                case 180: sx = w - 1 - ux; sy = h - 1 - y; break;
                case 270: sx = w - 1 - y; sy = ux; break;
                default: sx = ux; sy = y; break;
            }
            uint8_t* d = out + (int64_t(y) * uw + x) * 4;
            if (f->format == GMCAMERA_FORMAT_RGBA8) {
                std::memcpy(d, f->planes[0] + int64_t(sy) * f->strides[0] + sx * 4, 4);
                continue;
            }
            const float luma = (float(f->planes[0][int64_t(sy) * f->strides[0] + sx]) - yo) * ys;
            const uint8_t* c = f->planes[1] + int64_t(sy / 2) * f->strides[1] + (sx / 2) * 2;
            const float cb = (float(c[0]) - 128.0f) * cs, cr = (float(c[1]) - 128.0f) * cs;
            d[0] = clamp8(luma + rv * cr);
            d[1] = clamp8(luma - gu * cb - gv * cr);
            d[2] = clamp8(luma + bu * cb);
            d[3] = 255;
        }
    }
    return need;
}

int32_t api_open_cameras(int32_t* out, int32_t capacity) {
    State& s = st();
    std::lock_guard<std::mutex> lock(s.mx);
    if (!s.open) return 0;
    if (out && capacity > 0) out[0] = CAMERA;
    return 1;
}

// GMAR takes no frames from others: that is GMCamera's job
int32_t api_source_create(const char*, const char*, int32_t, int32_t, int32_t, int32_t) { return GMCAMERA_INVALID_ARGUMENT; }
int32_t api_source_push(int32_t, const GMCameraSourceFrame*) { return GMCAMERA_INVALID_ARGUMENT; }
void api_source_destroy(int32_t) {}

const GMCameraFrameAPI API = { sizeof(GMCameraFrameAPI), GMCAMERA_FRAME_API_VERSION, api_acquire, api_wait, api_release,
                               api_convert, api_open_cameras, api_source_create, api_source_push, api_source_destroy };

void unpublish(State& s) {
    if (s.source <= 0) return;
    if (const GMCameraFrameAPI* cam = gmcamera_find_frame_api()) cam->source_destroy(s.source);
    s.source = 0;
}

void close(State& s) {
    {
        std::lock_guard<std::mutex> lock(s.mx);
        s.open = false;
        s.latest.reset();
    }
    s.cv.notify_all();
    unpublish(s);
}

void publish(State& s, const Frame& f) {
    const GMCameraFrameAPI* cam = gmcamera_find_frame_api();
    if (!cam) return;
    const RawImage& i = f.img;
    if (s.source > 0 && s.source_facing != f.facing) unpublish(s);
    if (s.source <= 0) {
        s.source = cam->source_create("ar", "AR camera", f.facing, i.width, i.height, 60);
        s.source_facing = f.facing;
        if (s.source <= 0) return;
    }
    GMCameraSourceFrame p;
    std::memset(&p, 0, sizeof(p));
    p.struct_size = sizeof(p);
    p.width = i.width;
    p.height = i.height;
    p.format = i.format;
    p.rotation = f.rotation;
    p.matrix = i.matrix;
    p.full_range = i.full_range;
    p.timestamp_ns = i.time_ns;
    for (int k = 0; k < 2; k++) {
        p.planes[k] = i.planes[k];
        p.strides[k] = i.strides[k];
    }
    cam->source_push(s.source, &p);
}

} // namespace

void set_enabled(bool on) {
    State& s = st();
    {
        std::lock_guard<std::mutex> lock(s.mx);
        if (s.enabled == on) return;
        s.enabled = on;
    }
    if (!on) close(s);
}

int state() {
    State& s = st();
    std::lock_guard<std::mutex> lock(s.mx);
    return !s.enabled ? 0 : s.source > 0 ? 2 : 1;
}

void on_frame(Backend& backend, const FrameSnap& frame, int mode) {
    State& s = st();
    {
        std::lock_guard<std::mutex> lock(s.mx);
        if (!s.enabled) return;
    }
    auto f = std::make_shared<Frame>();
    if (!backend.raw_image(f->img)) return;
    f->rotation = uv_rotation(frame.uv, &f->mirrored);
    f->facing = mode == MODE_FACE ? GMCAMERA_FACING_FRONT : GMCAMERA_FACING_BACK;
    std::shared_ptr<Frame> old; // freed after the lock
    {
        std::lock_guard<std::mutex> lock(s.mx);
        if (!s.open) {
            s.open = true;
            s.epoch++;
            s.next_id = 1;
        }
        f->id = s.next_id++;
        old = std::move(s.latest);
        s.latest = f;
    }
    s.cv.notify_all();
    publish(s, *f);
}

void on_session_end() { close(st()); }

} // namespace ar::handoff

#if defined(_WIN32)
extern "C" __declspec(dllexport) const GMCameraFrameAPI* gmar_get_frame_api(uint32_t version)
#else
extern "C" __attribute__((visibility("default"), used)) const GMCameraFrameAPI* gmar_get_frame_api(uint32_t version)
#endif
{
    return version >= 1 && version <= GMCAMERA_FRAME_API_VERSION ? &ar::handoff::API : nullptr;
}

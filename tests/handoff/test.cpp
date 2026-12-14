// The camera hand-off (gmar_get_frame_api and the "ext:ar" camera of GMCamera) with the simulated room's frames, without
// GameMaker. A stand-in for GMCamera records what GMAR publishes.      bash tests/handoff/run.sh   (macOS)
#include <atomic>
#include <cstdio>
#include <cstring>
#include <thread>
#include "native/ar_backend.h"
#include "native/ar_handoff.h"
#include "gmcamera_frame.h"

static int passed = 0, failed = 0;
static void check(bool ok, const char* what) { (ok ? passed : failed)++; printf("%s %s\n", ok ? "PASS" : "FAIL", what); }

ar::Simulation& ar::simulation() { static ar::Simulation s; return s; } // lives in GMAR_native.cpp

// ---- a stand-in for GMCamera ----
static int created = 0, pushed = 0, destroyed = 0, created_facing = 0;
static std::string created_id;
static GMCameraSourceFrame last_push;
static int32_t fake_create(const char* id, const char*, int32_t facing, int32_t, int32_t, int32_t) { created++; created_id = id; created_facing = facing; return 70 + created; }
static int32_t fake_push(int32_t source, const GMCameraSourceFrame* f) { if (source != 70 + created || !f->planes[0]) return -1; pushed++; last_push = *f; return 0; }
static void fake_destroy(int32_t source) { if (source == 70 + created) destroyed++; }
static const GMCameraFrameAPI FAKE = { sizeof(GMCameraFrameAPI), 1, nullptr, nullptr, nullptr, nullptr, nullptr, fake_create, fake_push, fake_destroy };
extern "C" __attribute__((visibility("default"), used)) const GMCameraFrameAPI* gmcamera_get_frame_api(uint32_t) { return &FAKE; }

extern "C" const GMCameraFrameAPI* gmar_get_frame_api(uint32_t);

int main() {
    const GMCameraFrameAPI* api = gmar_get_frame_api(1);
    check(api && api->version == 1 && api->struct_size == sizeof(GMCameraFrameAPI), "gmar_get_frame_api(1)");
    check(!gmar_get_frame_api(99), "no such version");
    std::unique_ptr<ar::Backend> b = std::unique_ptr<ar::Backend>(ar::make_simulation());
    ar::Options o;
    b->start(ar::MODE_WORLD, o, [](int, const std::string&, int) {});
    auto frame = [&](int w, int h, int mode) { ar::FrameSnap f; b->update(w, h, o, f); ar::handoff::on_frame(*b, f, mode); };
    GMCameraFrame f; f.struct_size = sizeof(f);
    int32_t cam = 0;
    frame(640, 480, ar::MODE_WORLD);
    check(ar::handoff::state() == 0 && api->open_cameras(&cam, 1) == 0, "off: no camera");
    ar::handoff::set_enabled(true);
    check(ar::handoff::state() == 1 && api->acquire_latest(1, 0, &f) == GMCAMERA_INVALID_CAMERA, "on, but no frame yet");
    frame(640, 480, ar::MODE_WORLD);
    check(api->open_cameras(&cam, 1) == 1 && cam == 1, "open_cameras");
    check(api->acquire_latest(cam, 0, &f) == GMCAMERA_OK && f.id == 1, "acquire_latest");
    check(f.width == 320 && f.height == 240 && f.format == GMCAMERA_FORMAT_RGBA8 && f.plane_count == 1 && f.strides[0] == 320 * 4, "size and format");
    check(f.rotation == 0 && f.mirrored == 0 && f.facing == GMCAMERA_FACING_BACK, "landscape: no rotation");
    check(api->acquire_latest(cam, f.id, &f) == GMCAMERA_NO_NEW_FRAME, "nothing newer");
    api->release(&f); api->release(&f);
    check(!f.planes[0], "released (twice is harmless)");
    frame(480, 640, ar::MODE_WORLD);
    f.struct_size = sizeof(f);
    check(api->acquire_latest(cam, 1, &f) == GMCAMERA_OK && f.id == 2, "the next frame");
    check(f.rotation == 90 || f.rotation == 270, "portrait: turned");
    { // upright conversion = what the game sees through the uv matrix
        std::vector<uint8_t> up(240 * 320 * 4), seen(240 * 320 * 4);
        check(api->convert_rgba_upright(&f, 0, nullptr, 0) == 240 * 320 * 4, "convert: asks for the size");
        check(api->convert_rgba_upright(&f, 0, up.data(), (int64_t)up.size()) == (int64_t)up.size() && b->camera_read(seen.data(), 240, 320) && up == seen, "convert: upright like ar_camera_draw");
    }
    GMCameraFrame held[10]; int n = 0;
    for (; n < 10; n++) { held[n].struct_size = sizeof(GMCameraFrame); if (api->acquire_latest(cam, 0, &held[n]) != GMCAMERA_OK) break; }
    check(n == 7, "at most 8 frames held"); // and f
    for (int i = 0; i < n; i++) api->release(&held[i]);
    GMCameraFrame small; small.struct_size = 8;
    check(api->acquire_latest(cam, 0, &small) == GMCAMERA_INVALID_ARGUMENT, "wrong struct_size");
    check(api->acquire_latest(5, 0, &small) == GMCAMERA_INVALID_CAMERA, "wrong camera");
    GMCameraFrame w; w.struct_size = sizeof(w);
    check(api->wait_frame(cam, 2, 30, &w) == GMCAMERA_TIMEOUT, "wait_frame: timeout");
    std::atomic<int> result{ 99 };
    std::thread t([&] { GMCameraFrame x; x.struct_size = sizeof(x); result = api->wait_frame(cam, 2, 3000, &x); if (result == 0) api->release(&x); });
    std::this_thread::sleep_for(std::chrono::milliseconds(60));
    frame(480, 640, ar::MODE_WORLD);
    t.join();
    check(result == GMCAMERA_OK, "wait_frame: woken by a new frame");
    check(created == 1 && created_id == "ar" && created_facing == GMCAMERA_FACING_BACK && pushed == 3, "published in GMCamera: every frame");
    check(last_push.width == 320 && last_push.rotation == f.rotation && last_push.timestamp_ns > 0, "with size, rotation and time");
    check(ar::handoff::state() == 2, "state: published");
    std::thread t2([&] { GMCameraFrame x; x.struct_size = sizeof(x); result = api->wait_frame(cam, 1000, 3000, &x); });
    std::this_thread::sleep_for(std::chrono::milliseconds(60));
    const auto t0 = std::chrono::steady_clock::now();
    ar::handoff::on_session_end();
    t2.join();
    check(result == GMCAMERA_INVALID_CAMERA && std::chrono::steady_clock::now() - t0 < std::chrono::seconds(1), "the session's end wakes a waiting thread");
    check(destroyed == 1, "and takes the camera out of GMCamera");
    check(f.planes[0] && f.planes[0][3] == 255, "a held frame stays readable after the end");
    api->release(&f);
    frame(640, 480, ar::MODE_FACE);
    f.struct_size = sizeof(f);
    check(api->acquire_latest(cam, 0, &f) == GMCAMERA_OK && f.id == 1 && f.facing == GMCAMERA_FACING_FRONT, "the next session starts at 1, front camera");
    api->release(&f);
    ar::handoff::set_enabled(false);
    check(ar::handoff::state() == 0 && api->open_cameras(nullptr, 0) == 0 && destroyed == 2, "switched off");
    printf("RESULT %d passed, %d failed\n", passed, failed);
    return failed ? 1 : 0;
}

// Gives the raw AR camera frames to other native extensions, in GMCamera's frame format (include/gmcamera_frame.h,
// copied unchanged from GMCamera). Two ways, on at the same time: gmar_get_frame_api() (exported, works without
// GMCamera) and GMCamera's own source API (the AR camera shows up in GMCamera as "ext:ar"). See docs/FRAME_HANDOFF.md.
#pragma once
#include "ar_backend.h"

namespace ar::handoff {

constexpr int32_t CAMERA = 1; // the only camera handle gmar_get_frame_api()'s functions know

void set_enabled(bool on);
int state(); // 0 off, 1 on, 2 on and published in GMCamera
void on_frame(Backend& backend, const FrameSnap& frame, int mode); // game thread, after a new frame
void on_session_end();

} // namespace ar::handoff

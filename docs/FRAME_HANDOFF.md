# Camera frames for other extensions

ARKit and ARCore own the camera while they run, so another extension (GMMediaPipe, a barcode reader...) can't open it.
GMAR offers its frames instead, in the same C structures as GMCamera. An extension that reads GMCamera's frames
already reads GMAR's with one more line.

## In the game

```gml
ar_frames_set_enabled(true);    // off by default: on Android it costs a copy of every frame
ar_frames_get_state();          // 0 off, 1 on, 2 on and published in GMCamera as the camera "ext:ar"
```

## In the other extension

Copy [`gmcamera_frame.h`](../source/GMAR_gml/extensions/GMAR/source/src/include/gmcamera_frame.h) (the unchanged file
of GMCamera). There are two ways in, and both work at the same time:

1. **With GMCamera in the game**, the AR camera is one more GMCamera camera: the game opens the device `ext:ar` and passes
   its handle on. Nothing to change in the reader.
2. **Without GMCamera**, ask GMAR for the same function table. It exports

```c
const GMCameraFrameAPI* gmar_get_frame_api(uint32_t version);   // version 1
```

| Platform | How to find it at run time |
|---|---|
| iOS | `dlsym(RTLD_DEFAULT, "gmar_get_frame_api")` (linked into the game) |
| Android | `dlopen("libGMAR.so", RTLD_NOW \| RTLD_NOLOAD)`, then `dlsym` |
| macOS | find the loaded image `libGMAR.dylib`, as `gmcamera_find_frame_api` does for GMCamera's |
| Windows | `GetModuleHandle("GMAR.dll")`, then `GetProcAddress` |

```c
int32_t camera;
GMCameraFrame f; f.struct_size = sizeof(f);
if (api->open_cameras(&camera, 1) == 1 && api->acquire_latest(camera, last_id, &f) == GMCAMERA_OK) {
    /* f.planes, f.strides, f.width, f.height, f.rotation... */
    last_id = f.id;
    api->release(&f);
}
```

## Rules

- The only camera handle is the one `open_cameras` gives. It is there from the first AR frame until the session ends;
  then every call answers `GMCAMERA_INVALID_CAMERA`. Ids start again at 1 with the next session.
- Every function can be called from any thread. `wait_frame` sleeps: only on a thread of your own.
- Release frames soon. On iOS at most **3** can be held at once (`GMCAMERA_TOO_MANY_HELD`), because they are ARKit's own
  buffers and it stops when too many are kept. The other limit is 8.
- `source_create` and `source_push` are GMCamera's job: GMAR's answer `GMCAMERA_INVALID_ARGUMENT`.

## What is in a frame

| | iOS | Android | Simulated room |
|---|---|---|---|
| Format | NV12, BT.601, full range | NV12, BT.601, full range (copied) | RGBA8 |
| Size | ARKit's video format, for example 1920 x 1440 | the CPU image, usually 640 x 480 | 320 x 240 |
| `native_buffer` | the `CVPixelBufferRef` | NULL | NULL |

`rotation` turns the picture upright for how the AR view is held, and `mirrored` is 1 with the front camera when the AR
view shows it flipped. `timestamp_ns` is the AR frame's own time, so results can be matched with `ar_frame_get_time()`.

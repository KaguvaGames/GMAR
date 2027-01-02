# GMAR

Augmented reality for GameMaker: **ARKit** on iOS and **ARCore** on Android behind one `ar_*` API. The camera image as
your game's background, a camera that follows the phone, real surfaces, hit tests, anchors, light, occlusion and faces.

![A tiny island on a table, in the simulated room: the first page of the demo](docs/pictures/world.jpg)

- **World tracking** with clear states and reasons ("move more slowly", "more light")
- **Planes**: floors, tables, ceilings, walls, with their outlines, as events and as data
- **Hit tests and anchors**: tap the floor, put something there, and it stays there
- **Camera image and matrices** ready for GameMaker: `ar_camera_draw()` and `ar_views_apply()`
- **Light estimate**, **depth** and a ready **occlusion** shader
- **Faces** with their mesh, and blend shapes on iOS
- **A simulated room** on Windows, macOS and Linux, to build and test an AR game without a phone
- **The camera's frames for other native extensions** (GMMediaPipe...), in GMCamera's format

```gml
// Create
ar_session_request(ArMode.World, { plane_detection: ArPlaneDetection.Both }, function(_r)
{
    if (!_r.success) show_debug_message(_r.error);
});
anchor = 0;

// Step
ar_frame_update();
ar_views_apply();
if (device_mouse_check_button_pressed(0, mb_left))
{
    var _x = device_mouse_x_to_gui(0) / display_get_gui_width() * surface_get_width(application_surface);
    var _y = device_mouse_y_to_gui(0) / display_get_gui_height() * surface_get_height(application_surface);
    if (ar_hit_test(_x, _y) > 0) anchor = ar_anchor_create_from_hit_test();
}

// Draw
ar_camera_draw();
if (anchor > 0 && ar_anchor_is_tracked(anchor))
{
    matrix_set(matrix_world, ar_anchor_get_matrix(anchor));   // metres, +Y up, the model's front towards the player
    vertex_submit(model, pr_trianglelist, -1);
    matrix_set(matrix_world, matrix_build_identity());
}

// Clean Up
ar_session_end();
```

**Documentation:** [docs/GMAR.md](docs/GMAR.md) has every function, the coordinates, and the iOS and Android set-up.
[docs/FRAME_HANDOFF.md](docs/FRAME_HANDOFF.md) is for writers of other extensions.

## When to use it

**A good choice for:**

- Games that place characters or objects on the player's real floor or table and keep them there.
- One set of functions for iPhone (ARKit) and Android (ARCore).
- Building an AR game at your desk: Windows and macOS have a simulated room, so you need the phone only later.

**Better with something else:**

- AR in a web page: this doesn't work in HTML5, so use GMWebXR on browsers that support it.
- Only the camera picture behind your game: GMCamera is simpler and doesn't need a phone that supports AR.
- Playing with hands or the whole body: GMMediaPipe finds them in the camera picture, while GMAR only follows faces.

## Platforms

| Platform | AR | Needs |
|---|---|---|
| iOS | ARKit | iOS 13, A9 chip; faces: TrueDepth camera or A12; full depth: LiDAR |
| Android | ARCore 1.58.0 | Android 7 (API 24), [a certified device](https://developers.google.com/ar/devices), Google Play Services for AR |
| Windows, macOS, Linux | simulated room only | `ar_simulation_set_enabled(true)`; else every request answers `NotSupported` |
| HTML5 | none: every call answers `NotSupported` | use GMWebXR in the browser |

## State of version 1.0.0

Checked on 2026-12-11 with GameMaker runtime 2024.14.4.268.

| Platform | Checked | Not checked |
|---|---|---|
| Windows | Autotest 342 of 342 on the simulated room, demo pictures looked at (2027-01-01) | |
| macOS | The same: 342 of 342 (2027-01-01). Frame hand-off 27 of 27 with the address and undefined-behaviour sanitizers | |
| HTML5 | Autotest 67 of 67 in headless Edge: everything answers `NotSupported`; the demo pages open and say so (2027-01-01) | |
| iOS | On a real iPhone 13 (iOS 27.2), by hand (2026-12-13): placing objects, surfaces, the measuring tape and the face mask work. Self-test with the real camera (2026-12-22): 156 of 159; ARKit starts, takes the camera answer and tracks normally after 2.4 s with up to 41 feature points, then its own picture went dark (light 0.00), so no plane in the 20 s room check. Two more runs that day were dark from the first frame, with no interruption or camera error logged. Right after, by hand on the Place objects page (2026-12-22), the user placed a cube, a robot and a tree, walked away and came back: they stayed where they were placed. The self-test asks ARKit for exactly the same set-up, but its screen showed only text, so nobody could see where the lens pointed; its room check now shows the live camera picture. In the simulator, drawing the camera image: 64 of 64 | Depth and occlusion (need LiDAR), an iPad, iOS before 27 |
| Android | On a real Pixel 9 (2026-12-22), the first ARCore run: self-test 158 of 159. The camera permission, the session, ARCore's tracking (Normal 1.5 s after the start and for all of the 20 s room check), the camera image drawn into GameMaker, light (direction and colour), depth, pause, resume and configure all work. No feature point or plane in 20 s, most likely because the phone hardly moved (it may have stayed on its charger); the test now logs how far the phone travelled. By hand on the Place objects page (2026-12-22, demo 3a7580f) the user's verdict was "works" (no details given). Libraries for arm64-v8a, armeabi-v7a and x86_64; 16 KB pages; ARCore `optional`; minimum SDK 24 | Details of the by-hand check (what was seen of planes and placing was not reported), the measuring tape on ARCore, the Google Play Services for AR install screen, other Android phones |
| Linux | Self-test and demo with the simulated room, on Ubuntu 24.04 in a virtual machine: 342 passed, 0 failed, demo pictures looked at (2027-01-01) | |

**ARKit and ARCore both work on real phones by hand.** [TESTING.md](TESTING.md) is the full list to go through.

## Install

1. Import the extensions `ExtensionCore` and `GMAR`, the scripts `GMAR_API`, `GMAR_Tools`, `ExtensionCore_api` and
   `ExtensionCore_exports`, and the shader `shd_ar_occlude` into your project
2. Android: set **Minimum SDK** to 24 or more
3. iOS: write your own text in GMAR's option **Camera text**

## Build from source

`source/GMAR_gml` is the GameMaker project with the demo. Its pages:

| Page | What it shows |
|---|---|
| A world on your table | A small island with a village, a windmill and a lighthouse grows on the first table it finds |
| A dragon in your room | A dragon flies through the room and behind what stands in it: the depth hides it. Tap a place: it goes there and breathes fire |
| Somebody behind your wall | Tap a wall: it breaks open, and somebody looks in from the valley behind it |
| Place objects | Tap any surface that AR found. The things stand in the light of the room |
| Measuring tape | Tap two ends. Centimetres or inches |
| Masks for your face | The front camera: three masks and the mesh of the face |

On a computer the room, and the person of the masks page, are drawn by the demo: look with the right mouse button, walk with W A S D, and go down and up with Q and E. The dragon,
the wall and the new looks of the other pages have not been tried on a phone yet. The models come out of formulas
(`python tools/make_models.py`). The native code is in `extensions/GMAR/source`: one C++ core
(`src/native`) and a small backend per system (`src/ios`, `src/android`, `src/sim`).

| What | Command |
|---|---|
| Glue code, after a change of `spec.gmidl` | `bash tools/extgen_on_mac.sh` (runs [extgen](https://github.com/YoYoGames), then `tools/sync_yy.py`) |
| `GMAR.dll` | `tools\windows\build.ps1` |
| `libGMAR.dylib` | `bash tools/mac/run_mac.sh` (and runs the autotest) |
| iOS `GMAR.zip` | `bash tools/mac/ios_build.sh` |
| iOS `GMARMemory.zip` | `bash tools/mac/build_memory_framework.sh` |
| Android `libGMAR.so` | `python tools/android/fetch_arcore.py`, then `bash tools/android/build_native.sh` |
| `libGMAR.so` for Linux | `cmake --preset linux-clang-x64-release && cmake --build --preset linux-clang-x64-release` |
| Demo resources (.yy, .yyp) | `python tools/make_demo_yy.py` |

`GMAR.yy`'s permissions, frameworks, manifest and Info.plist entries are written by `tools/sync_yy.py`: change them there.

**GMARMemory.framework** (iOS) goes into the app beside GMAR. GameMaker's iOS runner replaces C++'s `new` and `delete`, for
Apple's libraries too, and ARKit crashes with them; this small framework gives the system versions that work
(`tools/mac/ar_memory_framework.cpp`). Keep it, and GMAR's linker flags, in your project.

## Support

GMAR is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

GMAR: free to use, also in games you sell. Your game's credits must say "Uses GMAR by Kaguva". See [LICENSE](LICENSE).
ARCore's library is Google's (Apache 2.0 and the ARCore Additional Terms of Service) and
is not in this repository: Gradle and `fetch_arcore.py` download it from Google.

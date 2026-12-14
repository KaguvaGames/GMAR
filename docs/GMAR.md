# GMAR reference

Everything here is a GML function of the script `GMAR_Tools`. Functions that start with `__ar_` are internal.

- [Start a session](#start-a-session)
- [A frame, step by step](#a-frame-step-by-step)
- [Coordinates](#coordinates)
- [Functions](#functions)
- [Options, errors and events](#options-errors-and-events)
- [iOS set-up](#ios-set-up)
- [Android set-up](#android-set-up)
- [The simulated room](#the-simulated-room)
- [ARKit and ARCore differences](#arkit-and-arcore-differences)
- [Coming from GMWebXR](#coming-from-gmwebxr)

## Start a session

```gml
// Create
ar_set_event_callback(function(_e)
{
    if (_e.type == ArEventType.SessionError || _e.type == ArEventType.SessionEnded) show_debug_message(_e.message);
});
ar_session_request(ArMode.World, { plane_detection: ArPlaneDetection.Horizontal, depth_mode: ArDepthMode.Auto }, function(_r)
{
    if (!_r.success) show_debug_message($"no AR ({_r.code}): {_r.error}");
});
```

`ar_session_request` does the whole start: it asks for the camera, on Android it has Google Play Services for AR
installed or updated when that is needed, and then it opens the session. Its callback answers exactly once.

Every callback (requests and events) arrives between two steps, never inside the call. An event from a room's last frame
can arrive in the next room, so bind callbacks to a persistent object or a struct, not to an instance that can be gone.

To show or hide an AR button before that, ask `ar_is_session_supported(ArMode.World, callback)`.

## A frame, step by step

```gml
// Step
ar_frame_update();      // take the newest camera frame
ar_views_apply();       // view 0 becomes the phone's camera

// Draw
ar_camera_draw();       // the camera image, behind everything
if (!ar_viewer_is_tracked()) exit;   // the phone doesn't know where it is now
gpu_set_ztestenable(true);
gpu_set_zwriteenable(true);
var _occluded = ar_occlusion_begin();               // real things hide virtual ones, where the device has depth
matrix_set(matrix_world, ar_anchor_get_matrix(anchor));
vertex_submit(model, pr_trianglelist, texture);     // a model in metres, standing on y = 0
matrix_set(matrix_world, matrix_build_identity());
if (_occluded) ar_occlusion_end();
gpu_set_zwriteenable(false);
gpu_set_ztestenable(false);

// Placing something where the player taps
if (ar_hit_test(_x, _y) > 0) anchor = ar_anchor_create_from_hit_test(0);
```

The AR view is the application surface unless you give `ar_frame_update` another size. Make that surface as big as the
screen (the demo's `obj_ar_app` does it), or the camera image is stretched. To draw AR into a surface of your own, call
`ar_frame_update(width, height)` with its size, then `surface_set_target`, `ar_camera_draw`,
`camera_apply(ar_view_get_camera())`, and draw.

Positions on the screen (`ar_hit_test`, `ar_screen_to_ray`, `ar_world_to_screen`, `ar_depth_get`) are pixels of the AR
view. From GUI coordinates: `x / display_get_gui_width() * surface_get_width(application_surface)`.

## Coordinates

The world is in **metres**, right-handed: **+X right, +Y up, -Z forward**. +Y is always against gravity; the origin and the
direction of -Z are where the phone was and looked when the session started. ARKit, ARCore and GMWebXR use the same
space, and GMAR never converts it.

| Thing | Axes |
|---|---|
| Camera (`ar_viewer_*`) | looks along its -Z, +Y is up on the screen as the player holds it |
| Plane | origin in its centre, **+Y is the surface normal**; `polygon` is x, z pairs around it, `width` along x, `length` along z |
| Hit result | origin on the surface, **+Y is the normal, +Z points back towards the player** |
| Face | origin in the head, +Y up, **+Z out of the face** |

- Matrices are GameMaker's 16-element arrays for `matrix_set`, `camera_set_view_mat` and `camera_set_proj_mat`: the
  translation is in elements 12, 13 and 14.
- The projection matrix is already in the clip space GameMaker uses on that platform (depth 0 to 1). It comes from the
  phone's lens and the shape of the AR view, so virtual things cover the right pixels.
- Orientations are quaternions `[x, y, z, w]`, positions `[x, y, z]`. `ar_matrix_from_pose(position, orientation, scale)`
  makes a world matrix.
- In this space GameMaker's 2D functions draw mirrored (their y grows down). Draw with vertex buffers.
- A model made for GameMaker's usual z-up space needs a turn of -90 degrees around X.

**Anchors move.** While the system learns the room it corrects every position, so ask for an anchor's matrix every frame
and don't keep coordinates of your own for longer than a moment.

## Functions

### Support and permission

| Function | What it does |
|---|---|
| `ar_is_available()` | Quick yes or no. On Android it can be false in the first moments |
| `ar_is_session_supported(mode, callback)` | The real answer: `{ success, code, error, mode, supported, needs_install }` |
| `ar_camera_permission_status()` | `ArPermission` |
| `ar_camera_permission_request(callback)` | Optional: asks for the camera before a session does. `{ success, code, error, status }` |
| `ar_get_version()`, `ar_last_error()` | Text for logs |

### Session

| Function | What it does |
|---|---|
| `ar_session_request(mode, [options], [callback])` | Starts AR. The callback gets `{ success, code, error, mode, features }` |
| `ar_session_configure(options)` | Changes only the options you give. `reset: true` forgets all planes and anchors |
| `ar_session_pause()`, `ar_session_resume()` | Stops and starts the camera. In the background this happens by itself |
| `ar_session_end()` | Closes the session and frees the camera |
| `ar_session_get_state()`, `ar_session_is_active()`, `ar_session_is_requesting()`, `ar_session_get_mode()` | |
| `ar_session_get_features()`, `ar_session_has_feature(feature)` | What this session really does on this device |
| `ar_set_event_callback(callback)` | One callback for all events, `undefined` for none. Up to 64 earlier events wait for the first one |

### Frame, camera pose and drawing

| Function | What it does |
|---|---|
| `ar_frame_update([width], [height])` | Once a step. True when there is a new camera frame |
| `ar_frame_exists()`, `ar_frame_get_id()`, `ar_frame_get_time()` | |
| `ar_tracking_get_state()`, `ar_tracking_get_reason()` | How well the phone knows where it is, and why not better |
| `ar_viewer_is_tracked()` | False: don't draw the world |
| `ar_viewer_get_matrix()`, `_position()`, `_orientation()`, `_forward()` | The camera in the world |
| `ar_view_get_view_matrix()`, `ar_view_get_projection_matrix()`, `ar_view_get_camera()`, `ar_view_get_count()` | For drawing |
| `ar_views_apply()` | Sets view 0 to the AR camera. Returns 0 while there is no pose |
| `ar_camera_draw()` | Draws the camera image over the whole view |
| `ar_camera_get_surface()` | The same image as a surface, for effects. Draw event only; don't free it |
| `ar_camera_get_intrinsics()` | `{ fx, fy, cx, cy, width, height }` of the stored camera image |
| `ar_screen_to_ray(x, y)` | `{ origin, direction }` |
| `ar_world_to_screen(x, y, z)` | `[x, y, distance]`, or undefined behind the camera |
| `ar_matrix_from_pose(position, orientation, [scale])` | |

### Planes

| Function | What it does |
|---|---|
| `ar_plane_get_list()`, `ar_plane_exists(plane)` | |
| `ar_plane_get(plane)` | `{ plane, type, label, tracked, width, length, revision, pose, polygon }`. `revision` grows when it changes: rebuild a mesh only then |
| `ar_plane_get_matrix(plane)`, `_position`, `_orientation` | |

Planes arrive as `PlaneAdded`, `PlaneUpdated` and `PlaneRemoved` events too. When two turn out to be one surface, one is
removed and its event's `value` is the plane it went into.

### Hit tests

| Function | What it does |
|---|---|
| `ar_hit_test(x, y, [filter])` | What is at this point of the view. Returns how many results, nearest first |
| `ar_hit_test_ray(origin, direction, [filter])` | The same along a ray in the world |
| `ar_hit_test_get_result(index)` | `{ type, distance, plane, pose }` |
| `ar_hit_test_get_result_matrix(index)`, `_position`, `_orientation` | |

Results last until the next hit test or frame. Filters (`ArHitFilter`, add them up): `PlanePolygon` (inside a plane's
outline), `PlaneBounds` (its rectangle), `PlaneInfinite` (anywhere on its surface), `Estimated` (a surface guessed from
feature points or depth, works before planes are found). The default is `PlanePolygon | Estimated`.

### Anchors

| Function | What it does |
|---|---|
| `ar_anchor_create_from_hit_test([index])` | Best for placing things. Returns a handle > 0 or an `ArError` |
| `ar_anchor_create(position, orientation)` | Anywhere |
| `ar_anchor_get_matrix(anchor)`, `_position`, `_orientation` | undefined for an unknown anchor |
| `ar_anchor_is_tracked(anchor)` | False: its place isn't known now, hide what stands on it |
| `ar_anchor_exists(anchor)`, `ar_anchor_get_list()`, `ar_anchor_destroy(anchor)` | Destroy what you don't need: each one costs time |

### Light

`ar_light_get()` returns `{ valid, intensity, temperature, red, green, blue, has_direction, direction_x/y/z,
main_red/green/blue, harmonics }`. `intensity` 1 is a normally lit room; multiply your colours with `intensity` and
`red`, `green`, `blue`. The direction is where the light shines to. `harmonics` are 27 numbers, 9 each for red, green and
blue. The direction and harmonics come with `ArLightMode.Hdr` on Android, and on iOS only in face sessions.

### Depth and occlusion

| Function | What it does |
|---|---|
| `ar_occlusion_begin([tolerance])`, `ar_occlusion_end()` | Between them, real things hide what you draw. Uses the shader `shd_ar_occlude` |
| `ar_depth_is_available()` | Depth comes a moment after the start. On ARCore the phone has to move first |
| `ar_depth_get(x, y)` | Metres from the camera's plane, 0 = unknown |
| `ar_depth_get_surface()` | For your own shaders: millimetres = red * 256 + green, blue 255 = known. Draw without interpolation |

`shd_ar_occlude` draws vertices with position, colour and texture coordinate. For another vertex format, or to use your
own shader, copy its function `ar_hidden`, the three uniforms and the varying `v_view`.

### Faces (`ArMode.Face`)

| Function | What it does |
|---|---|
| `ar_face_get_list()`, `ar_face_is_tracked(face)` | |
| `ar_face_get_matrix(face)`, `_position`, `_orientation` | |
| `ar_face_get_vertex_count(face)`, `ar_face_write(face, buffer, [offset])` | The mesh as a triangle list: position, normal, texture coordinate, 32 bytes a vertex |
| `ar_face_get_blend_shape(face, name)` | iOS: 0 to 1 for names such as `jawOpen`; -1 = none |

### Feature points, frames for other extensions

| Function | What it does |
|---|---|
| `ar_points_get_count()`, `ar_points_read(buffer, [offset])` | x, y, z, confidence (4 x f32) of every point in this frame |
| `ar_frames_set_enabled(enabled)`, `ar_frames_get_state()` | Offers the raw camera image to other native extensions: [FRAME_HANDOFF.md](FRAME_HANDOFF.md) |

## Options, errors and events

| Option | Values | Default |
|---|---|---|
| `plane_detection` | `ArPlaneDetection` None, Horizontal, Vertical, Both | Both |
| `light_mode` | `ArLightMode` Off, Ambient, Hdr | Ambient |
| `depth_mode` | `ArDepthMode` Off, Auto | Off |
| `auto_focus` | bool | true |
| `depth_near`, `depth_far` | metres: the near and far planes of the projection matrix | 0.05, 100 |
| `reset` | only in `ar_session_configure` | false |

| `ArError` | When |
|---|---|
| `NotSupported` -1 | This platform or device can't |
| `NoSession` -2 | Needs a session |
| `Busy` -3 | A session exists, or the player is being asked already |
| `InvalidArgument` -4, `InvalidHandle` -5 | |
| `NoFrame` -6 | No camera frame yet |
| `Failed` -7 | The system refused: `ar_last_error()` has its words |
| `PermissionDenied` -8 | The player refused the camera. Asking again needs the system's settings |
| `NotInstalled` -9 | Android: Google Play Services for AR is missing and the player didn't install it |
| `CameraUnavailable` -10 | Something else has the camera, for example GMCamera |
| `NotTracking` -11 | No pose now, so no hit tests or anchors |
| `LimitReached` -12 | Too many anchors |
| `Cancelled` -13 | The session was ended before its request had finished |

Codes 0 to -7 mean the same as GMWebXR's.

| `ArEventType` | Fields |
|---|---|
| `TrackingChanged` | `value` = `ArTracking`, `reason` = `ArTrackingReason` |
| `PlaneAdded`, `PlaneUpdated`, `PlaneRemoved` | `handle` = plane; removed: `value` = the plane it merged into, or 0 |
| `AnchorTracking` | `handle` = anchor, `value` = 1 found, 0 lost |
| `FaceAdded`, `FaceRemoved` | `handle` = face |
| `SessionPaused`, `SessionResumed` | `value` = 1 by the system (background, phone call), 0 by the game |
| `SessionEnded` | `value` = 1 by `ar_session_end`, 0 by the system; `message` |
| `SessionError` | `value` = `ArError`, `message` |

## iOS set-up

ARKit needs an iPhone or iPad with an A9 chip or newer, and iOS 13. Face sessions need a TrueDepth camera, or an A12
chip and iOS 14. Depth of everything needs LiDAR; without it `ArDepthMode.Auto` gives the depth of people (A12). None
of it runs in the simulator.

GMAR adds to the Xcode project by itself:

- the frameworks ARKit, AVFoundation, CoreVideo, OpenGLES, Foundation and UIKit
- `NSCameraUsageDescription` in Info.plist. Write your own text in the extension option **Camera text**: Apple rejects
  games whose text doesn't say what the camera is for

Extension options:

- **Add the camera text**: turn it off only when another extension already adds `NSCameraUsageDescription`
- **Only devices with ARKit**: adds `arkit` to `UIRequiredDeviceCapabilities`. Only for a game that is nothing without
  AR, and only before its first release: Apple doesn't let an update drop devices

App Store review also asks: say in the game what AR is for before the camera question comes, and don't send camera
images anywhere without telling the player.

## Android set-up

ARCore needs Android 7 (API 24) and [a device Google has certified](https://developers.google.com/ar/devices). Set the
game's **Minimum SDK** to 24 or more in the Android options. The system app Google Play Services for AR does the work;
GMAR asks the player to install it when it is missing.

GMAR adds by itself:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-feature android:name="android.hardware.camera" android:required="false" />
<meta-data android:name="com.google.ar.core" android:value="optional" />
```

and the Gradle dependency `com.google.ar:core`, which brings `com.google.ar.core.min_apk_version` and the install
screen. Exactly one of these extension options has to be on:

- **AR is optional** (default): the game installs everywhere
- **AR is required**: writes `required` instead of `optional` and adds the feature `android.hardware.camera.ar`. Google
  Play then shows the game only to ARCore devices and installs the AR services with it

Google asks every ARCore game to tell players that it uses Google Play Services for AR and to link to Google's privacy
policy, [with this text](https://developers.google.com/ar/develop/privacy-requirements).

Supported ABIs: arm64-v8a, armeabi-v7a and x86_64, with 16 KB pages.

## The simulated room

On Windows, macOS and Linux there is no AR and every request answers `NotSupported`. To work on a game without a phone,
switch the simulated room on before the session:

```gml
if (os_type == os_windows || os_type == os_macosx) ar_simulation_set_enabled(true);
// every step: metres, then yaw (positive turns left) and pitch (positive looks up) in degrees
ar_simulation_set_camera(x, y, z, yaw, pitch);
```

It is a room of 4 x 4 m with a table and one wall. Planes are found over the first 20 frames, two of them merge, and
depth, light, feature points, anchors, a face and lost tracking (`ar_simulation_set_tracking`) work, so most of an AR game
can be written and tested in the IDE. It doesn't show how a real room and a shaky hand behave.

## ARKit and ARCore differences

| | iOS (ARKit) | Android (ARCore) |
|---|---|---|
| Plane labels | wall, floor, ceiling, table, seat, window, door (A12) | none |
| Light | intensity, temperature | intensity, colour; `Hdr`: direction and harmonics |
| Depth | LiDAR, else people only | on [supported devices](https://developers.google.com/ar/devices), after some movement |
| Faces | several, with blend shapes | one, mesh only |
| `reset: true` | keeps the session | makes a new one: frames pause for a moment |
| After the background | finds its place again | continues when the phone sees the same place |
| Anchor limit | none fixed | ARCore's own |

Only one thing can use the camera. While a session runs GMCamera can't open it, and an open GMCamera camera makes
`ar_session_request` fail with `CameraUnavailable`. Let GMAR give its frames away instead:
[FRAME_HANDOFF.md](FRAME_HANDOFF.md).

## Coming from GMWebXR

GMWebXR does AR and VR in the browser (Chrome on Android, headsets). The space, matrices, poses and
error codes are the same, and names that mean the same differ only in the prefix:

| GMWebXR | GMAR |
|---|---|
| `webxr_session_request(WEBXR_MODE_AR, options, cb)` | `ar_session_request(ArMode.World, options, cb)` |
| `webxr_viewer_get_matrix()` | `ar_viewer_get_matrix()` |
| `webxr_views_apply()` | `ar_views_apply()` |
| `webxr_hit_test_create_viewer(cb)` or `_transient`, then `webxr_hit_test_get_result_matrix(hit, k)` every frame | `ar_hit_test(x, y)`, then `ar_hit_test_get_result_matrix(k)` |
| `webxr_anchor_create(position, orientation, cb)` | `ar_anchor_create(position, orientation)` returns the anchor at once |
| the browser draws the camera | `ar_camera_draw()` first in the Draw event |
| `webxr_matrix_from_pose` | `ar_matrix_from_pose` |

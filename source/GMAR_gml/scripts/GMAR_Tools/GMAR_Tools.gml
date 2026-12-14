// GMAR: augmented reality with ARKit (iOS) and ARCore (Android). This script is the public API; docs/GMAR.md explains it.
//
// World space: metres, +X right, +Y up, -Z forward (right-handed), the same as ARKit, ARCore and GMWebXR. The origin is
// where the phone was when the session started. Matrices are GameMaker's 16-element arrays, poses are a position
// [x, y, z] and a quaternion [x, y, z, w]. Screen positions are pixels of the AR view, from its top-left corner.
//
// Every function can be called on every platform: where there is no AR they answer ArError.NotSupported, undefined,
// an empty array or false, and callbacks still get their one answer.

#macro GMAR_IDENTITY [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]

/// @ignore
function __ar_state() {
    static _s = {
        native: os_browser == browser_not_a_browser
            && (os_type == os_windows || os_type == os_macosx || os_type == os_linux || os_type == os_android || os_type == os_ios),
        frame: undefined,       // __ar_frame_get()'s array
        proj: undefined,        // its projection matrix for GameMaker
        width: 1, height: 1,    // the AR view in pixels
        flip: 0,                // 1 / -1: whether GameMaker wants clip space upside down; 0 = not looked at yet
        camera: -1,             // for ar_views_apply
        flat: -1,               // a 2D camera, for drawing the camera image
        surface: -1, surface_frame: 0,
        top_first: -1,          // which row of a surface comes first in memory; -1 = not measured yet
        pixels: -1,
        depth_surface: -1, depth_frame: 0, depth_pixels: -1,
        occluding: false
    };
    return _s;
}

/// @ignore
function __ar_free() {
    var _s = __ar_state();
    _s.frame = undefined;
    _s.proj = undefined;
    _s.surface_frame = 0;
    _s.depth_frame = 0;
    if (surface_exists(_s.surface)) surface_free(_s.surface);
    if (surface_exists(_s.depth_surface)) surface_free(_s.depth_surface);
    if (_s.pixels != -1) buffer_delete(_s.pixels);
    if (_s.depth_pixels != -1) buffer_delete(_s.depth_pixels);
    _s.surface = -1;
    _s.depth_surface = -1;
    _s.pixels = -1;
    _s.depth_pixels = -1;
}

/// @ignore
/// GameMaker turns clip space over on its way to the screen. Draws the half with clip y > 0 and looks where it went:
/// 1 = to the top, -1 = to the bottom. Once per game, because it reads a pixel back.
function __ar_measure_flip() {
    var _surface = surface_create(16, 16);
    if (!surface_exists(_surface)) return 0;
    var _camera = camera_create(), _shader = shader_current();
    var _view = matrix_get(matrix_view), _proj = matrix_get(matrix_projection), _world = matrix_get(matrix_world);
    camera_set_view_mat(_camera, GMAR_IDENTITY);
    camera_set_proj_mat(_camera, [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0.5, 1]);
    if (_shader != -1) shader_reset();
    gpu_push_state();
    gpu_set_ztestenable(false);
    gpu_set_blendenable(false);
    gpu_set_cullmode(cull_noculling);
    gpu_set_colourwriteenable(true, true, true, true);
    surface_set_target(_surface);
    draw_clear_alpha(c_black, 1);
    camera_apply(_camera);
    matrix_set(matrix_world, GMAR_IDENTITY);
    draw_primitive_begin(pr_trianglestrip);
    draw_vertex_colour(-1, 0, c_white, 1);
    draw_vertex_colour(1, 0, c_white, 1);
    draw_vertex_colour(-1, 1, c_white, 1);
    draw_vertex_colour(1, 1, c_white, 1);
    draw_primitive_end();
    surface_reset_target();
    gpu_pop_state();
    if (_shader != -1) shader_set(_shader);
    matrix_set(matrix_view, _view);
    matrix_set(matrix_projection, _proj);
    matrix_set(matrix_world, _world);
    var _up = colour_get_red(surface_getpixel(_surface, 8, 2)) > 127;
    surface_free(_surface);
    camera_destroy(_camera);
    return _up ? 1 : -1;
}

/// @ignore
function __ar_part(_first, _count) {
    var _f = __ar_state().frame;
    if (_f == undefined) return undefined;
    var _out = array_create(_count);
    array_copy(_out, 0, _f, _first, _count);
    return _out;
}

/// @ignore
function __ar_pose(_kind, _handle) {
    if (!__ar_state().native) return undefined;
    var _p = __ar_pose_get(_kind, _handle);
    return array_length(_p) == 7 ? _p : undefined;
}

/// @ignore
function __ar_pose_position(_p) { return _p == undefined ? undefined : [_p[0], _p[1], _p[2]]; }
/// @ignore
function __ar_pose_orientation(_p) { return _p == undefined ? undefined : [_p[3], _p[4], _p[5], _p[6]]; }
/// @ignore
function __ar_pose_matrix(_p) { return _p == undefined ? undefined : ar_matrix_from_pose([_p[0], _p[1], _p[2]], [_p[3], _p[4], _p[5], _p[6]]); }

/// @ignore
function __ar_options(_options) {
    if (_options == undefined) return undefined;
    static _names = ["plane_detection", "light_mode", "depth_mode", "auto_focus", "depth_near", "depth_far", "reset"];
    var _o = new ArSessionOptions();
    var _given = struct_get_names(_options);
    for (var _i = 0; _i < array_length(_given); _i++) {
        var _n = _given[_i];
        if (array_contains(_names, _n)) _o[$ _n] = _options[$ _n];
        else if (string_copy(_n, 1, 2) != "__") show_debug_message("GMAR: unknown session option \"" + _n + "\"");
    }
    return _o;
}

/// @ignore
function __ar_unsupported(_extra) {
    _extra.success = false;
    _extra.code = ArError.NotSupported;
    _extra.error = "GMAR has no AR on this platform (in a browser, use GMWebXR)";
    return _extra;
}

// ---------------------------------------------------------------------------------------------------------------------
// Support, permission, errors
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_get_version()
/// @returns {String} the version and the AR system behind it, for example "GMAR 1.0.0 (ARKit)"
function ar_get_version() { return __ar_state().native ? __ar_get_version() : "GMAR (no AR on this platform)"; }

/// @function ar_last_error()
/// @returns {String} why the last call that failed did
function ar_last_error() { return __ar_state().native ? __ar_last_error() : "GMAR has no AR on this platform"; }

/// @function ar_is_available()
/// @description A quick answer for showing or hiding an AR button. On Android it can be false for the first moments,
///   until Google Play has been asked: ar_is_session_supported waits for the real answer.
/// @returns {Bool}
function ar_is_available() { return __ar_state().native && __ar_is_available(); }

/// @function ar_is_session_supported(mode, callback)
/// @param {Enum.ArMode} mode
/// @param {Function} callback gets ArSupportResult { success, code, error, mode, supported, needs_install } once
/// @returns {Real} ArError
function ar_is_session_supported(_mode, _cb) {
    if (__ar_state().native) return __ar_is_session_supported(_mode, _cb);
    _cb(__ar_unsupported({ mode: _mode, supported: false, needs_install: false }));
    return ArError.NotSupported;
}

/// @function ar_camera_permission_status()
/// @returns {Enum.ArPermission}
function ar_camera_permission_status() { return __ar_state().native ? __ar_camera_permission_status() : ArPermission.Denied; }

/// @function ar_camera_permission_request(callback)
/// @description Optional: ar_session_request asks by itself when it has to.
/// @param {Function} callback gets ArPermissionResult { success, code, error, status } once
/// @returns {Real} ArError
function ar_camera_permission_request(_cb) {
    if (__ar_state().native) return __ar_camera_permission_request(_cb);
    _cb(__ar_unsupported({ status: ArPermission.Denied }));
    return ArError.NotSupported;
}

// ---------------------------------------------------------------------------------------------------------------------
// Session
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_session_request(mode, [options], [callback])
/// @description Starts AR: asks for the camera, on Android installs Google Play Services for AR when it is missing, then
///   opens the session. Only one session at a time.
/// @param {Enum.ArMode} mode
/// @param {Struct} [options] any of plane_detection, light_mode, depth_mode, auto_focus, depth_near, depth_far
/// @param {Function} [callback] gets ArSessionResult { success, code, error, mode, features } once
/// @returns {Real} ArError (Ok: the callback has the final answer)
function ar_session_request(_mode, _options = undefined, _cb = undefined) {
    if (_cb == undefined) _cb = function(_e) {};
    if (__ar_state().native) return __ar_session_request(_mode, __ar_options(_options), _cb);
    _cb(__ar_unsupported({ mode: _mode, features: 0 }));
    return ArError.NotSupported;
}

/// @function ar_session_configure(options)
/// @description Changes a running session: only the options you give change. reset: true forgets every plane and anchor.
/// @param {Struct} options
/// @returns {Real} ArError
function ar_session_configure(_options) { return __ar_state().native ? __ar_session_configure(__ar_options(_options)) : ArError.NotSupported; }

/// @function ar_session_pause()
/// @description Stops the camera and tracking; the last frame stays. (In the background the session pauses by itself.)
/// @returns {Real} ArError
function ar_session_pause() { return __ar_state().native ? __ar_session_pause() : ArError.NotSupported; }

/// @function ar_session_resume()
/// @returns {Real} ArError
function ar_session_resume() { return __ar_state().native ? __ar_session_resume() : ArError.NotSupported; }

/// @function ar_session_end()
/// @description Closes the session and gives the camera back. A request still pending answers ArError.Cancelled.
/// @returns {Real} ArError
function ar_session_end() {
    if (!__ar_state().native) return ArError.NotSupported;
    var _r = __ar_session_end();
    __ar_free();
    return _r;
}

/// @function ar_session_get_state()
/// @returns {Enum.ArState}
function ar_session_get_state() { return __ar_state().native ? __ar_session_get_state() : ArState.None; }

/// @function ar_session_is_active()
/// @returns {Bool} true while a session runs or is paused
function ar_session_is_active() {
    var _s = ar_session_get_state();
    return _s == ArState.Running || _s == ArState.Paused;
}

/// @function ar_session_is_requesting()
/// @returns {Bool}
function ar_session_is_requesting() { return ar_session_get_state() == ArState.Starting; }

/// @function ar_session_get_mode()
/// @returns {Real} ArMode, or -1 without a session
function ar_session_get_mode() { return ar_session_is_active() ? __ar_session_get_mode() : -1; }

/// @function ar_session_get_features()
/// @returns {Real} ArFeature flags: what this session really does on this device
function ar_session_get_features() { return __ar_state().native ? __ar_session_get_features() : 0; }

/// @function ar_session_has_feature(feature)
/// @param {Enum.ArFeature} feature
/// @returns {Bool}
function ar_session_has_feature(_feature) { return (ar_session_get_features() & _feature) == _feature; }

/// @function ar_set_event_callback(callback)
/// @description One callback for everything that happens by itself: ArEvent { type, handle, value, reason, message },
///   type is ArEventType. Events from before the first callback wait for it (up to 64).
/// @param {Function} callback or undefined for none
/// @returns {Real} ArError
function ar_set_event_callback(_cb) {
    if (!__ar_state().native) return ArError.NotSupported;
    return _cb == undefined ? __ar_clear_event_callback() : __ar_set_event_callback(_cb);
}

// ---------------------------------------------------------------------------------------------------------------------
// The frame. Everything below answers about the frame ar_frame_update took last.
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_frame_update([width], [height])
/// @description Call once a step. Takes the newest camera frame; the size is that of the view you draw AR in (default:
///   the application surface), because the camera image is cropped to its shape.
/// @param {Real} [width]
/// @param {Real} [height]
/// @returns {Bool} true when there is a new frame
function ar_frame_update(_w = undefined, _h = undefined) {
    var _s = __ar_state();
    if (!_s.native) return false;
    if (_w == undefined || _h == undefined) {
        var _app = surface_exists(application_surface) && application_surface_is_enabled();
        _w = _app ? surface_get_width(application_surface) : window_get_width();
        _h = _app ? surface_get_height(application_surface) : window_get_height();
    }
    _w = floor(_w);
    _h = floor(_h);
    var _r = __ar_frame_update(_w, _h);
    if (_r == ArError.NoSession) {
        if (_s.frame != undefined) __ar_free();
        return false;
    }
    if (_r != 1) return false;
    _s.frame = __ar_frame_get();
    _s.width = _w;
    _s.height = _h;
    _s.proj = undefined;
    return true;
}

/// @function ar_frame_exists()
/// @returns {Bool} true once the session has given a frame
function ar_frame_exists() { return __ar_state().frame != undefined; }

/// @function ar_frame_get_id()
/// @returns {Real} 1, 2, 3... in this session; 0 = no frame yet
function ar_frame_get_id() { return ar_frame_exists() ? __ar_state().frame[0] : 0; }

/// @function ar_frame_get_time()
/// @returns {Real} when the camera took it, in seconds: only for differences between frames
function ar_frame_get_time() { return ar_frame_exists() ? __ar_state().frame[1] : 0; }

/// @function ar_tracking_get_state()
/// @returns {Enum.ArTracking}
function ar_tracking_get_state() { return ar_frame_exists() ? __ar_state().frame[2] : ArTracking.None; }

/// @function ar_tracking_get_reason()
/// @description Why tracking is not Normal: turn it into a hint ("move more slowly", "more light").
/// @returns {Enum.ArTrackingReason}
function ar_tracking_get_reason() { return ar_frame_exists() ? __ar_state().frame[3] : ArTrackingReason.None; }

// ---------------------------------------------------------------------------------------------------------------------
// The phone's camera in the world
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_viewer_is_tracked()
/// @returns {Bool} false = no pose: don't draw the world
function ar_viewer_is_tracked() { return ar_tracking_get_state() != ArTracking.None; }

/// @function ar_viewer_get_matrix()
/// @returns {Array<Real>} the camera's pose as a world matrix, or undefined before the first frame
function ar_viewer_get_matrix() { return __ar_part(36, 16); }

/// @function ar_viewer_get_position()
/// @returns {Array<Real>} [x, y, z] or undefined
function ar_viewer_get_position() { return __ar_part(52, 3); }

/// @function ar_viewer_get_orientation()
/// @returns {Array<Real>} quaternion [x, y, z, w] or undefined
function ar_viewer_get_orientation() { return __ar_part(55, 4); }

/// @function ar_viewer_get_forward()
/// @returns {Array<Real>} the direction the camera looks in, or undefined
function ar_viewer_get_forward() {
    var _f = __ar_state().frame;
    return _f == undefined ? undefined : [-_f[44], -_f[45], -_f[46]];
}

/// @function ar_view_get_count()
/// @returns {Real} 1 while there is a pose to draw from, else 0 (GMWebXR has 2 on headsets)
function ar_view_get_count() { return ar_viewer_is_tracked() ? 1 : 0; }

/// @function ar_view_get_view_matrix()
/// @returns {Array<Real>} for camera_set_view_mat, or undefined
function ar_view_get_view_matrix() { return __ar_part(4, 16); }

/// @function ar_view_get_projection_matrix()
/// @description For camera_set_proj_mat: already in the clip space GameMaker uses on this platform. The near and far
///   planes are the session options depth_near and depth_far.
/// @returns {Array<Real>} or undefined
function ar_view_get_projection_matrix() {
    var _s = __ar_state();
    if (_s.frame == undefined) return undefined;
    if (_s.proj == undefined) {
        if (_s.flip == 0) _s.flip = __ar_measure_flip();
        var _p = __ar_part(20, 16);
        for (var _c = 0; _c < 16; _c += 4) {
            _p[_c + 2] = (_p[_c + 2] + _p[_c + 3]) * 0.5; // OpenGL's depth -1..1 -> GameMaker's 0..1
            if (_s.flip < 0) _p[_c + 1] = -_p[_c + 1];
        }
        _s.proj = _p;
    }
    var _out = array_create(16);
    array_copy(_out, 0, _s.proj, 0, 16);
    return _out;
}

/// @function ar_view_get_camera()
/// @returns {Id.Camera} the camera ar_views_apply uses, with this frame's matrices
function ar_view_get_camera() {
    var _s = __ar_state();
    if (_s.camera == -1) _s.camera = camera_create();
    if (_s.frame != undefined) {
        camera_set_view_mat(_s.camera, ar_view_get_view_matrix());
        camera_set_proj_mat(_s.camera, ar_view_get_projection_matrix());
    }
    return _s.camera;
}

/// @function ar_views_apply()
/// @description Turns view 0 into the AR camera, filling the AR view: the Draw event then draws in the real world's
///   space. Call it after ar_frame_update (Step event).
/// @returns {Real} how many views are set: 1, or 0 without a pose
function ar_views_apply() {
    var _s = __ar_state();
    if (!ar_viewer_is_tracked()) return 0;
    view_enabled = true;
    view_set_visible(0, true);
    view_set_camera(0, ar_view_get_camera());
    view_set_xport(0, 0);
    view_set_yport(0, 0);
    view_set_wport(0, _s.width);
    view_set_hport(0, _s.height);
    return 1;
}

/// @function ar_screen_to_ray(x, y)
/// @param {Real} x pixels of the AR view
/// @param {Real} y
/// @returns {Struct} { origin: [x, y, z], direction: [x, y, z] (length 1) } or undefined
function ar_screen_to_ray(_x, _y) {
    var _s = __ar_state();
    var _f = _s.frame;
    if (_f == undefined) return undefined;
    var _nx = _x / _s.width * 2 - 1, _ny = 1 - _y / _s.height * 2;
    var _dx = (_nx + _f[28]) / _f[20], _dy = (_ny + _f[29]) / _f[25];
    var _wx = _f[36] * _dx + _f[40] * _dy - _f[44];
    var _wy = _f[37] * _dx + _f[41] * _dy - _f[45];
    var _wz = _f[38] * _dx + _f[42] * _dy - _f[46];
    var _l = sqrt(_wx * _wx + _wy * _wy + _wz * _wz);
    return { origin: [_f[48], _f[49], _f[50]], direction: [_wx / _l, _wy / _l, _wz / _l] };
}

/// @function ar_world_to_screen(x, y, z)
/// @returns {Array<Real>} [x, y, distance in front of the camera] in pixels of the AR view; undefined when the point is
///   behind the camera or there is no frame
function ar_world_to_screen(_x, _y, _z) {
    var _s = __ar_state();
    var _f = _s.frame;
    if (_f == undefined) return undefined;
    var _vx = _f[4] * _x + _f[8] * _y + _f[12] * _z + _f[16];
    var _vy = _f[5] * _x + _f[9] * _y + _f[13] * _z + _f[17];
    var _vz = _f[6] * _x + _f[10] * _y + _f[14] * _z + _f[18];
    if (_vz > -0.001) return undefined;
    var _nx = (_f[20] * _vx + _f[28] * _vz) / -_vz, _ny = (_f[25] * _vy + _f[29] * _vz) / -_vz;
    return [(_nx + 1) * 0.5 * _s.width, (1 - _ny) * 0.5 * _s.height, -_vz];
}

/// @function ar_matrix_from_pose(position, orientation, [scale])
/// @param {Array<Real>} position [x, y, z]
/// @param {Array<Real>} orientation quaternion [x, y, z, w]
/// @param {Real} [scale]
/// @returns {Array<Real>} a world matrix (scale, then rotate, then move) for matrix_set(matrix_world, ...)
function ar_matrix_from_pose(_p, _q, _scale = 1) {
    var _x = _q[0], _y = _q[1], _z = _q[2], _w = _q[3];
    return [
        (1 - 2 * (_y * _y + _z * _z)) * _scale, (2 * (_x * _y + _z * _w)) * _scale, (2 * (_x * _z - _y * _w)) * _scale, 0,
        (2 * (_x * _y - _z * _w)) * _scale, (1 - 2 * (_x * _x + _z * _z)) * _scale, (2 * (_y * _z + _x * _w)) * _scale, 0,
        (2 * (_x * _z + _y * _w)) * _scale, (2 * (_y * _z - _x * _w)) * _scale, (1 - 2 * (_x * _x + _y * _y)) * _scale, 0,
        _p[0], _p[1], _p[2], 1
    ];
}

// ---------------------------------------------------------------------------------------------------------------------
// The camera image
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_camera_get_surface()
/// @description This frame's camera image, upright and cropped to the AR view, as a surface of the view's size. GMAR
///   owns and reuses it: draw it, don't free it. Call it in a Draw event.
/// @returns {Id.Surface} or -1
function ar_camera_get_surface() {
    var _s = __ar_state();
    if (_s.frame == undefined) return -1;
    var _method = __ar_camera_get_method();
    if (_method == 0) return -1;
    if (surface_exists(_s.surface) && (surface_get_width(_s.surface) != _s.width || surface_get_height(_s.surface) != _s.height)) surface_free(_s.surface);
    var _fresh = !surface_exists(_s.surface);
    if (_fresh) _s.surface = surface_create(_s.width, _s.height);
    if (!surface_exists(_s.surface)) return -1;
    if (!_fresh && _s.surface_frame == _s.frame[0]) return _s.surface;

    var _ok;
    if (_method == 1) { // the extension draws it with the GPU
        var _blend = gpu_get_blendenable();
        gpu_set_blendenable(false);
        if (_s.top_first < 0) {
            var _probe = surface_create(16, 16);
            surface_set_target(_probe);
            draw_clear_alpha(c_black, 1);
            draw_rectangle_colour(0, 0, 15, 7, c_white, c_white, c_white, c_white, false);
            draw_flush();
            var _bright = __ar_camera_probe();
            surface_reset_target();
            surface_free(_probe);
            if (_bright >= 0) _s.top_first = _bright;
        }
        surface_set_target(_s.surface);
        draw_clear_alpha(c_black, 1);
        draw_point_colour(0, 0, c_black); // GameMaker binds the surface when it first draws to it
        draw_flush();
        _ok = __ar_camera_render(_s.width, _s.height, _s.top_first == 1) == ArError.Ok;
        surface_reset_target();
        gpu_set_blendenable(_blend);
    } else {
        var _size = _s.width * _s.height * 4;
        if (_s.pixels != -1 && buffer_get_size(_s.pixels) != _size) {
            buffer_delete(_s.pixels);
            _s.pixels = -1;
        }
        if (_s.pixels == -1) _s.pixels = buffer_create(_size, buffer_fixed, 1);
        _ok = __ar_camera_read(_s.pixels, 0, _s.width, _s.height) == ArError.Ok;
        if (_ok) buffer_set_surface(_s.pixels, _s.surface, 0);
    }
    if (_ok) _s.surface_frame = _s.frame[0];
    return _ok || !_fresh ? _s.surface : -1;
}

/// @function ar_camera_draw()
/// @description Draws the camera image over the whole AR view, behind everything: call it first in the Draw event, with
///   the AR camera active or not.
/// @returns {Bool} false = nothing to draw yet
function ar_camera_draw() {
    var _s = __ar_state();
    var _surface = ar_camera_get_surface();
    if (_surface == -1) return false;
    if (_s.flat == -1) _s.flat = camera_create_view(0, 0, _s.width, _s.height);
    camera_set_view_size(_s.flat, _s.width, _s.height);
    var _view = matrix_get(matrix_view), _proj = matrix_get(matrix_projection), _world = matrix_get(matrix_world);
    matrix_set(matrix_view, camera_get_view_mat(_s.flat));
    matrix_set(matrix_projection, camera_get_proj_mat(_s.flat));
    matrix_set(matrix_world, GMAR_IDENTITY);
    gpu_push_state();
    gpu_set_ztestenable(false);
    gpu_set_zwriteenable(false);
    gpu_set_blendenable(false);
    gpu_set_cullmode(cull_noculling);
    draw_surface_ext(_surface, 0, 0, 1, 1, 0, c_white, 1);
    gpu_pop_state();
    matrix_set(matrix_world, _world);
    matrix_set(matrix_view, _view);
    matrix_set(matrix_projection, _proj);
    return true;
}

/// @function ar_camera_get_intrinsics()
/// @returns {Struct} { fx, fy, cx, cy, width, height } of the camera image as it is stored, in pixels, or undefined
function ar_camera_get_intrinsics() {
    var _i = __ar_part(59, 6);
    return _i == undefined ? undefined : { fx: _i[0], fy: _i[1], cx: _i[2], cy: _i[3], width: _i[4], height: _i[5] };
}

// ---------------------------------------------------------------------------------------------------------------------
// Light
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_light_get()
/// @returns {Struct.ArLight} (valid = false when there is no estimate)
function ar_light_get() {
    if (__ar_state().native) return __ar_light_get();
    var _l = new ArLight();
    _l.valid = false;
    _l.intensity = 1;
    _l.temperature = 0;
    _l.red = 1; _l.green = 1; _l.blue = 1;
    _l.has_direction = false;
    _l.direction_x = 0; _l.direction_y = -1; _l.direction_z = 0;
    _l.main_red = 0; _l.main_green = 0; _l.main_blue = 0;
    _l.harmonics = [];
    return _l;
}

// ---------------------------------------------------------------------------------------------------------------------
// Depth and occlusion
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_depth_is_available()
/// @returns {Bool} true when this frame has depth (session option depth_mode; it takes a moment to come)
function ar_depth_is_available() { return ar_frame_exists() && __ar_depth_is_available(); }

/// @function ar_depth_get(x, y)
/// @param {Real} x pixels of the AR view
/// @param {Real} y
/// @returns {Real} metres from the camera's plane to what is there; 0 = not known
function ar_depth_get(_x, _y) {
    var _s = __ar_state();
    return _s.frame == undefined ? 0 : __ar_depth_get(_x / _s.width, _y / _s.height);
}

/// @function ar_depth_get_surface()
/// @description The depth of the AR view as a small surface: millimetres = red * 256 + green, blue is 255 where the depth
///   is known. For your own shaders. GMAR owns it.
/// @returns {Id.Surface} or -1
function ar_depth_get_surface() {
    var _s = __ar_state();
    if (!ar_depth_is_available()) return -1;
    var _k = 192 / max(_s.width, _s.height);
    var _w = max(2, round(_s.width * _k)), _h = max(2, round(_s.height * _k));
    if (surface_exists(_s.depth_surface) && (surface_get_width(_s.depth_surface) != _w || surface_get_height(_s.depth_surface) != _h)) {
        surface_free(_s.depth_surface);
        buffer_delete(_s.depth_pixels);
        _s.depth_pixels = -1;
    }
    var _fresh = !surface_exists(_s.depth_surface);
    if (_fresh) _s.depth_surface = surface_create(_w, _h);
    if (_s.depth_pixels == -1) _s.depth_pixels = buffer_create(_w * _h * 4, buffer_fixed, 1);
    if (!surface_exists(_s.depth_surface)) return -1;
    if (_fresh || _s.depth_frame != _s.frame[0]) {
        if (__ar_depth_read(_s.depth_pixels, 0, _w, _h) == ArError.Ok) {
            buffer_set_surface(_s.depth_pixels, _s.depth_surface, 0);
            _s.depth_frame = _s.frame[0];
        } else if (_fresh) return -1;
    }
    return _s.depth_surface;
}

/// @function ar_occlusion_begin([tolerance])
/// @description What you draw until ar_occlusion_end is hidden where something real is nearer. It sets the shader
///   shd_ar_occlude: textured, vertex-coloured triangles (position, texture coordinate and colour in the vertex format).
/// @param {Real} [tolerance] metres: how much nearer the real thing has to be (default 0.02)
/// @returns {Bool} false = there is no depth now: things are drawn as usual
function ar_occlusion_begin(_tolerance = 0.02) {
    var _s = __ar_state();
    static _u_proj = shader_get_uniform(shd_ar_occlude, "u_proj");
    static _u_tolerance = shader_get_uniform(shd_ar_occlude, "u_tolerance");
    static _t_depth = shader_get_sampler_index(shd_ar_occlude, "u_depth");
    var _surface = ar_viewer_is_tracked() ? ar_depth_get_surface() : -1;
    if (_surface == -1 || !shader_is_compiled(shd_ar_occlude)) return false;
    shader_set(shd_ar_occlude);
    texture_set_stage(_t_depth, surface_get_texture(_surface));
    gpu_set_texfilter_ext(_t_depth, false); // the two bytes of a depth must not be mixed with their neighbours
    gpu_set_texrepeat_ext(_t_depth, false);
    shader_set_uniform_f(_u_proj, _s.frame[20], _s.frame[25], _s.frame[28], _s.frame[29]);
    shader_set_uniform_f(_u_tolerance, _tolerance);
    _s.occluding = true;
    return true;
}

/// @function ar_occlusion_end()
function ar_occlusion_end() {
    var _s = __ar_state();
    if (_s.occluding) shader_reset();
    _s.occluding = false;
}

// ---------------------------------------------------------------------------------------------------------------------
// Planes
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_plane_get_list()
/// @returns {Array<Real>} the handles of every surface found so far
function ar_plane_get_list() { return __ar_state().native ? __ar_plane_get_list() : []; }

/// @function ar_plane_exists(plane)
/// @returns {Bool}
function ar_plane_exists(_plane) { return ar_plane_get(_plane) != undefined; }

/// @function ar_plane_get(plane)
/// @returns {Struct.ArPlane} { plane, type, label, tracked, width, length, revision, pose, polygon } or undefined
function ar_plane_get(_plane) { return __ar_state().native ? __ar_plane_get(_plane) : undefined; }

/// @function ar_plane_get_matrix(plane)
/// @returns {Array<Real>} the plane's centre as a world matrix: its y axis is the surface normal. undefined = unknown plane
function ar_plane_get_matrix(_plane) {
    var _p = ar_plane_get(_plane);
    return _p == undefined ? undefined : __ar_pose_matrix(_p.pose);
}

/// @function ar_plane_get_position(plane)
/// @returns {Array<Real>} [x, y, z] or undefined
function ar_plane_get_position(_plane) {
    var _p = ar_plane_get(_plane);
    return _p == undefined ? undefined : __ar_pose_position(_p.pose);
}

/// @function ar_plane_get_orientation(plane)
/// @returns {Array<Real>} quaternion or undefined
function ar_plane_get_orientation(_plane) {
    var _p = ar_plane_get(_plane);
    return _p == undefined ? undefined : __ar_pose_orientation(_p.pose);
}

// ---------------------------------------------------------------------------------------------------------------------
// Hit tests: what is at this point of the screen?
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_hit_test(x, y, [filter])
/// @param {Real} x pixels of the AR view (a tap)
/// @param {Real} y
/// @param {Real} [filter] ArHitFilter flags (default: inside a plane's outline, or a surface guessed from feature points)
/// @returns {Real} how many results, nearest first (they last until the next hit test), or an ArError (< 0)
function ar_hit_test(_x, _y, _filter = ArHitFilter.Default) {
    var _s = __ar_state();
    return _s.native ? __ar_hit_test(_x / _s.width, _y / _s.height, _filter) : ArError.NotSupported;
}

/// @function ar_hit_test_ray(origin, direction, [filter])
/// @param {Array<Real>} origin [x, y, z] in the world
/// @param {Array<Real>} direction [x, y, z], any length but 0
/// @param {Real} [filter]
/// @returns {Real} how many results, or an ArError
function ar_hit_test_ray(_o, _d, _filter = ArHitFilter.Default) {
    return __ar_state().native ? __ar_hit_test_ray(_o[0], _o[1], _o[2], _d[0], _d[1], _d[2], _filter) : ArError.NotSupported;
}

/// @function ar_hit_test_get_result(index)
/// @param {Real} index 0 = the nearest
/// @returns {Struct.ArHit} { type, distance, plane, pose } or undefined
function ar_hit_test_get_result(_index) { return __ar_state().native ? __ar_hit_test_get(_index) : undefined; }

/// @function ar_hit_test_get_result_matrix(index)
/// @returns {Array<Real>} a world matrix on the surface: +Y is its normal, +Z points back towards the player. Or undefined
function ar_hit_test_get_result_matrix(_index) {
    var _h = ar_hit_test_get_result(_index);
    return _h == undefined ? undefined : __ar_pose_matrix(_h.pose);
}

/// @function ar_hit_test_get_result_position(index)
/// @returns {Array<Real>} [x, y, z] or undefined
function ar_hit_test_get_result_position(_index) {
    var _h = ar_hit_test_get_result(_index);
    return _h == undefined ? undefined : __ar_pose_position(_h.pose);
}

/// @function ar_hit_test_get_result_orientation(index)
/// @returns {Array<Real>} quaternion or undefined
function ar_hit_test_get_result_orientation(_index) {
    var _h = ar_hit_test_get_result(_index);
    return _h == undefined ? undefined : __ar_pose_orientation(_h.pose);
}

// ---------------------------------------------------------------------------------------------------------------------
// Anchors: points that stay on their real place while the system learns the room better
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_anchor_create(position, orientation)
/// @param {Array<Real>} position [x, y, z]
/// @param {Array<Real>} orientation quaternion [x, y, z, w]
/// @returns {Real} an anchor handle (> 0) or an ArError
function ar_anchor_create(_p, _q) {
    return __ar_state().native ? __ar_anchor_create([_p[0], _p[1], _p[2], _q[0], _q[1], _q[2], _q[3]]) : ArError.NotSupported;
}

/// @function ar_anchor_create_from_hit_test([index])
/// @description Anchored to the surface of a result of the last hit test: the best way to place something.
/// @param {Real} [index]
/// @returns {Real} an anchor handle (> 0) or an ArError
function ar_anchor_create_from_hit_test(_index = 0) { return __ar_state().native ? __ar_anchor_create_from_hit(_index) : ArError.NotSupported; }

/// @function ar_anchor_get_list()
/// @returns {Array<Real>}
function ar_anchor_get_list() { return __ar_state().native ? __ar_anchor_get_list() : []; }

/// @function ar_anchor_exists(anchor)
/// @returns {Bool}
function ar_anchor_exists(_anchor) { return __ar_pose(1, _anchor) != undefined; }

/// @function ar_anchor_is_tracked(anchor)
/// @returns {Bool} false = its place is not known now: hide what stands on it
function ar_anchor_is_tracked(_anchor) { return __ar_state().native && __ar_anchor_is_tracked(_anchor); }

/// @function ar_anchor_get_matrix(anchor)
/// @returns {Array<Real>} its world matrix, or undefined. Ask every frame: it moves
function ar_anchor_get_matrix(_anchor) { return __ar_pose_matrix(__ar_pose(1, _anchor)); }

/// @function ar_anchor_get_position(anchor)
/// @returns {Array<Real>} [x, y, z] or undefined
function ar_anchor_get_position(_anchor) { return __ar_pose_position(__ar_pose(1, _anchor)); }

/// @function ar_anchor_get_orientation(anchor)
/// @returns {Array<Real>} quaternion or undefined
function ar_anchor_get_orientation(_anchor) { return __ar_pose_orientation(__ar_pose(1, _anchor)); }

/// @function ar_anchor_destroy(anchor)
/// @returns {Real} ArError
function ar_anchor_destroy(_anchor) { return __ar_state().native ? __ar_anchor_destroy(_anchor) : ArError.NotSupported; }

// ---------------------------------------------------------------------------------------------------------------------
// Faces (ArMode.Face)
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_face_get_list()
/// @returns {Array<Real>}
function ar_face_get_list() { return __ar_state().native ? __ar_face_get_list() : []; }

/// @function ar_face_is_tracked(face)
/// @returns {Bool}
function ar_face_is_tracked(_face) { return __ar_state().native && __ar_face_is_tracked(_face); }

/// @function ar_face_get_matrix(face)
/// @returns {Array<Real>} the head's world matrix: +Y up, +Z out of the face. undefined = unknown face
function ar_face_get_matrix(_face) { return __ar_pose_matrix(__ar_pose(2, _face)); }

/// @function ar_face_get_position(face)
/// @returns {Array<Real>} [x, y, z] or undefined
function ar_face_get_position(_face) { return __ar_pose_position(__ar_pose(2, _face)); }

/// @function ar_face_get_orientation(face)
/// @returns {Array<Real>} quaternion or undefined
function ar_face_get_orientation(_face) { return __ar_pose_orientation(__ar_pose(2, _face)); }

/// @function ar_face_get_vertex_count(face)
/// @returns {Real} vertices ar_face_write writes (a triangle list); 0 = no mesh
function ar_face_get_vertex_count(_face) { return __ar_state().native ? max(0, __ar_face_get_vertex_count(_face)) : 0; }

/// @function ar_face_write(face, buffer, [offset])
/// @description The face's mesh in its own space, as a triangle list: position (3 x f32), normal (3 x f32), texture
///   coordinate (2 x f32), 32 bytes a vertex. Ready for vertex_create_buffer_from_buffer.
/// @returns {Real} vertices written or an ArError
function ar_face_write(_face, _buffer, _offset = 0) { return __ar_state().native ? __ar_face_write(_face, _buffer, _offset) : ArError.NotSupported; }

/// @function ar_face_get_blend_shape(face, shape)
/// @param {Real} face
/// @param {String} shape ARKit's name, for example "jawOpen" or "eyeBlinkLeft" (iOS only)
/// @returns {Real} 0 to 1; -1 = there is none
function ar_face_get_blend_shape(_face, _shape) { return __ar_state().native ? __ar_face_get_blend_shape(_face, _shape) : -1; }

// ---------------------------------------------------------------------------------------------------------------------
// Feature points
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_points_get_count()
/// @returns {Real} feature points in this frame
function ar_points_get_count() { return ar_frame_exists() ? __ar_points_get_count() : 0; }

/// @function ar_points_read(buffer, [offset])
/// @description Writes this frame's feature points: x, y, z, confidence (4 x f32 each).
/// @returns {Real} points written or an ArError
function ar_points_read(_buffer, _offset = 0) { return __ar_state().native ? __ar_points_read(_buffer, _offset) : ArError.NotSupported; }

// ---------------------------------------------------------------------------------------------------------------------
// Camera frames for other extensions (docs/FRAME_HANDOFF.md)
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_frames_set_enabled(enabled)
/// @description Offers the raw camera image to other native extensions such as GMMediaPipe, because the AR system owns
///   the camera. With GMCamera in the game it appears there as the camera "ext:ar" too.
/// @returns {Real} ArError
function ar_frames_set_enabled(_enabled) { return __ar_state().native ? __ar_frames_set_enabled(_enabled) : ArError.NotSupported; }

/// @function ar_frames_get_state()
/// @returns {Real} 0 = off, 1 = on, 2 = on and published in GMCamera
function ar_frames_get_state() { return __ar_state().native ? __ar_frames_get_state() : 0; }

// ---------------------------------------------------------------------------------------------------------------------
// The simulated room (Windows, macOS, Linux): build and test an AR game without a phone
// ---------------------------------------------------------------------------------------------------------------------

/// @function ar_simulation_set_enabled(enabled)
/// @description Before ar_session_request: the session then shows a synthetic room (a floor, a table, a wall) instead of a
///   camera. Everything else works as on a phone.
/// @returns {Real} ArError
function ar_simulation_set_enabled(_enabled) { return __ar_state().native ? __ar_simulation_set_enabled(_enabled) : ArError.NotSupported; }

/// @function ar_simulation_is_enabled()
/// @returns {Bool}
function ar_simulation_is_enabled() { return __ar_state().native && __ar_simulation_is_enabled(); }

/// @function ar_simulation_set_camera(x, y, z, yaw, pitch)
/// @description Puts the simulated phone somewhere: metres and degrees. Yaw 0 looks along -Z, positive turns left;
///   positive pitch looks up.
/// @returns {Real} ArError
function ar_simulation_set_camera(_x, _y, _z, _yaw, _pitch) {
    return __ar_state().native ? __ar_simulation_set_camera(_x, _y, _z, _yaw, _pitch) : ArError.NotSupported;
}

/// @function ar_simulation_set_tracking(tracking, [reason])
/// @param {Enum.ArTracking} tracking
/// @param {Enum.ArTrackingReason} [reason]
/// @returns {Real} ArError
function ar_simulation_set_tracking(_tracking, _reason = ArTrackingReason.None) {
    return __ar_state().native ? __ar_simulation_set_tracking(_tracking, _reason) : ArError.NotSupported;
}

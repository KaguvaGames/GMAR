/// Autotest. On the desktop: the error answers without AR, then everything against the simulated room, whose numbers are
/// known. On a phone: support, a real session, and the maths and rendering checks that hold in any room. In a browser:
/// that everything answers "not supported". Results go to the screen, the debug output ("GMAR: ...") and
/// gmar_autotest_log.txt in the save folder, with pictures beside it. The Autotest configuration runs it at start-up.
#macro AR_LOG_FILE "gmar_autotest_log.txt"

passed = 0; failed = 0; skipped = 0;
lines = [];
done = false;
step_index = 0; step_frames = 0; step_state = {};
started_at = current_time;
draw_job = undefined;       // runs once in the Draw event
show_camera = false;        // the room check shows the live camera picture, so the person sees where the lens points
if (file_exists(AR_LOG_FILE)) file_delete(AR_LOG_FILE);

native = os_browser == browser_not_a_browser;
desktop = obj_ar_app.simulated;

log = function(_s)
{
    show_debug_message("GMAR: " + _s);
    array_push(lines, _s);
    var _f = file_text_open_append(AR_LOG_FILE);
    if (_f >= 0) { file_text_write_string(_f, _s); file_text_writeln(_f); file_text_close(_f); }
};
check = function(_ok, _what)
{
    if (_ok) passed++; else failed++;
    log((_ok ? "PASS " : "FAIL ") + _what);
    return _ok;
};
skip = function(_what) { skipped++; log("SKIP " + _what); };
equal = function(_got, _want, _what) { return check(_got == _want, _what + (_got == _want ? "" : " (got " + string(_got) + ", want " + string(_want) + ")")); };
/// Numbers or arrays of numbers
near = function(_got, _want, _tol, _what)
{
    var _ok = true;
    if (is_array(_want))
    {
        _ok = is_array(_got) && array_length(_got) == array_length(_want);
        for (var _i = 0; _ok && _i < array_length(_want); _i++) _ok = abs(_got[_i] - _want[_i]) <= _tol;
    }
    else _ok = is_numeric(_got) && abs(_got - _want) <= _tol;
    return check(_ok, _what + (_ok ? "" : " (got " + string(_got) + ", want " + string(_want) + ")"));
};
answers = [];   // what callbacks got
answer = function(_e) { array_push(answers, _e); };
events = [];
listen = function() { events = []; ar_set_event_callback(function(_e) { array_push(events, _e); }); };
count_events = function(_type)
{
    var _n = 0;
    for (var _i = 0; _i < array_length(events); _i++) if (events[_i].type == _type) _n++;
    return _n;
};
last_event = function(_type)
{
    for (var _i = array_length(events) - 1; _i >= 0; _i--) if (events[_i].type == _type) return events[_i];
    return undefined;
};
ask = function() { answers = []; step_state.asked = step_frames; };
/// The one answer of the last call after ask(); undefined until it is there
wait_answer = function(_what)
{
    if (array_length(answers) > 0 && step_frames > step_state.asked + 3)
    {
        equal(array_length(answers), 1, _what + ": exactly one answer");
        return answers[0];
    }
    if (step_frames > step_state.asked + 120)
    {
        check(false, _what + ": no answer in 2 seconds");
        return { success: undefined, code: undefined, features: 0, supported: undefined, error: "", status: undefined };
    }
    return undefined;
};
pixels_of = function(_surface) // RGBA bytes
{
    var _b = buffer_create(surface_get_width(_surface) * surface_get_height(_surface) * 4, buffer_fixed, 1);
    buffer_get_surface(_b, _surface, 0);
    return _b;
};

// Checks that hold for any frame of any session --------------------------------------------------------------------
check_frame_maths = function(_w, _h, _tag)
{
    var _view = ar_view_get_view_matrix(), _cam = ar_viewer_get_matrix();
    near(matrix_multiply(_cam, _view), GMAR_IDENTITY, 0.001, _tag + "view matrix is the inverse of the camera's pose");
    var _p = ar_viewer_get_position(), _q = ar_viewer_get_orientation();
    near(ar_matrix_from_pose(_p, _q), _cam, 0.001, _tag + "position and orientation give the same pose");
    near(_q[0] * _q[0] + _q[1] * _q[1] + _q[2] * _q[2] + _q[3] * _q[3], 1, 0.001, _tag + "orientation is a unit quaternion");
    var _f = ar_viewer_get_forward();
    var _ray = ar_screen_to_ray(_w / 2, _h / 2);
    check(dot_product_3d(_f[0], _f[1], _f[2], _ray.direction[0], _ray.direction[1], _ray.direction[2]) > 0.995, _tag + "the ray of the middle of the view goes forward");
    var _xs = [0.1, 0.9, 0.5, 0.2, 0.8], _ys = [0.1, 0.2, 0.5, 0.9, 0.7], _worst = 0;
    for (var _i = 0; _i < 5; _i++)
    {
        var _x = _w * _xs[_i], _y = _h * _ys[_i], _r = ar_screen_to_ray(_x, _y), _d = 0.4 + _i;
        var _s = ar_world_to_screen(_r.origin[0] + _r.direction[0] * _d, _r.origin[1] + _r.direction[1] * _d, _r.origin[2] + _r.direction[2] * _d);
        _worst = max(_worst, _s == undefined ? 999 : point_distance(_x, _y, _s[0], _s[1]));
    }
    near(_worst, 0, 0.1, _tag + "screen -> ray -> world -> screen comes back");
    check(ar_world_to_screen(_p[0] - _f[0], _p[1] - _f[1], _p[2] - _f[2]) == undefined, _tag + "a point behind the camera has no screen position");
    // GameMaker's matrix and ar_world_to_screen agree, and depth goes from 0 to 1
    var _m = matrix_multiply(_view, ar_view_get_projection_matrix()), _r2 = ar_screen_to_ray(_w * 0.25, _h * 0.25);
    var _c = [0, 0, 0, 0], _o = [_r2.origin[0] + _r2.direction[0] * 2, _r2.origin[1] + _r2.direction[1] * 2, _r2.origin[2] + _r2.direction[2] * 2];
    for (var _i = 0; _i < 4; _i++) _c[_i] = _o[0] * _m[_i] + _o[1] * _m[4 + _i] + _o[2] * _m[8 + _i] + _m[12 + _i];
    near(_c[0] / _c[3], -0.5, 0.002, _tag + "projection matrix: x");
    near(abs(_c[1] / _c[3]), 0.5, 0.002, _tag + "projection matrix: y");
    check(_c[2] / _c[3] > 0 && _c[2] / _c[3] < 1, _tag + "projection matrix: depth is between 0 and 1");
    var _k = ar_camera_get_intrinsics();
    check(_k != undefined && _k.fx > 0 && _k.fy > 0 && _k.width > 0 && _k.cx > 0 && _k.cx < _k.width && _k.cy > 0 && _k.cy < _k.height, _tag + "camera intrinsics: " + string(_k));
};

// What a game sees without a session, on every platform ---------------------------------------------------------------
check_no_session = function(_code)
{
    equal(ar_session_get_state(), ArState.None, "no session: state");
    equal(ar_session_is_active(), false, "no session: is_active");
    equal(ar_session_is_requesting(), false, "no session: is_requesting");
    equal(ar_session_get_mode(), -1, "no session: mode");
    equal(ar_session_get_features(), 0, "no session: features");
    equal(ar_session_has_feature(ArFeature.WorldTracking), false, "no session: has_feature");
    equal(ar_session_configure({ light_mode: ArLightMode.Off }), _code, "no session: configure");
    equal(ar_session_pause(), _code, "no session: pause");
    equal(ar_session_resume(), _code, "no session: resume");
    equal(ar_session_end(), _code, "no session: end");
    check(string_length(ar_last_error()) > 5, "no session: last_error says why: " + ar_last_error());
    equal(ar_frame_update(), false, "no session: frame_update");
    equal(ar_frame_exists(), false, "no session: frame_exists");
    equal(ar_frame_get_id(), 0, "no session: frame id");
    equal(ar_frame_get_time(), 0, "no session: frame time");
    equal(ar_tracking_get_state(), ArTracking.None, "no session: tracking");
    equal(ar_tracking_get_reason(), ArTrackingReason.None, "no session: tracking reason");
    equal(ar_viewer_is_tracked(), false, "no session: viewer_is_tracked");
    equal(ar_view_get_count(), 0, "no session: view count");
    equal(ar_views_apply(), 0, "no session: views_apply");
    var _undefined = [ar_viewer_get_matrix(), ar_viewer_get_position(), ar_viewer_get_orientation(), ar_viewer_get_forward(), ar_view_get_view_matrix(),
        ar_view_get_projection_matrix(), ar_screen_to_ray(1, 1), ar_world_to_screen(0, 0, 0), ar_camera_get_intrinsics(), ar_plane_get(1), ar_plane_get_matrix(1),
        ar_plane_get_position(1), ar_plane_get_orientation(1), ar_hit_test_get_result(0), ar_hit_test_get_result_matrix(0), ar_hit_test_get_result_position(0),
        ar_hit_test_get_result_orientation(0), ar_anchor_get_matrix(1), ar_anchor_get_position(1), ar_anchor_get_orientation(1), ar_face_get_matrix(1),
        ar_face_get_position(1), ar_face_get_orientation(1)];
    var _wrong = "";
    for (var _i = 0; _i < array_length(_undefined); _i++) if (_undefined[_i] != undefined) _wrong += " " + string(_i);
    equal(_wrong, "", "no session: every getter answers undefined");
    equal(ar_camera_get_surface(), -1, "no session: camera surface");
    equal(ar_depth_is_available(), false, "no session: depth");
    equal(ar_depth_get(1, 1), 0, "no session: depth_get");
    equal(ar_depth_get_surface(), -1, "no session: depth surface");
    equal(ar_light_get().valid, false, "no session: light");
    equal(ar_light_get().intensity, 1, "no session: neutral light");
    equal(array_length(ar_plane_get_list()), 0, "no session: planes");
    equal(ar_plane_exists(1), false, "no session: plane_exists");
    equal(ar_hit_test(1, 1), _code, "no session: hit_test");
    equal(ar_hit_test_ray([0, 0, 0], [0, -1, 0]), _code, "no session: hit_test_ray");
    equal(ar_anchor_create([0, 0, 0], [0, 0, 0, 1]), _code, "no session: anchor_create");
    equal(ar_anchor_create_from_hit_test(), _code, "no session: anchor_create_from_hit_test");
    equal(array_length(ar_anchor_get_list()), 0, "no session: anchors");
    equal(ar_anchor_exists(1), false, "no session: anchor_exists");
    equal(ar_anchor_is_tracked(1), false, "no session: anchor_is_tracked");
    check(ar_anchor_destroy(1) < 0, "no session: anchor_destroy");
    equal(array_length(ar_face_get_list()), 0, "no session: faces");
    equal(ar_face_is_tracked(1), false, "no session: face_is_tracked");
    equal(ar_face_get_vertex_count(1), 0, "no session: face vertices");
    equal(ar_face_get_blend_shape(1, "jawOpen"), -1, "no session: blend shape");
    equal(ar_points_get_count(), 0, "no session: points");
    var _b = buffer_create(64, buffer_fixed, 1);
    check(ar_points_read(_b) < 0, "no session: points_read");
    check(ar_face_write(1, _b) < 0, "no session: face_write");
    buffer_delete(_b);
};

// ---------------------------------------------------------------------------------------------------------------------
// The steps: each runs every frame until it returns true. step_state is cleared between steps; step_frames counts.
// ---------------------------------------------------------------------------------------------------------------------
steps = [];
add_step = function(_f) { array_push(steps, _f); };
stop_here = function() { step_index = array_length(steps); return false; };

add_step(function() // the library
{
    log("os_type " + string(os_type) + ", browser " + string(os_browser) + ", window " + string(window_get_width()) + "x" + string(window_get_height()));
    var _v = ar_get_version();
    log("version: " + _v);
    check(string_pos("GMAR", _v) == 1, "ar_get_version");
    if (native) check(string_pos("GMAR 1.0.0 (", _v) == 1, "version 1.0.0");
    near(ar_matrix_from_pose([1, 2, 3], [0, 0, 0, 1]), [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 2, 3, 1], 0.00001, "matrix_from_pose: move");
    var _h = sqrt(0.5);
    near(ar_matrix_from_pose([0, 0, 0], [0, _h, 0, _h], 2), [0, 0, -2, 0, 0, 2, 0, 0, 2, 0, 0, 0, 0, 0, 0, 1], 0.00001, "matrix_from_pose: 90 degrees around Y, scale 2");
    near(matrix_transform_vertex(ar_matrix_from_pose([0, 1, 0], [_h, 0, 0, _h]), 0, 0, 1), [0, 0, 0], 0.00001, "matrix_from_pose: 90 degrees around X turns +Z down");
    check_no_session(native ? ArError.NoSession : ArError.NotSupported);
    return true;
});

add_step(function() // where there is no AR every request answers once, clearly
{
    if (native && !desktop) return true;
    if (step_frames == 0)
    {
        equal(ar_is_available(), false, "no AR: is_available");
        ask();
        equal(ar_is_session_supported(ArMode.World, answer), native ? ArError.Ok : ArError.NotSupported, "no AR: is_session_supported returns");
        step_state.part = 0;
    }
    if (step_state.part == 0)
    {
        var _a = wait_answer("no AR: is_session_supported");
        if (_a == undefined) return false;
        equal(_a.supported, false, "no AR: supported = false");
        check(string_length(_a.error) > 5, "no AR: the reason: " + string(_a.error));
        ask();
        equal(ar_session_request(ArMode.World, undefined, answer), ArError.NotSupported, "no AR: session_request returns NotSupported");
        step_state.part = 1;
        return false;
    }
    if (step_state.part == 1)
    {
        var _a = wait_answer("no AR: session_request");
        if (_a == undefined) return false;
        equal(_a.success, false, "no AR: session_request fails");
        equal(_a.code, ArError.NotSupported, "no AR: session_request's code");
        ask();
        equal(ar_camera_permission_request(answer), ArError.NotSupported, "no AR: permission_request returns NotSupported");
        step_state.part = 2;
        return false;
    }
    var _a = wait_answer("no AR: permission_request");
    if (_a == undefined) return false;
    equal(_a.status, ArPermission.Denied, "no AR: permission status");
    equal(ar_camera_permission_status(), ArPermission.Denied, "no AR: camera_permission_status");
    equal(ar_simulation_is_enabled(), false, "simulation is off");
    check(ar_simulation_set_camera(0, 0, 0, 0, 0) < 0, "simulation_set_camera needs the simulation");
    check(ar_simulation_set_tracking(2) < 0, "simulation_set_tracking needs the simulation");
    if (!native)
    {
        equal(ar_simulation_set_enabled(true), ArError.NotSupported, "browser: no simulation");
        equal(ar_frames_set_enabled(true), ArError.NotSupported, "browser: no frames");
        equal(ar_set_event_callback(undefined), ArError.NotSupported, "browser: no events");
    }
    return true;
});

add_step(function() // wrong arguments
{
    if (!desktop) return true;
    if (step_frames == 0)
    {
        equal(ar_simulation_set_enabled(true), ArError.Ok, "simulation on");
        equal(ar_simulation_is_enabled(), true, "simulation_is_enabled");
        equal(ar_is_available(), true, "simulation: is_available");
        check(string_pos("simulation", ar_get_version()) > 0, "simulation: version says so");
        equal(ar_simulation_set_tracking(9), ArError.InvalidArgument, "simulation_set_tracking: wrong state");
        step_state.part = 0;
        step_state.cases = [[7, undefined, "wrong mode"], [ArMode.World, { plane_detection: 9 }, "wrong plane_detection"], [ArMode.World, { light_mode: -1 }, "wrong light_mode"],
            [ArMode.World, { depth_mode: 5 }, "wrong depth_mode"], [ArMode.World, { depth_near: 2, depth_far: 1 }, "near beyond far"], [ArMode.World, { depth_near: 0 }, "near 0"]];
        ask();
        equal(ar_is_session_supported(7, answer), ArError.InvalidArgument, "is_session_supported: wrong mode");
        return false;
    }
    var _a = wait_answer(step_state.part == 0 ? "is_session_supported: wrong mode" : step_state.cases[step_state.part - 1][2]);
    if (_a == undefined) return false;
    equal(_a.code, ArError.InvalidArgument, "its answer is InvalidArgument: " + string(_a.error));
    if (step_state.part == array_length(step_state.cases))
    {
        equal(ar_session_get_state(), ArState.None, "still no session");
        return true;
    }
    var _c = step_state.cases[step_state.part];
    step_state.part++;
    ask();
    equal(ar_session_request(_c[0], _c[1], answer), ArError.InvalidArgument, "session_request: " + _c[2]);
    return false;
});

add_step(function() // support and a session: the real one on a phone, the simulated one on the desktop
{
    if (!native) return true;
    if (step_frames == 0)
    {
        listen();
        step_state.part = 0;
        ask();
        equal(ar_is_session_supported(ArMode.World, answer), ArError.Ok, "is_session_supported(World)");
        return false;
    }
    if (step_state.part == 0)
    {
        if (array_length(answers) == 0)
        {
            if (step_frames < 900) return false;
            check(false, "no answer about support in 15 seconds");
            return stop_here();
        }
        var _a = answers[0];
        log("World: supported " + string(_a.supported) + ", needs_install " + string(_a.needs_install) + " " + string(_a.error));
        if (!_a.supported)
        {
            if (desktop) check(false, "the simulation supports World");
            else skip("this device has no AR: nothing more to test");
            return stop_here();
        }
        if (desktop) ar_simulation_set_camera(0, 1.5, 1, 0, -35);
        ask();
        equal(ar_session_request(ArMode.World, { plane_detection: ArPlaneDetection.Both, depth_mode: ArDepthMode.Auto, light_mode: ArLightMode.Hdr, depth_near: 0.1, depth_far: 50 }, answer),
            ArError.Ok, "session_request(World)");
        step_state.part = 1;
        return false;
    }
    if (array_length(answers) == 0)
    {
        // on a phone a person may have to read the permission dialog or install Google Play Services for AR first
        if (step_frames < (desktop ? 180 : 10800)) return false;
        check(false, "the session did not start");
        return stop_here();
    }
    if (!check(answers[0].success, "the session started " + string(answers[0].error))) return stop_here();
    session_started_at = current_time;
    log("timing: session started " + string(step_frames) + " frames after the request");
    log("features: " + string(answers[0].features));
    equal(answers[0].features, ar_session_get_features(), "the same features as ar_session_get_features");
    check(ar_session_has_feature(ArFeature.WorldTracking), "world tracking");
    equal(ar_session_get_state(), ArState.Running, "state Running");
    equal(ar_session_is_active(), true, "is_active");
    equal(ar_session_get_mode(), ArMode.World, "mode World");
    equal(ar_frame_get_id(), 0, "no frame yet");
    equal(ar_hit_test(1, 1), ArError.NoFrame, "hit_test before the first frame: NoFrame");
    equal(ar_session_request(ArMode.World), ArError.Busy, "a second session: Busy");
    equal(ar_simulation_set_enabled(false), ArError.Busy, "the simulation can't be switched during a session");
    return true;
});

add_step(function() // frames come, and tracking starts
{
    if (!native) return true;
    if (step_frames == 0) step_state.frames = 0;
    if (ar_frame_update(640, 480)) step_state.frames++;
    var _enough = step_state.frames >= 30 && (desktop || ar_tracking_get_state() == ArTracking.Normal);
    if (!_enough && step_frames < (desktop ? 120 : 1800)) return false;
    if (!check(step_state.frames >= 30, "camera frames: " + string(step_state.frames))) return stop_here();
    if (!desktop) log("timing: tracking " + string(ar_tracking_get_state()) + " (reason " + string(ar_tracking_get_reason()) + ") after " + string(current_time - session_started_at) + " ms, " + string(step_state.frames) + " frames");
    equal(ar_frame_get_id(), step_state.frames, "frame ids count up");
    check(ar_frame_get_time() > 0, "frame time");
    equal(ar_tracking_get_state(), ArTracking.Normal, "tracking is Normal");
    equal(ar_tracking_get_reason(), ArTrackingReason.None, "and has no reason");
    check(count_events(ArEventType.TrackingChanged) >= 1, "TrackingChanged came");
    equal(ar_view_get_count(), 1, "one view");
    equal(ar_frame_update(0, 10), false, "a view without a size gives no frame");
    if (!desktop) check_frame_maths(640, 480, "");
    return true;
});

session_started_at = 0;
add_step(function() // a real room: tracking and planes for 20 seconds while the person moves the phone (numbers only, no pictures)
{
    if (!native || desktop) return true;
    if (step_frames == 0)
    {
        step_state.t0 = current_time;
        step_state.first_plane = -1;
        step_state.last_log = -1;
        step_state.max_planes = 0;
        step_state.frames = 0;
        step_state.normal_frames = 0;
        step_state.path = 0;          // metres the phone travelled: ARCore and ARKit need some sideways movement to find points and planes
        step_state.last_pos = undefined;
        log("room: point the phone at the floor or a table and move it slowly");
        show_camera = true;
    }
    if (ar_frame_update(640, 480))
    {
        step_state.frames++;
        if (ar_tracking_get_state() == ArTracking.Normal) step_state.normal_frames++;
        var _pos = ar_viewer_get_position();
        if (ar_tracking_get_state() == ArTracking.Normal && is_array(_pos))
        {
            if (is_array(step_state.last_pos)) step_state.path += point_distance_3d(_pos[0], _pos[1], _pos[2], step_state.last_pos[0], step_state.last_pos[1], step_state.last_pos[2]);
            step_state.last_pos = _pos;
        }
    }
    var _ms = current_time - step_state.t0;
    var _planes = ar_plane_get_list(), _n = array_length(_planes), _h = 0, _v = 0;
    for (var _i = 0; _i < _n; _i++) { var _p = ar_plane_get(_planes[_i]); if (_p != undefined && _p.type == ArPlaneType.Vertical) _v++; else _h++; }
    step_state.max_planes = max(step_state.max_planes, _n);
    if (_n > 0 && step_state.first_plane < 0) step_state.first_plane = _ms;
    if (floor(_ms / 2000) != step_state.last_log)
    {
        step_state.last_log = floor(_ms / 2000);
        log("room " + string(floor(_ms / 1000)) + " s: tracking " + string(ar_tracking_get_state()) + " reason " + string(ar_tracking_get_reason()) + ", planes " + string(_n)
            + " (" + string(_h) + " horizontal, " + string(_v) + " vertical), points " + string(ar_points_get_count()) + ", moved " + string_format(step_state.path, 1, 2) + " m");
    }
    if (_ms < 20000) return false;
    show_camera = false;
    log("room result: " + string(step_state.frames) + " frames in 20 s, tracking Normal in " + string(step_state.normal_frames) + ", first plane after "
        + (step_state.first_plane < 0 ? "none" : string(step_state.first_plane) + " ms") + ", most planes " + string(step_state.max_planes) + ", phone moved " + string_format(step_state.path, 1, 2) + " m");
    // the distance only counts while tracking is Normal, so it says something only when tracking was Normal most of the time
    if (step_state.normal_frames > step_state.frames / 2 && step_state.path < 0.3) log("room: the phone moved less than 30 cm, too little for planes: a failed plane check here says nothing about GMAR");
    if (step_state.normal_frames <= step_state.frames / 2) log("room: tracking was not Normal, so the distance moved is unknown");
    check(step_state.frames >= 200, "camera frames in 20 s: " + string(step_state.frames));
    check(step_state.normal_frames > step_state.frames / 2, "tracking Normal most of the time");
    check(step_state.first_plane >= 0, "a plane was found in 20 s");
    return true;
});

plane_floor = 0; plane_table = 0; plane_wall = 0;
add_step(function() // the simulated room: planes
{
    if (!desktop) return true;
    if (step_frames < 5) return false; // events come with the next frame
    equal(count_events(ArEventType.PlaneAdded), 4, "four planes were found");
    equal(count_events(ArEventType.PlaneRemoved), 1, "one merged into another");
    check(count_events(ArEventType.PlaneUpdated) >= 10, "the floor grew: " + string(count_events(ArEventType.PlaneUpdated)) + " updates");
    var _list = ar_plane_get_list();
    equal(array_length(_list), 3, "three planes are left");
    for (var _i = 0; _i < array_length(_list); _i++)
    {
        var _p = ar_plane_get(_list[_i]);
        equal(_p.plane, _list[_i], "ar_plane_get answers for the plane asked for");
        if (_p.label == ArPlaneLabel.Floor) plane_floor = _list[_i];
        if (_p.label == ArPlaneLabel.Table) plane_table = _list[_i];
        if (_p.label == ArPlaneLabel.Wall) plane_wall = _list[_i];
    }
    if (!check(plane_floor > 0 && plane_table > 0 && plane_wall > 0, "floor, table and wall by label")) return stop_here();
    var _gone = last_event(ArEventType.PlaneRemoved);
    equal(_gone.value, plane_floor, "the merged plane says into which");
    equal(ar_plane_exists(_gone.handle), false, "and is gone");
    equal(ar_plane_exists(plane_floor), true, "plane_exists");
    var _f = ar_plane_get(plane_floor), _t = ar_plane_get(plane_table), _w = ar_plane_get(plane_wall);
    near([_f.width, _f.length], [4, 4], 0.001, "the floor is 4 x 4 m");
    equal(_f.type, ArPlaneType.HorizontalUp, "the floor faces up");
    equal(_f.tracked, true, "the floor is tracked");
    check(_f.revision > 5, "its revision counts changes");
    near([_t.width, _t.length], [0.8, 0.5], 0.001, "the table is 80 x 50 cm");
    near(_t.polygon, [-0.4, -0.25, 0.4, -0.25, 0.4, 0.25, -0.4, 0.25], 0.001, "the table's outline");
    near(ar_plane_get_position(plane_table), [0.6, 0.7, -1], 0.001, "the table's centre");
    near(ar_plane_get_orientation(plane_table), [0, 0, 0, 1], 0.001, "the table's orientation");
    equal(_w.type, ArPlaneType.Vertical, "the wall is vertical");
    var _m = ar_plane_get_matrix(plane_wall);
    near([_m[4], _m[5], _m[6]], [0, 0, 1], 0.001, "the wall's +Y is its normal: into the room");
    near(matrix_transform_vertex(_m, 2, 0, 1.25), [2, 0, -2], 0.001, "the wall's lower corner in the world");
    return true;
});

add_step(function() // the simulated room: poses, rays, hits
{
    if (!desktop) return true;
    ar_simulation_set_camera(0.3, 1.2, 0.9, 30, -20);
    ar_frame_update(640, 480);
    check_frame_maths(640, 480, "landscape: ");
    log("GameMaker's clip space: " + string(__ar_state().flip));
    near(ar_viewer_get_position(), [0.3, 1.2, 0.9], 0.0001, "the camera is where the simulation put it");
    near(ar_viewer_get_forward(), [-dsin(30) * dcos(20), -dsin(20), -dcos(30) * dcos(20)], 0.0001, "and looks where it was told to");
    ar_frame_update(300, 700);
    check_frame_maths(300, 700, "portrait: ");
    ar_frame_update(900, 300);
    check_frame_maths(900, 300, "wide: ");

    ar_simulation_set_camera(0.6, 2, -1, 0, -89);
    ar_frame_update(640, 480);
    var _s = ar_world_to_screen(0.6, 0.7, -1);
    equal(ar_hit_test(_s[0], _s[1], ArHitFilter.Planes), 2, "down on the table: the table and the floor below");
    var _h = ar_hit_test_get_result(0);
    equal(_h.plane, plane_table, "the table is nearer");
    equal(_h.type, ArHitType.PlanePolygon, "inside its outline");
    near(_h.distance, 1.3, 0.001, "1.3 m away");
    near(ar_hit_test_get_result_position(0), [0.6, 0.7, -1], 0.002, "its position");
    equal(ar_hit_test_get_result(1).plane, plane_floor, "the floor is second");
    check(ar_hit_test_get_result(2) == undefined && ar_hit_test_get_result(-1) == undefined, "no third result");

    ar_simulation_set_camera(0, 1.5, 0.5, 0, -45);
    ar_frame_update(640, 480);
    equal(ar_hit_test(320, 240, ArHitFilter.Planes), 1, "45 degrees down: the floor");
    near(ar_hit_test_get_result_position(0), [0, 0, -1], 0.002, "1.5 m ahead on the floor");
    var _m = ar_hit_test_get_result_matrix(0);
    near([_m[4], _m[5], _m[6], _m[8], _m[9], _m[10]], [0, 1, 0, 0, 0, 1], 0.001, "+Y up, +Z back to the player");
    near(ar_hit_test_get_result_orientation(0), [0, 0, 0, 1], 0.001, "its orientation");
    equal(ar_hit_test(320, 240), 2, "by default the estimated surface is there as well");

    equal(ar_hit_test_ray([-0.5, 1, 0], [0, 0, -5], ArHitFilter.Planes), 1, "a ray into the wall");
    near(ar_hit_test_get_result_position(0), [-0.5, 1, -2], 0.002, "where it hits");
    near(ar_hit_test_get_result(0).distance, 2, 0.002, "in metres, whatever the direction's length");
    _m = ar_hit_test_get_result_matrix(0);
    near([_m[4], _m[5], _m[6]], [0, 0, 1], 0.001, "+Y comes out of the wall");
    equal(ar_hit_test_ray([3, 1, 0], [0, -1, 0], ArHitFilter.Planes), 0, "beside the floor's outline: nothing");
    equal(ar_hit_test_ray([3, 1, 0], [0, -1, 0], ArHitFilter.PlaneInfinite), 2, "the endless surfaces of the floor and the table are hit");
    equal(ar_hit_test_ray([0, 1, 0], [0, 1, 0], ArHitFilter.All), 0, "up: nothing");
    equal(ar_hit_test_ray([0, 1, 0], [0, 0, 0]), ArError.InvalidArgument, "a ray without a direction");
    equal(ar_hit_test(1, 1, 0), ArError.InvalidArgument, "no filter at all");
    return true;
});

add_step(function() // anchors, and tracking lost and found
{
    if (!desktop) return true;
    events = [];
    equal(ar_hit_test(320, 240), 2, "floor: plane and estimate");
    var _a = ar_anchor_create_from_hit_test(0), _b = ar_anchor_create([1, 2, 3], [0, 1, 0, 0]);
    check(_a > 0 && _b > 0 && _a != _b, "two anchors: " + string(_a) + ", " + string(_b));
    equal(array_length(ar_anchor_get_list()), 2, "anchor_get_list");
    equal(ar_anchor_exists(_a), true, "anchor_exists");
    equal(ar_anchor_is_tracked(_a), true, "anchor_is_tracked");
    near(ar_anchor_get_position(_a), [0, 0, -1], 0.002, "the first stands on the floor");
    near(ar_anchor_get_position(_b), [1, 2, 3], 0.0001, "the second where it was put");
    near(ar_anchor_get_orientation(_b), [0, 1, 0, 0], 0.0001, "with its orientation");
    near(ar_anchor_get_matrix(_b), [-1, 0, 0, 0, 0, 1, 0, 0, 0, 0, -1, 0, 1, 2, 3, 1], 0.0001, "and its matrix");
    equal(ar_anchor_create_from_hit_test(50), ArError.InvalidHandle, "no such hit result");
    equal(ar_anchor_create([0, 0, 0], [0, 0, 0, 0]), ArError.InvalidArgument, "a quaternion of zeros");
    equal(ar_simulation_set_tracking(ArTracking.None, ArTrackingReason.ExcessiveMotion), ArError.Ok, "simulate lost tracking");
    ar_frame_update(640, 480);
    equal(ar_viewer_is_tracked(), false, "lost: viewer_is_tracked");
    equal(ar_view_get_count(), 0, "lost: no view to draw");
    equal(ar_views_apply(), 0, "lost: views_apply");
    equal(ar_tracking_get_reason(), ArTrackingReason.ExcessiveMotion, "lost: the reason");
    equal(ar_anchor_is_tracked(_a), false, "lost: the anchor isn't tracked");
    near(ar_anchor_get_position(_a), [0, 0, -1], 0.002, "lost: but keeps its last place");
    equal(ar_hit_test(320, 240), ArError.NotTracking, "lost: hit_test");
    equal(ar_anchor_create([0, 0, 0], [0, 0, 0, 1]), ArError.NotTracking, "lost: anchor_create");
    ar_simulation_set_tracking(ArTracking.Normal);
    ar_frame_update(640, 480);
    equal(ar_anchor_is_tracked(_a), true, "found again: the anchor is tracked");
    equal(ar_anchor_destroy(_a), ArError.Ok, "anchor_destroy");
    equal(ar_anchor_exists(_a), false, "it is gone");
    equal(ar_anchor_destroy(_a), ArError.InvalidHandle, "destroying it twice");
    ar_anchor_destroy(_b);
    var _made = 0, _r = 0;
    for (var _i = 0; _i < 300; _i++)
    {
        _r = ar_anchor_create([0, 0, 0], [0, 0, 0, 1]);
        if (_r < 0) break;
        _made++;
    }
    equal(_r, ArError.LimitReached, "a limit after " + string(_made) + " anchors");
    var _all = ar_anchor_get_list();
    for (var _i = 0; _i < array_length(_all); _i++) ar_anchor_destroy(_all[_i]);
    equal(array_length(ar_anchor_get_list()), 0, "all destroyed");
    return true;
});

add_step(function() // the events of the last step; light, depth, points
{
    if (!desktop) return true;
    if (step_frames < 5) return false;
    equal(count_events(ArEventType.TrackingChanged), 2, "TrackingChanged: lost and found");
    equal(count_events(ArEventType.AnchorTracking), 4, "AnchorTracking: two anchors, lost and found");
    var _l = ar_light_get();
    equal(_l.valid, true, "light: valid");
    near([_l.intensity, _l.temperature, _l.red, _l.green, _l.blue], [0.9, 5000, 1.05, 1, 0.9], 0.001, "light: values");
    equal(_l.has_direction, true, "light: direction in Hdr");
    near(point_distance_3d(0, 0, 0, _l.direction_x, _l.direction_y, _l.direction_z), 1, 0.001, "light: unit direction");
    equal(array_length(_l.harmonics), 27, "light: 27 harmonics");
    equal(ar_depth_is_available(), true, "depth is available");
    near(ar_depth_get(320, 240), 1.5 * sqrt(2), 0.02, "depth of the middle: the floor");
    equal(ar_depth_get(-50, 10), 0, "depth outside the view");
    equal(ar_points_get_count(), 25, "feature points");
    var _b = buffer_create(25 * 16, buffer_fixed, 1);
    equal(ar_points_read(_b), 25, "points_read");
    near([buffer_peek(_b, 0, buffer_f32), buffer_peek(_b, 4, buffer_f32), buffer_peek(_b, 8, buffer_f32), buffer_peek(_b, 12, buffer_f32)], [-2, 0, -2, 1], 0.0001, "the first point");
    equal(ar_points_read(_b, 8), ArError.InvalidArgument, "points_read: no room");
    buffer_delete(_b);
    return true;
});

// Rendering: the table's top is drawn over the camera image as a flat magenta rectangle. If projection, orientation and
// crop are right, it covers the table of the image exactly. ------------------------------------------------------------
table_mesh = -1;
grab = -1;
overlap = function(_surface, _tag) // the virtual table in _surface against the real one in the camera's own surface
{
    var _w = surface_get_width(_surface), _h = surface_get_height(_surface), _a = pixels_of(ar_camera_get_surface()), _b = pixels_of(_surface);
    var _both = 0, _real = 0, _virtual = 0;
    for (var _y = 0; _y < _h; _y += 3)
        for (var _x = 0; _x < _w; _x += 3)
        {
            var _o = (_y * _w + _x) * 4, _r = buffer_peek(_a, _o, buffer_u8), _g = buffer_peek(_a, _o + 1, buffer_u8);
            var _is_table = _r > 115 && _g < _r * 0.7, _is_magenta = buffer_peek(_b, _o, buffer_u8) > 240 && buffer_peek(_b, _o + 1, buffer_u8) < 16;
            _real += _is_table;
            _virtual += _is_magenta;
            _both += _is_table && _is_magenta;
        }
    buffer_delete(_a);
    buffer_delete(_b);
    var _iou = _both / max(1, _real + _virtual - _both);
    check(_real > 200 && _iou > 0.9, _tag + ": the virtual table lies on the real one (overlap " + string_format(_iou * 100, 1, 1) + "%, " + string(_real) + " / " + string(_virtual) + " samples)");
};
draw_table = function()
{
    if (table_mesh == -1)
    {
        table_mesh = demo_mesh_begin();
        demo_quad(table_mesh, [0.2, 0.7, -1.25], [1, 0.7, -1.25], [1, 0.7, -0.75], [0.2, 0.7, -0.75], $FF00FF);
        demo_mesh_end(table_mesh);
    }
    demo_3d_begin();
    demo_submit(table_mesh, GMAR_IDENTITY);
    demo_3d_end();
};

add_step(function() // in the Draw event's view
{
    if (!desktop) return true;
    var _w = surface_get_width(application_surface), _h = surface_get_height(application_surface);
    if (step_frames == 0)
    {
        ar_simulation_set_camera(0.1, 1.5, 0.3, -12, -35);
        check(ar_frame_update(), "frame_update without a size takes the application surface's");
        equal(ar_views_apply(), 1, "views_apply");
        equal(view_get_wport(0), _w, "the view fills it");
        return false;
    }
    if (step_frames < 4) { draw_job = function() { ar_camera_draw(); draw_table(); }; return false; }
    grab = surface_create(_w, _h); // the last Draw event's picture
    surface_copy(grab, 0, 0, application_surface);
    overlap(grab, "Draw event " + string(_w) + "x" + string(_h));
    surface_save(grab, "gmar_autotest_view.png");
    surface_free(grab);
    view_enabled = false;
    return true;
});

check_in_surface = function(_w, _h) // the same in a surface of our own, of any shape
{
    ar_frame_update(_w, _h);
    var _s = surface_create(_w, _h);
    surface_set_target(_s);
    draw_clear_alpha(c_black, 1);
    check(ar_camera_draw(), "camera_draw");
    camera_apply(ar_view_get_camera());
    draw_table();
    surface_reset_target();
    equal(surface_get_width(ar_camera_get_surface()), _w, "the camera's surface has the view's width");
    overlap(_s, "surface " + string(_w) + "x" + string(_h));
    surface_save(_s, "gmar_autotest_" + string(_w) + "x" + string(_h) + ".png");
    surface_free(_s);
};
add_step(function()
{
    if (!desktop) return true;
    switch (step_frames)
    {
        case 0: ar_simulation_set_camera(0.1, 1.5, 0.3, -12, -35); draw_job = function() { check_in_surface(640, 480); }; break;
        case 2: ar_simulation_set_camera(0.3, 1.5, 0.3, -12, -35); draw_job = function() { check_in_surface(360, 720); }; break;
        case 4: ar_simulation_set_camera(0.1, 1.5, 0.3, -12, -35); draw_job = function() { check_in_surface(900, 300); }; break;
    }
    return step_frames >= 6;
});

count_box = function(_y, _occlude) // pixels of a magenta cube at the table's middle, _y metres high
{
    var _v = demo_mesh_begin();
    demo_box(_v, 0.6, _y, -1, 0.16, 0.16, 0.16, $FF00FF, false);
    demo_mesh_end(_v);
    var _s = surface_create(640, 480);
    surface_set_target(_s);
    draw_clear_alpha(c_black, 1);
    ar_camera_draw();
    camera_apply(ar_view_get_camera());
    demo_3d_begin();
    if (_occlude) check(ar_occlusion_begin(), "occlusion_begin");
    demo_submit(_v, GMAR_IDENTITY);
    if (_occlude) ar_occlusion_end();
    demo_3d_end();
    surface_reset_target();
    if (_occlude) surface_save(_s, "gmar_autotest_occlusion_" + string(round(_y * 100)) + ".png");
    var _b = pixels_of(_s), _n = 0;
    for (var _i = 0; _i < 640 * 480; _i += 3) _n += buffer_peek(_b, _i * 4, buffer_u8) > 240 && buffer_peek(_b, _i * 4 + 1, buffer_u8) < 16;
    buffer_delete(_b);
    surface_free(_s);
    vertex_delete_buffer(_v);
    return _n;
};
add_step(function() // occlusion: a box under the table is hidden from above, one on it is not
{
    if (!desktop) return true;
    if (step_frames == 0)
    {
        ar_simulation_set_camera(0.6, 2, -0.4, 0, -70);
        draw_job = function()
        {
            ar_frame_update(640, 480);
            var _free = count_box(0.3, false), _hidden = count_box(0.3, true), _top_free = count_box(0.79, false), _top = count_box(0.79, true);
            check(_free > 500, "a box under the table without occlusion: " + string(_free) + " samples");
            equal(_hidden, 0, "with occlusion the table hides it");
            check(_top > _top_free * 0.97 && _top_free > 500, "a box on the table stays visible: " + string(_top) + " of " + string(_top_free));
        };
    }
    return step_frames >= 2;
});

add_step(function() // the camera image on a real phone: not black, and GameMaker's own drawing stays intact
{
    if (!native || desktop) return true;
    ar_frame_update();
    if (step_frames == 5) draw_job = function()
    {
        check(ar_camera_draw(), "camera_draw");
        var _s = ar_camera_get_surface();
        if (!check(_s != -1, "camera surface")) return;
        var _b = pixels_of(_s), _n = surface_get_width(_s) * surface_get_height(_s), _sum = 0, _min = 255, _max = 0;
        for (var _i = 0; _i < 400; _i++)
        {
            var _g = buffer_peek(_b, floor(_n * _i / 400) * 4 + 1, buffer_u8);
            _sum += _g;
            _min = min(_min, _g);
            _max = max(_max, _g);
        }
        buffer_delete(_b);
        check(_max - _min > 10, "the camera image has a picture: green " + string(_min) + " to " + string(_max) + ", average " + string(_sum / 400));
        // no picture of the camera is saved: on a phone it shows the player's room (only test patterns may leave the phone)
        var _t = surface_create(8, 8);
        surface_set_target(_t);
        draw_clear(c_lime);
        surface_reset_target();
        equal(surface_getpixel(_t, 4, 4), c_lime, "GameMaker still draws to its surfaces afterwards");
        surface_free(_t);
        log("light: " + string(ar_light_get()));
        log("depth available: " + string(ar_depth_is_available()) + ", planes " + string(array_length(ar_plane_get_list())) + ", points " + string(ar_points_get_count()));
        var _a = ar_anchor_create(ar_viewer_get_position(), [0, 0, 0, 1]);
        check(_a > 0, "an anchor where the phone is");
        equal(ar_anchor_destroy(_a), ArError.Ok, "and away again");
    };
    return step_frames >= 10;
});

add_step(function() // pause, resume, configure
{
    if (!native) return true;
    if (step_frames == 0)
    {
        events = [];
        step_state.frame = ar_frame_get_id();
        equal(ar_session_pause(), ArError.Ok, "pause");
        equal(ar_session_get_state(), ArState.Paused, "state Paused");
        equal(ar_session_is_active(), true, "paused is still active");
        equal(ar_frame_update(640, 480), false, "no new frames while paused");
        equal(ar_frame_exists(), true, "the last frame stays");
        equal(ar_session_resume(), ArError.Ok, "resume");
        equal(ar_session_get_state(), ArState.Running, "state Running");
    }
    if (step_frames < (desktop ? 5 : 120)) { ar_frame_update(640, 480); return false; }
    check(ar_frame_get_id() > step_state.frame, "frames again after resume");
    equal(count_events(ArEventType.SessionPaused), 1, "SessionPaused");
    equal(count_events(ArEventType.SessionResumed), 1, "SessionResumed");
    var _paused = last_event(ArEventType.SessionPaused);
    if (_paused != undefined) equal(_paused.value, 0, "paused by the game");
    equal(ar_session_configure({ plane_detection: 77 }), ArError.InvalidArgument, "configure: wrong value");
    equal(ar_session_configure({ plane_detection: ArPlaneDetection.Horizontal, light_mode: ArLightMode.Off, depth_mode: ArDepthMode.Off }), ArError.Ok, "configure");
    equal(ar_session_has_feature(ArFeature.VerticalPlanes), false, "no vertical planes now");
    equal(ar_session_has_feature(ArFeature.HorizontalPlanes), true, "horizontal ones still");
    equal(ar_light_get().valid, false, "no light estimate now");
    equal(ar_depth_is_available(), false, "no depth now");
    return true;
});

add_step(function() // reset
{
    if (!desktop) return true;
    if (step_frames == 0)
    {
        ar_frame_update(640, 480);
        step_state.old = ar_plane_get_list();
        equal(array_length(step_state.old), 2, "the wall went with vertical detection");
        step_state.anchor = ar_anchor_create([0, 0, 0], [0, 0, 0, 1]);
        return false;
    }
    if (step_frames == 3)
    {
        events = [];
        equal(ar_session_configure({ reset: true }), ArError.Ok, "configure: reset");
        equal(array_length(ar_plane_get_list()), 0, "reset: no planes");
        equal(ar_anchor_exists(step_state.anchor), false, "reset: no anchors");
    }
    if (step_frames < 30) { if (step_frames > 5) ar_frame_update(640, 480); return false; }
    equal(count_events(ArEventType.PlaneRemoved), 3, "reset: PlaneRemoved for both, and for the merge later");
    var _new = ar_plane_get_list();
    check(array_length(_new) == 2 && _new[0] != step_state.old[0], "reset: found again, with new handles");
    return true;
});

add_step(function() // end
{
    if (!native) return true;
    if (step_frames == 0)
    {
        events = [];
        equal(ar_frames_set_enabled(true), ArError.Ok, "frames for other extensions: on");
        check(ar_frames_get_state() >= 1, "frames_get_state " + string(ar_frames_get_state()));
        ar_frame_update(640, 480);
        equal(ar_frames_set_enabled(false), ArError.Ok, "off");
        equal(ar_frames_get_state(), 0, "frames_get_state 0");
        equal(ar_session_end(), ArError.Ok, "session_end");
        equal(ar_frame_exists(), false, "no frame after the end");
        check_no_session(ArError.NoSession);
        return false;
    }
    if (step_frames < 5) return false;
    equal(count_events(ArEventType.SessionEnded), 1, "SessionEnded");
    var _ended = last_event(ArEventType.SessionEnded);
    if (_ended != undefined) equal(_ended.value, 1, "ended by the game");
    return true;
});

add_step(function() // faces
{
    if (!desktop) return true;
    if (step_frames == 0)
    {
        events = [];
        ask();
        ar_simulation_set_camera(0, 1.5, 0, 0, 0);
        equal(ar_session_request(ArMode.Face, undefined, answer), ArError.Ok, "session_request(Face)");
    }
    ar_frame_update(640, 480);
    if (step_frames < 10) return false;
    check(array_length(answers) == 1 && answers[0].success, "face session started");
    check(ar_session_has_feature(ArFeature.FaceTracking), "face tracking");
    equal(ar_session_has_feature(ArFeature.WorldTracking), false, "no world tracking");
    equal(count_events(ArEventType.FaceAdded), 1, "FaceAdded");
    var _list = ar_face_get_list();
    if (!equal(array_length(_list), 1, "one face")) return true;
    var _f = _list[0];
    equal(ar_face_is_tracked(_f), true, "face_is_tracked");
    near(ar_face_get_position(_f), [0, 1.5, -0.5], 0.001, "half a metre away");
    var _m = ar_face_get_matrix(_f);
    near([_m[8], _m[9], _m[10]], [0, 0, 1], 0.001, "+Z comes out of the face");
    near(ar_face_get_orientation(_f), [0, 0, 0, 1], 0.001, "its orientation");
    equal(ar_face_get_vertex_count(_f), 6, "the mesh as a triangle list");
    var _b = buffer_create(6 * 32, buffer_fixed, 1);
    equal(ar_face_write(_f, _b), 6, "face_write");
    near([buffer_peek(_b, 0, buffer_f32), buffer_peek(_b, 4, buffer_f32), buffer_peek(_b, 20, buffer_f32), buffer_peek(_b, 36, buffer_f32)], [-0.08, 0.1, 1, -0.1], 0.0001, "position, normal, the next vertex");
    equal(ar_face_write(_f, _b, 32), ArError.InvalidArgument, "face_write: no room");
    equal(ar_face_write(999, _b), ArError.InvalidHandle, "face_write: no such face");
    buffer_delete(_b);
    near(ar_face_get_blend_shape(_f, "jawOpen"), 0.25, 0.001, "blend shape");
    equal(ar_face_get_blend_shape(_f, "nonsense"), -1, "unknown blend shape");
    equal(array_length(ar_plane_get_list()), 0, "no planes in a face session");
    equal(ar_session_end(), ArError.Ok, "session_end");
    return true;
});

add_step(function() // no callback, no events
{
    if (!native) return true;
    if (step_frames == 0)
    {
        equal(ar_set_event_callback(undefined), ArError.Ok, "clear the event callback");
        events = [];
        if (desktop)
        {
            ar_session_request(ArMode.World);
            ar_frame_update(64, 64);
            ar_session_end();
        }
    }
    if (step_frames < 5) return false;
    equal(array_length(events), 0, "no events without a callback");
    if (desktop) equal(ar_simulation_set_enabled(false), ArError.Ok, "simulation off");
    return true;
});

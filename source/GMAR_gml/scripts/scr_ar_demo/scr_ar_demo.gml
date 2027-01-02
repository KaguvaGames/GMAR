// The demo's drawing helpers. Nothing here belongs to GMAR: the public API is GMAR_Tools.

#macro AR_AUTOTEST false
#macro Autotest:AR_AUTOTEST true

#macro UI_DARK $2A1E16
#macro UI_ACCENT $F0A028
#macro UI_WHITE $FFFFFF

/// The demo's 3D vertex format: position, colour, texture coordinate
function demo_format() {
    static _f = undefined;
    if (_f == undefined) {
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_colour();
        vertex_format_add_texcoord();
        _f = vertex_format_end();
    }
    return _f;
}

/// Starts a mesh; add shapes, then demo_mesh_end
function demo_mesh_begin() {
    var _v = vertex_create_buffer();
    vertex_begin(_v, demo_format());
    return _v;
}
function demo_mesh_end(_v) {
    vertex_end(_v);
    vertex_freeze(_v);
    return _v;
}

function demo_triangle(_v, _a, _b, _c, _colour, _alpha = 1) {
    vertex_position_3d(_v, _a[0], _a[1], _a[2]); vertex_colour(_v, _colour, _alpha); vertex_texcoord(_v, 0, 0);
    vertex_position_3d(_v, _b[0], _b[1], _b[2]); vertex_colour(_v, _colour, _alpha); vertex_texcoord(_v, 0, 0);
    vertex_position_3d(_v, _c[0], _c[1], _c[2]); vertex_colour(_v, _colour, _alpha); vertex_texcoord(_v, 0, 0);
}
function demo_quad(_v, _a, _b, _c, _d, _colour, _alpha = 1) {
    demo_triangle(_v, _a, _b, _c, _colour, _alpha);
    demo_triangle(_v, _a, _c, _d, _colour, _alpha);
}

/// A box with simple baked light: centre and size in metres
function demo_box(_v, _x, _y, _z, _w, _h, _d, _colour, _shaded = true) {
    var _x0 = _x - _w / 2, _x1 = _x + _w / 2, _y0 = _y - _h / 2, _y1 = _y + _h / 2, _z0 = _z - _d / 2, _z1 = _z + _d / 2;
    var _side = _shaded ? merge_colour(_colour, c_black, 0.25) : _colour, _front = _shaded ? merge_colour(_colour, c_black, 0.12) : _colour;
    var _under = _shaded ? merge_colour(_colour, c_black, 0.5) : _colour;
    demo_quad(_v, [_x0, _y1, _z0], [_x0, _y1, _z1], [_x1, _y1, _z1], [_x1, _y1, _z0], _colour);
    demo_quad(_v, [_x0, _y0, _z0], [_x1, _y0, _z0], [_x1, _y0, _z1], [_x0, _y0, _z1], _under);
    demo_quad(_v, [_x0, _y0, _z1], [_x1, _y0, _z1], [_x1, _y1, _z1], [_x0, _y1, _z1], _front);
    demo_quad(_v, [_x0, _y0, _z0], [_x0, _y1, _z0], [_x1, _y1, _z0], [_x1, _y0, _z0], _front);
    demo_quad(_v, [_x0, _y0, _z0], [_x0, _y0, _z1], [_x0, _y1, _z1], [_x0, _y1, _z0], _side);
    demo_quad(_v, [_x1, _y0, _z0], [_x1, _y1, _z0], [_x1, _y1, _z1], [_x1, _y0, _z1], _side);
}

/// A flat ring lying on the xz plane
function demo_ring(_v, _inner, _outer, _colour, _alpha = 1) {
    for (var _i = 0; _i < 32; _i++) {
        var _a = _i * 11.25, _b = _a + 11.25;
        demo_quad(_v, [lengthdir_x(_inner, _a), 0.002, lengthdir_y(_inner, _a)], [lengthdir_x(_outer, _a), 0.002, lengthdir_y(_outer, _a)],
            [lengthdir_x(_outer, _b), 0.002, lengthdir_y(_outer, _b)], [lengthdir_x(_inner, _b), 0.002, lengthdir_y(_inner, _b)], _colour, _alpha);
    }
}

/// A soft round shadow on the xz plane
function demo_shadow(_v, _radius) {
    for (var _i = 0; _i < 24; _i++) {
        var _a = _i * 15, _b = _a + 15;
        vertex_position_3d(_v, 0, 0.001, 0); vertex_colour(_v, c_black, 0.45); vertex_texcoord(_v, 0, 0);
        vertex_position_3d(_v, lengthdir_x(_radius, _a), 0.001, lengthdir_y(_radius, _a)); vertex_colour(_v, c_black, 0); vertex_texcoord(_v, 0, 0);
        vertex_position_3d(_v, lengthdir_x(_radius, _b), 0.001, lengthdir_y(_radius, _b)); vertex_colour(_v, c_black, 0); vertex_texcoord(_v, 0, 0);
    }
}

/// Draws a mesh at a world matrix
function demo_submit(_mesh, _matrix) {
    matrix_set(matrix_world, _matrix);
    vertex_submit(_mesh, pr_trianglelist, -1);
    matrix_set(matrix_world, GMAR_IDENTITY);
}

/// The surfaces AR found, as points of light. A surface's mesh is made again only when it changed. _stage: an ArStage, for the depth
function demo_draw_planes(_cache, _stage, _clock) {
    var _list = ar_plane_get_list(), _eye = ar_viewer_get_position(), _s = shd_ar_plane;
    gpu_push_state();
    gpu_set_zwriteenable(false);
    gpu_set_blendmode_ext(bm_one, bm_one);
    shader_set(_s);
    _stage.u4(_s, "u_hide", _stage.see_depth(_s), 0.02, 0, 0);
    for (var _i = 0; _i < array_length(_list); _i++) {
        var _key = string(_list[_i]);
        var _p = ar_plane_get(_list[_i]);
        if (_p == undefined || !_p.tracked) continue;
        var _entry = _cache[$ _key];
        if (_entry == undefined || _entry.revision != _p.revision) {
            var _born = _entry == undefined ? _clock : _entry.born;
            if (_entry != undefined) vertex_delete_buffer(_entry.mesh);
            var _colour = _p.type == ArPlaneType.Vertical ? make_colour_rgb(255, 150, 60) : (_p.label == 4 || _p.pose[1] > _eye[1] - 1.1 ? make_colour_rgb(190, 110, 255) : make_colour_rgb(40, 200, 255));
            var _v = demo_mesh_begin(), _n = array_length(_p.polygon) div 2;
            for (var _k = 0; _k < _n; _k++) {
                var _l = (_k + 1) mod _n;
                var _a = [_p.polygon[_k * 2], 0.002, _p.polygon[_k * 2 + 1]], _b = [_p.polygon[_l * 2], 0.002, _p.polygon[_l * 2 + 1]];
                var _ka = max(0, 1 - 0.012 / max(0.02, point_distance(0, 0, _a[0], _a[2]))), _kb = max(0, 1 - 0.012 / max(0.02, point_distance(0, 0, _b[0], _b[2])));
                var _ai = [_a[0] * _ka, 0.002, _a[2] * _ka], _bi = [_b[0] * _kb, 0.002, _b[2] * _kb];
                demo_triangle(_v, [0, 0.002, 0], _ai, _bi, _colour, 0);
                demo_quad(_v, _ai, _a, _b, _bi, _colour, 1);
            }
            _entry = { mesh: demo_mesh_end(_v), revision: _p.revision, born: _born };
            _cache[$ _key] = _entry;
        }
        var _m = ar_matrix_from_pose([_p.pose[0], _p.pose[1], _p.pose[2]], [_p.pose[3], _p.pose[4], _p.pose[5], _p.pose[6]]);
        // the wave starts at the point of the surface that is nearest to the player
        var _d = ar3_minus(_eye, [_m[12], _m[13], _m[14]]), _x = ar3_dot(_d, [_m[0], _m[1], _m[2]]), _z = ar3_dot(_d, [_m[8], _m[9], _m[10]]);
        _stage.u4(_s, "u_wave", (_clock - _entry.born) * 0.95, clamp(_x, -_p.width * 0.5, _p.width * 0.5), clamp(_z, -_p.length * 0.5, _p.length * 0.5), 0.55);
        demo_submit(_entry.mesh, _m);
    }
    shader_reset();
    gpu_pop_state();
}
function demo_free_planes(_cache) {
    var _names = struct_get_names(_cache);
    for (var _i = 0; _i < array_length(_names); _i++) vertex_delete_buffer(_cache[$ _names[_i]].mesh);
}

/// GPU state for the 3D part of a Draw event
function demo_3d_begin() {
    gpu_push_state();
    gpu_set_ztestenable(true);
    gpu_set_zwriteenable(true);
    gpu_set_cullmode(cull_noculling);
    gpu_set_alphatestenable(false);
}
function demo_3d_end() { gpu_pop_state(); }

// ---------------------------------------------------------------------------------------------------------------------
// GUI, in units of 1/720 of the screen's short side
// ---------------------------------------------------------------------------------------------------------------------
function demo_gui_begin() {
    draw_set_font(-1);
    draw_set_alpha(1);
    draw_set_colour(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
function demo_text(_x, _y, _text, _scale = 1.6, _colour = UI_WHITE, _halign = fa_left) {
    draw_set_halign(_halign);
    draw_text_transformed_colour(_x + 2, _y + 2, _text, _scale, _scale, 0, c_black, c_black, c_black, c_black, 0.6);
    draw_text_transformed_colour(_x, _y, _text, _scale, _scale, 0, _colour, _colour, _colour, _colour, 1);
    draw_set_halign(fa_left);
}
function demo_panel(_x, _y, _w, _h, _colour = UI_DARK, _alpha = 0.78) {
    draw_set_alpha(_alpha);
    draw_roundrect_colour_ext(_x, _y, _x + _w, _y + _h, 22, 22, _colour, _colour, false);
    draw_set_alpha(1);
}
/// Draws a button; true in the step it is tapped
function demo_button(_x, _y, _w, _h, _text, _on = false) {
    var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
    var _over = point_in_rectangle(_mx, _my, _x, _y, _x + _w, _y + _h);
    demo_panel(_x, _y, _w, _h, _on ? UI_ACCENT : (_over && device_mouse_check_button(0, mb_left) ? $604838 : UI_DARK), 0.88);
    draw_set_valign(fa_middle);
    demo_text(_x + _w / 2, _y + _h / 2, _text, 1.7, UI_WHITE, fa_center);
    draw_set_valign(fa_top);
    if (_over) obj_ar_app.on_button = true;
    return _over && device_mouse_check_button_pressed(0, mb_left);
}
/// The top bar every AR page has: back, title and what the player should do now
function demo_top_bar(_title) {
    var _w = display_get_gui_width();
    demo_panel(0, 0, _w, 92, UI_DARK, 0.6);
    if (demo_button(12, 14, 130, 64, "< Back")) obj_ar_app.leave = true;
    demo_text(160, 14, _title, 1.9);
    demo_text(160, 52, demo_hint(), 1.4, $C0E0FF);
}
/// What the tracking state means to a player
function demo_hint() {
    switch (ar_session_get_state()) {
        case ArState.None: return obj_ar_app.message;
        case ArState.Starting: return "Starting the camera...";
        case ArState.Paused: return "Paused";
    }
    if (ar_tracking_get_state() == ArTracking.Normal) {
        if (ar_session_get_mode() == ArMode.World && array_length(ar_plane_get_list()) == 0) return "Move the phone slowly over a floor or a table";
        return "";
    }
    switch (ar_tracking_get_reason()) {
        case ArTrackingReason.ExcessiveMotion: return "Move more slowly";
        case ArTrackingReason.InsufficientFeatures: return "Point at something with more detail";
        case ArTrackingReason.InsufficientLight: return "More light is needed";
        case ArTrackingReason.Relocalizing: return "Go back to where you were";
        case ArTrackingReason.CameraUnavailable: return "Another app is using the camera";
    }
    return "Move the phone slowly";
}
/// true in the step the player taps the AR view itself. Call it after drawing the buttons.
function demo_tapped() { return device_mouse_check_button_pressed(0, mb_left) && !obj_ar_app.on_button; }
/// A tap's position in AR view pixels
function demo_tap_x() { return device_mouse_x_to_gui(0) / display_get_gui_width() * surface_get_width(application_surface); }
function demo_tap_y() { return device_mouse_y_to_gui(0) / display_get_gui_height() * surface_get_height(application_surface); }

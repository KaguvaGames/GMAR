/// A small world grows on your table. On a phone it stands on the real one; on the desktop the room is pretend too, and a camera flies by itself until
/// you take it (right mouse button, WASD).
show = obj_ar_app.show;
simulated = obj_ar_app.simulated;
auto = simulated;       // the camera flies by itself
clock = 0;              // seconds on this page
grown = 0;              // seconds since the world was put down
anchor = 0;
spin = 0;               // the world's turn, degrees: its village looks at the player
radius = 0.2;           // metres
target = undefined;     // the place in the middle of the view: [x, y, z]
ring = 0;
night = 0;
night_wanted = false;
canvas_room = -1;
canvas_world = -1;
wide = show ? 2560 : 0;
frame = 0;

on_event = function(_e) { if (_e.type == ArEventType.SessionEnded) clear(); };
clear = function()
{
    if (anchor > 0) ar_anchor_destroy(anchor);
    anchor = 0;
    grown = 0;
};
/// Puts the world on what is at that point of the view
tap = function(_x, _y)
{
    if (ar_hit_test(_x, _y) < 1) return;
    if (abs(ar_hit_test_get_result_matrix(0)[5]) < 0.9) return;     // a wall
    clear();
    anchor = max(ar_anchor_create_from_hit_test(0), 0);
    if (anchor == 0) return;
    var _p = ar_anchor_get_position(anchor), _c = ar_viewer_get_position();
    if (_p == undefined) _p = ar_hit_test_get_result_position(0);
    spin = point_direction(0, 0, _c[2] - _p[2], -(_c[0] - _p[0]));
};
/// The desktop's own camera: from a point to a point
look = function(_x, _y, _z, _tx, _ty, _tz)
{
    var _s = obj_ar_app.sim;
    _s.x = _x; _s.y = _y; _s.z = _z;
    _s.yaw = darctan2(-(_tx - _x), -(_tz - _z));
    _s.pitch = darctan2(_ty - _y, point_distance(_x, _z, _tx, _tz));
};
ease = function(_t, _from, _to) { var _v = clamp((_t - _from) / (_to - _from), 0, 1); return _v * _v * (3 - 2 * _v); };
fly = function(_t)
{
    var _a = ease(_t, 0, 3.0), _b = ease(_t, 7.5, 11), _o = 90 - 6 - 44 * ease(_t, 8, 15) + 82 * ease(_t, 14, 26), _d = lerp(0.62, 0.54, ease(_t, 14, 20));
    var _x = lerp(lerp(-0.15, 0.50, _a), 0.6 + dcos(_o) * _d, _b), _y = lerp(lerp(1.50, 1.24, _a), 1.10 - 0.09 * ease(_t, 13, 19) + 0.12 * ease(_t, 20, 26), _b);
    var _z = lerp(lerp(0.75, -0.18, _a), -1 + dsin(_o) * _d, _b);
    look(_x, _y, _z, lerp(0.25, 0.6, _a), lerp(0.95, 0.7, _a) + 0.06 * _b, lerp(-1.6, -1, _a));
};

/// The picture of the shader: 0 the pretend room, 1 the world over it, 2 the world over the real camera
paint = function(_surface, _which, _pixels)
{
    var _gw = surface_get_width(application_surface), _gh = surface_get_height(application_surface), _h = max(round(_pixels * _gh / _gw), 1);
    if (surface_exists(_surface) && (surface_get_width(_surface) != _pixels || surface_get_height(_surface) != _h)) surface_free(_surface);
    if (!surface_exists(_surface)) _surface = surface_create(_pixels, _h);
    var _m = ar_viewer_get_matrix(), _p = ar_view_get_projection_matrix(), _set = function(_name, _a, _b, _c, _d) { shader_set_uniform_f(shader_get_uniform(shd_ar_world, _name), _a, _b, _c, _d); };
    if (_m == undefined) return _surface;
    var _at = anchor > 0 ? ar_anchor_get_position(anchor) : target;
    if (_at == undefined) _at = [0, -9, 0];
    var _light = ar_light_get(), _turn = anchor > 0 ? spin : 0, _full = simulated && auto ? ease(clock, 7, 9) : 1;
    surface_set_target(_surface);
    draw_clear_alpha(c_black, 0);
    shader_set(shd_ar_world);
    _set("u_mode", _which, clock, _p[8], night);
    _set("u_pos", _m[12], _m[13], _m[14], 1);
    _set("u_right", _m[0], _m[1], _m[2], _p[0]);
    _set("u_up", _m[4], _m[5], _m[6], abs(_p[5]));
    _set("u_back", _m[8], _m[9], _m[10], 0);
    _set("u_place", _at[0], _at[1], _at[2], radius);
    _set("u_spin", dcos(_turn), dsin(_turn), ring, _which == 2 && _light.valid ? clamp(0.45 + 0.55 * _light.intensity, 0.4, 1.3) : 1);
    _set("u_grow", ease(grown, 0, 0.9), clamp((grown - 0.7) / 1.5, 0, 1), clamp((grown - 1.9) / 1.8, 0, 1), _p[5] < 0 ? -_p[9] : _p[9]);
    _set("u_phone", 0.5, 0.5, _full >= 1 ? 2 : lerp(0.30, 0.56, _full), _full >= 1 ? 2 : lerp(0.27, 0.56, _full));
    gpu_push_state();
    gpu_set_blendenable(false);
    gpu_set_ztestenable(false);
    gpu_set_cullmode(cull_noculling);
    draw_primitive_begin_texture(pr_trianglestrip, -1);
    draw_vertex_texture(0, 0, 0, 0);
    draw_vertex_texture(_pixels, 0, 1, 0);
    draw_vertex_texture(0, _h, 0, 1);
    draw_vertex_texture(_pixels, _h, 1, 1);
    draw_primitive_end();
    gpu_pop_state();
    shader_reset();
    surface_reset_target();
    return _surface;
};
paint_all = function(_pixels)
{
    if (simulated) canvas_room = paint(canvas_room, 0, _pixels);
    canvas_world = paint(canvas_world, simulated ? 1 : 2, _pixels);
};
/// The widest picture that this graphics card draws in less than 24 ms
measure = function()
{
    paint_all(240);
    surface_getpixel(canvas_world, 2, 2);
    var _t0 = get_timer();
    repeat (3) paint_all(400);
    surface_getpixel(canvas_world, 2, 2);
    var _ms = (get_timer() - _t0) / 3000, _sizes = [320, 400, 560, 720, 960, 1280], _best = 320;
    for (var _i = 1; _i < array_length(_sizes); _i++) if (_ms * sqr(_sizes[_i] / 400) < 24) _best = _sizes[_i];
    return _best;
};
obj_ar_app.start(id, ArMode.World, { plane_detection: ArPlaneDetection.Horizontal, depth_near: 0.05, depth_far: 30 });

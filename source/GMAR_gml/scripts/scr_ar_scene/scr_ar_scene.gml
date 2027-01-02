// What the demo's pages share: models, the light of the room, what is hidden behind real things, and light in the air.
// On a phone the room is the real one; on a computer shd_ar_room draws one where GMAR's simulated room is.

// ---------------------------------------------------------------------------------------------------- small mathematics
function ar3_minus(_a, _b) { return [_a[0] - _b[0], _a[1] - _b[1], _a[2] - _b[2]]; }
function ar3_plus(_a, _b, _k = 1) { return [_a[0] + _b[0] * _k, _a[1] + _b[1] * _k, _a[2] + _b[2] * _k]; }
function ar3_dot(_a, _b) { return _a[0] * _b[0] + _a[1] * _b[1] + _a[2] * _b[2]; }
function ar3_cross(_a, _b) { return [_a[1] * _b[2] - _a[2] * _b[1], _a[2] * _b[0] - _a[0] * _b[2], _a[0] * _b[1] - _a[1] * _b[0]]; }
function ar3_length(_a) { return sqrt(ar3_dot(_a, _a)); }
function ar3_unit(_a) { var _l = max(0.000001, ar3_length(_a)); return [_a[0] / _l, _a[1] / _l, _a[2] / _l]; }
function ar3_mix(_a, _b, _k) { return [_a[0] + (_b[0] - _a[0]) * _k, _a[1] + (_b[1] - _a[1]) * _k, _a[2] + (_b[2] - _a[2]) * _k]; }
function ar3_soft(_k) { _k = clamp(_k, 0, 1); return _k * _k * (3 - 2 * _k); }
/// From 0 to 1 while _t goes from _from to _to, softly
function ar3_ramp(_t, _from, _to) { return ar3_soft((_t - _from) / (_to - _from)); }
/// Turns (degrees, around +Y, then its own X and Z), a size and a place
function ar3_place(_at, _yaw = 0, _pitch = 0, _roll = 0, _size = 1)
{
    var _m = matrix_multiply(matrix_build(0, 0, 0, 0, 0, _roll, _size, _size, _size), matrix_build(0, 0, 0, _pitch, 0, 0, 1, 1, 1));
    return matrix_multiply(_m, matrix_build(_at[0], _at[1], _at[2], 0, _yaw, 0, 1, 1, 1));
}
/// A way through points: [[second, x, y, z, ...], ...] gives [x, y, z, ...]
function ar3_way(_keys, _t)
{
    var _n = array_length(_keys), _i = 0;
    while (_i < _n - 2 && _keys[_i + 1][0] < _t) _i++;
    var _p0 = _keys[max(_i - 1, 0)], _p1 = _keys[_i], _p2 = _keys[_i + 1], _p3 = _keys[min(_i + 2, _n - 1)];
    var _h = _p2[0] - _p1[0], _u = clamp((_t - _p1[0]) / _h, 0, 1), _uu = _u * _u, _uuu = _uu * _u, _out = [];
    for (var _k = 1; _k < array_length(_p1); _k++)
    {
        var _m1 = (_i == 0 ? (_p2[_k] - _p1[_k]) / _h : (_p2[_k] - _p0[_k]) / (_p2[0] - _p0[0])) * _h;
        var _m2 = (_i == _n - 2 ? (_p2[_k] - _p1[_k]) / _h : (_p3[_k] - _p1[_k]) / (_p3[0] - _p1[0])) * _h;
        array_push(_out, (2 * _uuu - 3 * _uu + 1) * _p1[_k] + (_uuu - 2 * _uu + _u) * _m1 + (3 * _uu - 2 * _uuu) * _p2[_k] + (_uuu - _uu) * _m2);
    }
    return _out;
}

// ---------------------------------------------------------------------------------------------------- models
/// The models of datafiles/ar/<name>.bin (tools/make_models.py), by name. They stay loaded
function ar_demo_models(_name)
{
    static _all = {};
    static _format = undefined;
    if (struct_exists(_all, _name)) return _all[$ _name];
    if (_format == undefined)
    {
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_colour();
        vertex_format_add_custom(vertex_type_colour, vertex_usage_texcoord);
        _format = vertex_format_end();
    }
    var _out = {}, _b = buffer_load("ar/" + _name + ".bin");
    _all[$ _name] = _out;
    if (_b < 0) { show_debug_message("GMAR: no models " + _name); return _out; }
    var _n = buffer_peek(_b, 0, buffer_u32);
    for (var _i = 0; _i < _n; _i++)
    {
        var _key = "";
        for (var _c = 0; _c < 16; _c++) { var _ch = buffer_peek(_b, 4 + _i * 24 + _c, buffer_u8); if (_ch != 0) _key += chr(_ch); }
        var _v = vertex_create_buffer_from_buffer_ext(_b, _format, buffer_peek(_b, 4 + _i * 24 + 16, buffer_u32), buffer_peek(_b, 4 + _i * 24 + 20, buffer_u32));
        vertex_freeze(_v);
        _out[$ _key] = _v;
    }
    buffer_delete(_b);
    return _out;
}

// ---------------------------------------------------------------------------------------------------- the room and its light
/// _models: a scene of ar_demo_models. Each frame: begin() in Draw, then things()/put()/things_end(), glow.draw(stage)
function ArStage(_models) constructor
{
    models = ar_demo_models(_models);
    simulated = obj_ar_app.simulated;
    clock = 0;
    night = 0;
    lamp_power = 1;             // the drawn room's own lamp
    furniture = [1, 1];         // the drawn room's table; its shelf and picture
    chair = [-0.62, -1.45, -0.6];
    plant = [1.45, -1.62];
    lamp = [0.12, -1.72];
    balls = [];                 // [x, y, z, radius]: what throws a soft shadow in the drawn room
    lamps = [];                 // { at, power, colour: [r, g, b] }: light that the page brings, on the room and on the models
    far_light = undefined;      // another light for the models: { sun, colour, sky, low, haze, thick }
    pane = true;                // the models stand where the drawn room's window lets the sun in, in the world's own space
    soft = 0;                   // over 0: the drawn room out of focus
    pixels = obj_ar_app.show == "" ? 0 : surface_get_width(application_surface);
    colours = -1;
    depths = -1;
    depth_now = -1;
    blurred = -1;
    white = undefined;
    flat = -1;
    hiding = false;

    static u4 = function(_shader, _name, _a, _b, _c, _d) { shader_set_uniform_f(shader_get_uniform(_shader, _name), _a, _b, _c, _d); };
    static list4 = function(_shader, _name, _list, _n)
    {
        var _flat = array_create(_n * 4, 0);
        for (var _i = 0; _i < min(_n, array_length(_list)); _i++) for (var _k = 0; _k < 4; _k++) _flat[_i * 4 + _k] = _list[_i][_k];
        shader_set_uniform_f_array(shader_get_uniform(_shader, _name), _flat);
    };
    static full = function(_surface, _pixels)
    {
        var _h = max(round(_pixels * surface_get_height(application_surface) / surface_get_width(application_surface)), 1);
        if (surface_exists(_surface) && (surface_get_width(_surface) != _pixels || surface_get_height(_surface) != _h)) surface_free(_surface);
        return surface_exists(_surface) ? _surface : surface_create(_pixels, _h);
    };
    static quad = function(_surface)
    {
        var _w = surface_get_width(_surface), _h = surface_get_height(_surface);
        draw_primitive_begin_texture(pr_trianglestrip, white == undefined ? -1 : white);
        draw_vertex_texture(0, 0, 0, 0); draw_vertex_texture(_w, 0, 1, 0); draw_vertex_texture(0, _h, 0, 1); draw_vertex_texture(_w, _h, 1, 1);
        draw_primitive_end();
    };
    static paint = function(_surface, _which, _pixels)
    {
        _surface = full(_surface, _pixels);
        var _m = ar_viewer_get_matrix(), _p = ar_view_get_projection_matrix(), _s = shd_ar_room;
        if (_m == undefined) return _surface;
        surface_set_target(_surface);
        draw_clear_alpha(c_black, 1);
        shader_set(_s);
        u4(_s, "u_mode", _which, clock, _p[8], night);
        u4(_s, "u_pos", _m[12], _m[13], _m[14], 1);
        u4(_s, "u_right", _m[0], _m[1], _m[2], _p[0]);
        u4(_s, "u_up", _m[4], _m[5], _m[6], abs(_p[5]));
        u4(_s, "u_back", _m[8], _m[9], _m[10], _p[5] < 0 ? -_p[9] : _p[9]);
        u4(_s, "u_set", furniture[0], furniture[1], lamp_power, 0);
        u4(_s, "u_chair", chair[0], chair[1], chair[2], 0);
        u4(_s, "u_plant", plant[0], plant[1], lamp[0], lamp[1]);
        list4(_s, "u_ball", balls, 8);
        list4(_s, "u_lamp", lamp_places(3), 3);
        list4(_s, "u_lampc", lamp_colours(3), 3);
        gpu_push_state();
        gpu_set_blendenable(false); gpu_set_ztestenable(false); gpu_set_cullmode(cull_noculling);
        quad(_surface);
        gpu_pop_state();
        shader_reset();
        surface_reset_target();
        return _surface;
    };
    static lamp_places = function(_n) { var _o = []; for (var _i = 0; _i < min(_n, array_length(lamps)); _i++) array_push(_o, [lamps[_i].at[0], lamps[_i].at[1], lamps[_i].at[2], lamps[_i].power]); return _o; };
    static lamp_colours = function(_n) { var _o = []; for (var _i = 0; _i < min(_n, array_length(lamps)); _i++) array_push(_o, [lamps[_i].colour[0], lamps[_i].colour[1], lamps[_i].colour[2], 0]); return _o; };
    /// The widest picture that this graphics card draws in less than 20 ms
    static measure = function()
    {
        colours = paint(colours, 0, 240);
        surface_getpixel(colours, 2, 2);
        var _t0 = get_timer();
        repeat (3) colours = paint(colours, 0, 400);
        surface_getpixel(colours, 2, 2);
        var _ms = (get_timer() - _t0) / 3000, _sizes = [320, 400, 560, 720, 960, 1280], _best = 320;
        for (var _i = 1; _i < array_length(_sizes); _i++) if (_ms * 1.5 * sqr(_sizes[_i] / 400) < 20) _best = _sizes[_i];
        return _best;
    };
    /// The camera's picture, or the drawn room; and how far everything in it is
    static begin_view = function(_need_depth = true)
    {
        depth_now = -1;
        if (obj_ar_app.blind()) return false;
        if (!simulated)
        {
            ar_camera_draw();
            if (ar_viewer_is_tracked() && _need_depth) depth_now = ar_depth_get_surface();
            return ar_viewer_is_tracked();
        }
        if (!ar_viewer_is_tracked()) return false;
        if (pixels == 0) pixels = measure();
        colours = paint(colours, 0, soft > 0 ? min(pixels, 960) : pixels);
        if (_need_depth) { depths = paint(depths, 1, pixels); depth_now = depths; }
        if (soft > 0)
        {
            blurred = full(blurred, pixels);
            surface_set_target(blurred);
            shader_set(shd_ar_soft);
            u4(shd_ar_soft, "u_size", soft * surface_get_height(blurred) / surface_get_width(blurred), soft, 0, 0);
            gpu_set_tex_filter(true);
            white = surface_get_texture(colours);
            quad(blurred);
            white = undefined;
            shader_reset();
            surface_reset_target();
        }
        // lay it behind everything, as ar_camera_draw does with the camera's picture
        var _w = surface_get_width(application_surface), _h = surface_get_height(application_surface);
        if (flat == -1) flat = camera_create_view(0, 0, _w, _h);
        camera_set_view_size(flat, _w, _h);
        var _v = matrix_get(matrix_view), _q = matrix_get(matrix_projection);
        matrix_set(matrix_view, camera_get_view_mat(flat));
        matrix_set(matrix_projection, camera_get_proj_mat(flat));
        matrix_set(matrix_world, GMAR_IDENTITY);
        gpu_push_state();
        gpu_set_ztestenable(false); gpu_set_zwriteenable(false); gpu_set_blendenable(false); gpu_set_tex_filter(true); gpu_set_cullmode(cull_noculling);
        draw_surface_stretched(soft > 0 ? blurred : colours, 0, 0, _w, _h);
        gpu_pop_state();
        matrix_set(matrix_view, _v);
        matrix_set(matrix_projection, _q);
        return true;
    };
    static see_depth = function(_s)
    {
        var _p = ar_view_get_projection_matrix(), _on = depth_now != -1 && surface_exists(depth_now);
        u4(_s, "u_proj", _p[0], abs(_p[5]), _p[8], _p[5] < 0 ? -_p[9] : _p[9]);
        if (_on)
        {
            var _t = shader_get_sampler_index(_s, "u_depth");
            texture_set_stage(_t, surface_get_texture(depth_now));
            gpu_set_texfilter_ext(_t, false);       // the two bytes of a depth must not be mixed with their neighbours
            gpu_set_texrepeat_ext(_t, false);
        }
        return _on;
    };
    /// _hide: look at the depth. Then put() models
    static things = function(_hide = true)
    {
        var _s = shd_ar_thing, _day = 1 - night, _l = ar_light_get(), _k = !simulated && _l.valid ? clamp(0.35 + 0.65 * _l.intensity, 0.3, 1.4) : 1;
        shader_set(_s);
        hiding = see_depth(_s) && _hide;
        u4(_s, "u_hide", hiding, 0.015, simulated && far_light == undefined ? (pane ? 1 : 2) : 0, 0);
        if (far_light != undefined)
        {
            var _f = far_light, _d = ar3_unit(_f.sun);
            u4(_s, "u_sun", _d[0], _d[1], _d[2], _f.thick);
            u4(_s, "u_sunc", _f.colour[0], _f.colour[1], _f.colour[2], clock);
            u4(_s, "u_sky", _f.sky[0], _f.sky[1], _f.sky[2], 0);
            u4(_s, "u_low", _f.low[0], _f.low[1], _f.low[2], 0);
            u4(_s, "u_hazec", _f.haze[0], _f.haze[1], _f.haze[2], 0);
        }
        else if (simulated)
        {
            u4(_s, "u_sun", -0.5975, 0.6746, 0.4337, 0);
            u4(_s, "u_sunc", 2.5 * _day, 1.95 * _day, 1.35 * _day, clock);
            u4(_s, "u_sky", 0.07 + 0.80 * _day, 0.08 + 0.78 * _day, 0.12 + 0.74 * _day, 0);
            u4(_s, "u_low", 0.05 + 0.36 * _day, 0.035 + 0.27 * _day, 0.03 + 0.20 * _day, 0);
        }
        else
        {
            var _r = _l.valid ? [_l.red, _l.green, _l.blue] : [1, 1, 1], _dir = _l.valid && _l.has_direction ? ar3_unit([-_l.direction_x, -_l.direction_y, -_l.direction_z]) : [-0.35, 0.85, 0.40];
            u4(_s, "u_sun", _dir[0], _dir[1], _dir[2], 0);
            u4(_s, "u_sunc", 1.3 * _k * _r[0], 1.3 * _k * _r[1], 1.3 * _k * _r[2], clock);
            u4(_s, "u_sky", 0.9 * _k * _r[0], 0.9 * _k * _r[1], 0.9 * _k * _r[2], 0);
            u4(_s, "u_low", 0.4 * _k * _r[0], 0.4 * _k * _r[1], 0.4 * _k * _r[2], 0);
        }
        var _places = lamp_places(3), _tones = lamp_colours(3);
        if (simulated && far_light == undefined)        // the drawn room's lamp
        {
            array_push(_places, [lamp[0], 1.40, lamp[1], (0.10 + 0.50 * night) * lamp_power]);
            array_push(_tones, [1.0, 0.60, 0.26, 0]);
        }
        list4(_s, "u_lamp", _places, 4);
        list4(_s, "u_lampc", _tones, 4);
        tint(1, 1, 1, 0);
        gate(0, 0, 0, 0, 0);
        straight();
    };
    static tint = function(_r, _g, _b, _glow = 0) { u4(shd_ar_thing, "u_tint", _r, _g, _b, _glow); };
    static gate = function(_x, _y, _z, _size, _kind) { u4(shd_ar_thing, "u_gate", _x, _y, _z, _size); u4(shd_ar_thing, "u_gatek", _kind, 0, 0, 0); };
    static sky = function(_on) { u4(shd_ar_thing, "u_hide", hiding, 0.015, simulated && far_light == undefined ? (pane ? 1 : 2) : 0, _on); };
    static straight = function() { u4(shd_ar_thing, "u_wing", 0, 0, 0, 0); u4(shd_ar_thing, "u_hinge", 0, 0, 0, 1); list4(shd_ar_thing, "u_spine", [[0, 0, 0, 0]], 12); u4(shd_ar_thing, "u_up", 0, 1, 0, clock); };
    /// What follows bends along 12 points; _length: how long it is in its file, _size: how large it is
    static bend = function(_points, _up, _length, _size)
    {
        var _flat = array_create(48, 0);
        for (var _i = 0; _i < 12; _i++) { _flat[_i * 4] = _points[_i][0]; _flat[_i * 4 + 1] = _points[_i][1]; _flat[_i * 4 + 2] = _points[_i][2]; _flat[_i * 4 + 3] = _length; }
        shader_set_uniform_f_array(shader_get_uniform(shd_ar_thing, "u_spine"), _flat);
        u4(shd_ar_thing, "u_up", _up[0], _up[1], _up[2], clock);
        u4(shd_ar_thing, "u_wing", 0, 0, 0, 0);
        u4(shd_ar_thing, "u_hinge", 0, 0, 0, _size);
    };
    static wing = function(_up, _outer, _fold, _side) { u4(shd_ar_thing, "u_wing", _up, _outer, _fold, _side); };
    static hinge = function(_deg, _y, _z, _size) { u4(shd_ar_thing, "u_hinge", _deg, _y, _z, _size); };
    static put = function(_name, _matrix = undefined)
    {
        if (!struct_exists(models, _name)) return;
        matrix_set(matrix_world, _matrix == undefined ? GMAR_IDENTITY : _matrix);
        vertex_submit(models[$ _name], pr_trianglelist, -1);
    };
    static things_end = function() { matrix_set(matrix_world, GMAR_IDENTITY); shader_reset(); };
    static clean = function()
    {
        if (surface_exists(colours)) surface_free(colours);
        if (surface_exists(depths)) surface_free(depths);
        if (surface_exists(blurred)) surface_free(blurred);
        if (flat != -1) camera_destroy(flat);
    };
}

// ---------------------------------------------------------------------------------------------------- light in the air
/// Collects streaks and halos for one frame, then draws them at once
function ArGlow() constructor
{
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_normal();
    vertex_format_add_colour();
    vertex_format_add_custom(vertex_type_float4, vertex_usage_texcoord);
    format = vertex_format_end();
    buffer = vertex_create_buffer();
    count = 0;
    bits = [];
    static start = function() { vertex_begin(buffer, format); count = 0; };
    static corner = function(_a, _b, _c, _i, _u, _v, _w, _k)
    {
        vertex_position_3d(buffer, _a[0], _a[1], _a[2]);
        vertex_normal(buffer, _b[0], _b[1], _b[2]);
        vertex_colour(buffer, _c, _i);
        vertex_float4(buffer, _u, _v, _w, _k);
    };
    /// From _a to _b (a halo when they are one place), _wide: half its width; _kind 0 light, 1 a bright core, 3 smoke
    static streak = function(_a, _b, _wide, _colour, _bright, _kind = 0)
    {
        if (_bright <= 0.003) return;
        count++;
        corner(_a, _b, _colour, _bright, -1, 0, _wide, _kind); corner(_a, _b, _colour, _bright, 1, 0, _wide, _kind); corner(_a, _b, _colour, _bright, 1, 1, _wide, _kind);
        corner(_a, _b, _colour, _bright, -1, 0, _wide, _kind); corner(_a, _b, _colour, _bright, 1, 1, _wide, _kind); corner(_a, _b, _colour, _bright, -1, 1, _wide, _kind);
    };
    /// A bit that flies by itself: how long it lives, its size at the start and the end, how it falls and slows down
    static throw_bit = function(_at, _go, _life, _from, _to, _colour, _bright, _fall = 0, _slow = 1, _kind = 0)
    {
        if (array_length(bits) < 900) array_push(bits, { at: _at, go: _go, age: 0, life: _life, from: _from, till: _to, tone: _colour, bright: _bright, fall: _fall, slow: _slow, kind: _kind });
    };
    /// Moves the bits and adds them to this frame
    static fly = function(_dt)
    {
        for (var _i = array_length(bits) - 1; _i >= 0; _i--)
        {
            var _b = bits[_i];
            _b.age += _dt;
            if (_b.age >= _b.life) { bits[_i] = bits[array_length(bits) - 1]; array_pop(bits); continue; }
            var _k = _b.age / _b.life, _s = exp(-_dt * _b.slow);
            _b.go = [_b.go[0] * _s, _b.go[1] * _s - _b.fall * _dt, _b.go[2] * _s];
            _b.at = ar3_plus(_b.at, _b.go, _dt);
            var _tail = _b.kind == 1 ? ar3_plus(_b.at, _b.go, -0.03) : _b.at;
            streak(_b.at, _tail, lerp(_b.from, _b.till, sqrt(_k)), _b.tone, _b.bright * min(1, _k * 12) * (1 - _k) * (1 - _k * 0.5), _b.kind);
        }
    };
    static finish = function() { vertex_end(buffer); };
    static draw = function(_stage)
    {
        if (count == 0) return;
        gpu_set_zwriteenable(false);
        gpu_set_blendmode_ext(bm_one, bm_one);
        shader_set(shd_ar_glow);
        _stage.u4(shd_ar_glow, "u_hide", _stage.see_depth(shd_ar_glow), 0.015, 0, 0);
        matrix_set(matrix_world, GMAR_IDENTITY);
        vertex_submit(buffer, pr_trianglelist, -1);
        shader_reset();
        gpu_set_blendmode(bm_normal);
        gpu_set_zwriteenable(true);
    };
    static clean = function() { vertex_delete_buffer(buffer); vertex_format_delete(format); };
}

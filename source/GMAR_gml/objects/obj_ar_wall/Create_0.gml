/// The wall breaks open: behind it is a valley, and somebody who lives there looks in. Tap a wall.
/// Everything is drawn in the wall's own space: 0, 0, 0 is the middle of the hole, +z comes out of the wall.
stage = new ArStage("wall");
glow = new ArGlow();
auto = obj_ar_app.simulated;
stage.furniture = [0, 0];
stage.chair = [-1.38, -1.30, -0.75];
stage.plant = [1.30, -1.45];
stage.lamp = [-1.72, -1.66];
stage.pane = false;
clock = 0;
wall = undefined;       // wall space to the world: a matrix
below = 1.12;           // how far under the hole's middle the floor is
age = 0;                // seconds since the tap
bricks = [];
spine = [];
nose = [0, 0, -2];
ring = undefined;
anchor = 0;
#macro AR_BRICK_W 0.21
#macro AR_BRICK_H 0.075
#macro AR_BRICK_T 0.13
on_event = function(_e) { if (_e.type == ArEventType.SessionEnded) wall = undefined; };
tap = function(_x, _y)
{
    if (ar_hit_test(_x, _y) < 1) return;
    var _m = ar_hit_test_get_result_matrix(0);
    if (abs(_m[5]) > 0.5) return;       // not a wall
    if (anchor > 0) ar_anchor_destroy(anchor);
    anchor = max(0, ar_anchor_create_from_hit_test(0));
    open_at([_m[12], _m[13], _m[14]], [_m[4], _m[5], _m[6]]);
};
open_at = function(_p, _n)
{
    _n = ar3_unit([_n[0], 0, _n[2]]);
    var _x = ar3_cross([0, 1, 0], _n);
    wall = [_x[0], _x[1], _x[2], 0, 0, 1, 0, 0, _n[0], _n[1], _n[2], 0, _p[0], _p[1], _p[2], 1];
    below = 1.12;
    // the lowest surface that AR knows is the floor
    var _planes = ar_plane_get_list();
    for (var _i = 0; _i < array_length(_planes); _i++) { var _q = ar_plane_get(_planes[_i]); if (_q != undefined && _q.type == ArPlaneType.HorizontalUp) below = max(below, _p[1] - _q.pose[1]); }
    age = 0;
    bricks = [];
    // the same bricks that tools/make_models.py left out of the wall
    for (var _j = -12; _j <= 12; _j++) for (var _i = -7; _i <= 7; _i++)
    {
        var _bx = (_i + 0.5 * abs(_j mod 2)) * AR_BRICK_W, _by = _j * AR_BRICK_H, _a = arctan2(_by, _bx), _r = point_distance(0, 0, _bx, _by);
        if (_r >= 0.60 * (1 + 0.07 * sin(3 * _a + 1) + 0.06 * sin(5 * _a + 2) + 0.04 * sin(8 * _a)) - 0.055) continue;
        var _out = random_range(0.9, 2.5) * (1.1 - _r * 0.8);
        array_push(bricks, { at: [_bx, _by, -AR_BRICK_T / 2], go: [_bx * random_range(0.8, 2.4) + random_range(-0.25, 0.25), _by * 1.6 + random_range(0.2, 1.5), _out],
            turn: [0, 0, 0], spin: [random_range(-420, 420), random_range(-260, 260), random_range(-420, 420)], wait: 0.45 + _r * 0.55 + random(0.10), rest: 0, out: false });
    }
};
/// The room's place of something in the wall's space
in_room = function(_p) { return matrix_transform_vertex(wall, _p[0], _p[1], _p[2]); };
fall = function(_dt)
{
    for (var _i = 0; _i < array_length(bricks); _i++)
    {
        var _b = bricks[_i];
        if (age < _b.wait)
        {
            if (age > 0.1) _b.at[2] = -AR_BRICK_T / 2 + 0.018 * ar3_ramp(age, 0.1, 0.45) * (1 - ar3_length([_b.at[0], _b.at[1], 0])) + random(0.002);
            continue;
        }
        if (!_b.out)
        {
            _b.out = true;
            repeat (2) glow.throw_bit([_b.at[0], _b.at[1], 0.03], [_b.go[0] * 0.3, 0.1, _b.go[2] * 0.25], random_range(0.8, 1.7), 0.05, random_range(0.18, 0.30), make_colour_rgb(150, 122, 92), 0.16, -0.05, 2.0, 3);
        }
        if (_b.rest > 2) continue;
        _b.go[1] -= 9.8 * _dt;
        var _steps = 2;
        repeat (_steps)
        {
            _b.at = ar3_plus(_b.at, _b.go, _dt / _steps);
            for (var _k = 0; _k < 3; _k++) _b.turn[_k] += _b.spin[_k] * _dt / _steps;
            if (_b.at[1] < -below + 0.05)
            {
                _b.at[1] = -below + 0.05;
                if (_b.go[1] < -0.9) repeat (1) glow.throw_bit(_b.at, [random_range(-0.3, 0.3), 0.12, random_range(-0.1, 0.4)], random_range(0.7, 1.3), 0.03, 0.16, make_colour_rgb(150, 122, 92), 0.10, -0.03, 2.2, 3);
                _b.go = [_b.go[0] * 0.62, abs(_b.go[1]) * 0.30, _b.go[2] * 0.62];
                for (var _k = 0; _k < 3; _k++) _b.spin[_k] *= 0.45;
                if (_b.go[1] < 0.35) _b.rest++;
            }
        }
        if (_b.rest > 0)        // it comes to lie on one of its sides
        {
            var _s = 1 - exp(-_dt * 14);
            _b.turn[0] += (round(_b.turn[0] / 90) * 90 - _b.turn[0]) * _s;
            _b.turn[2] += (round(_b.turn[2] / 180) * 180 - _b.turn[2]) * _s;
            _b.at[1] += (-below + (round(_b.turn[0] / 90) mod 2 == 0 ? AR_BRICK_H : AR_BRICK_T) * 0.5 - _b.at[1]) * _s;
        }
    }
};
/// Where the long neck's nose is and which way it looks, seconds after the tap
visit = function(_t)
{
    var _k = ar3_way([[0, 0.75, -0.55, -3.2, -0.1, 0.15, 1], [1.55, 0.62, -0.30, -1.9, -0.2, 0.15, 1], [3.0, 0.16, 0.02, 0.30, -0.15, -0.02, 1], [4.3, -0.05, 0.02, 0.98, -0.75, -0.08, 0.75], [5.5, 0.03, -0.04, 1.08, -0.35, -0.10, 0.95],
        [6.8, 0.28, -0.06, 1.06, 0.75, -0.18, 0.70], [8.2, 0.38, -0.10, 1.02, 0.85, -0.25, 0.55], [9.6, 0.06, 0.05, 1.14, 0.02, 0.02, 1], [11.5, -0.06, 0.08, 1.22, 0.0, 0.05, 1], [14, 0.1, 0.02, 0.70, 0.3, -0.05, 1]], min(_t, 14));
    nose = [_k[0], _k[1] + 0.014 * dsin(_t * 105), _k[2] + 0.012 * dsin(_t * 70)];
    return ar3_unit([_k[3], _k[4], _k[5]]);
};
neck = function()
{
    var _way = visit(age), _foot = [1.15, -1.55, -3.2], _foot_way = ar3_unit([-0.25, 0.95, 0.75]);
    var _p0 = nose, _p1 = ar3_plus(nose, _way, -0.75), _p2 = ar3_plus(_foot, _foot_way, 1.25), _p3 = _foot;
    spine = [];
    var _last = _p0, _walked = 0, _next = 0;
    for (var _i = 0; _i <= 90 && array_length(spine) < 12; _i++)
    {
        var _u = _i / 90, _v = 1 - _u, _q = [0, 0, 0];
        for (var _k = 0; _k < 3; _k++) _q[_k] = _v * _v * _v * _p0[_k] + 3 * _v * _v * _u * _p1[_k] + 3 * _v * _u * _u * _p2[_k] + _u * _u * _u * _p3[_k];
        _walked += ar3_length(ar3_minus(_q, _last));
        _last = _q;
        if (_walked >= _next) { array_push(spine, _q); _next += 0.2; }
    }
    while (array_length(spine) < 12) array_push(spine, ar3_plus(_p3, _foot_way, -0.2 * (12 - array_length(spine))));
};
chew = function() { return age > 6.6 && age < 9.4 ? 9 + 9 * dsin(age * 620) : (age > 9.9 && age < 10.9 ? 20 * ar3_ramp(age, 9.9, 10.2) * (1 - ar3_ramp(age, 10.6, 10.9)) : 1); };
camera = function(_t)
{
    var _k = ar3_way([[0, 0.26, 1.28, 0.62, 0.0, 1.04, -2], [2.6, 0.18, 1.26, 0.36, 0.02, 1.08, -2], [6, -0.32, 1.24, 0.26, 0.06, 1.10, -1.6], [9, -0.22, 1.24, 0.24, 0.12, 1.08, -1.5], [13, 0.12, 1.28, 0.45, 0.05, 1.1, -1.8]], min(_t, 13));
    obj_ar_app.look(_k[0], _k[1], _k[2], _k[3], _k[4], _k[5]);
};
valley = [["ground", 0, -0.55, 0, 0, 1], ["far", -1.15, -1.55, -8.5, 205, 1.15], ["palm", -1.75, -1.10, -3.0, 20, 1.0], ["palm", 2.3, -1.3, -3.9, 140, 1.15], ["palm", -3.4, -1.5, -6.2, 260, 1.3], ["palm", 3.9, -1.5, -7.2, 80, 1.3], ["palm", 0.9, -1.6, -7.8, 10, 1.1],
    ["bush", -1.5, -0.95, -2.1, 0, 0.8], ["bush", 1.75, -1.0, -2.7, 120, 0.9], ["bush", -2.9, -1.1, -4.5, 60, 1.2], ["bush", 0.1, -1.15, -5.0, 200, 0.9], ["bush", 3.2, -1.1, -5.3, 20, 1.2],
    ["fern", -0.62, -0.72, -0.72, 10, 0.85], ["fern", 0.72, -0.80, -0.95, 70, 0.95], ["fern", -0.15, -0.82, -1.25, 130, 0.75], ["fern", -1.15, -0.80, -1.5, 200, 1.1], ["fern", 1.45, -0.85, -1.7, 250, 1.1], ["fern", 0.45, -0.95, -2.2, 20, 1.0]];
obj_ar_app.start(id, ArMode.World, { plane_detection: ArPlaneDetection.Both, depth_mode: ArDepthMode.Auto, depth_near: 0.05, depth_far: 60 });

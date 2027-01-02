var _dt = obj_ar_app.second();
if (auto && obj_ar_app.taken()) auto = false;
if (auto) camera(clock, _dt);
obj_ar_app.update();
if (!ar_viewer_is_tracked()) exit;
if (!stage.simulated && base == undefined)
{
    var _p = ar_viewer_get_position(), _f = ar_viewer_get_forward();
    base = [_p[0] + _f[0] * 1.6, _p[1] - 1.2, _p[2] + _f[2] * 1.6, point_direction(0, 0, -_f[2], -_f[0]) - 0];
    at = place(at);
    for (var _i = 0; _i < array_length(trail); _i++) trail[_i] = place(trail[_i]);
}
stage.night += clamp(night_wanted - stage.night, -_dt, _dt);
stage.clock = clock;
fly(_dt);
breathe(_dt);
stage.balls = [];
for (var _i = 2; _i < 12; _i += 2) array_push(stage.balls, [spine[_i][0], spine[_i][1], spine[_i][2], size * [0, 0, 0.06, 0, 0.11, 0, 0.10, 0, 0.05, 0, 0.03][_i]]);
var _x = ar3_unit(ar3_cross(up, ar3_unit(ar3_minus(spine[6], spine[4])))), _lift = dsin(beat * 57.3) * 0.16 * flap;
for (var _s = -1; _s <= 1; _s += 2) array_push(stage.balls, [spine[4][0] + _x[0] * _s * 0.24 * size, spine[4][1] + _x[1] * _s * 0.24 * size + _lift * size, spine[4][2] + _x[2] * _s * 0.24 * size, size * 0.17]);

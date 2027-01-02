var _dt = obj_ar_app.second();
if (auto && obj_ar_app.taken()) auto = false;
if (auto) camera(clock);
obj_ar_app.update();
if (!ar_viewer_is_tracked()) exit;
clock += _dt;
stage.clock = clock;
ring = undefined;
if (ar_hit_test(surface_get_width(application_surface) / 2, surface_get_height(application_surface) / 2) > 0)
{
    var _m = ar_hit_test_get_result_matrix(0);
    if (abs(_m[5]) < 0.5) ring = _m;
}
if (auto && wall == undefined) open_at([0, 1.12, -2], [0, 0, 1]);
glow.start();
if (wall != undefined)
{
    age += _dt;
    fall(_dt);
    neck();
    // the morning of the valley shines through the cracks, then through the hole
    var _crack = ar3_ramp(age, 0.05, 0.45) * (1 - ar3_ramp(age, 0.5, 0.9)), _open = ar3_ramp(age, 0.5, 1.3);
    for (var _i = 0; _i < 22 && _crack > 0.01; _i++)
    {
        var _a = _i * 137.5, _r = 0.10 + 0.40 * frac(_i * 0.618), _p = [dcos(_a) * _r, dsin(_a) * _r, 0.01];
        glow.streak(_p, ar3_plus(_p, [dcos(_a) * 0.25, dsin(_a) * 0.25, 0.55]), 0.03, make_colour_rgb(255, 224, 160), _crack * 0.35);
    }
    stage.lamps = [{ at: in_room([0.05, 0.05, 0.28]), power: 0.55 * _open + 0.3 * _crack, colour: [1.0, 0.86, 0.56] }];
    stage.balls = [];
    for (var _i = 0; _i < 3 && nose[2] > -0.1; _i++) if (spine[_i][2] > 0.02) { var _q = in_room(spine[_i]); array_push(stage.balls, [_q[0], _q[1], _q[2], 0.13]); }
}
else { stage.lamps = []; stage.balls = []; }
glow.fly(_dt);
glow.finish();

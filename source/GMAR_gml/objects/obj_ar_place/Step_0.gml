dt = obj_ar_app.second();
if (auto && obj_ar_app.taken()) auto = false;
if (auto) camera(clock);
obj_ar_app.update();
reticle_matrix = undefined;
if (!ar_viewer_is_tracked()) exit;
clock += dt;
stage.clock = clock;
if (auto)
{
    while (done < array_length(plan) && clock > plan[done][0] && array_length(ar_plane_get_list()) > 1) { var _p = plan[done++]; aim_at(_p[1], _p[2], _p[3], _p[4], _p[5]); }
    if (scene == "toys") night_wanted = clock > 3.0 && clock < 8.2;
}
else if (ar_hit_test(surface_get_width(application_surface) / 2, surface_get_height(application_surface) / 2) > 0) reticle_matrix = ar_hit_test_get_result_matrix(0);
stage.night = clamp(stage.night + (night_wanted ? 0.55 : -0.55) * dt, 0, 1);
stage.balls = [];
for (var _i = 0; _i < min(4, array_length(placed)); _i++)
{
    var _m = ar_anchor_get_matrix(placed[_i].anchor);
    if (_m == undefined) continue;
    var _h = [0.050, 0.045, 0.050][placed[_i].model], _s = ar3_ramp(clock - placed[_i].born, 0, 0.35);
    array_push(stage.balls, [_m[12] + _m[4] * _h, _m[13] + _m[5] * _h, _m[14] + _m[6] * _h, 0.052 * _s], [_m[12] + _m[4] * _h * 2.6, _m[13] + _m[5] * _h * 2.6, _m[14] + _m[6] * _h * 2.6, 0.040 * _s]);
}

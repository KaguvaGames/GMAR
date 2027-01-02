dt = obj_ar_app.second();
if (auto && obj_ar_app.taken()) auto = false;
if (auto) camera(clock);
obj_ar_app.update();
aim = undefined;
aim_matrix = undefined;
if (!ar_viewer_is_tracked()) exit;
clock += dt;
stage.clock = clock;
if (auto)
{
    if (done < array_length(plan) * 2)
    {
        var _p = plan[done div 2], _c = ar_viewer_get_position(), _k = ar3_ramp(clock, _p[0] + 0.15, _p[1]), _to = ar3_mix(_p[2], _p[3], _k);
        if (clock >= _p[0] && ar_hit_test_ray(_c, ar3_minus(_to, _c)) > 0)
        {
            aim = ar_hit_test_get_result_position(0);
            aim_matrix = ar_hit_test_get_result_matrix(0);
            if (done mod 2 == 0 || _k >= 1) { keep(); done++; }
        }
    }
}
else if (ar_hit_test(surface_get_width(application_surface) / 2, surface_get_height(application_surface) / 2) > 0)
{
    aim = ar_hit_test_get_result_position(0);
    aim_matrix = ar_hit_test_get_result_matrix(0);
}

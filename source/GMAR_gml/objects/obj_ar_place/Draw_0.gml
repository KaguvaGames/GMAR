if (!stage.begin_view(occlusion)) exit;
demo_3d_begin();
if (show_planes) demo_draw_planes(planes, stage, clock);
if (!stage.simulated)       // the drawn room has shadows of its own
{
    gpu_set_zwriteenable(false);
    for (var _i = 0; _i < array_length(placed); _i++) { var _m = ar_anchor_get_matrix(placed[_i].anchor); if (_m != undefined) demo_submit(shadow, matrix_multiply(matrix_build(0, 0, 0, 0, 0, 0, 0.10, 1, 0.10), _m)); }
    gpu_set_zwriteenable(true);
}
stage.things(occlusion);
for (var _i = 0; _i < array_length(placed); _i++)
{
    var _p = placed[_i], _m = ar_anchor_get_matrix(_p.anchor), _t = clock - _p.born;
    if (_m == undefined || !ar_anchor_is_tracked(_p.anchor)) continue;
    var _s = max(0.001, 1 - exp(-7 * _t) * dcos(_t * 900)), _hop = _p.model == 0 ? abs(dsin(_t * 260)) * 0.010 * ar3_ramp(_t, 0.8, 1.2) : 0;
    _m = matrix_multiply(ar3_place([0, _hop, 0], _p.turn + (_p.model == 0 ? 9 * dsin(_t * 130) : 0), 0, _p.model == 0 ? 3 * dsin(_t * 260) : 0, _s), _m);
    stage.put(models[_p.model], _m);
    if (_p.model == 0)      // it waves
    {
        stage.put("arm", matrix_multiply(ar3_place([0.040, 0.106, 0], 0, 0, -(118 + 24 * dsin(_t * 560))), _m));
        stage.put("arm", matrix_multiply(ar3_place([-0.040, 0.106, 0], 180, 14 * dsin(_t * 260), 0), _m));
    }
}
stage.things_end();
if (reticle_matrix != undefined) demo_submit(reticle, reticle_matrix);
demo_3d_end();

if (!stage.begin_view()) exit;
print();
var _pairs = pairs(), _eye = ar_viewer_get_position(), _m = ar_viewer_get_matrix(), _n = 0;
demo_3d_begin();
// the tape and the cards
vertex_begin(tape, demo_format());
for (var _i = 0; _i < array_length(_pairs); _i++)
{
    var _p = _pairs[_i], _l = ar3_length(ar3_minus(_p[1], _p[0]));
    if (_l < 0.01) continue;
    var _f = across(_p), _s = _f[0], _u = _f[1], _w = _f[2], _tone = make_colour_rgb(235, 235, 235);
    for (var _a = 0; _a < min(_l, 4); _a += 0.05)
    {
        var _b = min(_a + 0.05, _l, floor(_a + 0.0001) + 1), _row = floor(_a + 0.0001), _pa = ar3_plus(ar3_plus(_p[0], _w, _a), _u, 0.006), _pb = ar3_plus(ar3_plus(_p[0], _w, _b), _u, 0.006), _last = undefined;
        // it is a little round across, like a steel tape
        for (var _k = -2; _k < 2; _k++)
        {
            var _x0 = _k * -0.009, _x1 = (_k + 1) * -0.009, _h0 = sqr(_k) * 0.0009, _h1 = sqr(_k + 1) * 0.0009, _v0 = (_row * 96 + (_k + 2) * 24 + 0.5) / 1024, _v1 = (_row * 96 + (_k + 3) * 24 - 0.5) / 1024, _q = 255 - abs(_k + 0.5) * 26;
            sheet(tape, ar3_plus(ar3_plus(_pa, _s, _x0), _u, _h0), ar3_plus(ar3_plus(_pb, _s, _x0), _u, _h0), ar3_plus(ar3_plus(_pb, _s, _x1), _u, _h1), ar3_plus(ar3_plus(_pa, _s, _x1), _u, _h1), _a - _row, _v0, _b - _row, _v1, make_colour_rgb(_q, _q, _q * 0.96));
            _n++;
        }
    }
}
vertex_end(tape);
if (_n > 0)
{
    shader_set(shd_ar_print);
    stage.u4(shd_ar_print, "u_hide", stage.see_depth(shd_ar_print), 0.02, 0, 0);
    gpu_set_tex_filter(true);
    gpu_set_tex_mip_enable(mip_off);
    vertex_submit(tape, pr_trianglelist, surface_get_texture(face));
    shader_reset();
}
// the case runs with the end that moves
stage.things();
for (var _i = 0; _i < array_length(_pairs); _i++)
{
    var _p = _pairs[_i];
    if (ar3_length(ar3_minus(_p[1], _p[0])) < 0.01) continue;
    var _f = across(_p), _w = _f[2], _u = _f[1], _s = ar3_cross(_w, _u), _o = ar3_plus(_p[1], _w, 0.034);
    stage.put("case", [_w[0], _w[1], _w[2], 0, _u[0], _u[1], _u[2], 0, _s[0], _s[1], _s[2], 0, _o[0], _o[1], _o[2], 1]);
}
stage.things_end();
if (aim_matrix != undefined && !auto) demo_submit(ring, aim_matrix);
// the numbers, over everything
vertex_begin(tape, demo_format());
_n = 0;
for (var _i = 0; _i < min(8, array_length(_pairs)); _i++)
{
    var _p = _pairs[_i], _l = ar3_length(ar3_minus(_p[1], _p[0]));
    if (_l < 0.03) continue;
    var _c = ar3_mix(_p[0], _p[1], 0.5), _d = ar3_length(ar3_minus(_c, _eye)), _h = 0.072 * max(_d, 0.3), _r = [_m[0], _m[1], _m[2]], _y = [_m[4], _m[5], _m[6]];
    _c = ar3_plus(ar3_plus(_c, _p[2], 0.05), _y, _h * 0.9);
    sheet(tape, ar3_plus(ar3_plus(_c, _r, -_h), _y, _h / 2), ar3_plus(ar3_plus(_c, _r, _h), _y, _h / 2), ar3_plus(ar3_plus(_c, _r, _h), _y, -_h / 2), ar3_plus(ar3_plus(_c, _r, -_h), _y, -_h / 2), _i / 8, 0.5, (_i + 1) / 8, 0.75, c_white);
    _n++;
}
vertex_end(tape);
if (_n > 0)
{
    gpu_set_ztestenable(false);
    shader_set(shd_ar_print);
    stage.u4(shd_ar_print, "u_hide", 0, 0, 1, 0);
    vertex_submit(tape, pr_trianglelist, surface_get_texture(face));
    shader_reset();
}
gpu_set_tex_filter(false);
demo_3d_end();

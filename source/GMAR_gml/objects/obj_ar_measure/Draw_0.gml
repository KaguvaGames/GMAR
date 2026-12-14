ar_camera_draw();
if (!ar_viewer_is_tracked()) exit;
demo_3d_begin();
gpu_set_ztestenable(false); // the tape is always visible
var _pairs = pairs();
for (var _i = 0; _i < array_length(_pairs); _i++) draw_bar(_pairs[_i][0], _pairs[_i][1]);
for (var _i = 0; _i < array_length(ends); _i++)
{
    var _m = ar_anchor_get_matrix(ends[_i]);
    if (_m != undefined) demo_submit(dot, _m);
}
if (aim_matrix != undefined) demo_submit(ring, aim_matrix);
demo_3d_end();

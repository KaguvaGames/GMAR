ar_camera_draw();
if (!ar_viewer_is_tracked()) exit;
demo_3d_begin();
if (show_planes) demo_draw_planes(planes);
var _occluded = occlusion && ar_occlusion_begin();
var _models = demo_models();
for (var _i = 0; _i < array_length(placed); _i++)
{
    var _m = ar_anchor_get_matrix(placed[_i].anchor);
    if (_m != undefined && ar_anchor_is_tracked(placed[_i].anchor)) demo_submit(_models[placed[_i].model], _m);
}
if (_occluded) ar_occlusion_end();
if (reticle_matrix != undefined) demo_submit(reticle, reticle_matrix);
demo_3d_end();

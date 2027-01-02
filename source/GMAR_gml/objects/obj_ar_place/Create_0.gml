/// Place objects on real surfaces: tap a floor, a table or a wall. They stand in the light of the room.
stage = new ArStage("toys");
placed = [];        // { anchor, model, born, turn }
model = 0;
models = ["robot", "tree", "cube"];
names = ["Robot", "Tree", "10 cm cube"];
auto = obj_ar_app.simulated;    // the camera moves by itself and puts some things down, until somebody takes it
scene = obj_ar_app.show == "toys" ? "toys" : "planes";
show_planes = scene == "planes";
plane_light = 1;
occlusion = true;
night_wanted = false;
planes = {};
clock = 0;
dt = 0;
done = 0;
var _v = demo_mesh_begin();
demo_ring(_v, 0.045, 0.055, UI_WHITE);
demo_ring(_v, 0, 0.006, UI_WHITE);
reticle = demo_mesh_end(_v);
_v = demo_mesh_begin();
demo_shadow(_v, 1);
shadow = demo_mesh_end(_v);
reticle_matrix = undefined;

on_event = function(_e)
{
    switch (_e.type)
    {
        case ArEventType.PlaneRemoved:
        {
            var _key = string(_e.handle), _entry = planes[$ _key];
            if (_entry != undefined) { vertex_delete_buffer(_entry.mesh); struct_remove(planes, _key); }
            break;
        }
        case ArEventType.SessionEnded: placed = []; break;
    }
};
obj_ar_app.start(id, ArMode.World, { plane_detection: ArPlaneDetection.Both, depth_mode: ArDepthMode.Auto, depth_near: 0.05, depth_far: 30 });

put_down = function(_model, _turn = undefined)
{
    var _anchor = ar_anchor_create_from_hit_test(0), _m = ar_hit_test_get_result_matrix(0), _c = ar_viewer_get_position();
    if (_anchor <= 0) return;
    // on a table or a floor it looks at the player
    if (_turn == undefined) _turn = _m[5] > 0.9 ? point_direction(0, 0, _c[2] - _m[14], _c[0] - _m[12]) : 0;
    array_push(placed, { anchor: _anchor, model: _model, born: clock, turn: _turn });
};
tap = function(_x, _y) { if (ar_hit_test(_x, _y) > 0) put_down(model); };
/// Puts something where a line from the eye through a point of the room ends
aim_at = function(_x, _y, _z, _model, _turn = undefined)
{
    var _c = ar_viewer_get_position();
    if (ar_hit_test_ray(_c, [_x - _c[0], _y - _c[1], _z - _c[2]]) > 0) put_down(_model, _turn);
};
clear = function()
{
    for (var _i = 0; _i < array_length(placed); _i++) ar_anchor_destroy(placed[_i].anchor);
    placed = [];
};
camera = function(_t)
{
    var _k;
    if (scene == "toys") _k = ar3_way([[0, 0.10, 1.10, -0.05, 0.60, 0.80, -1.02], [5, 0.45, 1.04, -0.20, 0.61, 0.80, -1.02], [11, 0.98, 1.06, -0.16, 0.60, 0.79, -1.02], [20, 0.3, 1.1, -0.1, 0.6, 0.8, -1.0]], min(_t, 20));
    else _k = ar3_way([[0, -0.10, 1.50, 1.55, 0.10, 0.45, -0.7], [4, 0.15, 1.45, 1.05, 0.25, 0.60, -1.0], [8, 0.42, 1.28, 0.25, 0.50, 0.72, -1.05], [12, 0.25, 1.22, 0.10, 0.48, 0.74, -1.05], [20, 0.0, 1.5, 1.2, 0.2, 0.6, -1]], min(_t, 20));
    obj_ar_app.look(_k[0], _k[1], _k[2], _k[3], _k[4], _k[5]);
};
/// What it puts down by itself: second, place, model
plan = scene == "toys" ? [[0.00, 0.50, 0.70, -1.02, 0, 12], [0.10, 0.73, 0.70, -1.08, 1, 0], [0.20, 0.62, 0.70, -0.88, 2, 25], [0.30, 0.40, 0.70, -0.90, 1, 30], [0.40, 0.80, 0.70, -0.92, 0, -24]]
    : [[5.2, 0.60, 0.70, -1.00, 0, -6], [6.0, 0.42, 0.70, -1.06, 1, 0], [6.7, 0.74, 0.70, -0.90, 2, 20], [7.6, 0.02, 0.0, -0.95, 1, 0], [8.2, -0.05, 0.0, -0.65, 0, 10]];

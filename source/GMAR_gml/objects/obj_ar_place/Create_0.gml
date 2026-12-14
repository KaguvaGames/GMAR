/// Place objects on real surfaces: tap a floor, a table or a wall.
placed = [];        // { anchor, model }
model = 0;
names = ["Robot", "Tree", "10 cm cube"];
show_planes = true;
occlusion = true;
planes = {};
var _v = demo_mesh_begin();
demo_ring(_v, 0.045, 0.055, UI_WHITE);
demo_ring(_v, 0, 0.006, UI_WHITE);
reticle = demo_mesh_end(_v);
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

tap = function(_x, _y)
{
    if (ar_hit_test(_x, _y) < 1) return;
    var _anchor = ar_anchor_create_from_hit_test(0);
    if (_anchor > 0) array_push(placed, { anchor: _anchor, model: model });
};
clear = function()
{
    for (var _i = 0; _i < array_length(placed); _i++) ar_anchor_destroy(placed[_i].anchor);
    placed = [];
};

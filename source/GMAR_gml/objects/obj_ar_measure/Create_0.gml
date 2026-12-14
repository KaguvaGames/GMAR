/// A measuring tape: tap the two ends. Every end is an anchor, so a measure stays right while AR refines the room.
ends = [];          // anchors: 0-1 is the first measure, 2-3 the second...
aim = undefined;    // where the centre of the screen points at
inches = false;
var _v = demo_mesh_begin();
demo_box(_v, 0, 0, 0, 1, 1, 1, $30C0FF, false);
line = demo_mesh_end(_v);
_v = demo_mesh_begin();
demo_box(_v, 0, 0, 0, 0.016, 0.016, 0.016, UI_WHITE);
dot = demo_mesh_end(_v);
_v = demo_mesh_begin();
demo_ring(_v, 0.025, 0.031, $30C0FF);
ring = demo_mesh_end(_v);
aim_matrix = undefined;

on_event = function(_e) { if (_e.type == ArEventType.SessionEnded) ends = []; };
obj_ar_app.start(id, ArMode.World, { plane_detection: ArPlaneDetection.Both, depth_near: 0.05, depth_far: 30 });

label = function(_metres)
{
    if (inches) return string_format(_metres / 0.0254, 1, 1) + " in";
    return _metres < 1 ? string_format(_metres * 100, 1, 1) + " cm" : string_format(_metres, 1, 2) + " m";
};
/// The measures as pairs of positions; the last one ends at the centre of the screen while its second end is missing
pairs = function()
{
    var _out = [];
    for (var _i = 0; _i < array_length(ends); _i += 2)
    {
        var _a = ar_anchor_get_position(ends[_i]);
        var _b = _i + 1 < array_length(ends) ? ar_anchor_get_position(ends[_i + 1]) : aim;
        if (_a != undefined && _b != undefined) array_push(_out, [_a, _b]);
    }
    return _out;
};
/// A 4 mm thick bar from a to b
draw_bar = function(_a, _b)
{
    var _dx = _b[0] - _a[0], _dy = _b[1] - _a[1], _dz = _b[2] - _a[2], _l = point_distance_3d(0, 0, 0, _dx, _dy, _dz);
    if (_l < 0.001) return;
    _dx /= _l; _dy /= _l; _dz /= _l;
    // two directions across it
    var _ux = abs(_dy) < 0.9 ? -_dz : 0, _uy = abs(_dy) < 0.9 ? 0 : _dz, _uz = abs(_dy) < 0.9 ? _dx : -_dy;
    var _ul = point_distance_3d(0, 0, 0, _ux, _uy, _uz), _t = 0.004;
    _ux /= _ul; _uy /= _ul; _uz /= _ul;
    var _vx = _dy * _uz - _dz * _uy, _vy = _dz * _ux - _dx * _uz, _vz = _dx * _uy - _dy * _ux;
    demo_submit(line, [_dx * _l, _dy * _l, _dz * _l, 0, _ux * _t, _uy * _t, _uz * _t, 0, _vx * _t, _vy * _t, _vz * _t, 0,
        (_a[0] + _b[0]) / 2, (_a[1] + _b[1]) / 2, (_a[2] + _b[2]) / 2, 1]);
};
add = function()
{
    // the mark goes where the ring is, not under the finger: a fingertip hides what it measures
    if (aim == undefined || ar_hit_test(surface_get_width(application_surface) / 2, surface_get_height(application_surface) / 2) < 1) return;
    var _anchor = ar_anchor_create_from_hit_test(0);
    if (_anchor > 0) array_push(ends, _anchor);
};
undo = function()
{
    if (array_length(ends) > 0) ar_anchor_destroy(array_pop(ends));
};

/// The front camera: masks that stay on your face. On a computer a drawn person sits in front of the simulated camera.
stage = new ArStage("face");
glow = new ArGlow();
vertex_format_begin();
vertex_format_add_position_3d();
vertex_format_add_normal();
vertex_format_add_texcoord();
format = vertex_format_end();
mesh_data = -1;
auto = obj_ar_app.simulated;    // the masks change by themselves
masks = [["fox", "foxrim", "foxnose", "foxhair", "foxear", "foxinner", "foxtip"], ["royal", "royalgold", "jewel", "feathers"], ["hero", "herochin", "heroglass", "herorim", "herored", "herogold", "herotip"], []];
put_mask = function(_i, _m) { for (var _k = 0; _k < array_length(masks[_i]); _k++) stage.put(masks[_i][_k], _m); };
names = ["Fox", "Feathers", "Helmet", "Mesh"];
mask = 0;
last = -1;
since = 0.3;                    // seconds since the mask was put on
clock = 0;
dt = 0;
stage.soft = 0.022;
stage.furniture = [1, 1];
stage.lamp = [-0.10, -1.60];
obj_ar_app.sim = { x: 0.35, y: 1.30, z: 0.70, yaw: 4, pitch: -3 };
on_event = function(_e) {};
wear = function(_i)
{
    if (_i == mask) return;
    last = mask;
    mask = _i;
    since = 0;
};
/// The drawn person moves its head like somebody who looks at himself
nod = function()
{
    var _t = clock;
    return ar3_place([0.012 * dsin(_t * 50), 0.004 * dsin(_t * 83) - 0.030, 0.010 * dsin(_t * 41) - 0.085], 27 * dsin(_t * 62) + 6 * dsin(_t * 131 + 40), 6 * dsin(_t * 88 + 60), 8 * dsin(_t * 71 + 30));
};
obj_ar_app.start(id, ArMode.Face, { depth_near: 0.05, depth_far: 20 });

if (!stage.begin_view()) exit;
if (wall == undefined) exit;
demo_3d_begin();
var _v = matrix_get(matrix_view);
matrix_set(matrix_view, matrix_multiply(wall, _v));
if (age > 0.1)
{
    // the valley, only where one sees it through the hole
    stage.far_light = { sun: [-0.55, 0.62, -0.25], colour: [2.9, 2.35, 1.6], sky: [0.62, 0.78, 0.95], low: [0.24, 0.30, 0.16], haze: [0.98, 0.92, 0.70], thick: 0.055 };
    stage.things(false);
    stage.gate(0, 0, -0.005, 1, 1);
    stage.sky(1);
    gpu_set_zwriteenable(false);
    stage.put("sky", ar3_place([0, 0, -30], 0, 0, 0, 200));
    gpu_set_zwriteenable(true);
    stage.sky(0);
    for (var _i = 0; _i < array_length(valley); _i++) { var _t = valley[_i]; stage.put(_t[0], ar3_place([_t[1], _t[2], _t[3]], _t[4], 0, 0, _t[5])); }
    stage.things_end();
    stage.far_light = undefined;
}
stage.things();
stage.put("rim");
for (var _i = 0; _i < array_length(bricks); _i++) { var _b = bricks[_i]; stage.put("brick", ar3_place(_b.at, _b.turn[1], _b.turn[0], _b.turn[2])); }
if (age > 0.6)
{
    stage.gate(0, 0, -0.005, 1, 2);
    stage.bend(spine, [0, 1, 0.12], 2.2, 1);
    stage.put("neck");
    stage.hinge(-chew(), -0.036, 0.235, 1);
    stage.put("jaw");
}
stage.things_end();
glow.draw(stage);
matrix_set(matrix_view, _v);
demo_3d_end();

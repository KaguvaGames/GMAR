dt = obj_ar_app.second();
if (obj_ar_app.taken()) auto = false;
obj_ar_app.update();
if (!ar_viewer_is_tracked()) exit;
clock += dt;
since += dt;
stage.clock = clock;
if (auto) wear(floor(clock / 3.2) mod 3);
var _faces = ar_face_get_list();
glow.start();
if (array_length(_faces) > 0 && since < 0.45)       // gold sparks while it is put on
{
    var _m = ar_face_get_matrix(_faces[0]);
    if (_m != undefined) repeat (round(260 * dt))
    {
        var _a = random(360), _r = random_range(0.09, 0.13), _p = matrix_transform_vertex(_m, dcos(_a) * _r, 0.03 + dsin(_a) * _r, 0.02);
        glow.throw_bit(_p, [dcos(_a) * random_range(0.10, 0.45), dsin(_a) * random_range(0.10, 0.45), random_range(-0.05, 0.25)], random_range(0.4, 0.9), 0.0030, 0.0012, make_colour_rgb(255, 205, 110), 1, 0.25, 2, 1);
    }
}
glow.fly(dt);
glow.finish();

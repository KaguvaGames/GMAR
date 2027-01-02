/// A dragon flies through your room, and behind what stands in it: the depth of the room hides it. Tap a place: it goes there and breathes fire.
stage = new ArStage("dragon");
glow = new ArGlow();
auto = obj_ar_app.simulated;        // the camera moves by itself until somebody takes it
stage.chair = [-0.72, -1.02, -0.55];
stage.plant = [1.30, -1.30];
stage.lamp = [1.72, -1.72];
stage.furniture = [1, 1];
stage.night = obj_ar_app.show == "fire" ? 0.88 : (obj_ar_app.show == "dragon" ? 0.22 : 0);
night_wanted = stage.night;       // 0 to 1
clock = 0;
size = 0.92;            // metres from its nose to the end of its tail
at = [-1.38, 0.60, -1.15];
go = [0, 0.9, 0.05];
up = [0, 1, 0];
trail = [];             // where its nose has been: [x, y, z]
spine = [];
beat = 0; flap = 1; narrow = 0; mouth = 0; fire = 0; fire_wait = 0;
aim = undefined;        // where the player sent it: [x, y, z]
aim_time = 0;
step_ = 7;
/// Its round through the room, once the phone knows where the floor is: metres around where it began
round_way = [[-0.15, 1.28, -0.55], [0.62, 1.22, -0.25], [1.18, 1.30, -0.95], [0.90, 1.08, -1.72], [0.10, 0.86, -1.80], [-0.80, 0.56, -1.80], [-1.38, 0.80, -1.10], [-0.95, 1.32, -0.50]];
base = undefined;       // [x, y, z, turn] on a phone: the round is put in front of the player
place = function(_p)
{
    if (base == undefined) return _p;
    var _c = dcos(base[3]), _s = dsin(base[3]), _x = _p[0], _z = _p[2] + 1.0;
    return [base[0] + _c * _x + _s * _z, base[1] + _p[1], base[2] - _s * _x + _c * _z];
};
for (var _i = 0; _i < 240; _i++) trail[_i] = [at[0] - 0.0 * _i, at[1] - _i * 0.006, at[2] - _i * 0.0005];

on_event = function(_e) {};
/// Sends it to what is at that point of the view
tap = function(_x, _y)
{
    if (ar_hit_test(_x, _y) < 1) return;
    var _p = ar_hit_test_get_result_position(0), _m = ar_hit_test_get_result_matrix(0);
    aim = [_p[0] + _m[4] * 0.45, _p[1] + _m[5] * 0.45 + 0.08, _p[2] + _m[6] * 0.45];
    aim_time = 0;
};
fly = function(_dt)
{
    var _to;
    clock += _dt;
    if (aim != undefined)
    {
        aim_time += _dt;
        var _a = clock * 150;
        _to = [aim[0] + dcos(_a) * 0.42, aim[1] + 0.12 * dsin(clock * 90), aim[2] + dsin(_a) * 0.42];
        fire = aim_time > 1.0 && aim_time < 3.0 ? 1 : 0;
        if (aim_time > 4.5) { aim = undefined; fire = 0; }
    }
    else
    {
        _to = place(round_way[step_]);
        if (ar3_length(ar3_minus(_to, at)) < 0.34) step_ = (step_ + 1) mod array_length(round_way);
        // now and then a flame while it crosses the middle of the room
        fire = (step_ == 1 && ar3_length(ar3_minus(_to, at)) < 1.25) || (obj_ar_app.show == "fire" && (step_ == 4 || step_ == 6)) ? 1 : 0;
    }
    var _want = ar3_unit(ar3_minus(_to, at)), _way = ar3_unit(go), _speed = obj_ar_app.show == "fire" ? 0.85 : 1.02;
    _way = ar3_unit(ar3_mix(_way, _want, 1 - exp(-_dt * 3.6)));
    var _side = ar3_minus(ar3_unit(ar3_minus(_to, at)), _way);
    go = ar3_plus([0, 0, 0], _way, _speed + 0.10 * dsin(clock * 130));
    at = ar3_plus(at, go, _dt);
    // it leans into its turns
    up = ar3_unit(ar3_mix(up, ar3_unit([_side[0] * 1.1, 1, _side[2] * 1.1]), 1 - exp(-_dt * 4)));
    array_insert(trail, 0, [at[0], at[1] + 0.012 * dsin(beat * 57.3 - 40), at[2]]);
    while (array_length(trail) > 420) array_pop(trail);
    // twelve points along the way it came, evenly spaced
    var _gap = size / 11, _n = array_length(trail), _walked = 0, _next = 0;
    spine = [];
    for (var _i = 0; _i < _n - 1 && array_length(spine) < 12; _i++)
    {
        var _l = ar3_length(ar3_minus(trail[_i + 1], trail[_i]));
        while (array_length(spine) < 12 && _walked + _l >= _next)
        {
            var _k = _l > 0.00001 ? (_next - _walked) / _l : 0, _q = ar3_mix(trail[_i], trail[_i + 1], _k), _t = array_length(spine) / 11;
            var _wave = max(_t - 0.45, 0) * 0.09 * dsin(beat * 57.3 * 0.5 - _t * 330);
            array_push(spine, [_q[0], _q[1] + _wave, _q[2]]);
            _next += _gap;
        }
        _walked += _l;
    }
    while (array_length(spine) < 12) array_push(spine, array_length(spine) > 0 ? ar3_plus(spine[array_length(spine) - 1], _way, -_gap) : at);
    // its wings: it beats them when it climbs, and glides when it goes down
    flap += ((_way[1] > -0.12 ? 1 : 0.25) - flap) * (1 - exp(-_dt * 3));
    // behind the chair there is not much room: it folds them
    var _tight = 0;
    for (var _i = 2; _i < 12 && base == undefined; _i += 3) if (spine[_i][2] < -1.18 && spine[_i][0] < 0.10 && spine[_i][0] > -1.25 && spine[_i][1] < 1.05) _tight = 1;
    narrow += (_tight - narrow) * (1 - exp(-_dt * 9));
    beat += _dt * (7.5 + 3.5 * flap);
    mouth += (fire * 30 + 2 - mouth) * (1 - exp(-_dt * 10));
};
breathe = function(_dt)
{
    glow.start();
    fire_wait += fire * (mouth > 15 ? _dt : 0);
    var _out = ar3_unit(ar3_minus(spine[0], spine[1])), _from = ar3_plus(spine[0], _out, 0.01);
    _from[1] -= 0.012 * size;
    while (fire_wait > 0)
    {
        fire_wait -= 1 / 190;
        var _go = [_out[0] * 1.75 + go[0] + random_range(-0.20, 0.20), _out[1] * 1.75 + go[1] + random_range(-0.20, 0.20) - 0.1, _out[2] * 1.75 + go[2] + random_range(-0.20, 0.20)];
        glow.throw_bit(ar3_plus(_from, _go, random(1 / 60)), _go, random_range(0.28, 0.50), 0.014, random_range(0.06, 0.12), choose(make_colour_rgb(255, 120, 26), make_colour_rgb(255, 88, 16), make_colour_rgb(255, 170, 50)), 0.55, -1.1, 2.2, 0);
        if (random(1) < 0.16) glow.throw_bit(_from, [_go[0] * 1.2, _go[1] * 1.2, _go[2] * 1.2], random_range(0.5, 1.0), 0.006, 0.004, make_colour_rgb(255, 190, 90), 1, 0.4, 1.5, 1);
    }
    var _b = fire * clamp((mouth - 8) / 15, 0, 1) * (0.85 + 0.15 * dsin(clock * 2300) * dsin(clock * 1370));
    stage.lamps = [{ at: ar3_plus(_from, _out, 0.34), power: _b * 0.62, colour: [1.0, 0.42, 0.10] }];
    if (_b > 0.01) glow.streak(_from, ar3_plus(_from, _out, 0.18), 0.05, make_colour_rgb(255, 210, 130), _b * 0.8);
    glow.fly(_dt);
    glow.finish();
};
watch = [-0.5, 0.95, -1.1];     // what the desktop's own camera looks at: it follows the dragon, but lazily
camera = function(_t, _dt)
{
    var _k = ar3_way([[0, 0.02, 1.12, 0.90], [3, 0.16, 1.20, 1.20], [6, 0.00, 1.12, 0.95], [9, -0.25, 1.16, 1.15], [13, 0.10, 1.22, 1.20], [24, 0.05, 1.18, 1.10]], min(_t, 24));
    watch = ar3_mix(watch, ar3_mix([0.05, 0.86, -1.05], at, 0.52), 1 - exp(-_dt * 2.6));
    obj_ar_app.look(_k[0], _k[1], _k[2], watch[0], watch[1], watch[2]);
};
obj_ar_app.start(id, ArMode.World, { plane_detection: ArPlaneDetection.Both, depth_mode: ArDepthMode.Auto, depth_near: 0.05, depth_far: 30 });

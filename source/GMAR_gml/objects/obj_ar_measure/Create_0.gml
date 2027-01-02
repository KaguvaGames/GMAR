/// A measuring tape: tap the two ends. Every end is an anchor, so a measure stays right while AR refines the room.
stage = new ArStage("toys");
ends = [];          // { anchor, up }: 0-1 is the first measure, 2-3 the second...
aim = undefined;    // where the centre of the screen points at
inches = false;
auto = obj_ar_app.simulated;    // it measures the table by itself until somebody takes the camera
stage.furniture = [1, 1];
clock = 0;
dt = 0;
done = 0;
tape = vertex_create_buffer();
face = -1;          // the tape's printed side, and a card with the number
var _v = demo_mesh_begin();
demo_ring(_v, 0.025, 0.031, $30C0FF);
ring = demo_mesh_end(_v);
aim_matrix = undefined;

on_event = function(_e) { if (_e.type == ArEventType.SessionEnded) ends = []; };
obj_ar_app.start(id, ArMode.World, { plane_detection: ArPlaneDetection.Both, depth_mode: ArDepthMode.Auto, depth_near: 0.05, depth_far: 30 });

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
        var _a = ar_anchor_get_position(ends[_i].anchor);
        var _b = _i + 1 < array_length(ends) ? ar_anchor_get_position(ends[_i + 1].anchor) : aim;
        if (_a != undefined && _b != undefined) array_push(_out, [_a, _b, ends[_i].up, _i + 1 >= array_length(ends)]);
    }
    return _out;
};
/// Digits out of straight strokes, as on a real tape
stroke = function(_x, _y, _h, _text, _thick)
{
    static _bars = { "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg" };
    var _w = _h * 0.52, _step = _h * 0.80;
    for (var _i = 1; _i <= string_length(_text); _i++)
    {
        var _c = string_char_at(_text, _i);
        if (_c == ".") { draw_circle(_x + _thick * 0.5, _y + _h - _thick * 0.5, _thick * 0.75, false); _x += _step * 0.42; continue; }
        if (_c == " ") { _x += _step * 0.35; continue; }
        if (_c == "c" || _c == "m" || _c == "i" || _c == "n")
        {
            var _q = _y + _h * 0.45, _b = _y + _h;
            if (_c == "i") { draw_line_width(_x, _q, _x, _b, _thick); _x += _step * 0.35; continue; }
            if (_c == "c") { draw_line_width(_x, _q, _x, _b, _thick); draw_line_width(_x - _thick / 2, _q, _x + _w * 0.8, _q, _thick); draw_line_width(_x - _thick / 2, _b, _x + _w * 0.8, _b, _thick); _x += _step; continue; }
            draw_line_width(_x, _q - _thick / 2, _x, _b, _thick); draw_line_width(_x + _w * 0.7, _q, _x + _w * 0.7, _b, _thick); draw_line_width(_x, _q, _x + _w * 0.7, _q, _thick);
            if (_c == "m") { draw_line_width(_x + _w * 1.4, _q, _x + _w * 1.4, _b, _thick); draw_line_width(_x, _q, _x + _w * 1.4 + _thick / 2, _q, _thick); _x += _w * 0.7; }
            _x += _step;
            continue;
        }
        var _s = _bars[$ _c];
        if (_s == undefined) continue;
        if (string_pos("a", _s)) draw_line_width(_x - _thick / 2, _y, _x + _w + _thick / 2, _y, _thick);
        if (string_pos("g", _s)) draw_line_width(_x, _y + _h / 2, _x + _w, _y + _h / 2, _thick);
        if (string_pos("d", _s)) draw_line_width(_x - _thick / 2, _y + _h, _x + _w + _thick / 2, _y + _h, _thick);
        if (string_pos("f", _s)) draw_line_width(_x, _y, _x, _y + _h / 2, _thick);
        if (string_pos("b", _s)) draw_line_width(_x + _w, _y, _x + _w, _y + _h / 2, _thick);
        if (string_pos("e", _s)) draw_line_width(_x, _y + _h / 2, _x, _y + _h, _thick);
        if (string_pos("c", _s)) draw_line_width(_x + _w, _y + _h / 2, _x + _w, _y + _h, _thick);
        _x += _step;
    }
    return _x;
};
/// The printed side: 4 metres in 4 rows of 1 metre (4096 x 96 each), then 8 cards with numbers
print = function()
{
    if (!surface_exists(face)) { face = surface_create(4096, 1024); printed = false; }
    surface_set_target(face);
    gpu_push_state();
    gpu_set_ztestenable(false);
    gpu_set_cullmode(cull_noculling);
    if (!printed)
    {
        draw_clear_alpha(make_colour_rgb(255, 196, 30), 1);
        for (var _m = 0; _m < 4; _m++)
        {
            var _y = _m * 96;
            for (var _c = 0; _c <= 200; _c++)
            {
                var _x = _c * 20.48, _h = _c mod 20 == 0 ? 96 : (_c mod 10 == 0 ? 42 : (_c mod 2 == 0 ? 28 : 16));
                draw_set_colour(_c mod 20 == 0 ? make_colour_rgb(190, 30, 20) : make_colour_rgb(30, 24, 20));
                draw_rectangle(_x - (_c mod 2 == 0 ? 2 : 1), _y, _x + (_c mod 2 == 0 ? 2 : 1), _y + _h, false);
                if (_c mod 2 == 0 && _c > 0 && _c < 200 && _c mod 10 == 0 && _c mod 20 != 0) stroke(_x - 20, _y + 54, 30, string(_m * 100 + _c / 2), 5);
                if (_c mod 20 == 0 && _c > 0) { draw_set_colour(make_colour_rgb(190, 30, 20)); stroke(_x - 20 - 34 * string_length(string(_m * 100 + _c / 2)), _y + 46, 40, string(_m * 100 + _c / 2), 7); }
            }
        }
        printed = true;
    }
    var _pairs = pairs();
    for (var _i = 0; _i < min(8, array_length(_pairs)); _i++)
    {
        var _x = _i * 512, _p = _pairs[_i], _text = label(ar3_length(ar3_minus(_p[1], _p[0])));
        draw_set_colour(make_colour_rgb(28, 32, 44)); draw_rectangle(_x, 512, _x + 511, 767, false);
        draw_set_colour(c_white); draw_roundrect_ext(_x + 8, 520, _x + 503, 759, 90, 90, false);
        draw_set_colour(make_colour_rgb(28, 32, 44));
        var _wide = stroke(-9000, 600, 84, _text, 15) + 9000;
        stroke(_x + 256 - _wide * 0.5 + 12, 598, 84, _text, 15);
    }
    draw_set_colour(c_white);
    gpu_pop_state();
    surface_reset_target();
};
printed = false;
/// Adds a strip with a picture: four corners, and its part of the printed side
sheet = function(_v, _a, _b, _c, _d, _u0, _v0, _u1, _v1, _tone)
{
    var _f = function(_v, _p, _u, _w, _t) { vertex_position_3d(_v, _p[0], _p[1], _p[2]); vertex_colour(_v, _t, 1); vertex_texcoord(_v, _u, _w); };
    _f(_v, _a, _u0, _v0, _tone); _f(_v, _b, _u1, _v0, _tone); _f(_v, _c, _u1, _v1, _tone);
    _f(_v, _a, _u0, _v0, _tone); _f(_v, _c, _u1, _v1, _tone); _f(_v, _d, _u0, _v1, _tone);
};
/// Which way the tape's printed side looks, and across it: at right angles to the tape
across = function(_p)
{
    var _way = ar3_unit(ar3_minus(_p[1], _p[0])), _up = _p[2], _c = ar_viewer_get_position();
    if (abs(ar3_dot(_up, _way)) > 0.6) _up = ar3_unit(ar3_minus(_c, _p[0]));
    var _side = ar3_unit(ar3_cross(_up, _way));
    return [_side, ar3_cross(_way, _side), _way];
};
add = function()
{
    // the mark goes where the ring is, not under the finger: a fingertip hides what it measures
    if (aim == undefined || ar_hit_test(surface_get_width(application_surface) / 2, surface_get_height(application_surface) / 2) < 1) return;
    keep();
};
keep = function()
{
    var _m = ar_hit_test_get_result_matrix(0), _anchor = ar_anchor_create_from_hit_test(0);
    if (_anchor > 0) array_push(ends, { anchor: _anchor, up: [_m[4], _m[5], _m[6]] });
};
undo = function()
{
    if (array_length(ends) > 0) ar_anchor_destroy(array_pop(ends).anchor);
};
/// By itself: the table's width, its depth, then how far it is to the wall's shelf side. [from second, to second, from, to]
plan = [[0.0, 2.6, [0.205, 0.70, -0.765], [0.995, 0.70, -0.765]], [3.3, 5.4, [0.985, 0.70, -0.755], [0.985, 0.70, -1.245]], [6.2, 8.6, [0.20, 0.0, -0.52], [-0.90, 0.0, -0.52]]];
camera = function(_t)
{
    var _k = ar3_way([[0, 0.34, 1.12, -0.18, 0.44, 0.68, -0.86], [2.6, 0.66, 1.14, -0.12, 0.74, 0.69, -0.88], [4.6, 1.02, 1.20, -0.16, 0.86, 0.66, -0.96], [6.2, 0.48, 1.34, 0.32, 0.36, 0.44, -0.82], [8.8, -0.05, 1.38, 0.72, 0.08, 0.36, -0.84], [11, 0.10, 1.40, 0.84, 0.14, 0.40, -0.88], [20, 0.6, 1.3, 0.3, 0.5, 0.6, -0.9]], min(_t, 20));
    obj_ar_app.look(_k[0], _k[1], _k[2], _k[3], _k[4], _k[5]);
};

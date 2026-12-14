demo_gui_begin();
var _w = display_get_gui_width(), _h = display_get_gui_height(), _pairs = pairs();
var _kx = _w / surface_get_width(application_surface), _ky = _h / surface_get_height(application_surface);
for (var _i = 0; _i < array_length(_pairs); _i++)
{
    var _a = _pairs[_i][0], _b = _pairs[_i][1];
    var _s = ar_world_to_screen((_a[0] + _b[0]) / 2, (_a[1] + _b[1]) / 2, (_a[2] + _b[2]) / 2);
    if (_s == undefined) continue;
    var _text = label(point_distance_3d(_a[0], _a[1], _a[2], _b[0], _b[1], _b[2]));
    demo_panel(_s[0] * _kx - 75, _s[1] * _ky - 24, 150, 48, UI_WHITE, 0.92);
    draw_set_valign(fa_middle);
    draw_set_halign(fa_center);
    draw_text_transformed_colour(_s[0] * _kx, _s[1] * _ky, _text, 1.9, 1.9, 0, UI_DARK, UI_DARK, UI_DARK, UI_DARK, 1);
    demo_gui_begin();
}
demo_top_bar("Measuring tape");
if (aim == undefined && ar_viewer_is_tracked()) demo_text(_w / 2, _h / 2, "Point at a surface", 1.6, UI_WHITE, fa_center);
var _bw = min(210, (_w - 60) / 3), _x = _w / 2 - _bw * 1.5 - 10;
if (demo_button(_x, _h - 84, _bw, 68, "Undo")) undo();
if (demo_button(_x + _bw + 10, _h - 84, _bw, 68, array_length(ends) mod 2 == 0 ? "Start" : "End", aim != undefined)) add();
if (demo_button(_x + (_bw + 10) * 2, _h - 84, _bw, 68, inches ? "inches" : "cm")) inches = !inches;
if (demo_tapped()) add();

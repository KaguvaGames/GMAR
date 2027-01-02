if (obj_ar_app.film()) exit;
demo_gui_begin();
var _w = display_get_gui_width(), _h = display_get_gui_height();
demo_top_bar("Measuring tape");
if (!auto && aim == undefined && ar_viewer_is_tracked()) demo_text(_w / 2, _h / 2, "Point at a surface", 1.6, UI_WHITE, fa_center);
var _bw = min(210, (_w - 60) / 3), _x = _w / 2 - _bw * 1.5 - 10;
if (demo_button(_x, _h - 84, _bw, 68, "Undo")) { auto = false; undo(); }
if (demo_button(_x + _bw + 10, _h - 84, _bw, 68, array_length(ends) mod 2 == 0 ? "Start" : "End", aim != undefined)) { if (auto) auto = false; else add(); }
if (demo_button(_x + (_bw + 10) * 2, _h - 84, _bw, 68, inches ? "inches" : "cm")) inches = !inches;
if (demo_tapped()) { if (auto) auto = false; else add(); }

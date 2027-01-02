if (obj_ar_app.film()) exit;
demo_gui_begin();
demo_top_bar("Place objects");
var _w = display_get_gui_width(), _h = display_get_gui_height(), _bw = min(210, (_w - 60) / 3), _x = _w / 2 - _bw * 1.5 - 10;
for (var _i = 0; _i < 3; _i++)
    if (demo_button(_x + _i * (_bw + 10), _h - 84, _bw, 68, names[_i], model == _i)) model = _i;
if (demo_button(_x, _h - 164, _bw, 68, "Surfaces", show_planes)) show_planes = !show_planes;
var _depth = stage.simulated || ar_session_has_feature(ArFeature.Depth) || ar_session_has_feature(ArFeature.PeopleOcclusion);
if (demo_button(_x + _bw + 10, _h - 164, _bw, 68, _depth ? "Occlusion" : "No depth", occlusion && _depth)) occlusion = !occlusion;
if (demo_button(_x + (_bw + 10) * 2, _h - 164, _bw, 68, "Clear")) { auto = false; clear(); }
if (stage.simulated && demo_button(_x, _h - 244, _bw, 68, night_wanted ? "Day" : "Night", night_wanted)) { auto = false; night_wanted = !night_wanted; }
var _light = ar_light_get();
demo_text(16, 104, string(array_length(ar_plane_get_list())) + " surfaces, " + string(array_length(placed)) + " objects"
    + (_light.valid ? ", light " + string_format(_light.intensity, 1, 2) : ""), 1.3);
if (demo_tapped()) { auto = false; tap(demo_tap_x(), demo_tap_y()); }

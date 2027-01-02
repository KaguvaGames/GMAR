if (obj_ar_app.film()) exit;
demo_gui_begin();
demo_top_bar("A dragon in your room");
var _w = display_get_gui_width(), _h = display_get_gui_height();
if (ar_viewer_is_tracked()) demo_text(_w / 2, _h - 130, "Tap a place: the dragon goes there and breathes fire", 1.6, UI_WHITE, fa_center);
if (demo_button(_w / 2 - 220, _h - 84, 210, 68, "Bigger")) size = size > 1.6 ? 0.55 : size * 1.35;
if (stage.simulated && demo_button(_w / 2 + 10, _h - 84, 210, 68, night_wanted > 0.5 ? "Day" : "Night", night_wanted > 0.5)) night_wanted = night_wanted > 0.5 ? 0 : 1;
if (demo_tapped()) { auto = false; tap(demo_tap_x(), demo_tap_y()); }

if (obj_ar_app.film()) exit;
demo_gui_begin();
demo_top_bar("Somebody behind your wall");
var _w = display_get_gui_width(), _h = display_get_gui_height();
if (ar_viewer_is_tracked() && wall == undefined)
{
    demo_text(_w / 2, _h - 130, ring == undefined ? "Point at a wall" : "Tap the wall", 1.8, UI_WHITE, fa_center);
    if (ring != undefined) { draw_set_colour(UI_ACCENT); draw_circle(_w / 2, _h / 2, 26, true); draw_circle(_w / 2, _h / 2, 25, true); draw_set_colour(c_white); }
}
if (demo_button(_w / 2 - 105, _h - 84, 210, 68, "Mend the wall")) { auto = false; wall = undefined; }
if (demo_tapped()) { auto = false; tap(demo_tap_x(), demo_tap_y()); }

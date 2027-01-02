if (show)
{
    if (!obj_ar_app.blind() && ar_viewer_is_tracked())
    {
        surface_set_target(application_surface);
        draw_surface_stretched(canvas_room, 0, 0, surface_get_width(application_surface), surface_get_height(application_surface));
        draw_surface_stretched(canvas_world, 0, 0, surface_get_width(application_surface), surface_get_height(application_surface));
        surface_reset_target();
    }
    obj_ar_app.film();
    exit;
}
var _w = display_get_gui_width(), _h = display_get_gui_height();
gpu_set_tex_filter(true);
if (ar_viewer_is_tracked())
{
    if (simulated && surface_exists(canvas_room)) draw_surface_stretched(canvas_room, 0, 0, _w, _h);
    if (surface_exists(canvas_world)) draw_surface_stretched(canvas_world, 0, 0, _w, _h);
}
gpu_set_tex_filter(false);
demo_gui_begin();
demo_top_bar("A world on your table");
if (ar_viewer_is_tracked() && anchor == 0) demo_text(_w / 2, _h - 130, target == undefined ? "Point at a table or the floor" : "Tap to put the world here", 1.8, UI_WHITE, fa_center);
if (demo_button(_w / 2 - 330, _h - 84, 210, 68, night_wanted ? "Day" : "Night", night_wanted)) night_wanted = !night_wanted;
if (demo_button(_w / 2 - 105, _h - 84, 210, 68, "Bigger")) radius = radius > 0.7 ? 0.2 : radius * 1.5;
if (demo_button(_w / 2 + 120, _h - 84, 210, 68, "Clear")) { auto = false; clear(); }
if (demo_tapped()) { auto = false; tap(demo_tap_x(), demo_tap_y()); }

demo_gui_begin();
var _w = display_get_gui_width(), _h = display_get_gui_height(), _x = _w / 2 - 290;
demo_text(_w / 2, 36, "GMAR", 4, UI_ACCENT, fa_center);
demo_text(_w / 2, 112, ar_get_version(), 1.4, $C0C0C0, fa_center);
var _y = 160;
if (demo_button(_x, _y, 580, 70, "A world on your table")) room_goto(rm_ar_world);
if (demo_button(_x, _y + 80, 580, 70, "Place objects")) room_goto(rm_ar_place);
if (demo_button(_x, _y + 160, 580, 70, "Measuring tape")) room_goto(rm_ar_measure);
if (demo_button(_x, _y + 240, 580, 70, "Face")) room_goto(rm_ar_face);
if (demo_button(_x, _y + 320, 580, 70, "Self test")) room_goto(rm_ar_tests);
demo_text(_w / 2, _y + 404, "World: " + support.world, 1.3, $C0C0C0, fa_center);
demo_text(_w / 2, _y + 432, "Face: " + support.face, 1.3, $C0C0C0, fa_center);
if (obj_ar_app.simulated)
    demo_text(_w / 2, _y + 474, "Here the pages use a simulated room: right mouse looks, WASD walks, Q / E down and up", 1.3, UI_ACCENT, fa_center);

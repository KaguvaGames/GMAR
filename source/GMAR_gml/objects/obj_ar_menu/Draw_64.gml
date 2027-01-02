demo_gui_begin();
var _w = display_get_gui_width(), _h = display_get_gui_height(), _x = _w / 2 - 290;
demo_text(_w / 2, 36, "GMAR", 4, UI_ACCENT, fa_center);
demo_text(_w / 2, 112, ar_get_version(), 1.4, $C0C0C0, fa_center);
var _y = 148;
var _pages = [["A world on your table", rm_ar_world], ["A dragon in your room", rm_ar_dragon], ["Somebody behind your wall", rm_ar_wall], ["Place objects", rm_ar_place], ["Measuring tape", rm_ar_measure], ["Masks for your face", rm_ar_face], ["Self test", rm_ar_tests]];
for (var _i = 0; _i < array_length(_pages); _i++) if (demo_button(_x, _y + _i * 62, 580, 54, _pages[_i][0])) room_goto(_pages[_i][1]);
demo_text(_w / 2, _y + 440, "World: " + support.world, 1.3, $C0C0C0, fa_center);
demo_text(_w / 2, _y + 466, "Face: " + support.face, 1.3, $C0C0C0, fa_center);
if (obj_ar_app.simulated)
    demo_text(_w / 2, _y + 504, "Here the pages use a simulated room: right mouse looks, WASD walks, Q / E down and up", 1.3, UI_ACCENT, fa_center);

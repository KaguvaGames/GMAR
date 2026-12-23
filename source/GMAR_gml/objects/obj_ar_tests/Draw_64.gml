demo_gui_begin();
demo_panel(-30, -30, display_get_gui_width() + 60, show_camera ? 330 : display_get_gui_height() + 60, UI_DARK, 0.85); // the camera shows below the panel during the room check
var _title = done ? (failed == 0 ? "All passed" : string(failed) + " FAILED") + "  (" + string(passed) + " checks)" : "Testing...";
demo_text(170, 24, _title, 1.9, failed > 0 ? $6060FF : UI_WHITE);
if (demo_button(12, 14, 130, 64, "< Back")) obj_ar_app.leave = true;
var _rows = show_camera ? 10 : floor((display_get_gui_height() - 110) / 20), _first = max(0, array_length(lines) - _rows);
for (var _i = _first; _i < array_length(lines); _i++)
    demo_text(16, 100 + (_i - _first) * 20, string_copy(lines[_i], 1, 150), 1, string_pos("FAIL", lines[_i]) == 1 ? $6060FF : $D0D0D0);

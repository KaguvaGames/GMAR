on_button = false;
fit();
if (wait > 0 && --wait == 0) room_goto(show != "" ? show_room() : (AR_AUTOTEST ? rm_ar_tests : (simulated ? rm_ar_world : rm_ar_menu)));
if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_backspace)) leave = true;
if (leave && wait == 0)
{
    leave = false;
    if (room != rm_ar_menu) room_goto(rm_ar_menu);
}
if (tour) run_tour();

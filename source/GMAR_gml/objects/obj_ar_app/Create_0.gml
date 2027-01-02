/// Keeps what every page shares: GUI scale, taps, and on the desktop the simulated phone.
on_button = false;
leave = false;
message = "";
wait = 2; // frames before leaving the first room, so the window has its size
simulated = os_browser == browser_not_a_browser && (os_type == os_windows || os_type == os_macosx || os_type == os_linux);
sim = { x: 0, y: 1.5, z: 1.2, yaw: -10, pitch: -28 };
drag_x = 0; drag_y = 0;
// GMAR_SHOW=<page> (desktop): writes the film of a page to the folder show_<page> in the save folder, picture by picture, and ends.
// Pages: world, night, dragon, fire, wall, tape, toys, planes, face. GMAR_FROM=<second>, GMAR_LONG=<seconds>, GMAR_EVERY=<pictures to skip>, GMAR_WIDE=<pixels>
show = simulated ? string_lower(environment_get_variable("GMAR_SHOW")) : "";
if (show == "1") show = "world";
show_number = function(_name, _else) { var _v = environment_get_variable(_name); return _v == "" ? _else : real(_v); };
show_from = show_number("GMAR_FROM", 0);
show_long = show_number("GMAR_LONG", 10);
show_every = show_number("GMAR_EVERY", 1);
show_wide = show_number("GMAR_WIDE", 2880);
show_rate = 60;
show_tick = 0; show_saved = 0;
if (show != "")
{
    random_set_seed(7);
    if (directory_exists("show_" + show)) directory_destroy("show_" + show);
    directory_create("show_" + show);
}
show_room = function()
{
    switch (show)
    {
        case "dragon": case "fire": return rm_ar_dragon;
        case "wall": return rm_ar_wall;
        case "tape": return rm_ar_measure;
        case "toys": case "planes": return rm_ar_place;
        case "face": return rm_ar_face;
    }
    return rm_ar_world;
};
/// true when this picture of a film is not kept: the page moves on, but need not draw
blind = function() { return show != "" && (show_tick / show_rate < show_from || show_tick mod show_every != 0); };
/// The time of this step in seconds; the same for every picture of a film
second = function() { return show != "" ? 1 / show_rate : min(delta_time / 1000000, 0.1); };
/// Call it in Draw GUI: true while a film is made, and then the page draws nothing more
film = function()
{
    if (show == "") return false;
    if (!ar_viewer_is_tracked()) return true;
    var _t = show_tick++ / show_rate;
    if (_t < show_from) return true;
    if ((show_tick - 1) mod show_every == 0)
    {
        // smaller than it was drawn: that is its smooth edges
        var _small = surface_create(round(show_wide / 1.5), round(show_wide * 3 / 8));
        surface_set_target(_small);
        gpu_push_state();
        gpu_set_blendenable(false);
        gpu_set_tex_filter(true);
        draw_surface_stretched(application_surface, 0, 0, surface_get_width(_small), surface_get_height(_small));
        gpu_pop_state();
        surface_reset_target();
        surface_save(_small, "show_" + show + "/" + string_replace_all(string_format(show_saved++, 4, 0), " ", "0") + ".png");
        surface_free(_small);
    }
    if (_t >= show_from + show_long) { show_debug_message("GMAR: FILM DONE"); game_end(); }
    return true;
};
/// The desktop: the player wants to move the camera
taken = function() { return show == "" && (mouse_check_button(mb_right) || keyboard_check(ord("W")) || keyboard_check(ord("A")) || keyboard_check(ord("S")) || keyboard_check(ord("D"))); };
/// The desktop's camera, from a point to a point
look = function(_x, _y, _z, _tx, _ty, _tz)
{
    sim.x = _x; sim.y = _y; sim.z = _z;
    sim.yaw = darctan2(-(_tx - _x), -(_tz - _z));
    sim.pitch = darctan2(_ty - _y, point_distance(_x, _z, _tx, _tz));
};

fit = function()
{
    // the AR view is the whole window, at its own resolution
    var _w = max(1, window_get_width()), _h = max(1, window_get_height());
    if (show != "") { _w = show_wide; _h = round(show_wide * 9 / 16); }
    if (surface_exists(application_surface) && (surface_get_width(application_surface) != _w || surface_get_height(application_surface) != _h))
        surface_resize(application_surface, _w, _h);
    var _k = 720 / min(_w, _h);
    display_set_gui_size(round(_w * _k), round(_h * _k));
};

page = noone;
/// Starts AR for a page (message says what went wrong). The events go to the page's on_event.
start = function(_page, _mode, _options)
{
    message = "";
    page = _page;
    // bound to this persistent object: an event from a page's last frame arrives when the page is already gone
    ar_set_event_callback(function(_e)
    {
        if (_e.type == ArEventType.SessionEnded || _e.type == ArEventType.SessionError) message = _e.message;
        if (instance_exists(page)) page.on_event(_e);
    });
    if (simulated) ar_simulation_set_enabled(true);
    ar_session_request(_mode, _options, function(_e) { if (!_e.success) message = _e.error; });
};
stop = function()
{
    page = noone;
    ar_set_event_callback(undefined);
    ar_session_end();
    if (simulated) ar_simulation_set_enabled(false);
};
/// Once a step on every AR page
update = function()
{
    if (simulated)
    {
        // right mouse button looks around, WASD walks, Q / E go down and up
        var _mx = window_mouse_get_x(), _my = window_mouse_get_y();
        if (mouse_check_button(mb_right)) { sim.yaw -= (_mx - drag_x) * 0.2; sim.pitch = clamp(sim.pitch - (_my - drag_y) * 0.2, -89, 89); }
        drag_x = _mx; drag_y = _my;
        var _v = delta_time / 1000000, _f = (keyboard_check(ord("W")) - keyboard_check(ord("S"))) * _v, _s = (keyboard_check(ord("D")) - keyboard_check(ord("A"))) * _v;
        sim.x += -dsin(sim.yaw) * _f + dcos(sim.yaw) * _s;
        sim.z += -dcos(sim.yaw) * _f - dsin(sim.yaw) * _s;
        sim.y = max(0.2, sim.y + (keyboard_check(ord("E")) - keyboard_check(ord("Q"))) * _v);
        ar_simulation_set_camera(sim.x, sim.y, sim.z, sim.yaw, sim.pitch);
    }
    ar_frame_update();
    ar_views_apply();
};

// Autotest configuration: after the tests, opens each page with the simulated room, uses it and saves a picture
tour = false;
tour_frame = 0;
run_tour = function()
{
    tour_frame++;
    var _w = surface_get_width(application_surface), _h = surface_get_height(application_surface);
    switch (tour_frame)
    {
        case 1: room_goto(rm_ar_menu); break;
        case 30: screen_save("gmar_autotest_demo_menu.png"); sim = { x: 0, y: 1.4, z: 0.9, yaw: -14, pitch: -30 }; room_goto(rm_ar_place); break;
        case 70:
            with (obj_ar_place)
            {
                tap(_w * 0.5, _h * 0.55);
                model = 1; tap(_w * 0.3, _h * 0.7);
                model = 2; tap(_w * 0.42, _h * 0.75);
                model = 1; tap(_w * 0.3, _h * 0.25);
            }
            break;
        case 80: screen_save("gmar_autotest_demo_place.png"); sim = { x: 0, y: 1.4, z: 0.6, yaw: -20, pitch: -45 }; room_goto(rm_ar_measure); break;
        case 120: with (obj_ar_measure) add(); sim.yaw = 12; break;
        case 125: with (obj_ar_measure) add(); sim.yaw = -35; sim.pitch = -30; break;
        case 130: with (obj_ar_measure) add(); sim.yaw = -14; sim.pitch = -38; break;
        case 135: screen_save("gmar_autotest_demo_measure.png"); sim = { x: 0, y: 1.4, z: 0.6, yaw: 0, pitch: 0 }; room_goto(rm_ar_face); break;
        case 160: screen_save("gmar_autotest_demo_face.png"); break;
        case 165: room_goto(rm_ar_world); break;
        case 170: with (obj_ar_world) clock = 9; break;
        case 230: with (obj_ar_world) { clock = 10.4; grown = 7; } break;
        case 235: screen_save("gmar_autotest_demo_world.png"); with (obj_ar_world) { clock = 21; night = 1; night_wanted = true; } break;
        case 240: screen_save("gmar_autotest_demo_world_night.png"); break;
        case 245: room_goto(rm_ar_dragon); break;
        case 400: screen_save("gmar_autotest_demo_dragon.png"); room_goto(rm_ar_wall); break;
        case 410: with (obj_ar_wall) { auto = false; other.look(0.3, 1.3, 0.9, 0, 1.1, -2); } break;
        case 415: with (obj_ar_wall) { wall = undefined; tap(_w * 0.5, _h * 0.5); } break;
        case 640: screen_save("gmar_autotest_demo_wall.png"); show_debug_message("GMAR: TOUR DONE"); game_end(); break;
    }
};

if (obj_ar_app.film()) exit;
demo_gui_begin();
demo_top_bar("Masks for your face");
var _faces = ar_face_get_list(), _h = display_get_gui_height(), _w = display_get_gui_width();
if (ar_session_get_state() == ArState.Running && array_length(_faces) == 0) demo_text(_w / 2, _h - 130, "Show your face to the front camera", 1.7, UI_WHITE, fa_center);
var _bw = min(180, (_w - 60) / 4), _x = _w / 2 - _bw * 2 - 15;
for (var _i = 0; _i < 4; _i++) if (demo_button(_x + _i * (_bw + 10), _h - 84, _bw, 68, names[_i], mask == _i)) { auto = false; wear(_i); }
if (array_length(_faces) > 0 && mask == 3 && ar_session_has_feature(ArFeature.FaceBlendShapes))
{
    // iOS: what the face does
    var _shapes = ["jawOpen", "eyeBlinkLeft", "eyeBlinkRight", "mouthSmileLeft", "browInnerUp"], _y = _h - 130 - array_length(_shapes) * 34;
    for (var _i = 0; _i < array_length(_shapes); _i++)
    {
        var _v = ar_face_get_blend_shape(_faces[0], _shapes[_i]);
        demo_panel(20, _y + _i * 34, 320, 28);
        if (_v > 0.02) demo_panel(20, _y + _i * 34, 320 * _v, 28, UI_ACCENT, 1);
        demo_text(30, _y + _i * 34 + 2, _shapes[_i] + (_v < 0 ? " -" : " " + string_format(_v, 1, 2)), 1.3);
    }
}
if (demo_tapped()) { auto = false; wear((mask + 1) mod 3); }

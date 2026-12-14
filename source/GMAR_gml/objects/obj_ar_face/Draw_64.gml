demo_gui_begin();
demo_top_bar("Face");
var _faces = ar_face_get_list(), _h = display_get_gui_height();
if (ar_session_get_state() == ArState.Running && array_length(_faces) == 0) demo_text(display_get_gui_width() / 2, _h - 90, "Show your face to the front camera", 1.7, UI_WHITE, fa_center);
if (array_length(_faces) > 0 && ar_session_has_feature(ArFeature.FaceBlendShapes))
{
    var _y = _h - 30 - array_length(shapes) * 34;
    for (var _i = 0; _i < array_length(shapes); _i++)
    {
        var _v = ar_face_get_blend_shape(_faces[0], shapes[_i]);
        demo_panel(20, _y + _i * 34, 320, 28);
        if (_v > 0.02) demo_panel(20, _y + _i * 34, 320 * _v, 28, UI_ACCENT, 1);
        demo_text(30, _y + _i * 34 + 2, shapes[_i] + (_v < 0 ? " -" : " " + string_format(_v, 1, 2)), 1.3);
    }
}

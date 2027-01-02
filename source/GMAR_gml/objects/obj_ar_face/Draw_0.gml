if (!stage.begin_view(false)) exit;
var _faces = ar_face_get_list();
demo_3d_begin();
if (stage.simulated)
{
    // a soft light from a window on the left, and a cool edge from behind
    stage.far_light = { sun: [-0.62, 0.50, 0.75], colour: [1.08, 0.94, 0.78], sky: [0.50, 0.51, 0.56], low: [0.30, 0.23, 0.18], haze: [0, 0, 0], thick: 0 };
    var _v = ar_viewer_get_position();
    stage.lamps = [{ at: [_v[0] + 0.45, _v[1] + 0.25, _v[2] - 0.85], power: 0.34, colour: [0.35, 0.62, 1.0] }, { at: [_v[0] - 0.5, _v[1] + 0.2, _v[2] - 0.95], power: 0.22, colour: [1.0, 0.55, 0.2] }];
}
for (var _i = 0; _i < array_length(_faces); _i++)
{
    var _face = ar_face_get_matrix(_faces[_i]);
    if (_face == undefined || !ar_face_is_tracked(_faces[_i])) continue;
    var _head = stage.simulated ? matrix_multiply(nod(), _face) : _face, _k = max(0.001, 1 - exp(-8 * since) * dcos(since * 760)), _gone = ar3_ramp(since, 0, 0.30);
    stage.things(false);
    if (stage.simulated)
    {
        // the person. The body follows the head a little
        var _b = nod();
        var _body = matrix_multiply(ar3_place([_b[12] * 0.4, -0.030 + (_b[13] + 0.030) * 0.5, -0.085 + (_b[14] + 0.085) * 0.4], 4 * dsin(clock * 62), 0, 1.5 * dsin(clock * 71)), _face);
        stage.put("bust", _body);
        stage.put("neck", _body);
        stage.put("person", _head);
        stage.put("mouth", _head);
        stage.put("lip", _head);
        if (mask == 2 ? since < 0.12 : (last != 2 || _gone > 0.55)) stage.put("hair", _head);
        stage.put("eyes", _head);
        var _wink = frac(clock / 2.3 + 0.35) * 2.3, _shut = ar3_ramp(_wink, 0, 0.07) * (1 - ar3_ramp(_wink, 0.10, 0.20));
        stage.put("lids", matrix_multiply(matrix_multiply(matrix_build(0, -0.014, -0.041, 0, 0, 0, 1, 1, 1), ar3_place([0, 0.014, 0.041], 0, lerp(46, -42, _shut))), _head));
    }
    else
    {
        // the real head hides the far side of the mask
        gpu_set_colourwriteenable(false, false, false, false);
        stage.put("person", matrix_multiply(matrix_build(0, 0, -0.006, 0, 0, 0, 0.97, 0.97, 0.97), _head));
        gpu_set_colourwriteenable(true, true, true, true);
    }
    if (mask < 3) put_mask(mask, matrix_multiply(ar3_place([0, 0.05 * (1 - min(_k, 1)), 0.03 * (1 - min(_k, 1))], 0, 0, 0, _k), _head));
    if (last >= 0 && last < 3 && _gone < 1) put_mask(last, matrix_multiply(ar3_place([0, 0.22 * _gone, 0.10 * _gone], 0, -60 * _gone, 0, max(0.001, 1 - _gone)), _head));
    stage.things_end();
    // what AR knows of the face: its mesh
    var _count = ar_face_get_vertex_count(_faces[_i]);
    if (mask != 3 || _count == 0) continue;
    if (mesh_data != -1 && buffer_get_size(mesh_data) < _count * 32) { buffer_delete(mesh_data); mesh_data = -1; }
    if (mesh_data == -1) mesh_data = buffer_create(_count * 32, buffer_fixed, 1);
    if (ar_face_write(_faces[_i], mesh_data) != _count) continue;
    var _mesh = vertex_create_buffer_from_buffer_ext(mesh_data, format, 0, _count);
    shader_set(shd_demo_face);
    demo_submit(_mesh, stage.simulated ? matrix_multiply(matrix_build(0, 0, 0.085, 0, 0, 0, 1, 1, 1), _head) : _face);
    shader_reset();
    vertex_delete_buffer(_mesh);
}
glow.draw(stage);
demo_3d_end();

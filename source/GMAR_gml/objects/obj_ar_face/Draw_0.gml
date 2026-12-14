ar_camera_draw();
var _faces = ar_face_get_list();
if (!ar_viewer_is_tracked()) exit;
demo_3d_begin();
for (var _i = 0; _i < array_length(_faces); _i++)
{
    var _matrix = ar_face_get_matrix(_faces[_i]), _count = ar_face_get_vertex_count(_faces[_i]);
    if (_matrix == undefined || !ar_face_is_tracked(_faces[_i]) || _count == 0) continue;
    if (mesh_data != -1 && buffer_get_size(mesh_data) < _count * 32) { buffer_delete(mesh_data); mesh_data = -1; }
    if (mesh_data == -1) mesh_data = buffer_create(_count * 32, buffer_fixed, 1);
    if (ar_face_write(_faces[_i], mesh_data) != _count) continue;
    var _mesh = vertex_create_buffer_from_buffer_ext(mesh_data, format, 0, _count);
    shader_set(shd_demo_face);
    demo_submit(_mesh, _matrix);
    shader_reset();
    vertex_delete_buffer(_mesh);
}
demo_3d_end();

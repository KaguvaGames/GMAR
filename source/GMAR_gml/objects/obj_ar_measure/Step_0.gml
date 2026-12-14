obj_ar_app.update();
aim = undefined;
aim_matrix = undefined;
if (ar_viewer_is_tracked() && ar_hit_test(surface_get_width(application_surface) / 2, surface_get_height(application_surface) / 2) > 0)
{
    aim = ar_hit_test_get_result_position(0);
    aim_matrix = ar_hit_test_get_result_matrix(0);
}

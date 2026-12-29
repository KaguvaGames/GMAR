if (!simulated) ar_camera_draw();
if (!ar_viewer_is_tracked()) exit;
if (wide == 0) wide = measure();
paint_all(wide);

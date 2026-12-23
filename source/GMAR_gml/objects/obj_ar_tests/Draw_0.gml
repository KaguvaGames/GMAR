if (show_camera) ar_camera_draw();
if (draw_job == undefined) exit;
var _job = draw_job;
draw_job = undefined;
_job();

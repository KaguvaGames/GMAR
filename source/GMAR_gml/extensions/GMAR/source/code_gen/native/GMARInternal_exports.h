// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMAR_invocation_handler(char* __ret_buffer, double __ret_buffer_length);

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMAR_queue_buffer(char* __arg_buffer, double __arg_buffer_length);

GMEXPORT char* __EXT_NATIVE____ar_get_version();
GMEXPORT char* __EXT_NATIVE____ar_last_error();
GMEXPORT double __EXT_NATIVE____ar_is_available();
GMEXPORT double __EXT_NATIVE____ar_is_session_supported(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_camera_permission_status();
GMEXPORT double __EXT_NATIVE____ar_camera_permission_request(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_simulation_set_enabled(double enabled);
GMEXPORT double __EXT_NATIVE____ar_simulation_is_enabled();
GMEXPORT double __EXT_NATIVE____ar_simulation_set_camera(double x, double y, double z, double yaw, double pitch);
GMEXPORT double __EXT_NATIVE____ar_simulation_set_tracking(double tracking, double reason);
GMEXPORT double __EXT_NATIVE____ar_session_request(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_session_configure(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_session_pause();
GMEXPORT double __EXT_NATIVE____ar_session_resume();
GMEXPORT double __EXT_NATIVE____ar_session_end();
GMEXPORT double __EXT_NATIVE____ar_session_get_state();
GMEXPORT double __EXT_NATIVE____ar_session_get_mode();
GMEXPORT double __EXT_NATIVE____ar_session_get_features();
GMEXPORT double __EXT_NATIVE____ar_set_event_callback(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_clear_event_callback();
GMEXPORT double __EXT_NATIVE____ar_frame_update(double width, double height);
GMEXPORT double __EXT_NATIVE____ar_frame_get(char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_camera_get_method();
GMEXPORT double __EXT_NATIVE____ar_camera_render(double width, double height, double top_first);
GMEXPORT double __EXT_NATIVE____ar_camera_probe();
GMEXPORT double __EXT_NATIVE____ar_camera_read(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_depth_get(double u, double v);
GMEXPORT double __EXT_NATIVE____ar_depth_is_available();
GMEXPORT double __EXT_NATIVE____ar_depth_read(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_light_get(char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_plane_get_list(char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_plane_get(double plane, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_hit_test(double u, double v, double filter);
GMEXPORT double __EXT_NATIVE____ar_hit_test_ray(double ox, double oy, double oz, double dx, double dy, double dz, double filter);
GMEXPORT double __EXT_NATIVE____ar_hit_test_get(double index, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_anchor_create(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_anchor_create_from_hit(double index);
GMEXPORT double __EXT_NATIVE____ar_anchor_get_list(char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_anchor_destroy(double anchor);
GMEXPORT double __EXT_NATIVE____ar_anchor_is_tracked(double anchor);
GMEXPORT double __EXT_NATIVE____ar_face_get_list(char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_face_is_tracked(double face);
GMEXPORT double __EXT_NATIVE____ar_face_get_vertex_count(double face);
GMEXPORT double __EXT_NATIVE____ar_face_write(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_face_get_blend_shape(double face, char* name);
GMEXPORT double __EXT_NATIVE____ar_pose_get(double kind, double handle, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_points_read(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE____ar_points_get_count();
GMEXPORT double __EXT_NATIVE____ar_frames_set_enabled(double enabled);
GMEXPORT double __EXT_NATIVE____ar_frames_get_state();
GMEXPORT double __EXT_NATIVE____ar_shutdown();


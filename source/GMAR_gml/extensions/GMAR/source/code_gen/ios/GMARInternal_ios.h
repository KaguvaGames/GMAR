// ##### extgen :: Auto-generated file do not edit!! #####

#import <Foundation/Foundation.h>

@interface GMARInternal : NSObject
- (char*)__EXT_NATIVE____ar_get_version;
- (char*)__EXT_NATIVE____ar_last_error;
- (double)__EXT_NATIVE____ar_is_available;
- (double)__EXT_NATIVE____ar_is_session_supported:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ar_camera_permission_status;
- (double)__EXT_NATIVE____ar_camera_permission_request:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ar_simulation_set_enabled:(double)enabled;
- (double)__EXT_NATIVE____ar_simulation_is_enabled;
- (double)__EXT_NATIVE____ar_simulation_set_camera:(double)x arg1:(double)y arg2:(double)z arg3:(double)yaw arg4:(double)pitch;
- (double)__EXT_NATIVE____ar_simulation_set_tracking:(double)tracking arg1:(double)reason;
- (double)__EXT_NATIVE____ar_session_request:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ar_session_configure:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ar_session_pause;
- (double)__EXT_NATIVE____ar_session_resume;
- (double)__EXT_NATIVE____ar_session_end;
- (double)__EXT_NATIVE____ar_session_get_state;
- (double)__EXT_NATIVE____ar_session_get_mode;
- (double)__EXT_NATIVE____ar_session_get_features;
- (double)__EXT_NATIVE____ar_set_event_callback:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ar_clear_event_callback;
- (double)__EXT_NATIVE____ar_frame_update:(double)width arg1:(double)height;
- (double)__EXT_NATIVE____ar_frame_get:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE____ar_camera_get_method;
- (double)__EXT_NATIVE____ar_camera_render:(double)width arg1:(double)height arg2:(double)top_first;
- (double)__EXT_NATIVE____ar_camera_probe;
- (double)__EXT_NATIVE____ar_camera_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ar_depth_get:(double)u arg1:(double)v;
- (double)__EXT_NATIVE____ar_depth_is_available;
- (double)__EXT_NATIVE____ar_depth_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ar_light_get:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE____ar_plane_get_list:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE____ar_plane_get:(double)plane arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length;
- (double)__EXT_NATIVE____ar_hit_test:(double)u arg1:(double)v arg2:(double)filter;
- (double)__EXT_NATIVE____ar_hit_test_ray:(double)ox arg1:(double)oy arg2:(double)oz arg3:(double)dx arg4:(double)dy arg5:(double)dz arg6:(double)filter;
- (double)__EXT_NATIVE____ar_hit_test_get:(double)index arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length;
- (double)__EXT_NATIVE____ar_anchor_create:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ar_anchor_create_from_hit:(double)index;
- (double)__EXT_NATIVE____ar_anchor_get_list:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE____ar_anchor_destroy:(double)anchor;
- (double)__EXT_NATIVE____ar_anchor_is_tracked:(double)anchor;
- (double)__EXT_NATIVE____ar_face_get_list:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE____ar_face_is_tracked:(double)face;
- (double)__EXT_NATIVE____ar_face_get_vertex_count:(double)face;
- (double)__EXT_NATIVE____ar_face_write:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ar_face_get_blend_shape:(double)face arg1:(char*)name;
- (double)__EXT_NATIVE____ar_pose_get:(double)kind arg1:(double)handle arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length;
- (double)__EXT_NATIVE____ar_points_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ar_points_get_count;
- (double)__EXT_NATIVE____ar_frames_set_enabled:(double)enabled;
- (double)__EXT_NATIVE____ar_frames_get_state;
- (double)__EXT_NATIVE____ar_shutdown;
- (double)__EXT_NATIVE__GMAR_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__GMAR_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
@end


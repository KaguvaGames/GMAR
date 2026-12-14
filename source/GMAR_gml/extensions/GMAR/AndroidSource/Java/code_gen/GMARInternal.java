package ${YYAndroidPackageName};
import static com.gamemaker.ExtensionCore.ExtBridge.GMARBridge.*;
import java.lang.String;
import java.nio.ByteBuffer;

public class GMARInternal extends RunnerSocial {
    public double __EXT_NATIVE__GMAR_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__GMAR_invocation_handler(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__GMAR_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__GMAR_queue_buffer(__arg_buffer, __arg_buffer_length);
    }
    public String __EXT_NATIVE____ar_get_version()
    {
        return __EXT_JNI____ar_get_version();
    }
    public String __EXT_NATIVE____ar_last_error()
    {
        return __EXT_JNI____ar_last_error();
    }
    public double __EXT_NATIVE____ar_is_available()
    {
        return __EXT_JNI____ar_is_available();
    }
    public double __EXT_NATIVE____ar_is_session_supported(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____ar_is_session_supported(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____ar_camera_permission_status()
    {
        return __EXT_JNI____ar_camera_permission_status();
    }
    public double __EXT_NATIVE____ar_camera_permission_request(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____ar_camera_permission_request(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____ar_simulation_set_enabled(double enabled)
    {
        return __EXT_JNI____ar_simulation_set_enabled(enabled);
    }
    public double __EXT_NATIVE____ar_simulation_is_enabled()
    {
        return __EXT_JNI____ar_simulation_is_enabled();
    }
    public double __EXT_NATIVE____ar_simulation_set_camera(double x, double y, double z, double yaw, double pitch)
    {
        return __EXT_JNI____ar_simulation_set_camera(x, y, z, yaw, pitch);
    }
    public double __EXT_NATIVE____ar_simulation_set_tracking(double tracking, double reason)
    {
        return __EXT_JNI____ar_simulation_set_tracking(tracking, reason);
    }
    public double __EXT_NATIVE____ar_session_request(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____ar_session_request(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____ar_session_configure(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____ar_session_configure(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____ar_session_pause()
    {
        return __EXT_JNI____ar_session_pause();
    }
    public double __EXT_NATIVE____ar_session_resume()
    {
        return __EXT_JNI____ar_session_resume();
    }
    public double __EXT_NATIVE____ar_session_end()
    {
        return __EXT_JNI____ar_session_end();
    }
    public double __EXT_NATIVE____ar_session_get_state()
    {
        return __EXT_JNI____ar_session_get_state();
    }
    public double __EXT_NATIVE____ar_session_get_mode()
    {
        return __EXT_JNI____ar_session_get_mode();
    }
    public double __EXT_NATIVE____ar_session_get_features()
    {
        return __EXT_JNI____ar_session_get_features();
    }
    public double __EXT_NATIVE____ar_set_event_callback(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____ar_set_event_callback(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____ar_clear_event_callback()
    {
        return __EXT_JNI____ar_clear_event_callback();
    }
    public double __EXT_NATIVE____ar_frame_update(double width, double height)
    {
        return __EXT_JNI____ar_frame_update(width, height);
    }
    public double __EXT_NATIVE____ar_frame_get(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____ar_frame_get(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE____ar_camera_get_method()
    {
        return __EXT_JNI____ar_camera_get_method();
    }
    public double __EXT_NATIVE____ar_camera_render(double width, double height, double top_first)
    {
        return __EXT_JNI____ar_camera_render(width, height, top_first);
    }
    public double __EXT_NATIVE____ar_camera_probe()
    {
        return __EXT_JNI____ar_camera_probe();
    }
    public double __EXT_NATIVE____ar_camera_read(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____ar_camera_read(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____ar_depth_get(double u, double v)
    {
        return __EXT_JNI____ar_depth_get(u, v);
    }
    public double __EXT_NATIVE____ar_depth_is_available()
    {
        return __EXT_JNI____ar_depth_is_available();
    }
    public double __EXT_NATIVE____ar_depth_read(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____ar_depth_read(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____ar_light_get(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____ar_light_get(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE____ar_plane_get_list(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____ar_plane_get_list(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE____ar_plane_get(double plane, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____ar_plane_get(plane, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE____ar_hit_test(double u, double v, double filter)
    {
        return __EXT_JNI____ar_hit_test(u, v, filter);
    }
    public double __EXT_NATIVE____ar_hit_test_ray(double ox, double oy, double oz, double dx, double dy, double dz, double filter)
    {
        return __EXT_JNI____ar_hit_test_ray(ox, oy, oz, dx, dy, dz, filter);
    }
    public double __EXT_NATIVE____ar_hit_test_get(double index, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____ar_hit_test_get(index, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE____ar_anchor_create(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____ar_anchor_create(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____ar_anchor_create_from_hit(double index)
    {
        return __EXT_JNI____ar_anchor_create_from_hit(index);
    }
    public double __EXT_NATIVE____ar_anchor_get_list(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____ar_anchor_get_list(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE____ar_anchor_destroy(double anchor)
    {
        return __EXT_JNI____ar_anchor_destroy(anchor);
    }
    public double __EXT_NATIVE____ar_anchor_is_tracked(double anchor)
    {
        return __EXT_JNI____ar_anchor_is_tracked(anchor);
    }
    public double __EXT_NATIVE____ar_face_get_list(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____ar_face_get_list(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE____ar_face_is_tracked(double face)
    {
        return __EXT_JNI____ar_face_is_tracked(face);
    }
    public double __EXT_NATIVE____ar_face_get_vertex_count(double face)
    {
        return __EXT_JNI____ar_face_get_vertex_count(face);
    }
    public double __EXT_NATIVE____ar_face_write(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____ar_face_write(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____ar_face_get_blend_shape(double face, String name)
    {
        return __EXT_JNI____ar_face_get_blend_shape(face, name);
    }
    public double __EXT_NATIVE____ar_pose_get(double kind, double handle, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____ar_pose_get(kind, handle, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE____ar_points_read(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____ar_points_read(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____ar_points_get_count()
    {
        return __EXT_JNI____ar_points_get_count();
    }
    public double __EXT_NATIVE____ar_frames_set_enabled(double enabled)
    {
        return __EXT_JNI____ar_frames_set_enabled(enabled);
    }
    public double __EXT_NATIVE____ar_frames_get_state()
    {
        return __EXT_JNI____ar_frames_get_state();
    }
    public double __EXT_NATIVE____ar_shutdown()
    {
        return __EXT_JNI____ar_shutdown();
    }
}